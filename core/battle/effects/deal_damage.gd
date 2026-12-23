## 造成伤害。
##
## 本效果只负责**算出原始值并交给管线**，减免与结算全在 [DamageResolver] 里 ——
## 护甲、格挡、受伤前减伤、反转对所有伤害来源一视同仁，不该由每个效果各实现一遍。
class_name DealDamage
extends CombatEffect

@export var target: Target = Target.OPPONENT

## 伤害类型。决定能否被护甲吸收、是否通知受伤效果，
## 具体性质见 [DamageTypeDef]，不写死在结算里。
##
## [b]刻意不与乘区绑定。[/b] 火焰伤害吃不吃 ELEMENT（元素增伤）乘区由内容自己在属性上声明，
## 否则伤害类型与乘区被迫一一对应，以后想加「不吃任何元素加成的真实伤害」就没法表达。
@export var damage_type: StringName = DamageTypes.PHYSICAL

## 固定伤害值 —— **备用**：只在 damage_stat 留空、或属性表里没有那条属性时才用。
## 和 base_stats 里的 damage **不相加**，属性有值就以属性为准（这样 buff / 套装 / 邻接的伤害加成才有落点）。
## 武器一般不填它，只写 base_stats.damage；「灼烧每层 2 点」这类不吃加成的固定伤才填
@export var amount: float = 0.0
## 从属性表取伤害的键，通常是 damage；留空 = 只用上面的固定值
@export var damage_stat: StringName = &"damage"
## 伤害是否乘以来源 buff 的层数。「灼烧每层 2 点」用它
@export var per_stack: bool = false
## 106 第八节（作者定）：这一下算不算**直接伤害**（吃格挡）。−1 = 按来源定（道具的规则 = 直接、buff 的规则 = 非直接），
## 0 / 1 = 强制非直接 / 直接 —— 作者说的「除非另行说明」就是这个口子，现有内容都不填
@export var direct_override: int = -1

## 132：按生命比例的那部分 —— `max_hp` / `current_hp` / `missing_hp`，空 = 不用。**和上面的固定值 / 属性相加**（处决 = 固定 + 比例）
@export var percent_of: StringName = &""
## 132：比例（0..100）
@export var percent: int = 0
## 132：比例按谁的生命算（默认对手；BOTH = 按挨打的那一方自己的）
@export var percent_of_target: Target = Target.OPPONENT
## 132：伤害乘以**目标身上**这个状态的层数（0 层 = 不打）；和 [member per_stack]（来源层数）可同时写
@export var per_target_stack: StringName = &""
## 279：真实伤害 —— 这一包跳过加成、护甲、受伤前、格挡与受到伤害轴（[member DamagePacket.pure]），原值落血。
## 武器的「其中 N 点真实伤害」= 主伤害（属性）照常 + 一条 `amount = N、damage_stat 留空、pure` 的这个效果
@export var pure: bool = false
## 305（作者 2026-11-11 17:12）：穿透 —— 这一下只跳过护甲（[member DamagePacket.penetration]），别的照算。默认不穿
@export var penetration: bool = false
## GEAR-01：每打中第 N 次，那一下无视格挡（只数打中的；0 = 没有）。计数在这条规则自己的战斗状态里，每场从头数
@export var pierce_block_every: int = 0
## GEAR-02：对手身上每有 1 层这个状态，这一下多打 [member stack_bonus] 点（加在属性伤害上，跟着暴击一起放大）；空 = 没有
@export var stack_bonus_of: StringName = &""
## 每层多几点
@export var stack_bonus: float = 1.0
## 最多算几层（0 = 不封顶）
@export var stack_bonus_max: int = 0

const HITS_KEY := &"pierce_hits"

const PERCENT_OF := [&"max_hp", &"current_hp", &"missing_hp"]


func apply(ctx: RuleContext) -> void:
	ctx.landed = deal(ctx, damage_type, primed(ctx))
	if ctx.landed:
		WeaponHabits.after_hit(ctx)     # WEAPON-01 赶车鞭


## 279：从属性取伤害的那一下吃掉这件攒着的「下一下 +N」（[PrimeNextHit]）；固定值 / 真实伤害那段不吃
func primed(ctx: RuleContext) -> int:
	if damage_stat == &"" or pure or ctx.owner == null:
		return 0
	return ctx.owner.take_primed(ctx.source_uid())


## 175：真正打出去的那一下 —— [param type] 是这一包的类型，[param extra_raw] 并进从属性取的原值（法杖轮到的那颗晶石的伤害，[FireLoaded]）。
## 补充五：返回有没有一包打中（没被取消）—— 轮读法杖「打中了才施加这颗晶石的元素」读它
## 273：定点值向下取整到整点（负数按 0）
static func floor_points(v: int) -> int:
	@warning_ignore("integer_division")
	return maxi(0, v) / StatMath.ONE * StatMath.ONE


## 273：[param mult] 是威力系数（定点）—— 属性伤害 + [param extra_raw] 整下乘它，向下取整到整点
func deal(ctx: RuleContext, type: StringName, extra_raw: int, mult: int = StatMath.ONE) -> bool:
	var raw := StatMath.from_float(amount)
	var from_stat := false
	if damage_stat != &"":
		var from_stats := ctx.item_stat(damage_stat, -1)
		if from_stats >= 0:
			raw = from_stats + extra_raw
			from_stat = true
			if mult != StatMath.ONE:
				raw = floor_points(StatMath.mul(raw, mult))
	raw += stack_extra(ctx)
	if per_stack:
		raw *= ctx.source_stacks()
	var by_hp := percent_of != &"" and percent > 0
	if raw <= 0 and not by_hp:
		return false

	# 104（作者定）：暴击 —— 只有从属性取伤害的那一包掷（固定值伤害不暴击），造包时掷、在管线之前，
	# 所以护甲 / 减伤 / 格挡 / 加时看到的都是暴击后的原始值。双方对称。一次出手掷一次，打到几个目标都一样
	var crit := from_stat and not pure and roll_crit(ctx)     # 作者 11-26 15:07：真实伤害不吃暴击
	if crit and not ctx.owner.crit_plain:     # 396【化刚为巧】：暴击不加伤害
		raw = StatMath.mul(raw, maxi(0, ctx.item_stat(BattleStats.CRIT_DAMAGE, BattleStats.default_base(BattleStats.CRIT_DAMAGE))))

	var landed := false
	for victim in resolve_targets(ctx, target):
		var dmg := raw
		if by_hp:
			dmg += hp_part(ctx, victim)
		if per_target_stack != &"":
			dmg *= victim.stacks_of(per_target_stack)
		if dmg <= 0:
			continue
		if ctx.marcus_bonus > 0 and not pure and route_of(ctx, direct_override) == DamagePacket.Route.ATTACK:
			dmg += roundi(dmg * ctx.marcus_bonus / 100.0)
		if not pure and route_of(ctx, direct_override) == DamagePacket.Route.ATTACK:
			dmg = preload("res://core/battle/guide_battle.gd").damage(ctx.owner, dmg)
		var packet := DamagePacket.create(type, dmg, victim, ctx.owner.side, ctx.source_uid(), route_of(ctx, direct_override), penetration)
		packet.crit = crit
		packet.pure = pure
		packet.origin = origin_of(ctx)     # 435
		packet.fire_seq = ctx.fire_seq
		packet.auto_weapon = ctx.kind == RuleEngine.KIND_AUTO and ctx.event == null and ctx.runtime.buff == null \
			and ctx.owner.tags_of(ctx.source_uid()).has(&"weapon")     # MARCUS-02
		if pierce_block_every > 0:
			packet.pierce_block = (int(ctx.state().get(HITS_KEY, 0)) + 1) % pierce_block_every == 0
		DamageResolver.resolve(ctx.battle, packet)
		if not packet.cancelled:
			landed = true
			if pierce_block_every > 0:
				ctx.state()[HITS_KEY] = int(ctx.state().get(HITS_KEY, 0)) + 1
	return landed


## 279：打一包 [param raw]（定点）真实伤害给对手 —— 箭的真实伤害那段用（不暴击、不吃加值）
static func true_hit(ctx: RuleContext, raw: int) -> void:
	var foe := ctx.opponent()
	if foe == null or foe.dead or raw <= 0:
		return
	var packet := DamagePacket.create(DamageTypes.PHYSICAL, raw, foe, ctx.owner.side, ctx.source_uid(), route_of(ctx))
	packet.pure = true
	packet.fire_seq = ctx.fire_seq
	DamageResolver.resolve(ctx.battle, packet)


## GEAR-02：对手身上那几层状态给这一下加几点（定点）
func stack_extra(ctx: RuleContext) -> int:
	var foe := ctx.opponent() if stack_bonus_of != &"" else null
	return StatMath.from_float(stack_bonus) * _counted(foe.stacks_of(stack_bonus_of)) if foe != null else 0


## 「对手每有 1 层【寒冷】，伤害 +1，最多 +10」；没有 = 空串
func stack_line() -> String:
	if stack_bonus_of == &"":
		return ""
	var line := UiText.t("fx.stack_bonus") % [Glossary.status_name(stack_bonus_of), TextTemplate.num(stack_bonus)]
	return line + (UiText.t("fx.stack_bonus_max") % TextTemplate.num(stack_bonus * stack_bonus_max) if stack_bonus_max > 0 else "")


func _counted(n: int) -> int:
	return mini(n, stack_bonus_max) if stack_bonus_max > 0 else n


## 132：按生命比例的那部分（定点）
func hp_part(ctx: RuleContext, victim: CombatantRuntime) -> int:
	var who: CombatantRuntime = victim
	match percent_of_target:
		Target.SELF:
			who = ctx.owner
		Target.OPPONENT:
			who = ctx.opponent()
	if who == null:
		return 0
	var mx := who.resources.maximum(BattleStats.RES_HP)
	var cur := who.resources.current(BattleStats.RES_HP)
	var base := 0
	match percent_of:
		&"max_hp":
			base = mx
		&"current_hp":
			base = cur
		&"missing_hp":
			base = maxi(0, mx - cur)
	return maxi(0, StatMath.mul(base, StatMath.from_percent(clampi(percent, 0, 100))))


## 掷一次暴击：暴击率按定点万分比（0.10 = 1000），≤ 0 永不、≥ 1 必中 —— 两头都不消耗随机数
static func roll_crit(ctx: RuleContext) -> bool:
	var chance := ctx.item_stat(BattleStats.CRIT_CHANCE, BattleStats.default_base(BattleStats.CRIT_CHANCE))
	if chance <= 0:
		return false
	if chance >= StatMath.ONE:
		return true
	return ctx.roll("crit", 1, StatMath.ONE, chance) <= chance


func estimated_damage(stats: StatSet) -> float:
	if target == Target.SELF:
		return 0.0
	var dmg := amount
	if damage_stat != &"":
		var from_stats := stats.total_of(damage_stat, -1)
		if from_stats >= 0:
			# 104：从属性取的那一包会暴击，预估乘期望值 1 + 暴击率 × (暴击伤害 − 1)（默认 1.05）
			var chance := clampf(StatMath.to_float(stats.total_of(BattleStats.CRIT_CHANCE)), 0.0, 1.0)
			var mult := maxf(0.0, StatMath.to_float(stats.total_of(BattleStats.CRIT_DAMAGE)))
			dmg = StatMath.to_float(from_stats) * (1.0 + chance * (mult - 1.0))
	return dmg

## 151：估值 —— 一下打多少（属性取的含暴击期望；按生命比例的按假定生命：最大生命算满，当前 / 已损失算一半；
## 按层数的按估算上下文假定的层数），打对手为正、打自己为负、两边都打抵掉
func estimated_value(ctx: PowerContext) -> float:
	var dmg := amount
	if damage_stat != &"" and ctx.stats != null and ctx.stats.total_of(damage_stat, -1) >= 0:
		dmg = estimated_damage(ctx.stats) if target != Target.SELF else StatMath.to_float(ctx.stats.total_of(damage_stat))
	if percent_of != &"" and percent > 0:
		dmg += ctx.weights.assumed_hp * (1.0 if percent_of == &"max_hp" else 0.5) * percent / 100.0
	if stack_bonus_of != &"":
		dmg += stack_bonus * _counted(roundi(ctx.stacks_or_assumed()))
	if per_stack or per_target_stack != &"":
		dmg *= ctx.stacks_or_assumed()
	return dmg * side_sign(target)


## 279：固定点数的真实伤害。跟在另一段伤害后面写「其中 N 点真实伤害」（Glossary.effects_text），单独一段写「造成 N 点真实伤害」
func is_pure_part() -> bool:
	return pure and damage_stat == &"" and amount > 0.0 and not (percent_of != &"" and percent > 0)


## 142：固定值、按层数、按比例都写出来（「对手每层流血造成 3 点物理伤害」「造成 4 点 + 对手 10% 最大生命的物理伤害」）；
## 只读属性表的（武器的普通攻击）照旧只写「造成物理伤害」—— 数值随加成变，看 DPS 那行
func describe() -> String:
	var parts: Array[String] = []
	var fixed := damage_stat == &"" and amount > 0.0
	if fixed:
		parts.append(UiText.t("fx.dmg_points") % TextTemplate.num(amount))
	var pct := percent_of != &"" and percent > 0
	if pct:
		var whose := {Target.OPPONENT: "fx.pct_opp", Target.SELF: "fx.pct_self", Target.BOTH: "fx.pct_target"}[percent_of_target] as String
		parts.append(UiText.t(whose) % [percent, UiText.pick(PERCENT_OF_NAMES.get(String(percent_of), null), String(percent_of))])
	if is_pure_part():
		return UiText.t("fx.deal_pure") % TextTemplate.num(amount)
	var what := " + ".join(parts)
	var type_name := Glossary.damage_type_name(damage_type)
	var line := ""
	if what == "":
		line = UiText.t("fx.deal_type") % type_name
	else:
		line = UiText.t("fx.deal_pct" if pct else "fx.deal") % [what, type_name]
	if pierce_block_every > 0:
		line = UiText.t("fx.pierce_every") % [line, pierce_block_every]
	if stack_bonus_of != &"":
		line += UiText.t("tip.sep") + stack_line()
	if per_target_stack != &"":
		return UiText.t("fx.per_target_stack") % [Glossary.status_name(per_target_stack), line]
	if per_stack:
		return UiText.t("fx.per_stack") % line
	return line


const PERCENT_OF_NAMES := {"max_hp": {"zh": "生命上限", "en": "max Health"}, "current_hp": {"zh": "当前生命", "en": "current Health"},
	"missing_hp": {"zh": "已失去的生命", "en": "missing Health"}}

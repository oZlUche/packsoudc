## 落雷（MAP03-C 首领雷殿之主，设计稿 docs/plans/2026-12-23-map-03-thunder-ridge.md「首领机制 · 落雷」）。
##
## 定时劈对手背包里最高的那件金属物品：从最上面一行往下找，同一行取最左边。那件往后停 [constant HOLD]：
## 正在走的冷却整个顺延这么久，这段时间里也不会被别的事带动出手。对手另受一次雷电伤害；没有金属物品就只有伤害，重 [constant BARE_PCT]%。
## 不掷随机数：劈谁在编译期就由摆放定死（[method target_of]），同一场怎么重放都一样。
##
## 两边都可能带一份：首领那份记落雷本身（[member damage]、[member due]），挨劈那份只记自己最高的金属物品和停到几时。
class_name ThunderFall
extends RefCounted

const EFFECT := &"thunder_fall"
## 伤害出处（战记和伤害统计叫它「落雷」，字在 `meter.fx.thunder`）
const ORIGIN := "fx:thunder"
const METAL := "metal"
## 会落雷的敌人（[EnemyKit]）
const BOSS := &"thunder_sovereign"
const FIRST := 4 * StatMath.ONE
const EVERY := 5 * StatMath.ONE
const HOLD := 2 * StatMath.ONE
@warning_ignore("integer_division")
const WARN := StatMath.ONE / 2
## 伤害 = 首领身上最重那件一下的百分之几
const HIT_PCT := 60
const BARE_PCT := 150

## 下一次落下的时刻
var due := FIRST
var warned := false
## 一下多少（定点）；0 = 这一方不会落雷
var damage := 0
## 自己背包里最高的金属物品（uid；0 = 没有）
var top_metal := 0
## 那件停到几时（定点）
var held_until := 0


## 既不会落雷、身上也没有金属物品的一方不用带（null）
static func from_spec(spec: CombatantSpec) -> ThunderFall:
	if spec.thunder_damage <= 0 and spec.top_metal == 0:
		return null
	var out := ThunderFall.new()
	out.damage = spec.thunder_damage
	out.top_metal = spec.top_metal
	return out


## 首领的落雷一下多少（定点）：身上最重那件一下的 [constant HIT_PCT]%，在难度倍率都乘完之后取
static func damage_of(spec: CombatantSpec) -> int:
	var best := 0
	for it in spec.items:
		if it.is_active() and it.stats != null:
			best = maxi(best, it.stats.total_of(BattleStats.DAMAGE, 0))
	return StatMath.mul(best, StatMath.from_percent(HIT_PCT))


## 会劈 [param board] 上的哪一件（uid；没有金属 = 0）。只看参战的 [param fighters]：包本身、换下来的、展示柜里的都不算
static func target_of(board: GridInventory, fighters: Array[int]) -> int:
	var best := 0
	var at := Vector2i.ZERO
	for uid in fighters:
		var item := board.get_item(uid)
		if item.def.material != METAL:
			continue
		for c in item.cells():
			var p := item.origin + c
			if best == 0 or p.y < at.y or (p.y == at.y and p.x < at.x):
				best = uid
				at = p
	return best


## 下一个会发生事的时刻（先预告、后落下）；两边都不会落雷 = -1
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for side in ctx.sides:
		var t := (side as CombatantRuntime).thunder
		if t != null and t.damage > 0 and (best < 0 or t._next() < best):
			best = t._next()
	return best


func _next() -> int:
	return due if warned else due - WARN


## 到点就结算：先记预告，再劈
static func resolve_due(ctx: BattleContext) -> void:
	for side in ctx.sides:
		var boss := side as CombatantRuntime
		if boss.thunder != null and boss.thunder.damage > 0:
			boss.thunder._advance(ctx, boss)


func _advance(ctx: BattleContext, boss: CombatantRuntime) -> void:
	var victim := ctx.opponent_of(boss)
	while ctx.now >= _next() and boss.is_alive() and victim != null and victim.is_alive():
		var target := victim.thunder.top_metal if victim.thunder != null else 0
		if not warned:
			warned = true
			ctx.emit(BattleEvent.EFFECT_RESOLVED, victim.side, {"effect": String(EFFECT), "phase": "warn", "target": target})
			continue
		warned = false
		due += EVERY
		if target != 0:
			victim.thunder.held_until = ctx.now + HOLD
			ctx.schedule.delay_item(victim.side, target, HOLD)
		ctx.emit(BattleEvent.EFFECT_RESOLVED, victim.side, {"effect": String(EFFECT), "phase": "hit", "target": target})
		var hit := damage if target != 0 else StatMath.mul(damage, StatMath.from_percent(BARE_PCT))
		DamageResolver.deal(ctx, victim, hit, DamageTypes.LIGHTNING, boss.side, 0, DamagePacket.Route.ATTACK, ORIGIN)
		ctx.drain()


## 这条规则所在的物品正被劈住（身上状态自己的规则不算）
static func holds(owner: CombatantRuntime, rt: RuleRuntime, now: int) -> bool:
	return owner.thunder != null and now < owner.thunder.held_until and rt.buff == null and rt.source_uid == owner.thunder.top_metal


static func message(e: BattleEvent, item: String) -> String:
	var bare := e.get_int(&"target") == 0
	if e.get_name(&"phase") == &"warn":
		return UiText.t("thunder.warn_bare") if bare else UiText.t("thunder.warn") % item
	return UiText.t("thunder.hit_bare") if bare else UiText.t("thunder.hit") % [item, StatMath.to_int(HOLD)]


## 战前敌情那一行（不带落雷 = 空）
static func intel(spec: CombatantSpec) -> String:
	if spec == null or spec.thunder_damage <= 0:
		return ""
	return UiText.t("thunder.intel") % [StatMath.to_int(FIRST), StatMath.to_int(EVERY), StatMath.to_int(HOLD), roundi(StatMath.to_float(spec.thunder_damage)), BARE_PCT - 100]

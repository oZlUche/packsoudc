## SCAV-MAKE-01【临时拼装】成品在战斗里的规则（docs/plans/2026-12-19-scavenger-blueprints.md）。
##
## 只有拼出来的成品用得到，都写在这一个文件里：[Makeshift] 按投料算好数，交给下面几个 build 函数配成战斗表。
## 「动作」（[param act]）= 第一个位置投进去的东西是什么：材质大类，或者有专属动作的那几件的编号；空 = 只给数，没有动作。
## 三类武器共用一套动作。数字全部由调用方给，这里不重算
class_name MakeshiftRules
extends RefCounted

# 动作：材质
const METAL := "metal"
const WOOD := "wood"
const CLOTH := "cloth"
const LEATHER := "leather"
const GEM := "gem"
const TISSUE := "tissue"
# 动作：专属
const CLASP := "metal_clasp"
const PIN := "link_pin"
const NAILS := "nail_keg"
const GEAR := "brass_gear"
const GLAND := "fire_gland"

# 武器第一格
const METAL_BONUS := 10          # 对有护甲的目标 +10%
const WOOD_THRIFT := 10          # 耗耐 −10%
const CLOTH_EARLY := 20          # 首次等待 −20%
const LEATHER_BACK := 10         # 每次命中返还实付耐力的 10%
const GEM_EVERY := 3
const GEM_EXTRA := 15            # 每第三击多打 15%
const TISSUE_LEECH := 15         # 首次命中回复伤到生命的 15%
const NAIL_LATER := 25           # 25% 在 1 秒后
const GEAR_EVERY := 3
const GEAR_EARLY := 25           # 每第三次出手提前 25%
# 武器第二、三格的黄铜齿轮
const WARM_STEP := 5
const WARM_MAX := 4              # 5% × 4 = 20%
const FREE_EVERY := 4
# 盾第一格
const METAL_REFLECT := 10
const NAIL_REFLECT := 25
const WOOD_REST := 10
const CLOTH_DODGE := 5
const LEATHER_HEAL := 25
const GEM_WARD := 20
const TISSUE_HEAL := 5
const GEAR_BLOCK := 50
# 特殊装备
const RELIC_EVERY := 4

## 魔法伤害 = 火、冰、雷电；宝石多打的那一份算雷电
const MAGIC: Array[StringName] = [DamageTypes.FIRE, DamageTypes.ICE, DamageTypes.LIGHTNING]
const REASON := &"makeshift"
const AMP := &"makeshift"

const FIRES := &"mk_fires"
const TRIED := &"mk_tried"
const STREAK := &"mk_streak"
const PAID := &"mk_paid"
const HIT := &"mk_hit"
const FIRST := &"mk_first"
const LAST := &"mk_last"
const BLOCKS := &"mk_blocks"
const RAISED := &"mk_raised"
const OVER := &"mk_over"


#region 配表
## 武器：[param v] = [伤害, 间隔, 耗耐]；[param gear2] / [param gear3] = 第二、三个位置放的是黄铜齿轮
static func weapon(v: Array, act: String, gear2: bool, gear3: bool, bow: bool) -> CombatProfile:
	var rule := AbilityRule.new()
	rule.trigger = OnSchedule.new()
	var early := CLOTH_EARLY if act == CLOTH else 0
	if bow:
		var slow := BowWait.new()
		slow.seconds = float(v[1])
		slow.step_seconds = float(v[1])
		slow.early = early
		rule.cadence = slow
	else:
		var wait := Wait.new()
		wait.seconds = float(v[1])
		wait.early = early
		rule.cadence = wait
	var toll := Toll.new()
	toll.amount = float(v[2]) * (100 - WOOD_THRIFT) / 100.0 if act == WOOD else float(v[2])
	toll.fourth_free = gear3
	var beat := Beat.new()
	beat.third = act == GEAR
	beat.warm = gear2
	rule.costs = [toll, beat] as Array[Cost]
	if bow:
		var shot := Shot.new()
		shot.ammo = true
		shot.act = act
		rule.effects = [shot] as Array[CombatEffect]
	else:
		var strike := Strike.new()
		strike.act = act
		rule.effects = [strike] as Array[CombatEffect]
	return _profile({"damage": float(v[0])}, [rule])


## 小盾牌：[param v] = [格挡, 开场护甲 %, 首次格挡回耐 %]
static func shield(v: Array, act: String) -> CombatProfile:
	var opening := Opening.new()
	opening.percent = float(v[1]) / 2.0 if act == PIN else float(v[1])
	opening.guard = true
	var guard := Guard.new()
	guard.act = act
	guard.rest = float(v[2])
	guard.later_armor = float(v[1]) / 2.0 if act == PIN else 0.0
	var blocked := Blocked.new()
	blocked.blocked_only = true
	blocked.times = 0 if act == GLAND else 2 if act == GEAR else 1
	var rules: Array = [_rule(OnBattleStart.new(), [], opening), _rule(blocked, [], guard)]
	if act == CLOTH:
		var dodge := Slip.new()
		dodge.cancel = true
		rules.append(_rule(_facing([] as Array[StringName], DamageTrigger.RouteFilter.ATTACK), [Dodge.new()], dodge))
	elif act == GEM:
		var ward := ModifyDamage.new()
		ward.percent = -GEM_WARD
		rules.append(_rule(_facing(MAGIC, DamageTrigger.RouteFilter.ANY), [UsesCost.new()], ward))
	return _profile({"block": float(v[0])}, rules)


## 护甲：[param v] = [开场护甲 %, 次数, 补回 %]
static func armor(v: Array) -> CombatProfile:
	var opening := Opening.new()
	opening.percent = float(v[0])
	var mend := Mend.new()
	mend.percent = float(v[2])
	var uses := UsesCost.new()
	uses.max_uses = int(v[1])
	var broken := ArmorHit.new()
	broken.route_filter = DamageTrigger.RouteFilter.ANY
	return _profile({}, [_rule(OnBattleStart.new(), [], opening), _rule(broken, [uses], mend)])


## 配件：[param v] = [直接伤害 +%, 出手次数, 首次等待 −%]
static func charm(v: Array) -> CombatProfile:
	return _profile({}, [_rule(OnBattleStart.new(), [], _lend(v))])


## 配件贴着哪件武器：正上方共边的一件。挂过去的那条只是让那件武器的悬浮窗写得出来，加成由 [Lend] 开战时给
static func charm_adjacency(v: Array) -> AdjacencyProfile:
	var p := AdjacencyProfile.new()
	p.grant_cells = [Vector2i(0, -1)] as Array[Vector2i]
	p.grant_filter = [&"weapon"] as Array[StringName]
	p.grant_limit = 1
	var sign_ := Sign.new()
	sign_.text = _lend(v).describe()
	p.grant_rules = [_rule(OnItemFired.new(), [], sign_)] as Array[AbilityRule]
	return p


## 特殊装备：[param v] = [回耐 %, 次数, 回血 %]
static func relic(v: Array) -> CombatProfile:
	var every := ChargeCost.new()
	every.n = RELIC_EVERY
	var uses := UsesCost.new()
	uses.max_uses = int(v[1])
	var rest := Rest.new()
	rest.stamina = float(v[0])
	rest.health = float(v[2])
	var fired := TeamFired.new()
	fired.source_tags = [&"weapon"] as Array[StringName]
	return _profile({}, [_rule(fired, [every, uses], rest)])


static func bow_adjacency() -> AdjacencyProfile:
	var p := AdjacencyProfile.new()
	p.load_cells = [Vector2i(1, 1)] as Array[Vector2i]
	p.load_filter = [&"ammo"] as Array[StringName]
	return p


static func _lend(v: Array) -> Lend:
	var lend := Lend.new()
	lend.percent = float(v[0])
	lend.times = int(v[1])
	lend.early = float(v[2])
	return lend


static func _facing(kinds: Array[StringName], route: DamageTrigger.RouteFilter) -> Facing:
	var t := Facing.new()
	t.kinds = kinds.duplicate()
	t.route_filter = route
	t.source_filter = DamageTrigger.SourceFilter.ENEMY
	return t


static func _rule(trigger: Trigger, costs: Array, effect: CombatEffect) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	r.cadence = Always.new()
	r.costs.assign(costs)
	r.effects = [effect] as Array[CombatEffect]
	return r


static func _profile(stats: Dictionary, rules: Array) -> CombatProfile:
	var p := CombatProfile.new()
	p.base_stats = stats
	p.rules.assign(rules)
	return p
#endregion


#region 共用
static func percent_fp(p: float) -> int:
	return StatMath.from_float(p / 100.0)


## 回复 [param res] 已损部分的 [param percent]%
static func refill(ctx: RuleContext, res: StringName, percent: float) -> void:
	var pool := ctx.owner.resources
	if percent <= 0.0 or not pool.has(res):
		return
	var gain := StatMath.mul(maxi(0, pool.maximum(res) - pool.current(res)), percent_fp(percent))
	if gain <= 0:
		return
	if res == BattleStats.RES_HP:
		ctx.owner.heal(ctx.battle, gain)
	else:
		pool.change(res, gain, REASON)


## 按生命上限的 [param percent]% 加护甲
static func plate(ctx: RuleContext, percent: float) -> void:
	ctx.owner.add_max(BattleStats.RES_ARMOR, StatMath.mul(ctx.owner.resources.maximum(BattleStats.RES_HP), percent_fp(percent)))


static func _swing_amp(percent: int) -> DamageAmp:
	return DamageAmp.make(AMP, percent, DamageAmp.When.ALWAYS, DamageAmp.At.SWING)


## 武器出一次手：先按动作改这一下，打完再结算动作的后半截。[param fx] = [Strike] 或 [Shot]
static func swing(fx: DealDamage, act: String, ctx: RuleContext) -> void:
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		return
	var st := ctx.state()
	var usual := ctx.amps
	st[HIT] = false
	var hp := foe.resources.current(BattleStats.RES_HP)
	match act:
		METAL:
			if foe.resources.has(BattleStats.RES_ARMOR) and foe.resources.current(BattleStats.RES_ARMOR) > 0:
				ctx.amps = _with(usual, _swing_amp(METAL_BONUS))
		PIN:
			ctx.amps = _with(usual, _swing_amp(-50))
		NAILS:
			ctx.amps = _with(usual, _swing_amp(-NAIL_LATER))
	fx.call(&"once", ctx)
	if act == PIN and foe.is_alive() and st.has(LAST):
		var again: Array = st[LAST]
		if fx.deal(ctx, StringName(again[0]), int(again[1])):
			WeaponHabits.after_hit(ctx)
	ctx.amps = usual
	if bool(st[HIT]):
		_landed(ctx, act, foe, hp)


static func _landed(ctx: RuleContext, act: String, foe: CombatantRuntime, hp_before: int) -> void:
	var st := ctx.state()
	match act:
		LEATHER:
			if ctx.kind != RuleEngine.KIND_EXTRA:     # 额外的那一下没付耐力，没得返
				var back := StatMath.mul(int(st.get(PAID, 0)), percent_fp(LEATHER_BACK))
				if back > 0:
					ctx.owner.resources.change(BattleStats.RES_STAMINA, back, REASON)
		TISSUE:
			var lost := hp_before - foe.resources.current(BattleStats.RES_HP)
			if not st.has(FIRST):
				st[FIRST] = true
				if lost > 0:
					ctx.owner.heal(ctx.battle, StatMath.mul(lost, percent_fp(TISSUE_LEECH)))
		GEM:
			if int(st.get(FIRES, 0)) % GEM_EVERY == 0 and foe.is_alive():
				var base := ctx.item_stat(BattleStats.DAMAGE) + int((st[LAST] as Array)[1])
				DamageResolver.deal(ctx.battle, foe, StatMath.mul(base, percent_fp(GEM_EXTRA)), DamageTypes.LIGHTNING, ctx.owner.side, ctx.source_uid())
		GLAND:
			_scorch(ctx, foe)
		NAILS:
			var last: Array = st[LAST]
			var late := Late.new()
			late.id = AMP
			late.at = DamageAmp.At.SWING
			late.bonus = percent_fp(NAIL_LATER - 100)
			late.type = StringName(last[0])
			late.extra = int(last[1])
			WeaponHabits.send_back(ctx, StatMath.ONE, 100, WeaponHabits.LATER, [late] as Array[DamageAmp])


static func _with(usual: Array[DamageAmp], one: DamageAmp) -> Array[DamageAmp]:
	var out := usual.duplicate()
	out.append(one)
	return out


static func _scorch(ctx: RuleContext, foe: CombatantRuntime) -> void:
	var buff := ReactionResolver.mark_buff(&"scorch")
	if buff != null and foe != null and not foe.dead:
		ApplyStatus.give(ctx, foe, buff, 1)


## 打出去的那一包：记下这次的类型和箭给的伤害（后半截、第二段要用），晚一秒的那份换回当时的
static func _note(ctx: RuleContext, type: StringName, extra: int) -> Array:
	for a in ctx.amps:
		if a is Late:
			return [(a as Late).type, (a as Late).extra]
	ctx.state()[LAST] = [type, extra]
	return [type, extra]


## 开战时的首次等待缩短 [param early]%
static func _first_wait(ctx: RuleContext, fresh: bool, ready: int, now: int, early: int) -> int:
	if not fresh or early <= 0:
		return ready
	var at := now + maxi(1, StatMath.mul(ready - now, percent_fp(100 - early)))
	ctx.state()[CooldownCadence.READY_AT] = at
	return at
#endregion


#region 武器
class Wait extends CooldownCadence:
	## 首次等待缩短百分之几
	@export var early: int = 0

	func next_time(ctx: RuleContext, now: int) -> int:
		var fresh := not ctx.state().has(READY_AT)
		return MakeshiftRules._first_wait(ctx, fresh, super(ctx, now), now, early)


class BowWait extends CycleCadence:
	@export var early: int = 0

	func next_time(ctx: RuleContext, now: int) -> int:
		var fresh := not ctx.state().has(READY_AT)
		return MakeshiftRules._first_wait(ctx, fresh, super(ctx, now), now, early)


## 耗耐：第三个位置是黄铜齿轮时，每第四次出手不要耐力（查耐力之前就定）
class Toll extends ResourceCost:
	@export var fourth_free: bool = false

	func _amount_fp(ctx: RuleContext) -> int:
		if fourth_free and (int(ctx.state().get(FIRES, 0)) + 1) % FREE_EVERY == 0:
			return 0
		return super(ctx)

	func pay(ctx: RuleContext) -> void:
		var pool := ctx.owner.resources
		var before := pool.current(resource_key)
		super(ctx)
		ctx.state()[PAID] = maxi(0, before - pool.current(resource_key))


## 数出手，顺带调下一次的等待（黄铜齿轮在第一、第二个位置）。排在耗耐后面：付得起才走到这里
class Beat extends Cost:
	@export var third: bool = false
	@export var warm: bool = false

	func on_attempt(ctx: RuleContext) -> void:
		var st := ctx.state()
		if bool(st.get(TRIED, false)):
			st[STREAK] = 0     # 上一次轮到它，没付得起
		st[TRIED] = true

	func can_pay(_ctx: RuleContext) -> bool:
		return true

	func pay(ctx: RuleContext) -> void:
		var st := ctx.state()
		st[TRIED] = false
		var n := int(st.get(FIRES, 0)) + 1
		st[FIRES] = n
		var streak := mini(int(st.get(STREAK, 0)) + 1, WARM_MAX)
		st[STREAK] = streak
		if ctx.kind != RuleEngine.KIND_AUTO or ctx.event != null or not st.has(CooldownCadence.READY_AT):
			return
		var left := int(st[CooldownCadence.READY_AT]) - ctx.battle.now
		if left <= 0:
			return
		if warm:
			left = StatMath.mul(left, MakeshiftRules.percent_fp(100 - WARM_STEP * streak))
		if third and n % GEAR_EVERY == GEAR_EVERY - 1:
			left = StatMath.mul(left, MakeshiftRules.percent_fp(100 - GEAR_EARLY))
		st[CooldownCadence.READY_AT] = ctx.battle.now + maxi(1, left)


class Strike extends DealDamage:
	@export var act: String = ""

	func apply(ctx: RuleContext) -> void:
		MakeshiftRules.swing(self, act, ctx)

	func once(ctx: RuleContext) -> void:
		super.apply(ctx)

	func deal(ctx: RuleContext, type: StringName, extra_raw: int, mult: int = StatMath.ONE) -> bool:
		var row := MakeshiftRules._note(ctx, type, extra_raw)
		var landed := super(ctx, StringName(row[0]), int(row[1]), mult)
		ctx.state()[HIT] = bool(ctx.state().get(HIT, false)) or landed
		return landed


class Shot extends FireLoaded:
	@export var act: String = ""

	func apply(ctx: RuleContext) -> void:
		MakeshiftRules.swing(self, act, ctx)

	func once(ctx: RuleContext) -> void:
		super.apply(ctx)

	func deal(ctx: RuleContext, type: StringName, extra_raw: int, mult: int = StatMath.ONE) -> bool:
		var row := MakeshiftRules._note(ctx, type, extra_raw)
		var landed := super(ctx, StringName(row[0]), int(row[1]), mult)
		ctx.state()[HIT] = bool(ctx.state().get(HIT, false)) or landed
		return landed


## 晚一秒的那 25%：带着当时的伤害类型和箭给的伤害
class Late extends DamageAmp:
	var type: StringName = &""
	var extra: int = 0
#endregion


#region 盾、甲、配件、特殊装备
## 开战给护甲。[member guard] = 盾给的：只有它是生效的那面才给
class Opening extends CombatEffect:
	@export var percent: float = 0.0
	@export var guard: bool = false

	func apply(ctx: RuleContext) -> void:
		if not guard or ctx.owner.block_uid() == ctx.source_uid():
			MakeshiftRules.plate(ctx, percent)

	func describe() -> String:
		return UiText.t("make.opening") % TextTemplate.num(percent)


## 这面盾实际挡下了一次。[member times] = 只管前几次，0 = 每次
class Blocked extends OnDamage:
	@export var times: int = 1

	func matches(ctx: RuleContext, event: BattleEvent) -> bool:
		if times > 0 and int(ctx.state().get(BLOCKS, 0)) >= times:
			return false
		return event.get_int(DamageResolver.BLOCK_UID) == ctx.source_uid() and super(ctx, event)


class Guard extends CombatEffect:
	@export var act: String = ""
	@export var rest: float = 0.0
	@export var later_armor: float = 0.0

	func apply(ctx: RuleContext) -> void:
		var st := ctx.state()
		var n := int(st.get(BLOCKS, 0)) + 1
		st[BLOCKS] = n
		var blocked := ctx.event.get_int(&"block")
		var foe := ctx.opponent()
		if n == 1:
			MakeshiftRules.refill(ctx, BattleStats.RES_STAMINA, rest + (WOOD_REST if act == WOOD else 0))
			match act:
				LEATHER:
					ctx.owner.heal(ctx.battle, StatMath.mul(blocked, MakeshiftRules.percent_fp(LEATHER_HEAL)))
				TISSUE:
					MakeshiftRules.refill(ctx, BattleStats.RES_HP, TISSUE_HEAL)
				PIN:
					MakeshiftRules.plate(ctx, later_armor)
				GEAR:
					for layer in ctx.owner.block_layers:
						if int(layer["uid"]) == ctx.source_uid():
							st[RAISED] = StatMath.mul(int(layer["value"]), MakeshiftRules.percent_fp(GEAR_BLOCK))
							break
					ctx.owner.raise_item_block(ctx.source_uid(), int(st.get(RAISED, 0)))
				METAL, NAILS:
					if foe != null and foe.is_alive():
						var back := StatMath.mul(blocked, MakeshiftRules.percent_fp(METAL_REFLECT if act == METAL else NAIL_REFLECT))
						DamageResolver.deal(ctx.battle, foe, back, DamageTypes.REFLECT, ctx.owner.side, ctx.source_uid())
		elif n == 2 and act == GEAR:
			ctx.owner.raise_item_block(ctx.source_uid(), -int(st.get(RAISED, 0)))
		if act == GLAND:
			MakeshiftRules._scorch(ctx, foe)

	func describe() -> String:
		return UiText.t("make.guard_rest") % TextTemplate.num(rest)


## 挨打前，这面盾正是生效的那面。[member kinds] 空 = 什么类型都算
class Facing extends OnBeforeDamage:
	@export var kinds: Array[StringName] = []

	func matches(ctx: RuleContext, event: BattleEvent) -> bool:
		if not kinds.is_empty() and not kinds.has(event.get_name(&"type")):
			return false
		return ctx.owner.block_uid() == ctx.source_uid() and super(ctx, event)


## 布料盾面：每次挨打有 5% 躲开，没躲开就到此为止
class Dodge extends Condition:
	func can_pay(ctx: RuleContext) -> bool:
		if bool(ctx.state().get(OVER, false)):
			return false
		var ok := ctx.roll("makeshift_dodge", 1, 100, CLOTH_DODGE) <= CLOTH_DODGE
		ctx.state()[OVER] = not ok
		return ok

	func describe() -> String:
		return UiText.t("cost.chance") % CLOTH_DODGE


## 布料盾面躲开的那一下
class Slip extends ModifyDamage:
	func apply(ctx: RuleContext) -> void:
		super(ctx)
		if ctx.damage() != null:
			ctx.damage().dodged = true     # SET-01


## 护甲真的被打掉了一些
class ArmorHit extends OnDamage:
	func matches(ctx: RuleContext, event: BattleEvent) -> bool:
		return event.get_int(&"absorbed") > 0 and super(ctx, event)

	func describe() -> String:
		return UiText.t("make.armor_hit")


class Mend extends CombatEffect:
	@export var percent: float = 0.0

	func apply(ctx: RuleContext) -> void:
		var back := StatMath.mul(ctx.event.get_int(&"absorbed"), MakeshiftRules.percent_fp(percent))
		if back > 0:
			ctx.owner.resources.change(BattleStats.RES_ARMOR, back, REASON)

	func describe() -> String:
		return UiText.t("make.mend") % TextTemplate.num(percent)


## 开战：把加成交给正上方那件武器
class Lend extends CombatEffect:
	@export var percent: float = 0.0
	@export var times: int = 1
	@export var early: float = 0.0

	func apply(ctx: RuleContext) -> void:
		var owner := ctx.owner
		for uid in owner.links_of(ctx.source_uid()):
			if not owner.tags_of(uid).has(&"weapon"):
				continue
			var gift := Gift.new()
			gift.id = AMP
			gift.by_item = {uid: MakeshiftRules.percent_fp(percent)}
			gift.times = times
			owner.amps.append(gift)
			for rt: RuleRuntime in owner.rules:
				if rt.source_uid == uid and rt.buff == null and rt.rule.cadence is CooldownCadence and rt.state.has(CooldownCadence.READY_AT):
					var left := int(rt.state[CooldownCadence.READY_AT]) - ctx.battle.now
					WeaponHabits._advance(ctx.battle, rt, StatMath.mul(maxi(0, left), MakeshiftRules.percent_fp(early)))

	func describe() -> String:
		return UiText.t("make.lend") % [times, TextTemplate.num(percent), TextTemplate.num(early)]


## 前几次出手的直接伤害加成。按出手算：同一次出手分几段打、晚一秒才到的都算同一次
class Gift extends DamageAmp:
	var times: int = 1
	var seen: Array[int] = []

	func _holds(owner: CombatantRuntime, packet: DamagePacket) -> bool:
		if packet.fire_seq < 0 or not super(owner, packet):
			return false
		if seen.has(packet.fire_seq):
			return true
		if seen.size() >= times:
			return false
		seen.append(packet.fire_seq)
		return true


## 只写在那件武器的悬浮窗里，自己不做事
class Sign extends CombatEffect:
	@export var text: String = ""

	func apply(_ctx: RuleContext) -> void:
		pass

	func describe() -> String:
		return text


## 己方别的武器真的出了一次手（连带触发的附加规则不算）
class TeamFired extends OnItemFired:
	func matches(ctx: RuleContext, event: BattleEvent) -> bool:
		var kind := StringName(String(event.payload.get("kind", "")))
		return kind in [RuleEngine.KIND_AUTO, RuleEngine.KIND_CALL, RuleEngine.KIND_EXTRA] and super(ctx, event)


class Rest extends CombatEffect:
	@export var stamina: float = 0.0
	@export var health: float = 0.0

	func apply(ctx: RuleContext) -> void:
		MakeshiftRules.refill(ctx, BattleStats.RES_STAMINA, stamina)
		MakeshiftRules.refill(ctx, BattleStats.RES_HP, health)

	func describe() -> String:
		return UiText.t("make.rest") % [TextTemplate.num(stamina), TextTemplate.num(health)]
#endregion

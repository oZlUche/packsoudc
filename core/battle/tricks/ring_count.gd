## 数年轮的樵夫（WOOD-BOSS-03，设计稿 docs/plans/2026-12-24-ring-counter.md）：对面的武器每出手 [constant FIRST] 次，他抬手 [constant WINDUP]，劈一斧。
## 每劈一斧，下一斧要的次数少 1，最少 [constant LEAST]。对面 [constant IDLE] 一次都没出手，他不看次数也过来一斧。
## 生命掉到 [constant LOW]% 他扔了斧子改用手，不再数。
##
## 全背包合在一起数：武器和宠物的每一次出手，百器、接力这类追加的也算，没命中也算。抬手时照样数，算进下一斧。
## 两件武器都不自己到点：斧子由这里叫它劈，手等斧子扔了才开始
class_name RingCount
extends FoeTrick

const BOSS := &"ring_counter"
const AXE := &"ring_axe"
const HANDS := &"bark_hands"
const FIRST := 12
const LEAST := 7
const WINDUP := StatMath.ONE
const IDLE := 5 * StatMath.ONE
const LOW := 30
const MARK := &"foe_rings"
## 敌情往后看多久（秒）；最多数到能挨几斧
const LOOK := 30.0
const MOST := 9
const STRIKERS: Array[StringName] = [&"weapon", &"pet"]

static var _mark: BuffDef = null

var count := 0
## 已经抬过几次手
var chops := 0
## 这一斧落下的时刻（-1 = 没抬手）；对面最近一次出手、或上一斧落下的时刻
var _chop_at := -1
var _last := 0
var _bare := false
var _axe := 0
var _hands := 0


func setup(spec: CombatantSpec) -> void:
	for it in spec.items:
		if it.def_id == AXE:
			_axe = it.source_uid
		elif it.def_id == HANDS:
			_hands = it.source_uid


## 下一斧要数到几
func need() -> int:
	return maxi(LEAST, FIRST - chops)


#region 战斗里
func opening(_ctx: BattleContext, owner: CombatantRuntime) -> void:
	owner.stopped_uids[_axe] = true
	owner.stopped_uids[_hands] = true


## 没轮到的那件不画倒数
func first(_rc: RuleContext, base: int) -> int:
	return base if _bare else 0


func item_fired(ctx: BattleContext, fired_side: int, uid: int, _weapon: bool) -> void:
	if fired_side == side:
		return
	var tags := (ctx.sides[fired_side] as CombatantRuntime).tags_of(uid)
	if STRIKERS.any(func(t: StringName) -> bool: return tags.has(t)):
		_tally(ctx)


func extra_strike(ctx: BattleContext, fired_side: int) -> void:
	if fired_side != side:
		_tally(ctx)


func _tally(ctx: BattleContext) -> void:
	if _bare:
		return
	_last = ctx.now
	count += 1
	if _chop_at < 0 and count >= need():
		_raise(ctx, need())
	else:
		show_mark(ctx, ctx.sides[side], mark_def())


## 抬手。[param counted] = 数到了几（0 = 等得不耐烦）
func _raise(ctx: BattleContext, counted: int) -> void:
	_chop_at = ctx.now + WINDUP
	if counted > 0:
		count -= counted     # 抬手时又数了一斧还多的，剩下的接着算
		hide_mark(ctx, ctx.sides[side], MARK)
		if count > 0:
			show_mark(ctx, ctx.sides[side], mark_def(), count)
	chops += 1
	note(ctx, side, {"counted": counted, "stopped": [_axe], "hold": WINDUP})


func due() -> int:
	if _bare:
		return -1
	return _chop_at if _chop_at >= 0 else _last + IDLE


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if _chop_at < 0:
		_raise(ctx, 0)
		return
	_chop_at = -1
	_last = ctx.now
	RuleEngine.fire_free(ctx, owner, _rule(owner, _axe))
	if count >= need():
		_raise(ctx, need())


func hurt(ctx: BattleContext, owner: CombatantRuntime, _amount: int) -> void:
	var hp := owner.resources.current(BattleStats.RES_HP)
	if _bare or hp <= 0 or hp * 100 > owner.resources.maximum(BattleStats.RES_HP) * LOW:
		return
	_bare = true
	_chop_at = -1
	hide_mark(ctx, owner, MARK)
	note(ctx, side, {"bare": true})
	var rt := _rule(owner, _hands)
	if rt == null:
		return
	owner.stopped_uids.erase(rt.source_uid)
	rt.state.erase(CooldownCadence.READY_AT)
	ctx.schedule_rule(owner, rt)


static func _rule(owner: CombatantRuntime, uid: int) -> RuleRuntime:
	for rt: RuleRuntime in owner.rules:
		if rt.buff == null and rt.source_uid == uid and uid != 0:
			return rt
	return null


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.tally_mark", "trick.rings_count")
		_mark.description = _mark.description % [FIRST, LEAST]
		_mark.descriptions = {"en": UiText.TEXT["trick.rings_count"]["en"] % [FIRST, LEAST]}
	return _mark
#endregion


#region 战前：第几秒落第一斧、能挨几斧
## 照 [param me] 真打一遍，填进 [param foe]：[member CombatantSpec.trick_value] = 第一斧落下的时刻（0 = 看不到他劈），
## [member CombatantSpec.trick_rows] = [能挨几斧]
static func aim(foe: CombatantSpec, me: CombatantSpec) -> void:
	foe.trick_value = _first_chop(BattleSim.run(me, foe, _dice(), LOOK))
	foe.trick_rows.assign([bears(foe, me)])


static func _first_chop(r: BattleResult) -> int:
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.payload.has("bare"):
			return 0
		if e.name == BattleEvent.ITEM_FIRED and bool(e.payload.get("free", false)) and e.side == 1:
			return e.time
	return 0


## 站着不动挨斧子，第几下倒（最多数到 [constant MOST]）
static func bears(foe: CombatantSpec, me: CombatantSpec) -> int:
	var rt := CombatantRuntime.from_spec(me, 0)
	var owner := CombatantRuntime.from_spec(foe, 1)
	var ctx := BattleContext.create(rt, owner, _dice())
	var uid := (owner.trick as RingCount)._axe
	var n := 0
	while n < MOST and rt.is_alive() and rt.resources.current(BattleStats.RES_HP) > 0:
		n += 1
		RuleEngine.fire_free(ctx, owner, _rule(owner, uid))
		ctx.drain()
	return n


static func _dice() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	return rng
#endregion


static func damage_of(spec: CombatantSpec) -> int:
	for it in spec.items:
		if it.def_id == AXE:
			return StatMath.to_int(it.stats.total_of(BattleStats.DAMAGE, 0))
	return 0


func describe(spec: CombatantSpec) -> String:
	var text := UiText.t("trick.rings") % [FIRST, damage_of(spec), StatMath.to_int(WINDUP), LEAST, StatMath.to_int(IDLE), LOW]
	if spec.trick_rows.is_empty():
		return text
	if spec.trick_value > 0:
		text += UiText.t("trick.rings_when") % str(snappedf(StatMath.to_float(spec.trick_value), 0.1)).trim_suffix(".0")
	else:
		text += UiText.t("trick.rings_never")
	return text + UiText.t("trick.rings_most" if spec.trick_rows[0] >= MOST else "trick.rings_bear") % spec.trick_rows[0]


func line(e: BattleEvent, _item: Callable) -> String:
	if e.payload.has("bare"):
		return UiText.t("trick.rings_bare")
	var n := e.get_int(&"counted")
	return UiText.t("trick.rings_raise") % n if n > 0 else UiText.t("trick.rings_idle")

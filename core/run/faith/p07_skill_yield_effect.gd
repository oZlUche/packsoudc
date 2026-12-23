## P07-L2-06: the yield's ledger in a fight. At the start it checks the named pair on the real side ([method
## P07SkillYield.pair_why]) and opens it on the yielder's cooldown (or writes why not); it watches the receiver's own turn
## at the yield instant (found only when it really paid and fired on its own); at the end it writes what came of it. It
## never rolls, deals, heals, pays or fires, and adds no beat of its own.
class_name P07SkillYieldEffect
extends CombatEffect

@export var yielder: int = 0
@export var receiver: int = 0
## QA-Skill-Log（L1-12 A2）：开战时两件的格位 [x, y]（实战才有；演练与旧记录为空）。写进开 / 没开那一行，战记据此分同名两件
@export var yielder_at: Array = []
@export var receiver_at: Array = []

## Rule-state keys (this rule)
const CLOSED := "closed"
const SEEN := "seen"


## The ledger rule for the pair
static func rule_for(yielder_uid: int, receiver_uid: int, y_at: Array = [], r_at: Array = []) -> AbilityRule:
	var fx := P07SkillYieldEffect.new()
	fx.yielder = yielder_uid
	fx.receiver = receiver_uid
	fx.yielder_at = y_at.duplicate()
	fx.receiver_at = r_at.duplicate()
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED, BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## The ledger inside [param rule] (null = not one)
static func of(rule: AbilityRule) -> P07SkillYieldEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07SkillYieldEffect:
				return fx as P07SkillYieldEffect
	return null


func apply(ctx: RuleContext) -> void:
	var me := ctx.owner
	var e := ctx.event
	if me == null or e == null:
		return
	var st := ctx.state()
	match e.name:
		BattleEvent.BATTLE_START:
			_open(ctx, st)
		BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED:
			if e.side == me.side and e.get_int(&"uid") == receiver:
				_turn(ctx, st, e)
		BattleEvent.BATTLE_END:
			_end(ctx, st)


func _yield_rt(ctx: RuleContext) -> RuleRuntime:
	var rt := P07SkillYield.own_rule(ctx.owner, yielder)
	return rt if rt != null and P07SkillYield.is_yield_rule(rt.rule) else null


func _open(ctx: RuleContext, st: Dictionary) -> void:
	var why := P07SkillYield.pair_why(ctx.owner, yielder, receiver)
	var y := _yield_rt(ctx)
	if why == P07SkillYield.R_OK and y == null:
		why = P07SkillYield.R_NOT_COOLDOWN
	if why != P07SkillYield.R_OK:
		st[CLOSED] = String(why)
		_emit(ctx, P07SkillYield.A_CLOSED, _pair({"why": String(why)}))
		return
	y.state[P07SkillYieldCadence.OPEN] = true
	_emit(ctx, P07SkillYield.A_OPEN, _pair({}))


## 开 / 没开那一行的两件：uid，实战再带开战时格位（y_at / r_at）
func _pair(fields: Dictionary) -> Dictionary:
	fields["yielder"] = yielder
	fields["receiver"] = receiver
	if yielder_at.size() == 2 and receiver_at.size() == 2:
		fields["y_at"] = [int(yielder_at[0]), int(yielder_at[1])]
		fields["r_at"] = [int(receiver_at[0]), int(receiver_at[1])]
	return fields


## The receiver's own turn at the yield instant: it paid and fired (found) or it did not (missed). Only the first
func _turn(ctx: RuleContext, st: Dictionary, e: BattleEvent) -> void:
	if st.has(CLOSED) or st.has(SEEN):
		return
	var y := _yield_rt(ctx)
	if y == null or int(y.state.get(P07SkillYieldCadence.USED, -1)) != ctx.battle.now:
		return
	var left := ctx.owner.resources.current(BattleStats.RES_STAMINA)
	var own := e.name == BattleEvent.ITEM_FIRED and String(e.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO) and not bool(e.payload.get("free", false))
	if e.name == BattleEvent.ITEM_FIRED and not own:
		return     # a call or an extra fire of the receiver is not its own turn: wait for that
	st[SEEN] = true
	var paid := _paid_since_yield(ctx)
	if own and paid > 0:
		_emit(ctx, P07SkillYield.A_FOUND, {"receiver": receiver, "paid": paid, "left": left})
	else:
		_emit(ctx, P07SkillYield.A_MISSED, {"receiver": receiver, "paid": maxi(0, paid), "left": left})


func _end(ctx: RuleContext, st: Dictionary) -> void:
	if st.has(CLOSED):
		_emit(ctx, P07SkillYield.A_END, {"why": String(st[CLOSED]), "used": false, "together": 0})
		return
	var y := _yield_rt(ctx)
	var ys := y.state if y != null else {}
	var why := String(P07SkillYield.R_NOT_TOGETHER)
	var used := ys.has(P07SkillYieldCadence.USED)
	if used:
		why = String(P07SkillYield.E_FOUND) if _found(ctx) else String(P07SkillYield.E_MISSED)
		if not st.has(SEEN):
			_emit(ctx, P07SkillYield.A_MISSED, {"receiver": receiver, "paid": 0, "left": ctx.owner.resources.current(BattleStats.RES_STAMINA)})
	elif int(ys.get(P07SkillYieldCadence.TOGETHER, 0)) > 0:
		why = String(ys.get(P07SkillYieldCadence.LAST_WHY, P07SkillYield.R_NOT_TOGETHER))
	_emit(ctx, P07SkillYield.A_END, {"why": why, "used": used, "together": int(ys.get(P07SkillYieldCadence.TOGETHER, 0))})


## Stamina this side really paid since the yield line (the receiver's payment: nothing else takes a turn in between)
func _paid_since_yield(ctx: RuleContext) -> int:
	var paid := 0
	for i in range(ctx.battle.log.size() - 1, -1, -1):
		var e := ctx.battle.log[i] as BattleEvent
		if e.time < ctx.battle.now:
			break
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07SkillYield.KEY and String(e.payload.get("act", "")) == P07SkillYield.A_YIELD:
			break
		if e.side == ctx.owner.side and e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("key", "")) == String(BattleStats.RES_STAMINA) \
				and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST) and e.get_int(&"delta") < 0:
			paid -= e.get_int(&"delta")
	return paid


func _found(ctx: RuleContext) -> bool:
	for i in range(ctx.battle.log.size() - 1, -1, -1):
		var e := ctx.battle.log[i] as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07SkillYield.KEY and String(e.payload.get("act", "")) == P07SkillYield.A_FOUND:
			return true
	return false


func _emit(ctx: RuleContext, act: String, fields: Dictionary = {}) -> void:
	var payload := {"effect": P07SkillYield.KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


func describe() -> String:
	return ""

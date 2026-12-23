## P07-L2-06: Yield (skill god). Before a fight the player names two different weapons: the one that gives way (the
## yielder) and the one that takes the turn (the receiver). At an instant where both are due on their own cooldown, the
## yielder's turn comes first in the scheduler's own order, each could pay alone but not both, and no third item is due
## at that instant, the yielder lets this one turn go: it starts its next cooldown as usual, pays nothing, fires nothing
## and does not count as a stamina miss. The receiver then takes its turn as it always would. At most once a fight.
##
## Nothing here touches the scheduler: the yielder's own cooldown ([P07SkillYieldCadence]) says "not this time" when
## the scheduler pops it, and the scheduler goes on in its own order. The ledger rule ([P07SkillYieldEffect]) opens the
## pair at the start, sees the receiver's turn and writes the lines.
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant KEY] and "act" one of open / closed / pass /
## yield / found / missed / end.
class_name P07SkillYield
extends RefCounted

const KEY := "p07_skill_yield"

#region Reasons
const R_OK := &"ok"
## Before the fight (the pair is closed for the whole fight)
const R_SAME := &"same_item"
const R_MISSING := &"missing"
const R_NOT_WEAPON := &"not_weapon"
const R_NOT_COOLDOWN := &"not_cooldown"
const R_NOT_AUTO := &"not_auto"
const R_NOT_PLAIN := &"not_plain"
const R_ORDER := &"order"
const R_NO_SKILL := &"no_skill"
## At an instant where both were due (or, at the end, that there was none)
const R_NOT_TOGETHER := &"not_together"
const R_THIRD := &"third"
const R_ZERO := &"zero_cost"
const R_SHORT_YIELDER := &"short_yielder"
const R_SHORT_RECEIVER := &"short_receiver"
const R_BOTH := &"both_afford"
const R_USED := &"used"

const PAIR_REASONS: Array[StringName] = [R_SAME, R_MISSING, R_NOT_WEAPON, R_NOT_COOLDOWN, R_NOT_AUTO, R_NOT_PLAIN, R_ORDER, R_NO_SKILL]
const INSTANT_REASONS: Array[StringName] = [R_THIRD, R_ZERO, R_SHORT_YIELDER, R_SHORT_RECEIVER, R_BOTH, R_USED]
#endregion

#region Acts
const A_OPEN := "open"        # yielder, receiver
const A_CLOSED := "closed"    # why (a PAIR_REASONS entry)
const A_PASS := "pass"        # both due, no yield: why, have, ny, nr
const A_YIELD := "yield"      # yielder, receiver, have, ny, nr, next (the yielder's next ready time)
const A_FOUND := "found"      # receiver, paid, left (the receiver really paid and fired)
const A_MISSED := "missed"    # receiver (yielded, but the receiver did not fire after all)
const A_END := "end"          # why, used, together
const ACTS: Array[String] = [A_OPEN, A_CLOSED, A_PASS, A_YIELD, A_FOUND, A_MISSED, A_END]
#endregion

## End reasons besides the instant ones: found / missed
const E_FOUND := &"found"
const E_MISSED := &"missed"


#region Pure decisions
## The decision at one instant from [param info] ({together, receiver_done, third, ny, nr, can_y, can_r, can_sum,
## used}): [constant R_OK] = yield now. Not both due ([code]together[/code] false) → [constant R_NOT_TOGETHER]
static func instant_why(info: Dictionary) -> StringName:
	if not bool(info.get("together", false)):
		return R_NOT_TOGETHER
	if bool(info.get("receiver_done", false)):
		return R_ORDER
	if bool(info.get("third", false)):
		return R_THIRD
	if int(info.get("ny", 0)) <= 0 or int(info.get("nr", 0)) <= 0:
		return R_ZERO
	if not bool(info.get("can_y", false)):
		return R_SHORT_YIELDER
	if not bool(info.get("can_r", false)):
		return R_SHORT_RECEIVER
	if bool(info.get("can_sum", true)):
		return R_BOTH
	if bool(info.get("used", false)):
		return R_USED
	return R_OK


## Why the named pair cannot yield at all this fight ([constant R_OK] = it may): [param owner] is the fighting side
static func pair_why(owner: CombatantRuntime, yielder: int, receiver: int) -> StringName:
	if yielder == receiver:
		return R_SAME
	if not owner.item_tags.has(yielder) or not owner.item_tags.has(receiver):
		return R_MISSING
	if not SkillMomentum.is_weapon(owner, yielder) or not SkillMomentum.is_weapon(owner, receiver):
		return R_NOT_WEAPON
	var y := own_rule(owner, yielder)
	var r := own_rule(owner, receiver)
	if y == null or r == null or not (y.rule.cadence is CooldownCadence) or not (r.rule.cadence is CooldownCadence):
		return R_NOT_COOLDOWN
	if owner.stopped_uids.has(yielder) or owner.stopped_uids.has(receiver):
		return R_NOT_AUTO
	if not plain(y.rule) or not plain(r.rule):
		return R_NOT_PLAIN
	if r.order < y.order:
		return R_ORDER
	if skill_of(owner) == null:
		return R_NO_SKILL
	return R_OK
#endregion


#region Reading a fight in progress
## The item's own scheduled rule (the first one, as the engine's call does): null = none on this side
static func own_rule(owner: CombatantRuntime, uid: int) -> RuleRuntime:
	if owner == null or uid == 0:
		return null
	for r in owner.rules:
		var rt := r as RuleRuntime
		if rt.source_uid == uid and rt.buff == null and rt.rule != null and rt.rule.is_valid() and rt.rule.trigger is OnSchedule:
			return rt
	return null


## The skill god's combo on this side (null = none)
static func skill_of(owner: CombatantRuntime) -> SkillMomentum:
	for r in owner.rules:
		var rt := r as RuleRuntime
		if rt.rule == null:
			continue
		for fx in rt.rule.effects:
			if fx is SkillMomentum:
				return fx as SkillMomentum
	return null


## Only stamina costs (the comparison is about stamina; uses, charges and other resources are left out)
static func plain(rule: AbilityRule) -> bool:
	for c in rule.effective_costs():
		if not (c is ResourceCost) or (c as ResourceCost).resource_key != BattleStats.RES_STAMINA:
			return false
	return true


## The costs this rule would pay now (a loaded staff pays only its conditions, as the engine does)
static func costs_now(owner: CombatantRuntime, rt: RuleRuntime) -> Array[Cost]:
	var all := rt.rule.effective_costs()
	if rt.rule.free_when_loaded and owner.is_loaded(rt.source_uid):
		var kept: Array[Cost] = []
		for c in all:
			if (c as Cost).is_condition():
				kept.append(c)
		return kept
	return all


## Stamina this rule would pay now (fixed point)
static func need_of(battle: BattleContext, owner: CombatantRuntime, rt: RuleRuntime) -> int:
	var rc := RuleContext.create(battle, owner, rt)
	var n := 0
	for c in costs_now(owner, rt):
		if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_STAMINA:
			n += (c as ResourceCost).need(rc)
	return n


## Can this rule pay alone, now (the engine's own check)
static func can_pay(battle: BattleContext, owner: CombatantRuntime, rt: RuleRuntime) -> bool:
	return RuleEngine.unpaid(costs_now(owner, rt), RuleContext.create(battle, owner, rt)) == null


## Items on this side that already took their own turn at [param now] (fired on their own, or missed it)
static func done_at(battle: BattleContext, side: int, now: int) -> Dictionary:
	var out := {}
	for i in range(battle.log.size() - 1, -1, -1):
		var e := battle.log[i] as BattleEvent
		if e.time < now:
			break
		if e.side != side:
			continue
		if e.name == BattleEvent.ITEM_SKIPPED or (e.name == BattleEvent.ITEM_FIRED and String(e.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO)):
			out[e.get_int(&"uid")] = true
	return out


## Due at [param now] and not taken yet (its turn is still in the scheduler)
static func pending_at(rt: RuleRuntime, now: int) -> bool:
	return rt != null and int(rt.state.get(CooldownCadence.READY_AT, -1)) == now


## What the yielder's cooldown sees when the scheduler pops it at [param now]: the facts for [method instant_why]
## (plus have, the stamina on hand). [param ctx] is the yielder's rule context
static func look(ctx: RuleContext, receiver: int, now: int) -> Dictionary:
	var owner := ctx.owner
	var battle := ctx.battle
	var y := ctx.runtime
	var r := own_rule(owner, receiver)
	var done := done_at(battle, owner.side, now)
	var info := {"together": false, "receiver_done": false, "third": false, "ny": 0, "nr": 0, "can_y": false, "can_r": false,
		"can_sum": true, "used": y.state.has(P07SkillYieldCadence.USED), "have": owner.resources.current(BattleStats.RES_STAMINA)}
	if r == null or not owner.owns_rule(r):
		return info
	info["receiver_done"] = done.has(receiver) and int(r.state.get(CooldownCadence.READY_AT, -1)) > now
	info["together"] = pending_at(r, now) or bool(info["receiver_done"])
	if not bool(info["together"]):
		return info
	for o in owner.rules:
		var rt := o as RuleRuntime
		if rt == y or rt == r or rt.source_uid == 0 or rt.source_uid == ctx.source_uid() or rt.source_uid == receiver or rt.buff != null:
			continue
		if rt.rule == null or not (rt.rule.trigger is OnSchedule) or owner.stopped_uids.has(rt.source_uid):
			continue
		if (pending_at(rt, now) or done.has(rt.source_uid)) and need_of(battle, owner, rt) > 0:
			info["third"] = true
			break
	var ny := need_of(battle, owner, y)
	var nr := need_of(battle, owner, r)
	info["ny"] = ny
	info["nr"] = nr
	info["can_y"] = can_pay(battle, owner, y)
	info["can_r"] = can_pay(battle, owner, r)
	var stamina := _stamina_cost(costs_now(owner, r))
	info["can_sum"] = stamina == null or stamina.can_pay_total(RuleContext.create(battle, owner, r), ny + nr)
	return info


static func _stamina_cost(costs: Array[Cost]) -> ResourceCost:
	for c in costs:
		if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_STAMINA:
			return c as ResourceCost
	return null
#endregion


#region Putting it on a side
## Put the trial on a compiled side: the yielder's own scheduled rule gets a copy with the yield cooldown (the item's
## definition is not touched), and the ledger rule goes in after the side's other rules. Returns whether the yielder's
## rule was found (the ledger goes in either way and writes why not)
static func attach(spec: CombatantSpec, yielder: int, receiver: int, y_at: Array = [], r_at: Array = []) -> bool:
	var wrapped := false
	var item := spec.item_of(yielder)
	if item != null and yielder != receiver:
		var rules: Array[AbilityRule] = []
		for r in item.rules:
			var rule := r as AbilityRule
			if not wrapped and rule != null and rule.trigger is OnSchedule and rule.cadence is CooldownCadence:
				var copy := rule.duplicate(false) as AbilityRule
				copy.cadence = P07SkillYieldCadence.wrap(rule.cadence as CooldownCadence, receiver)
				rules.append(copy)
				wrapped = true
			else:
				rules.append(rule)
		item.rules = rules
	spec.set_rules.append(P07SkillYieldEffect.rule_for(yielder, receiver, y_at, r_at))     # QA-Skill-Log：开战时格位（可空）
	return wrapped


## Is the trial on this rule (its cooldown is the yield one)
static func is_yield_rule(rule: AbilityRule) -> bool:
	return rule != null and rule.cadence is P07SkillYieldCadence
#endregion


#region Reading a finished fight
## The trial's lines of [param events] (a fight's log), each with its time ("t", fixed point)
static func lines_of(events: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in events:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == KEY:
			var l := e.payload.duplicate()
			l["t"] = e.time
			out.append(l)
	return out


## The first line of [param act] ({} = none)
static func line_of(lines: Array, act: String) -> Dictionary:
	for l in lines:
		if String((l as Dictionary).get("act", "")) == act:
			return l
	return {}


## The fight's account from its lines: {opened, closed (why or ""), yield_at (-1 = none), found, missed, passes
## [[t, why]], end_why, together}
static func account(lines: Array) -> Dictionary:
	var out := {"opened": false, "closed": "", "yield_at": -1, "found": false, "missed": false, "passes": [], "end_why": "", "together": 0, "paid": 0, "left": -1}
	for raw in lines:
		var l := raw as Dictionary
		match String(l.get("act", "")):
			A_OPEN:
				out["opened"] = true
			A_CLOSED:
				out["closed"] = String(l.get("why", ""))
			A_PASS:
				(out["passes"] as Array).append([int(l.get("t", 0)), String(l.get("why", ""))])
			A_YIELD:
				out["yield_at"] = int(l.get("t", -1))
			A_FOUND:
				out["found"] = true
				out["paid"] = int(l.get("paid", 0))
				out["left"] = int(l.get("left", -1))
			A_MISSED:
				out["missed"] = true
			A_END:
				out["end_why"] = String(l.get("why", ""))
				out["together"] = int(l.get("together", 0))
	return out
#endregion

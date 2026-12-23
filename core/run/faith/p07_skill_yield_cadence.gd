## P07-L2-06: the yielder's own cooldown, with the yield in it. The same cooldown in every way ([CooldownCadence]: the
## same seconds, haste and chill, the same ready time the replay draws), except at the one instant the trial chooses:
## when the scheduler pops the yielder there on its own turn, [method can_fire] says "not this time" and the engine puts
## it back as it always does; the rescheduling ([method next_time]) then starts the yielder's next cooldown as a normal
## turn would (no payment, no firing line, no miss line) and writes the yield line. The scheduler is not touched and its
## order is not read from anywhere but the rules themselves.
##
## Only the scheduler's own pop counts ([constant RuleEngine.KIND_AUTO]); calls, extra and chained fires never reach a
## cooldown's [method can_fire] with that kind. Nothing happens until the ledger ([P07SkillYieldEffect]) has opened the
## pair at the start of the fight.
class_name P07SkillYieldCadence
extends CooldownCadence

## Who takes the turn
@export var receiver: int = 0

## Rule-state keys (the yielder's rule)
const OPEN := "yield_open"          # the ledger opened the pair (bool)
const USED := "yield_used"          # the instant it yielded (fixed point); absent = not yet this fight
const USED_INFO := "yield_info"     # what was seen then
const ARMED := "yield_armed"        # can_fire chose to yield at this instant
const ARMED_INFO := "yield_armed_info"
const PASS := "yield_pass"          # both due but no yield: what was seen (written on the normal turn)
const TOGETHER := "yield_together"  # instants where both were due
const LAST_WHY := "yield_last_why"  # the last reason both being due did not yield


## The yield copy of [param inner] (the original is not touched)
static func wrap(inner: CooldownCadence, receiver_uid: int) -> P07SkillYieldCadence:
	var c := P07SkillYieldCadence.new()
	c.seconds = inner.seconds
	c.use_haste = inner.use_haste
	c.receiver = receiver_uid
	return c


## As [CooldownCadence] (due once the ready time is reached), except at the yield instant. Reads the fight only; the
## one note it keeps is which way it decided this instant, for [method commit] / [method next_time] right after
func can_fire(ctx: RuleContext, now: int) -> bool:
	var st := ctx.state()
	if not st.has(READY_AT):
		st[READY_AT] = now + _duration(ctx)
	if now < int(st[READY_AT]):
		return false
	if ctx.kind != RuleEngine.KIND_AUTO or not bool(st.get(OPEN, false)):
		return true
	var info := P07SkillYield.look(ctx, receiver, now)
	var why := P07SkillYield.instant_why(info)
	if why == P07SkillYield.R_NOT_TOGETHER:
		return true
	st[TOGETHER] = int(st.get(TOGETHER, 0)) + 1
	if why == P07SkillYield.R_OK:
		st[ARMED] = now
		st[ARMED_INFO] = info
		return false
	info["why"] = String(why)
	info["at"] = now
	st[PASS] = info
	st[LAST_WHY] = String(why)
	return true


## A normal turn: the cooldown starts as always; when both were due and it did not yield, the pass line says why
func commit(ctx: RuleContext, now: int) -> void:
	super.commit(ctx, now)
	var st := ctx.state()
	if not st.has(PASS):
		return
	var info: Dictionary = st[PASS]
	st.erase(PASS)
	if int(info.get("at", -1)) == now:
		_emit(ctx, P07SkillYield.A_PASS, {"why": String(info["why"]), "have": int(info["have"]), "ny": int(info["ny"]), "nr": int(info["nr"]),
			"third": bool(info["third"]), "used": bool(info["used"])})


## The rescheduling right after a "not this time": the yielder's next cooldown starts here as a normal turn's would
func next_time(ctx: RuleContext, now: int) -> int:
	var st := ctx.state()
	if st.has(ARMED) and int(st[ARMED]) == now and st.has(READY_AT) and int(st[READY_AT]) <= now:
		var info: Dictionary = st[ARMED_INFO]
		st.erase(ARMED)
		st.erase(ARMED_INFO)
		super.commit(ctx, now)
		st[USED] = now
		st[USED_INFO] = info
		_emit(ctx, P07SkillYield.A_YIELD, {"yielder": ctx.source_uid(), "receiver": receiver, "have": int(info["have"]),
			"ny": int(info["ny"]), "nr": int(info["nr"]), "next": int(st[READY_AT])})
	return super.next_time(ctx, now)


func _emit(ctx: RuleContext, act: String, fields: Dictionary) -> void:
	var payload := {"effect": P07SkillYield.KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)

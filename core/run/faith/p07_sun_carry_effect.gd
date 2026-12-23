## P07-L2-02: the trial in a fight. One rule beside the sun rule (its own trigger: [constant BattleEvent.BATTLE_START],
## [constant BattleEvent.BEFORE_DAMAGE], [constant BattleEvent.DAMAGE], [constant BattleEvent.BATTLE_END]; see
## [method rule_for]). It reads the sun rule's phase, never changes the clock, haste, crit or type, and rolls nothing.
##
## Where it changes damage: the packet's raw at before-damage (step 2 of [DamageResolver]) – by day the raw goes down by
## [method P07SunCarry.diff_of], at night the picked weapon's raw goes up by what is held. With [member dry] it only
## writes what it would do (a preview: no damage changes).
##
## What it writes: [constant BattleEvent.EFFECT_RESOLVED] lines with "effect" = [constant P07SunCarry.KEY] and "act" one
## of open / closed / give / skip / pass / cash / lapse / undo / landed (fields in [P07SunCarry]; a landed line's "change"
## is what the step did to the target, Health and armour, capped by what it had left); a line's time is when
## it was written, a lapse's "at" is when the next day began (or the fight's end).
class_name P07SunCarryEffect
extends CombatEffect

## The picked weapon (its uid in this fight)
@export var receiver: int = 0
## The basic day increment given up (percent; [method P07SunCarry.basic])
@export var basic: float = 15.0
## Only preview: work out and write everything, change no damage
@export var dry: bool = false

const LED := "carry_led"
const SEEN := "carry_seen"
const PENDING := "carry_pending"
const CLOSED := "carry_closed"


## A rule carrying this trial for [param uid] (put it after the sun rule)
static func rule_for(uid: int, basic_pct: float = -1.0, preview: bool = false) -> AbilityRule:
	var fx := P07SunCarryEffect.new()
	fx.receiver = uid
	fx.basic = basic_pct if basic_pct >= 0.0 else P07SunCarry.basic()
	fx.dry = preview
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.DAMAGE, BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## The trial effect inside [param rule] (null = not one)
static func of(rule: AbilityRule) -> P07SunCarryEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07SunCarryEffect:
				return fx as P07SunCarryEffect
	return null


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null:
		return
	var st := ctx.state()
	match e.name:
		BattleEvent.BATTLE_START:
			_start(ctx, st)
		BattleEvent.BEFORE_DAMAGE:
			_before(ctx, st)
		BattleEvent.DAMAGE:
			_settle(ctx, st, e)
		BattleEvent.BATTLE_END:
			_end(ctx, st)


func _emit(ctx: RuleContext, act: StringName, fields: Dictionary = {}) -> void:
	var payload := {"effect": P07SunCarry.KEY, "act": String(act)}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


func _start(ctx: RuleContext, st: Dictionary) -> void:
	if st.has(LED) or st.has(CLOSED):
		return
	var s := P07SunCarry.sun_of(ctx.owner)
	var why := P07SunCarry.refusal(s.get("effect", null) as SunCycle, basic)
	if why == &"":
		why = P07SunCarry.receiver_why(ctx.owner, receiver)
	if why != &"":
		st[CLOSED] = String(why)
		_emit(ctx, P07SunCarry.A_CLOSED, {"why": String(why), "recv": receiver})
		return
	st[LED] = P07SunCarry.ledger()
	st[SEEN] = {}
	var sun := s["effect"] as SunCycle
	_emit(ctx, P07SunCarry.A_OPEN, {"recv": receiver, "basic": basic, "day_sec": sun.day_sec, "night_sec": sun.night_sec, "dry": dry})


func _before(ctx: RuleContext, st: Dictionary) -> void:
	if not st.has(LED):
		return
	var p := ctx.damage()
	var me := ctx.owner
	if p == null or p.source_side != me.side or p.converting:
		return
	_settle_pending(ctx, st)
	var led: Dictionary = st[LED]
	var ph := P07SunCarry.phase_now(ctx.battle, me)
	_lapse(ctx, led, P07SunCarry.advance(led, int(ph["index"])), int(ph["index"]))
	var why := P07SunCarry.hit_why(ctx.battle, me, p, st[SEEN])
	var hit := {"phase": int(ph["index"]), "day": bool(ph["day"]), "night": bool(ph["night"]), "uid": p.source_uid, "why": why}
	var d := P07SunCarry.decide(led, hit, receiver)
	var room := _room(p.victim)
	var guard := P07SunCarry.guard_of(p)
	match StringName(d["act"]):
		P07SunCarry.A_SKIP:
			_skip(ctx, led, p.source_uid, int(hit["phase"]), StringName(d["why"]))
		P07SunCarry.A_GIVE:
			var diff := P07SunCarry.diff_of(me, p, basic)
			if not bool(diff["ok"]):
				_skip(ctx, led, p.source_uid, int(hit["phase"]), StringName(diff["why"]))
				return
			var amount := int(diff["diff"])
			P07SunCarry.give(led, amount, p.source_uid, ctx.battle.now, int(hit["phase"]))
			var before := p.raw
			if not dry:
				p.raw = int(diff["without"])
			st[PENDING] = {"of": String(P07SunCarry.A_GIVE), "packet": p, "delta": -amount, "room": room, "guard": guard, "uid": p.source_uid, "applied": not dry}
			_emit(ctx, P07SunCarry.A_GIVE, {"uid": p.source_uid, "phase": hit["phase"], "diff": amount, "raw_before": before,
				"raw_after": int(diff["without"]), "crit": p.crit, "recv": receiver, "dry": dry})
		P07SunCarry.A_PASS:
			led["pass_phase"] = int(hit["phase"])
			_emit(ctx, P07SunCarry.A_PASS, {"uid": p.source_uid, "phase": hit["phase"], "held": int(led["held"])})
		P07SunCarry.A_CASH:
			var from_t := int(led["from_t"])
			var from_uid := int(led["from_uid"])
			var amount := P07SunCarry.cash(led)
			var before := p.raw
			if not dry:
				p.raw += amount
			st[PENDING] = {"of": String(P07SunCarry.A_CASH), "packet": p, "delta": amount, "room": room, "guard": guard, "uid": p.source_uid, "applied": not dry,
				"from_t": from_t, "from_uid": from_uid, "from_phase": int(hit["phase"]) - 1}
			_emit(ctx, P07SunCarry.A_CASH, {"uid": p.source_uid, "phase": hit["phase"], "diff": amount, "from_t": from_t, "from_uid": from_uid,
				"raw_before": before, "raw_after": before + amount, "crit": p.crit, "dry": dry})


## A day hit that could not give: written once a day
func _skip(ctx: RuleContext, led: Dictionary, uid: int, phase: int, why: StringName) -> void:
	if int(led.get("skip_phase", P07SunCarry.NONE)) == phase:
		return
	led["skip_phase"] = phase
	_emit(ctx, P07SunCarry.A_SKIP, {"uid": uid, "phase": phase, "why": String(why)})


## The target's Health plus armour right now (what a hit can still take)
static func _room(v: CombatantRuntime) -> int:
	if v == null:
		return 0
	var r := v.resources.current(BattleStats.RES_HP)
	if v.resources.has(BattleStats.RES_ARMOR):
		r += v.resources.current(BattleStats.RES_ARMOR)
	return maxi(0, r)


func _lapse(ctx: RuleContext, led: Dictionary, dropped: Dictionary, index: int) -> void:
	if dropped.is_empty():
		return
	var at := ctx.battle.now
	var s := P07SunCarry.sun_of(ctx.owner)
	if StringName(dropped["why"]) == P07SunCarry.L_DAY_AGAIN and not s.is_empty():
		at = P07SunCarry.phase_start(s["effect"] as SunCycle, int(dropped["from_phase"]) + 2)
	led["pass_phase"] = P07SunCarry.NONE
	_emit(ctx, P07SunCarry.A_LAPSE, {"why": String(dropped["why"]), "diff": dropped["diff"], "from_t": dropped["from_t"],
		"from_uid": dropped["from_uid"], "at": at, "seen": dropped["seen"], "recv": receiver, "phase": index})


func _settle(ctx: RuleContext, st: Dictionary, e: BattleEvent) -> void:
	if not st.has(PENDING):
		return
	var pend: Dictionary = st[PENDING]
	if e.get_int(&"source_side", -1) != ctx.owner.side or e.get_int(&"uid") != int(pend["uid"]):
		return
	_settle_pending(ctx, st)


## The hit a give or cash rode on has been settled: book what it did to the target (or take the step back when the hit
## was stopped after all)
func _settle_pending(ctx: RuleContext, st: Dictionary) -> void:
	if not st.has(PENDING):
		return
	var pend: Dictionary = st[PENDING]
	st.erase(PENDING)
	var p := pend["packet"] as DamagePacket
	var led: Dictionary = st[LED]
	var amount := absi(int(pend["delta"]))
	if p.cancelled:
		if String(pend["of"]) == String(P07SunCarry.A_GIVE):
			led["held"] = 0
			led["from_t"] = P07SunCarry.NONE
			led["from_uid"] = 0
			led["day_used"] = P07SunCarry.NONE
		else:
			led["held"] = amount
			led["from_t"] = int(pend["from_t"])
			led["from_uid"] = int(pend["from_uid"])
			led["from_phase"] = int(pend["from_phase"])
		_emit(ctx, P07SunCarry.A_UNDO, {"of": pend["of"], "uid": pend["uid"], "diff": amount})
		return
	var rec := P07SunCarry.record_of(p, int(pend["room"]), pend["guard"] as Dictionary)
	var eff := P07SunCarry.effect_of(rec, int(pend["delta"]), bool(pend["applied"]))
	_emit(ctx, P07SunCarry.A_LANDED, {"of": pend["of"], "uid": pend["uid"], "change": eff["effect"], "sure": eff["sure"],
		"final": eff["final"], "final_other": eff["final_other"], "raw": p.raw, "dry": dry})


func _end(ctx: RuleContext, st: Dictionary) -> void:
	if not st.has(LED):
		return
	_settle_pending(ctx, st)
	var led: Dictionary = st[LED]
	var ph := P07SunCarry.phase_now(ctx.battle, ctx.owner)
	var dropped := P07SunCarry.advance(led, int(ph["index"]))
	if dropped.is_empty():
		dropped = P07SunCarry.drop(led, P07SunCarry.L_FIGHT_END)
	_lapse(ctx, led, dropped, int(ph["index"]))


func describe() -> String:
	return ""

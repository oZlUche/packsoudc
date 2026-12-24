## P07-L2-04: the held rage in a fight. Two rules around the rage rule ([method rules_for], [method P07BruteDelay.attach]):
## the one before it ([constant LOOK]) notes the rage's batches when a damage reaches its side; the one after it
## ([constant ACT]) sees which batch that damage made, splits the fight's first batch of at least two stacks, brings the
## held part in on the rage's own beat and writes what every own hit had. It never rolls, never deals or takes damage and
## never fires anything; the rage's own numbers (stacks per Health, duration, beat, per-stack mods) are used as they are.
##
## What it changes: the split batch's stacks (the rage rule shows them at once, its own way) and one more batch put in at
## the held part's time. No gain line, no "blood for blood" count, no refresh and no linger come from either.
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant P07BruteDelay.KEY] and "act" one of
## open / closed / skip / split / enter / now_end / held_end / hit / found / no_effect / lapse / end.
class_name P07BruteDelayEffect
extends CombatEffect

## Which of the two rules this is
@export var role: int = ACT

const LOOK := 0
const ACT := 1

const SEEN := "delay_seen"
const LED := "delay_led"
const CLOSED := "delay_closed"

const A_OPEN := "open"            # dur, sources, min
const A_CLOSED := "closed"        # why
const A_SKIP := "skip"            # n, why (a new batch that is not held)
const A_SPLIT := "split"          # n, now, later, due, end, now_end, src, amount
const A_ENTER := "enter"          # n, due, end, late
const A_NOW_END := "now_end"      # the split batch is gone (its own end)
const A_HELD_END := "held_end"    # the held part is gone
const A_HIT := "hit"              # uid, active, held, plain, delta, armor, raw, after
const A_FOUND := "found"          # uid, at, delta, armor, amount, lost, shield (lost / shield = Health / armour really taken more)
const A_NO_EFFECT := "no_effect"  # uid, at, delta, armor, why (W_*; amount, lost, shield when worked out)
const A_LAPSE := "lapse"          # why, later (the held part never came in)
const A_END := "end"              # why: found / no_hit / no_source / not_in / no_split

## Why a hit after the plain end is not the find (QA-Brute-Delay)
const W_CANCELLED := "cancelled"  # the hit was called off
const W_NOTHING := "nothing"      # the hit took nothing
const W_SAME := "same"            # without the held stacks the target loses just as much (a 1-Health finish, a block)
const W_UNSURE := "unsure"        # the hit cannot be worked out again: only the reckoned difference is shown

const E_FOUND := "found"
const E_NO_HIT := "no_hit"
const E_NO_SOURCE := "no_source"
const E_NOT_IN := "not_in"
const E_NO_SPLIT := "no_split"


## The two rules: [look, act]. Put the first right before the rage rule and the second right after it
static func rules_for() -> Array[AbilityRule]:
	var look := P07BruteDelayEffect.new()
	look.role = LOOK
	var t0 := FaithMechanicTrigger.new()
	t0.events = [BattleEvent.DAMAGE] as Array[StringName]
	var r0 := AbilityRule.new()
	r0.trigger = t0
	r0.cadence = Always.new()
	r0.effects.append(look)
	var act := P07BruteDelayEffect.new()
	act.role = ACT
	var t1 := FaithMechanicTrigger.new()
	t1.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.DAMAGE, BattleEvent.BATTLE_END] as Array[StringName]
	t1.pulse = true
	var cad := FaithPulseCadence.new()
	cad.every_sec = BruteRage.STEP
	cad.first_sec = BruteRage.STEP
	var r1 := AbilityRule.new()
	r1.trigger = t1
	r1.cadence = cad
	r1.effects.append(act)
	return [r0, r1] as Array[AbilityRule]


## The trial effect inside [param rule] (null = not one)
static func of(rule: AbilityRule) -> P07BruteDelayEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07BruteDelayEffect:
				return fx as P07BruteDelayEffect
	return null


func apply(ctx: RuleContext) -> void:
	if ctx.owner == null:
		return
	var e := ctx.event
	if role == LOOK:
		if e != null and e.name == BattleEvent.DAMAGE and e.side == ctx.owner.side:
			var rage := P07BruteDelay.rage_of(ctx.owner)
			ctx.state()[SEEN] = ((rage["rt"] as RuleRuntime).state.get("batches", []) as Array).duplicate() if not rage.is_empty() else []
		return
	var st := ctx.state()
	if e != null and e.name == BattleEvent.BATTLE_END:
		_end(ctx, st)
		return
	var led := _led(ctx, st)
	if led.is_empty():
		return
	if e == null:
		_beat(ctx, led)
		return
	match e.name:
		BattleEvent.BEFORE_DAMAGE:
			_before(ctx, led)
		BattleEvent.DAMAGE:
			if e.side == ctx.owner.side:
				_gain(ctx, led, e)
			elif e.get_int(&"source_side", -1) == ctx.owner.side:
				_landed(ctx, led, e)


func _emit(ctx: RuleContext, act: String, fields: Dictionary = {}) -> void:
	var payload := {"effect": P07BruteDelay.KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


## The fight's ledger, opened on first use ({} = closed)
func _led(ctx: RuleContext, st: Dictionary) -> Dictionary:
	if st.has(CLOSED):
		return {}
	if st.has(LED):
		return st[LED]
	var rage := P07BruteDelay.rage_of(ctx.owner)
	var why := P07BruteDelay.refusal(rage.get("effect", null) as BruteRage)
	if why != P07BruteDelay.R_OK:
		st[CLOSED] = why
		_emit(ctx, A_CLOSED, {"why": String(why)})
		return {}
	var fx := rage["effect"] as BruteRage
	var look: RuleRuntime = null
	for r in ctx.owner.rules:
		var o := of((r as RuleRuntime).rule)
		if o != null and o.role == LOOK:
			look = r
	var led := {"rage": rage, "look": look, "dur": StatMath.from_float(fx.duration_sec), "sources": P07BruteDelay.sources_of(fx),
		"split": {}, "held": null, "lapse": "", "pending": [], "found": {}, "now_gone": false, "held_gone": false, "gains": 0}
	st[LED] = led
	_emit(ctx, A_OPEN, {"dur": led["dur"], "sources": (led["sources"] as Array).duplicate(), "min": P07BruteDelay.MIN_GAIN,
		"looks": look != null})
	return led


static func _in(batches: Array, b) -> bool:
	if b == null:
		return false
	for x in batches:
		if is_same(x, b):
			return true
	return false


static func _batches(led: Dictionary) -> Array:
	return ((led["rage"]["rt"] as RuleRuntime).state.get("batches", []) as Array)


## The rage shows its batches again (its own sync: it gives or takes the shown stacks)
static func _sync(ctx: RuleContext, led: Dictionary) -> void:
	var rc := RuleContext.create(ctx.battle, ctx.owner, led["rage"]["rt"] as RuleRuntime)
	(led["rage"]["effect"] as BruteRage)._sync(rc)


#region the gain and the held part
## A damage reached this side: which batch did the rage make of it
func _gain(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	var look := led["look"] as RuleRuntime
	if look == null:
		return
	var seen: Array = look.state.get(SEEN, [])
	var batches := _batches(led)
	for b in batches:
		if _in(seen, b):
			continue
		led["gains"] = int(led["gains"]) + 1
		var n := int(b[0])
		if bool(b[2]):
			_emit(ctx, A_SKIP, {"n": n, "why": P07BruteDelay.G_HATE})
			continue
		if not (led["split"] as Dictionary).is_empty():
			continue
		if n < P07BruteDelay.MIN_GAIN:
			_emit(ctx, A_SKIP, {"n": n, "why": P07BruteDelay.G_ONE})
			continue
		var parts := P07BruteDelay.split(n)
		var w := P07BruteDelay.times_of(ctx.battle.now, int(led["dur"]))
		b[0] = int(parts["now"])
		_sync(ctx, led)
		led["split"] = {"batch": b, "later": int(parts["later"]), "due": int(w["due"]), "end": int(w["end"]), "now_end": int(b[1])}
		_emit(ctx, A_SPLIT, {"n": n, "now": parts["now"], "later": parts["later"], "due": w["due"], "end": w["end"], "now_end": int(b[1]),
			"src": "hit" if DamagePacket.event_is_attack(e) else "dot", "amount": e.get_int(&"amount")})


## The rage's beat: the held part comes in; ends are noted
func _beat(ctx: RuleContext, led: Dictionary) -> void:
	var sp: Dictionary = led["split"]
	if sp.is_empty():
		return
	var now := ctx.battle.now
	var batches := _batches(led)
	if led["held"] == null and String(led["lapse"]) == "" and now >= int(sp["due"]):
		if ctx.owner.dead:
			led["lapse"] = P07BruteDelay.L_DEAD
			_emit(ctx, A_LAPSE, {"why": P07BruteDelay.L_DEAD, "later": sp["later"]})
		else:
			var b := [int(sp["later"]), int(sp["end"]), false]
			batches.append(b)
			(led["rage"]["rt"] as RuleRuntime).state["batches"] = batches
			led["held"] = b
			_sync(ctx, led)
			_emit(ctx, A_ENTER, {"n": sp["later"], "due": sp["due"], "end": sp["end"], "late": now - int(sp["due"])})
	if not bool(led["now_gone"]) and not _in(batches, sp["batch"]):
		led["now_gone"] = true
		_emit(ctx, A_NOW_END, {"due": sp["now_end"]})
	if led["held"] != null and not bool(led["held_gone"]) and not _in(batches, led["held"]):
		led["held_gone"] = true
		_emit(ctx, A_HELD_END, {"due": sp["end"]})
#endregion


#region own hits
## An own direct hit: the stacks it has, the held part, what it would have had, the change
func _before(ctx: RuleContext, led: Dictionary) -> void:
	var p := ctx.damage()
	var me := ctx.owner
	if p == null or p.converting or p.pure or p.source_side != me.side or p.victim == me or not p.is_attack() or p.source_uid == 0:
		return
	var sp: Dictionary = led["split"]
	var batches := _batches(led)
	var active := me.stacks_of(BruteRage.BUFF_ID)
	var later := int(sp.get("later", 0))
	var now_alive := not sp.is_empty() and _in(batches, sp["batch"])
	var held_alive := _in(batches, led["held"])
	var plain := P07BruteDelay.plain_stacks(active, later, now_alive, held_alive)
	var waiting := later if not sp.is_empty() and led["held"] == null and String(led["lapse"]) == "" else 0
	var delta := 0
	var sure := true
	if (led["sources"] as Array).has(P07BruteDelay.S_DAMAGE) and plain != active:
		var s_now := stat_at(me, p.source_uid, active)
		var s_plain := stat_at(me, p.source_uid, plain)
		if s_now > 0:
			@warning_ignore("integer_division")
			delta = p.raw - p.raw * s_plain / s_now
		else:
			sure = false
	var fx := led["rage"]["effect"] as BruteRage
	var armor := roundi(fx.armor_per * active) - roundi(fx.armor_per * plain)
	var after := not sp.is_empty() and not now_alive
	_emit(ctx, A_HIT, {"uid": p.source_uid, "active": active, "held": waiting, "plain": plain, "delta": delta, "armor": armor,
		"raw": p.raw, "after": after, "sure": sure})
	if after and held_alive and (delta > 0 or armor > 0) and (led["found"] as Dictionary).is_empty():
		# QA-Brute-Delay: the hit itself and the target as it was, to tell later what the held stacks really changed
		(led["pending"] as Array).append({"uid": p.source_uid, "at": ctx.battle.now, "delta": delta, "armor": armor,
			"packet": p, "look": P07BruteDelay.look_of(p)})


## The hit that may be the find has landed (or not). The find is the change the held stacks really made in this one hit
## (QA-Brute-Delay, acceptance brute-rules 7): the same hit worked out again without them, on the target as it was; more
## Health or armour lost counts, a hit that takes just as much either way does not, and when the hit cannot be worked out
## again only the reckoned difference is shown
func _landed(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	var rows: Array = led["pending"]
	var at := -1
	for i in rows.size():
		var p := (rows[i] as Dictionary).get("packet", null) as DamagePacket
		if int(rows[i]["uid"]) == e.get_int(&"uid") and p != null and p.raw == e.get_int(&"raw") and -p.applied == e.get_int(&"amount") \
				and p.absorbed == e.get_int(&"absorbed") and p.cancelled == e.get_bool(&"cancelled"):
			at = i
			break
	if at < 0:
		return
	var pend: Dictionary = rows[at]
	rows.remove_at(at)
	var fields := {"uid": pend["uid"], "at": pend["at"], "delta": pend["delta"], "armor": pend["armor"]}
	var amount := e.get_int(&"amount") + e.get_int(&"absorbed")
	if e.get_bool(&"cancelled") or amount <= 0:
		fields["why"] = W_CANCELLED if e.get_bool(&"cancelled") else W_NOTHING
		_emit(ctx, A_NO_EFFECT, fields)
		return
	var same := P07BruteDelay.same_hit(pend["packet"] as DamagePacket, pend["look"], int(pend["delta"]), int(pend["armor"]))
	fields["amount"] = amount
	if not bool(same["sure"]):
		fields["why"] = W_UNSURE
		_emit(ctx, A_NO_EFFECT, fields)
		return
	fields["lost"] = same["hp"]
	fields["shield"] = same["armor"]
	if int(same["hp"]) <= 0 and int(same["armor"]) <= 0:
		fields["why"] = W_SAME
		_emit(ctx, A_NO_EFFECT, fields)
		return
	rows.clear()
	led["found"] = fields
	_emit(ctx, A_FOUND, fields)


## Item [param uid]'s damage on [param who] as if the rage had [param k] stacks (fixed point; the shown stacks are put back,
## no line is written)
static func stat_at(who: CombatantRuntime, uid: int, k: int) -> int:
	var b := who.find_buff(BruteRage.BUFF_ID)
	if b == null:
		return who.item_stat(uid, BattleStats.DAMAGE, -1) if k == 0 else -1
	var keep := b.stacks
	b.stacks = k
	who.mark_dirty()
	var v := who.item_stat(uid, BattleStats.DAMAGE, -1)
	b.stacks = keep
	who.mark_dirty()
	return v
#endregion


func _end(ctx: RuleContext, st: Dictionary) -> void:
	if not st.has(LED):
		return
	var led: Dictionary = st[LED]
	var sp: Dictionary = led["split"]
	var why := E_FOUND
	if sp.is_empty():
		why = E_NO_SPLIT
	elif led["held"] == null:
		why = E_NOT_IN
		if String(led["lapse"]) == "":
			led["lapse"] = P07BruteDelay.L_DEAD if ctx.owner.dead else P07BruteDelay.L_END
			_emit(ctx, A_LAPSE, {"why": led["lapse"], "later": sp["later"]})
	elif not (led["found"] as Dictionary).is_empty():
		why = E_FOUND
	elif (led["sources"] as Array).is_empty():
		why = E_NO_SOURCE
	else:
		why = E_NO_HIT
	_emit(ctx, A_END, {"why": why, "gains": led["gains"]})

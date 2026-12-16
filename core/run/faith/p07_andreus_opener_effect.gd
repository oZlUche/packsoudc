## P07-L2-03: Andreus's opener cards in a fight - 01P1 first strike ([member prep]), 01S1 rush ([member rush_uid]) and
## 01S4 feint ([member feint_uid]). One rule of the fighter's own (its trigger hears [constant BattleEvent.BATTLE_START],
## [constant BattleEvent.BEFORE_DAMAGE], [constant BattleEvent.DAMAGE], [constant BattleEvent.RESOURCE_CHANGED],
## [constant BattleEvent.ITEM_FIRED], [constant BattleEvent.ITEM_SKIPPED], [constant BattleEvent.BATTLE_END]; see
## [method rule_for]). It never rolls, never pays and never fires anything itself.
##
## What it changes:
## - 01S1 / 01S4 move the picked weapon's first autonomous fire: the cooldown's own ready time
##   ([constant CooldownCadence.READY_AT]) and the weapon's single entry in the time wheel (kept at one entry, every other
##   entry put back with its own time and order). Costs, the cooldown after the fire and every later fire are the game's.
## - 01P1 / 01S4 add their bonus to the qualifying hit's raw at before-damage (it then goes through block, armour and the
##   rest like the hit itself). A hit stopped after all takes the step back (act "undo").
##
## When 01P1 ends: the first time this fighter really loses Health after the start - a damage event on it with an
## amount above 0 (a hit, damage over time, a reaction...), a Health cost, or Health found lower than last seen right
## before one of its own hits (a loss not yet told: a Health cost already paid but not yet heard counts as the cost, any
## other loss as "hp_lower"; damage-labels ruling). A fully blocked / absorbed hit does not end it; healing never
## brings it back.
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant P07AndreusOpener.KEY] and "act" one of
## open / closed / prep / prep_end / rush / feint_hold / feint_go / feint_hit / feint_fail / feint_lapse / undo.
class_name P07AndreusOpenerEffect
extends CombatEffect

## 01P1 is held
@export var prep: bool = false
## 01S1: the rushed weapon (0 = none)
@export var rush_uid: int = 0
## 01S4: the held weapon (0 = none)
@export var feint_uid: int = 0

const LED := "opener_led"

const A_OPEN := "open"
const A_CLOSED := "closed"
const A_PREP := "prep"
const A_PREP_END := "prep_end"
const A_RUSH := "rush"
const A_HOLD := "feint_hold"
const A_GO := "feint_go"
const A_HIT := "feint_hit"
const A_FAIL := "feint_fail"
const A_LAPSE := "feint_lapse"
const A_UNDO := "undo"

## How 01S4's hold ended
const BY_HIT := "hit"
const BY_TIME := "timeout"

## Why a hit got no 01P1 bonus (not written as lines: the replay shows the hits)
const H_NOT_ATTACK := &"not_attack"
const H_NO_ITEM := &"no_item"
const H_NOT_WEAPON := &"not_weapon"
const H_NOT_AUTO := &"not_auto"
const H_NOT_FOE := &"not_foe"      # hunt-route-target: only hits on the foe count (a hit on yourself neither gets a bonus nor takes the slot)
const H_REPEAT := &"repeat"
const H_STOPPED := &"stopped"

## Why 01P1 ended
const E_HIT := "hit"          # a direct hit took Health
const E_DOT := "dot"          # damage over time took Health
const E_OTHER := "other"      # another damage (a reaction, an effect) took Health
const E_COST := "cost"        # a Health cost
const E_SEEN := "hp_lower"    # Health found lower right before one of your hits
const E_DONE := "done"        # all three bonuses given

## Why 01S4 failed
const F_SHORT := "short"      # the attempt could not pay (the "short" field names the resource)
const F_NO_HIT := "no_hit"    # the fire dealt no hit


## A rule for these cards (null when there is nothing to do)
static func rule_for(prep_on: bool, rush: int = 0, feint: int = 0) -> AbilityRule:
	if not prep_on and rush == 0 and feint == 0:
		return null
	var fx := P07AndreusOpenerEffect.new()
	fx.prep = prep_on
	fx.rush_uid = rush
	fx.feint_uid = feint
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.DAMAGE, BattleEvent.RESOURCE_CHANGED,
		BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED, BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## The effect inside [param rule] (null = not one)
static func of(rule: AbilityRule) -> P07AndreusOpenerEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07AndreusOpenerEffect:
				return fx as P07AndreusOpenerEffect
	return null


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null:
		return
	var st := ctx.state()
	if e.name == BattleEvent.BATTLE_START:
		_start(ctx, st)
		return
	if not st.has(LED):
		return
	var led: Dictionary = st[LED]
	match e.name:
		BattleEvent.BEFORE_DAMAGE:
			_before(ctx, led)
		BattleEvent.DAMAGE:
			_settle(ctx, led)
			_damage(ctx, led, e)
		BattleEvent.RESOURCE_CHANGED:
			_resource(ctx, led, e)
		BattleEvent.ITEM_FIRED:
			_settle(ctx, led)
			_fired(ctx, led, e)
		BattleEvent.ITEM_SKIPPED:
			_skipped(ctx, led, e)
		BattleEvent.BATTLE_END:
			_settle(ctx, led)
			_end(ctx, led)


func _emit(ctx: RuleContext, act: String, fields: Dictionary = {}) -> void:
	var payload := {"effect": P07AndreusOpener.KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


#region start
func _start(ctx: RuleContext, st: Dictionary) -> void:
	if st.has(LED):
		return
	var me := ctx.owner
	var led := {"prep": {"on": prep, "n": 0, "ended": "", "seen": {}, "hp_last": me.resources.current(BattleStats.RES_HP)},
		"rush": {}, "feint": {}, "pending": [], "hp_seq": ctx.battle.event_seq - 1}
	st[LED] = led
	_emit(ctx, A_OPEN, {"prep": prep, "rush": rush_uid, "feint": feint_uid})
	if rush_uid != 0:
		var why := _move_why(me, rush_uid)
		if why != &"":
			_emit(ctx, A_CLOSED, {"card": P07AndreusOpener.RUSH, "uid": rush_uid, "why": String(why)})
		else:
			var rt := P07AndreusOpener.own_rule(me, rush_uid)
			var from_t := int(rt.state[CooldownCadence.READY_AT])
			var to_t := maxi(ctx.battle.now, from_t - StatMath.from_float(P07AndreusOpener.RUSH_SEC))
			rt.state[CooldownCadence.READY_AT] = to_t
			move_entry(ctx.battle, rt, to_t)
			led["rush"] = {"uid": rush_uid, "from": from_t, "to": to_t}
			_emit(ctx, A_RUSH, {"uid": rush_uid, "from": from_t, "to": to_t})
	if feint_uid != 0:
		var why := _move_why(me, feint_uid)
		if why == &"" and rush_uid != 0:
			why = StringName(P07AndreusOpener.X_LOCKED)
		if why != &"":
			_emit(ctx, A_CLOSED, {"card": P07AndreusOpener.FEINT, "uid": feint_uid, "why": String(why)})
		else:
			var rt := P07AndreusOpener.own_rule(me, feint_uid)
			var natural := int(rt.state[CooldownCadence.READY_AT])
			var until := ctx.battle.now + StatMath.from_float(P07AndreusOpener.FEINT_WAIT)
			rt.state[CooldownCadence.READY_AT] = until
			move_entry(ctx.battle, rt, until)
			led["feint"] = {"uid": feint_uid, "rt": rt, "phase": "hold", "set_at": until, "natural": natural, "until": until,
				"by": "", "safe": false, "go_at": -1}
			_emit(ctx, A_HOLD, {"uid": feint_uid, "natural": natural, "until": until})


## Why [param uid] cannot be moved in this fight (&"" = it can)
static func _move_why(me: CombatantRuntime, uid: int) -> StringName:
	var why := P07AndreusOpener.weapon_why(me, uid)
	if why != &"":
		return why
	var rt := P07AndreusOpener.own_rule(me, uid)
	if not rt.state.has(CooldownCadence.READY_AT):
		return P07AndreusOpener.W_PASSIVE
	return &""


## Put [param rt]'s single entry in the time wheel at [param t]; every other entry is put back as it was (same time,
## same order key), so nothing else moves
static func move_entry(battle: BattleContext, rt: RuleRuntime, t: int) -> void:
	var keep: Array = []
	while not battle.schedule.is_empty():
		var entry: Array = battle.schedule.pop()
		if entry[ScheduleHeap.RULE] != rt:
			keep.append(entry)
	for entry in keep:
		battle.schedule.push(int(entry[ScheduleHeap.T]), entry[ScheduleHeap.RULE] as RuleRuntime)
	battle.schedule.push(maxi(t, battle.now), rt)
#endregion


#region hits
## The fire a hit belongs to (the newest fire of its item on its side): {seq, kind} ({} = none)
static func fire_of(battle: BattleContext, p: DamagePacket) -> Dictionary:
	var s := battle.event_seq - 1
	var guard := 0
	while s >= 0 and guard < 4096:
		var m: Dictionary = battle.event_meta.get(s, {})
		if String(m.get("name", "")) == String(BattleEvent.ITEM_FIRED) and int(m.get("uid", 0)) == p.source_uid and int(m.get("side", -1)) == p.source_side:
			return {"seq": s, "kind": String(m.get("kind", ""))}
		s -= 1
		guard += 1
	return {}


## Why [param p] (from [param who]) is not the first part, on the foe, of an autonomous weapon fire (&"" = it is). [param seen]
## {uid: fire seq} remembers the fires met already (updated here); [param fire] gets the fire found
static func hit_why(battle: BattleContext, who: CombatantRuntime, p: DamagePacket, seen: Dictionary, fire: Dictionary) -> StringName:
	if not p.is_attack():
		return H_NOT_ATTACK
	if p.source_uid == 0:
		return H_NO_ITEM
	if not who.tags_of(p.source_uid).has(&"weapon"):
		return H_NOT_WEAPON
	if p.victim == null or p.victim.side == who.side:
		return H_NOT_FOE
	var f := fire_of(battle, p)
	fire.merge(f, true)
	if f.is_empty() or String(f["kind"]) != String(RuleEngine.KIND_AUTO):
		return H_NOT_AUTO
	var seq := int(f["seq"])
	if int(seen.get(p.source_uid, -1)) == seq:
		return H_REPEAT
	seen[p.source_uid] = seq
	var v := p.victim
	if p.raw <= 0 or p.cancelled or (v != null and ((v.only_damage_type != &"" and p.type != v.only_damage_type) or (v.element_body != &"" and p.type == v.element_body))):
		return H_STOPPED
	return &""


func _before(ctx: RuleContext, led: Dictionary) -> void:
	var p := ctx.damage()
	var me := ctx.owner
	if p == null or p.converting or p.source_side != me.side:
		return
	_settle(ctx, led, p)
	var pr: Dictionary = led["prep"]
	if bool(pr["on"]) and String(pr["ended"]) == "":
		var hp := me.resources.current(BattleStats.RES_HP)
		if hp < int(pr["hp_last"]):
			var lost := int(pr["hp_last"]) - hp
			var paid := paid_since(ctx.battle, me.side, int(led.get("hp_seq", -1)))
			_end_prep(ctx, pr, E_COST if paid >= lost else E_SEEN, {"amount": lost})
	var fire := {}
	var why := hit_why(ctx.battle, me, p, pr["seen"], fire)
	if why != &"":
		return
	var f: Dictionary = led["feint"]
	var bonus := 0
	var row := {"packet": p, "uid": p.source_uid, "seq": int(fire["seq"]), "prep": 0, "feint": 0, "n": 0, "by": ""}
	if not f.is_empty() and String(f["phase"]) != "done" and p.source_uid == int(f["uid"]):
		var by := BY_HIT if String(f["phase"]) == "go" else BY_TIME
		var add := P07AndreusOpener.FEINT_SAFE if (by == BY_HIT and bool(f["safe"])) else P07AndreusOpener.FEINT_HIT
		f["phase"] = "done"
		f["by"] = by
		row["feint"] = add
		row["by"] = by
		bonus += add
	if bool(pr["on"]) and String(pr["ended"]) == "" and int(pr["n"]) < P07AndreusOpener.PREP_BONUS.size():
		var add := P07AndreusOpener.PREP_BONUS[int(pr["n"])]
		pr["n"] = int(pr["n"]) + 1
		row["prep"] = add
		row["n"] = int(pr["n"])
		bonus += add
	if bonus == 0:
		return
	var before := p.raw
	p.raw += StatMath.from_float(float(bonus))
	(led["pending"] as Array).append(row)
	if int(row["feint"]) > 0:
		_emit(ctx, A_HIT, {"uid": p.source_uid, "by": row["by"], "bonus": row["feint"], "safe": bool(f["safe"]), "go_at": int(f["go_at"]),
			"raw_before": before, "raw_after": before + StatMath.from_float(float(int(row["feint"])))})
		before += StatMath.from_float(float(int(row["feint"])))
	if int(row["prep"]) > 0:
		_emit(ctx, A_PREP, {"uid": p.source_uid, "n": row["n"], "bonus": row["prep"], "raw_before": before, "raw_after": p.raw})
		if int(pr["n"]) >= P07AndreusOpener.PREP_BONUS.size():
			_end_prep(ctx, pr, E_DONE, {})


## Hits that carried a bonus and are now settled: a stopped one takes its step back (the 01P1 count goes back, the 01S4
## bonus is lost - that fire was the held one)
func _settle(ctx: RuleContext, led: Dictionary, current: DamagePacket = null) -> void:
	var rows: Array = led["pending"]
	if rows.is_empty():
		return
	var now_p := current if current != null else ctx.battle.current_damage()
	var left: Array = []
	for r in rows:
		var row := r as Dictionary
		var p := row["packet"] as DamagePacket
		if p == now_p:
			left.append(row)
			continue
		if not p.cancelled:
			continue
		var pr: Dictionary = led["prep"]
		if int(row["prep"]) > 0:
			pr["n"] = maxi(0, int(pr["n"]) - 1)
			if String(pr["ended"]) == E_DONE:
				pr["ended"] = ""
		_emit(ctx, A_UNDO, {"uid": row["uid"], "prep": row["prep"], "feint": row["feint"]})
	led["pending"] = left
#endregion


#region what happens to you
func _damage(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	var me := ctx.owner
	if e.side != me.side:
		return
	var amount := e.get_int(&"amount")
	var route := e.get_int(&"route", DamagePacket.Route.ATTACK if e.get_bool(&"direct") else DamagePacket.Route.EFFECT)
	var src := e.get_int(&"source_side", -1)
	var pr: Dictionary = led["prep"]
	if amount > 0 and bool(pr["on"]) and String(pr["ended"]) == "":
		var why := E_HIT if route == DamagePacket.Route.ATTACK else (E_DOT if route == DamagePacket.Route.DOT else E_OTHER)
		_end_prep(ctx, pr, why, {"amount": amount, "src_side": src, "src_uid": e.get_int(&"uid"), "route": route})
	if amount != 0 or e.get_int(&"absorbed") != 0:
		pr["hp_last"] = me.resources.current(BattleStats.RES_HP)
		led["hp_seq"] = e.seq
	var f: Dictionary = led["feint"]
	if f.is_empty() or String(f["phase"]) != "hold":
		return
	if src < 0 or src == me.side or route != DamagePacket.Route.ATTACK:
		return
	var now := ctx.battle.now
	if now >= int(f["until"]):
		return     # QA-Faithless-Choice (opener-rules 5): the wait does not include 3.0 s; at 3 s the time out goes first
	var rt := f["rt"] as RuleRuntime
	f["phase"] = "go"
	f["safe"] = amount <= 0
	f["go_at"] = now
	f["set_at"] = now
	rt.state[CooldownCadence.READY_AT] = now
	move_entry(ctx.battle, rt, now)
	_emit(ctx, A_GO, {"uid": int(f["uid"]), "by": BY_HIT, "amount": amount, "safe": amount <= 0, "src_uid": e.get_int(&"uid"),
		"blocked": e.get_int(&"block"), "absorbed": e.get_int(&"absorbed"), "cancelled": e.get_bool(&"cancelled")})


func _resource(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	var me := ctx.owner
	if e.side != me.side or String(e.payload.get("key", "")) != String(BattleStats.RES_HP):
		return
	var pr: Dictionary = led["prep"]
	var reason := String(e.payload.get("reason", ""))
	var delta := int(e.payload.get("delta", 0))
	if delta < 0 and reason == String(BattleEvent.REASON_COST) and bool(pr["on"]) and String(pr["ended"]) == "":
		_end_prep(ctx, pr, E_COST, {"amount": -delta})
	pr["hp_last"] = int(e.payload.get("current", me.resources.current(BattleStats.RES_HP)))
	led["hp_seq"] = e.seq


## Health [param side] paid as a cost after event [param after] (fixed point, 0 = none): costs already in the log that
## the rules have not heard yet (a weapon pays, then hits, before its cost reaches the listeners)
static func paid_since(battle: BattleContext, side: int, after: int) -> int:
	var paid := 0
	var i := battle.log.size() - 1
	while i >= 0:
		var e := battle.log[i]
		if e.seq <= after:
			break
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == side and String(e.payload.get("key", "")) == String(BattleStats.RES_HP) \
				and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST):
			paid += maxi(0, -int(e.payload.get("delta", 0)))
		i -= 1
	return paid


func _end_prep(ctx: RuleContext, pr: Dictionary, why: String, fields: Dictionary) -> void:
	pr["ended"] = why
	var row := {"why": why, "used": int(pr["n"]), "left": P07AndreusOpener.PREP_BONUS.size() - int(pr["n"])}
	row.merge(fields)
	_emit(ctx, A_PREP_END, row)
#endregion


#region the held weapon's attempt
func _fired(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	var f: Dictionary = led["feint"]
	if f.is_empty() or String(f["phase"]) == "done" or e.side != ctx.owner.side or e.get_int(&"uid") != int(f["uid"]):
		return
	if String(e.payload.get("kind", "")) != String(RuleEngine.KIND_AUTO):
		return
	var by := BY_HIT if String(f["phase"]) == "go" else BY_TIME
	f["phase"] = "done"
	f["by"] = by
	_emit(ctx, A_FAIL, {"uid": int(f["uid"]), "by": by, "why": F_NO_HIT})


func _skipped(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	var f: Dictionary = led["feint"]
	if f.is_empty() or String(f["phase"]) == "done" or e.side != ctx.owner.side or e.get_int(&"uid") != int(f["uid"]):
		return
	var rt := f["rt"] as RuleRuntime
	if int(rt.state.get(CooldownCadence.READY_AT, -1)) == int(f["set_at"]):
		return     # another rule of the same item could not pay; the held fire has not come yet
	var by := BY_HIT if String(f["phase"]) == "go" else BY_TIME
	f["phase"] = "done"
	f["by"] = by
	_emit(ctx, A_FAIL, {"uid": int(f["uid"]), "by": by, "why": F_SHORT, "short": String(e.payload.get(RuleEngine.SHORT, "")),
		"ready_at": e.get_int(&"ready_at")})


func _end(ctx: RuleContext, led: Dictionary) -> void:
	var f: Dictionary = led["feint"]
	if not f.is_empty() and String(f["phase"]) != "done":
		f["phase"] = "done"
		_emit(ctx, A_LAPSE, {"uid": int(f["uid"]), "was": "go" if int(f["go_at"]) >= 0 else "hold"})
#endregion

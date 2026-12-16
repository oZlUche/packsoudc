## P07-L2-09: Marcus's phalera cards in a fight. One rule of the fighter's own (its trigger hears
## [constant BattleEvent.BATTLE_START], [constant BattleEvent.BEFORE_DAMAGE], [constant BattleEvent.DAMAGE],
## [constant BattleEvent.RESOURCE_CHANGED], [constant BattleEvent.ITEM_FIRED], [constant BattleEvent.ITEM_SKIPPED],
## [constant BattleEvent.BATTLE_END]; see [method rule_for]). It never rolls and never fires anything itself.
##
## Who is picked (the layout, the two weapons, the shield...) is decided before the fight from the board
## ([P07MarcusFormation]); here the picks are checked against the compiled side once more and then played:
## - 02P2: an opening shield pool (6 a counted shield) rebuilt each fight and gone at its end; with a weapon next to the
##   phalera as well, a block layer of "the best other layer + 2" until 5 s (a hit at 5.0 s or later has the plain block).
## - 02S2: the first enemy direct hit that would still take Health after block, armour and the opening shield loses
##   min(that loss, the shield's cut).
## - 02P4 / 02S1 / 02S4: the bonus goes onto the qualifying hit's raw at before-damage (then block, armour and the rest
##   as for the hit itself). 02P4 adds base damage x 10% (the same term as the item's other damage percent; crit as the
##   hit) while the time is under 6 s.
## - 02P1 / 02P3 / 02S3: stamina back with the normal cap; the line keeps what was due (want) and what came (got), both
##   fixed point. 02S3 gives back the first autonomous payment of its weapon, at most 4 (a payment of 3.2 gives 3.2).
## - 02S3: the picked weapon's first autonomous fire is moved later (the cooldown's own ready time and its single entry
##   in the time wheel; every other entry put back as it was).
##
## Autonomous: the item's own timed fire ([constant RuleEngine.KIND_AUTO]); a call, an extra action, a counter or any
## other chained fire is not. A fire dealing several hits counts once (its first hit).
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant P07MarcusFormation.KEY] and "act" one of the
## A_* below.
class_name P07MarcusFormationEffect
extends CombatEffect

@export var p1: bool = false
@export var p2: bool = false
## 02P2: the counted shields (2 at most) and the block bonus (0 = no weapon next to the phalera)
@export var p2_shields: Array[int] = []
@export var p2_block: int = 0
@export var p3: bool = false
@export var p4: bool = false
## 02P4: the boosted weapons (each once)
@export var p4_uids: Array[int] = []
## 02S1: the two weapons
@export var s1: Array[int] = []
## 02S2: the shield and its cut (whole points)
@export var s2_uid: int = 0
@export var s2_cut: int = 0
## 02S3: the weapon and the delay (seconds)
@export var s3_uid: int = 0
@export var s3_sec: float = 0.0
## 02S4: [A, B]
@export var s4: Array[int] = []

const LED := "marcus_led"
## The 02P2 block layer ([method CombatantRuntime.set_block_layer])
const GUARD_LAYER := &"p07_marcus_discipline"

const A_OPEN := "open"
const A_CLOSED := "closed"           # a pick could not be played: {card, uid, why}
const A_SHIELD_UP := "shield_up"     # 02P2: {shields, pool}
const A_GUARD_ON := "guard_on"       # 02P2: {block_from, block_to, until}
const A_GUARD_OFF := "guard_off"     # 02P2: {at}
const A_SHIELD := "shield"           # 02P2 pool took part of a hit: {src_uid, loss, take, left}
const A_HOLD := "hold"               # 02S2: {uid, src_uid, loss, cut, left}
const A_COVER := "cover"             # 02P4: {uid, base, add, raw_before, raw_after}
const A_STEP := "step"               # 02S1: {uid, add, raw_before, raw_after}
const A_RELAY := "relay"             # 02S4: {uid, first, add, raw_before, raw_after}
const A_RELAY_MISS := "relay_miss"   # 02S4: {seen}
const A_PAIR := "pair"               # 02P1: {uid, with, n, want, got}
const A_SWAP := "swap"               # 02P3: {uid, from, n, paid, want, got}
const A_SWAP_NOTE := "swap_note"     # 02P3: the first payer only noted {uid, paid}
const A_STAGGER := "stagger"         # 02S3: {uid, from, to}
const A_STAGGER_BACK := "stagger_back"  # 02S3: {uid, paid, want, got}
const A_UNDO := "undo"               # a hit with a bonus was stopped after all: {uid, cover, step, relay}
const A_END := "end"                 # {pool_left, pairs, swaps}

## Why a hit is not counted (not written as lines: the replay shows the hits)
const H_NOT_ATTACK := &"not_attack"
const H_NO_ITEM := &"no_item"
const H_NOT_WEAPON := &"not_weapon"
const H_NOT_AUTO := &"not_auto"
const H_REPEAT := &"repeat"
const H_STOPPED := &"stopped"


## The rule for [param plan] (null when nothing is held). [param plan]: {held [cards], p2 {shields, block}, p4 {uids},
## s1 [a, b], s2 uid, s2_cut, s3 uid, s3_sec, s4 [a, b]}
static func rule_for(plan: Dictionary) -> AbilityRule:
	var held: Array = plan.get("held", [])
	if held.is_empty():
		return null
	var fx := P07MarcusFormationEffect.new()
	fx.p1 = held.has(P07MarcusFormation.P1)
	fx.p3 = held.has(P07MarcusFormation.P3)
	if held.has(P07MarcusFormation.P2):
		fx.p2 = true
		var d: Dictionary = plan.get("p2", {})
		fx.p2_shields.assign(d.get("shields", []))
		fx.p2_block = int(d.get("block", 0))
	if held.has(P07MarcusFormation.P4):
		fx.p4 = true
		fx.p4_uids.assign((plan.get("p4", {}) as Dictionary).get("uids", []))
	if held.has(P07MarcusFormation.S1):
		fx.s1.assign(plan.get("s1", []))
	if held.has(P07MarcusFormation.S2):
		fx.s2_uid = int(plan.get("s2", 0))
		fx.s2_cut = int(plan.get("s2_cut", 0))
	if held.has(P07MarcusFormation.S3):
		fx.s3_uid = int(plan.get("s3", 0))
		fx.s3_sec = float(plan.get("s3_sec", 0.0))
	if held.has(P07MarcusFormation.S4):
		fx.s4.assign(plan.get("s4", []))
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.DAMAGE, BattleEvent.RESOURCE_CHANGED,
		BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED, BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## The effect inside [param rule] (null = not one)
static func of(rule: AbilityRule) -> P07MarcusFormationEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07MarcusFormationEffect:
				return fx as P07MarcusFormationEffect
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
	var payload := {"effect": P07MarcusFormation.KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


#region start
func _start(ctx: RuleContext, st: Dictionary) -> void:
	if st.has(LED):
		return
	var me := ctx.owner
	var led := {"pool": 0, "guard": false, "s2_used": false, "s1_done": [], "seen": {}, "relay_seen": [], "relay_done": false,
		"pair": {"wait": 0, "n": 0}, "swap": {"last": 0, "n": 0}, "paid": 0, "s3_done": false, "pending": []}
	st[LED] = led
	_emit(ctx, A_OPEN, {"p1": p1, "p2": p2, "p3": p3, "p4": p4, "s1": s1.duplicate(), "s2": s2_uid, "s3": s3_uid,
		"s3_sec": s3_sec, "s4": s4.duplicate()})
	if p2:
		var counted: Array[int] = []
		for uid in p2_shields:
			if me.item_base.has(uid) and me.tags_of(uid).has(P07MarcusFormation.SHIELD) and not counted.has(uid):
				counted.append(uid)
		counted = counted.slice(0, P07MarcusFormation.P2_MAX)
		if counted.is_empty():
			_emit(ctx, A_CLOSED, {"card": P07MarcusFormation.P2, "why": String(P07MarcusFormation.W_NO_SHIELD)})
		else:
			led["pool"] = StatMath.from_float(float(P07MarcusFormation.P2_SHIELD * counted.size()))
			_emit(ctx, A_SHIELD_UP, {"shields": counted, "pool": int(led["pool"])})
			if p2_block > 0:
				var from := me.block_effective_layer()
				var to := from + StatMath.from_float(float(p2_block))
				me.set_block_layer(GUARD_LAYER, to)
				led["guard"] = true
				_emit(ctx, A_GUARD_ON, {"block_from": from, "block_to": to,
					"until": StatMath.from_float(P07MarcusFormation.P2_SEC)})
	led["s1"] = _check_pair(ctx, P07MarcusFormation.S1, s1, false)
	led["s4"] = _check_pair(ctx, P07MarcusFormation.S4, s4, true)
	led["s2"] = 0
	if s2_uid != 0:
		if me.item_base.has(s2_uid) and me.tags_of(s2_uid).has(P07MarcusFormation.SHIELD) and s2_cut > 0:
			led["s2"] = s2_uid
		else:
			_emit(ctx, A_CLOSED, {"card": P07MarcusFormation.S2, "uid": s2_uid, "why": String(P07MarcusFormation.W_NOT_SHIELD)})
	led["s3"] = 0
	if s3_uid != 0:
		var why := move_why(me, s3_uid)
		if why != &"":
			_emit(ctx, A_CLOSED, {"card": P07MarcusFormation.S3, "uid": s3_uid, "why": String(why)})
		else:
			led["s3"] = s3_uid
			var rt := own_rule(me, s3_uid)
			var from_t := int(rt.state[CooldownCadence.READY_AT])
			var to_t := from_t + StatMath.from_float(s3_sec)
			rt.state[CooldownCadence.READY_AT] = to_t
			move_entry(ctx.battle, rt, to_t)
			_emit(ctx, A_STAGGER, {"uid": s3_uid, "from": from_t, "to": to_t})


## 02S1 / 02S4: both picks must be two different weapons of this side; else the card is closed for this fight. Returns
## the pair to play ([] = none)
func _check_pair(ctx: RuleContext, card: String, pair: Array[int], ordered: bool) -> Array:
	if pair.is_empty():
		return []
	var me := ctx.owner
	var why := &""
	if pair.size() != 2:
		why = P07MarcusFormation.W_NONE
	elif pair[0] == pair[1]:
		why = P07MarcusFormation.W_SAME
	else:
		for uid in pair:
			if not me.item_base.has(uid):
				why = P07MarcusFormation.W_NONE
			elif not me.tags_of(uid).has(P07MarcusFormation.WEAPON):
				why = P07MarcusFormation.W_NOT_WEAPON
	if why != &"":
		_emit(ctx, A_CLOSED, {"card": card, "uids": pair.duplicate(), "why": String(why), "ordered": ordered})
		return []
	return pair.duplicate()


## The item's own timed rule ([param uid]'s self-driven rule; null = none)
static func own_rule(who: CombatantRuntime, uid: int) -> RuleRuntime:
	if who == null or uid == 0:
		return null
	for r in who.rules:
		var rt := r as RuleRuntime
		if rt.source_uid == uid and rt.buff == null and rt.rule != null and rt.rule.trigger != null and rt.rule.trigger.is_self_driven():
			return rt
	return null


## Why [param uid]'s first fire cannot be moved in this fight (&"" = it can)
static func move_why(me: CombatantRuntime, uid: int) -> StringName:
	if not me.item_base.has(uid):
		return P07MarcusFormation.W_NONE
	if not me.tags_of(uid).has(P07MarcusFormation.WEAPON):
		return P07MarcusFormation.W_NOT_WEAPON
	var rt := own_rule(me, uid)
	if rt == null or not (rt.rule.cadence is CooldownCadence) or not rt.state.has(CooldownCadence.READY_AT) or me.stopped_uids.has(uid):
		return P07MarcusFormation.W_NOT_TIMED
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


## Why [param p] (from [param who]) is not the first hit of an autonomous weapon fire (&"" = it is). [param seen]
## {uid: fire seq} remembers the fires met already (updated here); [param fire] gets the fire found
static func hit_why(battle: BattleContext, who: CombatantRuntime, p: DamagePacket, seen: Dictionary, fire: Dictionary) -> StringName:
	if not p.is_attack():
		return H_NOT_ATTACK
	if p.source_uid == 0:
		return H_NO_ITEM
	if not who.tags_of(p.source_uid).has(P07MarcusFormation.WEAPON):
		return H_NOT_WEAPON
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
	if p == null or p.converting:
		return
	_settle(ctx, led, p)
	_guard_time(ctx, led)
	if p.source_side == me.side:
		_outgoing(ctx, led, p)
	elif p.victim == me:
		_incoming(ctx, led, p)


## 02P2's block bonus ends at 5 s: taken off before the first hit at 5.0 s or later
func _guard_time(ctx: RuleContext, led: Dictionary) -> void:
	if bool(led["guard"]) and ctx.battle.now >= StatMath.from_float(P07MarcusFormation.P2_SEC):
		ctx.owner.set_block_layer(GUARD_LAYER, 0)
		led["guard"] = false
		_emit(ctx, A_GUARD_OFF, {"at": ctx.battle.now})


func _outgoing(ctx: RuleContext, led: Dictionary, p: DamagePacket) -> void:
	var me := ctx.owner
	var fire := {}
	if hit_why(ctx.battle, me, p, led["seen"], fire) != &"":
		return
	var uid := p.source_uid
	var row := {"packet": p, "uid": uid, "seq": int(fire.get("seq", -1)), "cover": 0, "step": 0, "relay": 0, "first": -1}
	if p4 and p4_uids.has(uid) and ctx.battle.now < StatMath.from_float(P07MarcusFormation.P4_SEC):
		var base := base_damage(me, uid)
		var add := P07MarcusFormation.pct_extra(base, P07MarcusFormation.P4_PCT)
		if p.crit and not me.crit_plain:
			add = StatMath.mul(add, maxi(0, me.item_stat(uid, BattleStats.CRIT_DAMAGE, BattleStats.default_base(BattleStats.CRIT_DAMAGE))))
		if add > 0:
			var before := p.raw
			p.raw += add
			row["cover"] = add
			_emit(ctx, A_COVER, {"uid": uid, "base": base, "add": add, "raw_before": before, "raw_after": p.raw, "crit": p.crit})
	var done: Array = led["s1_done"]
	if (led["s1"] as Array).has(uid) and not done.has(uid):
		done.append(uid)
		var before := p.raw
		var add := StatMath.from_float(float(P07MarcusFormation.S1_ADD))
		p.raw += add
		row["step"] = add
		_emit(ctx, A_STEP, {"uid": uid, "add": add, "raw_before": before, "raw_after": p.raw})
	var order: Array = led["s4"]
	if order.size() == 2 and not bool(led["relay_done"]):
		var seen: Array = led["relay_seen"]
		if seen.size() == 1:
			row["first"] = int(seen[0])
			if int(seen[0]) == int(order[0]) and uid == int(order[1]):
				var before := p.raw
				var add := StatMath.from_float(float(P07MarcusFormation.S4_ADD))
				p.raw += add
				row["relay"] = add
				_emit(ctx, A_RELAY, {"uid": uid, "first": int(seen[0]), "add": add, "raw_before": before, "raw_after": p.raw})
	(led["pending"] as Array).append(row)


## Base damage of [param uid] (fixed point; the item's own number before percent bonuses)
static func base_damage(me: CombatantRuntime, uid: int) -> int:
	var stats := me.item_base.get(uid, null) as StatSet
	if stats == null or not stats.has(BattleStats.DAMAGE):
		return 0
	return stats.ensure(BattleStats.DAMAGE).base


## Hits that are settled now: a stopped one takes its bonuses back (no count); a landed one counts for 02P1 / 02S4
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
		if p.cancelled:
			if int(row["step"]) > 0:
				(led["s1_done"] as Array).erase(int(row["uid"]))
			_emit(ctx, A_UNDO, {"uid": row["uid"], "cover": row["cover"], "step": row["step"], "relay": row["relay"]})
			continue
		_landed(ctx, led, row)
	led["pending"] = left


## A counted autonomous hit landed: 02S4 order and 02P1 pairs
func _landed(ctx: RuleContext, led: Dictionary, row: Dictionary) -> void:
	var uid := int(row["uid"])
	var order: Array = led["s4"]
	if order.size() == 2 and not bool(led["relay_done"]):
		var seen: Array = led["relay_seen"]
		seen.append(uid)
		if seen.size() >= 2:
			led["relay_done"] = true
			if int(row["relay"]) == 0:
				_emit(ctx, A_RELAY_MISS, {"seen": seen.duplicate(), "want": order.duplicate()})
	if p1:
		var st: Dictionary = led["pair"]
		var step := P07MarcusFormation.pair_step(st, uid)
		if bool(step["pair"]):
			var got := _give_back(ctx, StatMath.from_float(float(P07MarcusFormation.P1_BACK)))
			_emit(ctx, A_PAIR, {"uid": uid, "with": int(step["with"]), "n": int(st["n"]), "want": got["want"], "got": got["got"]})


## Stamina back, never past the cap: {want, got} (both fixed point; got = what fitted under the cap)
func _give_back(ctx: RuleContext, want: int) -> Dictionary:
	var me := ctx.owner
	if want <= 0 or not me.resources.has(BattleStats.RES_STAMINA):
		return {"want": maxi(0, want), "got": 0}
	var got := me.resources.change(BattleStats.RES_STAMINA, want, BattleEvent.REASON_HEAL)
	return {"want": want, "got": maxi(0, got)}
#endregion


#region what happens to you
## 02P2 opening shield, then 02S2: only enemy direct hits that are not true damage, on what would still take Health
## after block and armour
func _incoming(ctx: RuleContext, led: Dictionary, p: DamagePacket) -> void:
	if p.cancelled or p.pure or p.route != DamagePacket.Route.ATTACK or p.source_side == ctx.owner.side:
		return
	var pool := int(led["pool"])
	var hold := int(led["s2"])
	var hold_on := hold != 0 and not bool(led["s2_used"])
	if pool <= 0 and not hold_on:
		return
	var loss := loss_after_defence(ctx.owner, p)
	if loss <= 0:
		return
	var take := mini(pool, loss)
	var cut := 0
	if take > 0:
		led["pool"] = pool - take
		_emit(ctx, A_SHIELD, {"src_uid": p.source_uid, "loss": loss, "take": take, "left": int(led["pool"])})
	var rest := loss - take
	if hold_on and rest > 0:
		cut = mini(rest, StatMath.from_float(float(s2_cut)))
		led["s2_used"] = true
		_emit(ctx, A_HOLD, {"uid": hold, "src_uid": p.source_uid, "loss": rest, "cut": cut, "left": rest - cut})
	if take + cut > 0:
		p.add_flat(-(take + cut))


## The Health [param p] would cost [param who] after flat / percent changes, block (or aegis) and armour, as the
## resolver takes them in that order (damage-taken multipliers left out)
static func loss_after_defence(who: CombatantRuntime, p: DamagePacket) -> int:
	var amount := p.pending()
	if p.percent != 0:
		amount = StatMath.mul(amount, StatMath.ONE + p.percent)
	amount = maxi(0, amount + p.flat)
	var block := who.stat(BattleStats.BLOCK, 0) if p.type == DamageTypes.PHYSICAL else 0
	var aegis := who.aegis_value() if DamageResolver.AEGIS_TYPES.has(p.type) else 0
	var off := aegis if aegis > maxi(0, block) else block
	if off > 0:
		off = mini(off, amount)
	amount = maxi(0, amount - off)
	var armour := who.resources.current(BattleStats.RES_ARMOR) if who.resources.has(BattleStats.RES_ARMOR) else 0
	return maxi(0, amount - maxi(0, armour))
#endregion


#region payments
func _resource(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	if e.side != ctx.owner.side or String(e.payload.get("key", "")) != String(BattleStats.RES_STAMINA):
		return
	if String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST):
		led["paid"] = int(led["paid"]) - int(e.payload.get("delta", 0))


func _fired(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	var paid := int(led["paid"])
	led["paid"] = 0
	var me := ctx.owner
	if e.side != me.side or String(e.payload.get("kind", "")) != String(RuleEngine.KIND_AUTO):
		return
	var uid := e.get_int(&"uid")
	if not me.tags_of(uid).has(P07MarcusFormation.WEAPON) or paid <= 0:
		return
	if p3:
		var st: Dictionary = led["swap"]
		var last := int(st["last"])
		var step := P07MarcusFormation.swap_step(st, uid)
		if bool(step["first"]):
			_emit(ctx, A_SWAP_NOTE, {"uid": uid, "paid": paid})
		elif bool(step["back"]):
			var got := _give_back(ctx, StatMath.from_float(float(P07MarcusFormation.P3_BACK)))
			_emit(ctx, A_SWAP, {"uid": uid, "from": last, "n": int(st["n"]), "paid": paid, "want": got["want"], "got": got["got"]})
	if int(led["s3"]) != 0 and uid == int(led["s3"]) and not bool(led["s3_done"]):
		led["s3_done"] = true
		var got := _give_back(ctx, mini(StatMath.from_float(float(P07MarcusFormation.S3_BACK)), paid))
		_emit(ctx, A_STAGGER_BACK, {"uid": uid, "paid": paid, "want": got["want"], "got": got["got"]})


func _skipped(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	if e.side == ctx.owner.side:
		led["paid"] = 0


func _end(ctx: RuleContext, led: Dictionary) -> void:
	if bool(led["guard"]):
		ctx.owner.set_block_layer(GUARD_LAYER, 0)
		led["guard"] = false
	_emit(ctx, A_END, {"pool_left": int(led["pool"]), "pairs": int((led["pair"] as Dictionary)["n"]),
		"swaps": int((led["swap"] as Dictionary)["n"])})
	led["pool"] = 0
#endregion

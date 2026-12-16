## P07-L2-02: the sun god's "carry the light" trial (docs/plans/2026-12-15-faith-discovery.md, part three) as pure rules and
## read-only helpers. Line one (L1-05) takes these; the practice ([P07SunCarryPractice]) and the window only show them.
##
## The deal: in each real day, the first qualifying own direct hit gives up the basic day increment as one fixed
## difference, worked out at the place the increment was settled (the hit's raw before any reduction: the day share of
## the weapon's damage, times the crit this hit already rolled, times the type boost it already got). At most one is
## held. In the night right after, the picked weapon's first qualifying direct hit gets the same difference added to its
## raw at that same place: it is not crit again, not boosted again, starts no attack and is not fire. Other weapons do not
## take it. The next day or the end of the fight drops what is still held; nothing goes to the next fight. Night haste is
## untouched. Endless day, endless night, overlapping phases and the sunset clock stop close the choice for this fight.
##
## Where the difference is worked out (the place [P07SunCarryEffect] uses, at [constant BattleEvent.BEFORE_DAMAGE], step 2
## of [DamageResolver]): [method diff_of]. The phase is the sun rule's own state ([method phase_now]).
class_name P07SunCarry
extends RefCounted

## The payload "effect" of every line the trial writes ([constant BattleEvent.EFFECT_RESOLVED])
const KEY := "p07_sun_carry"

#region what a line says ("act")
const A_OPEN := &"open"         # the trial is on: {recv, basic, day_sec, night_sec, dry}
const A_CLOSED := &"closed"     # the trial is off this fight: {why}
const A_GIVE := &"give"         # the day's first qualifying hit gave up the difference: {uid, phase, diff, raw_before, raw_after, crit}
const A_SKIP := &"skip"         # a day hit that could not give: {uid, phase, why}
const A_PASS := &"pass"         # another weapon hit in that night and did not take it: {uid, phase}
const A_CASH := &"cash"         # the picked weapon took it in the night: {uid, phase, diff, from_t, from_uid, raw_before, raw_after}
const A_LAPSE := &"lapse"       # dropped: {why, diff, from_t, from_uid, at, seen}
const A_UNDO := &"undo"         # the hit it rode on was stopped after all, the step is taken back: {of}
const A_LANDED := &"landed"     # what the step did to the target: {of, uid, change, sure, final, final_other, raw}
#endregion

#region why the choice is closed (before the fight, or when it starts)
const R_NO_SUN := &"no_sun"                  # no day and night in this fight
const R_ALWAYS_DAY := &"always_day"          # the night never comes
const R_ALWAYS_NIGHT := &"always_night"      # the day never comes
const R_OVERLAP := &"overlap"                # a time counts as day and night at once (eclipse, lunar, dusk, dawn)
const R_CLOCK_STOP := &"clock_stop"          # weapons stop at sunset (rest card)
const R_NO_BASIC := &"no_basic"              # there is no basic day increment to give
const R_NO_RECEIVER := &"no_receiver"        # nothing picked
const R_RECEIVER_GONE := &"receiver_gone"    # the pick is not a weapon that strikes by itself here
#endregion

#region why a hit does not count
const H_NOT_ATTACK := &"not_attack"    # not an attack (status, reaction, other effects)
const H_PURE := &"pure"                # true damage
const H_NO_ITEM := &"no_item"          # no item behind it
const H_NOT_WEAPON := &"not_weapon"
const H_NOT_AUTO := &"not_auto"        # a chained, extra, called or enchant strike, not the weapon's own
const H_REPEAT := &"repeat"            # a later part of the same strike
const H_ZERO := &"zero"
const H_STOPPED := &"stopped"          # cancelled, immune or the wrong type for this foe
const H_UNSURE := &"unsure"            # the raw is not what the stats say (extra parts we can not split): left alone
const H_NO_SHARE := &"no_share"        # this hit carries no basic day increment
#endregion

#region why a held difference was dropped
const L_DAY_AGAIN := &"day_again"
const L_FIGHT_END := &"fight_end"
#endregion

const NONE := -1


## The basic day increment (percent) of the sun god's core rule as the data has it (15 now)
static func basic(perk: SunCyclePerk = null) -> float:
	var p := perk if perk != null else sun_perk()
	return p.day_damage if p != null else 0.0


## The sun god's core perk (data/faiths/sun.tres)
static func sun_perk() -> SunCyclePerk:
	var sun := FaithDef.load_all().get(&"sun") as FaithDef
	if sun != null:
		for p in sun.perks:
			if p is SunCyclePerk and (p as SunCyclePerk).part == 0:
				return p as SunCyclePerk
	return SunCyclePerk.new()


## Why the trial can not run with this sun rule [param sun] (&"" = it can). [param basic_pct] = [method basic]
static func refusal(sun: SunCycle, basic_pct: float) -> StringName:
	if sun == null:
		return R_NO_SUN
	if sun.night_sec <= 0.0 or sun.eternal_day > 0.0:
		return R_ALWAYS_DAY
	if sun.day_sec <= 0.0 or sun.eternal_night > 0.0:
		return R_ALWAYS_NIGHT
	if sun.eclipse_sun or sun.eclipse_moon or sun.dusk_sec > 0.0 or sun.dawn_sec > 0.0:
		return R_OVERLAP
	if sun.rest_heal > 0.0:
		return R_CLOCK_STOP
	if basic_pct <= 0.0 or sun.day_damage + 0.0001 < basic_pct:
		return R_NO_BASIC
	return &""


## Why [param uid] can not take the difference on [param who] (&"" = it can): a weapon of that side with a rule that
## strikes on its own clock
static func receiver_why(who: CombatantRuntime, uid: int) -> StringName:
	if uid <= 0:
		return R_NO_RECEIVER
	if who == null or not who.item_base.has(uid) or not who.tags_of(uid).has(&"weapon"):
		return R_RECEIVER_GONE
	for raw in who.rules:
		var rt := raw as RuleRuntime
		if rt.source_uid == uid and rt.buff == null and rt.rule != null and rt.rule.trigger is OnSchedule:
			return &""
	return R_RECEIVER_GONE


## The sun rule on [param who] (its runtime) and its effect; {} when there is none
static func sun_of(who: CombatantRuntime) -> Dictionary:
	if who == null:
		return {}
	for raw in who.rules:
		var rt := raw as RuleRuntime
		if rt.rule == null:
			continue
		for fx in rt.rule.effects:
			if fx is SunCycle:
				return {"rt": rt, "effect": fx}
	return {}


## The phase the sun rule is in right now, from its own state (the same state that holds the day / night buffs, so a hit
## on a boundary frame is in the phase its numbers came from): {day, night, index}
static func phase_now(battle: BattleContext, who: CombatantRuntime) -> Dictionary:
	var s := sun_of(who)
	if s.is_empty():
		return {"day": false, "night": false, "index": NONE}
	var st := RuleContext.create(battle, who, s["rt"] as RuleRuntime).state()
	return {"day": int(st.get("day", 0)) == 1, "night": int(st.get("night", 0)) == 1, "index": int(st.get("phase", 0))}


## When phase [param index] of [param sun] starts (fixed-point seconds; even = day, odd = night)
static func phase_start(sun: SunCycle, index: int) -> int:
	var d := StatMath.from_float(maxf(0.0, sun.day_sec))
	var n := StatMath.from_float(maxf(0.0, sun.night_sec))
	@warning_ignore("integer_division")
	var k := index / 2
	return k * (d + n) + (d if index % 2 == 1 else 0)


#region which hit counts
## The strike [param p] rides on: the latest item-fired record of its item on its side ({seq, kind}; {} = none)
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


## Why [param p] (from [param who]'s side) is not a qualifying direct hit (&"" = it is). [param seen] {uid: fire seq}
## remembers the strikes already met, so only a strike's first part counts (it is updated here)
static func hit_why(battle: BattleContext, who: CombatantRuntime, p: DamagePacket, seen: Dictionary) -> StringName:
	if not p.is_attack():
		return H_NOT_ATTACK
	if p.pure:
		return H_PURE
	if p.source_uid == 0:
		return H_NO_ITEM
	if not who.tags_of(p.source_uid).has(&"weapon"):
		return H_NOT_WEAPON
	var fire := fire_of(battle, p)
	if fire.is_empty() or String(fire["kind"]) != String(RuleEngine.KIND_AUTO):
		return H_NOT_AUTO
	var seq := int(fire["seq"])
	if int(seen.get(p.source_uid, NONE)) == seq:
		return H_REPEAT
	seen[p.source_uid] = seq
	if p.raw <= 0:
		return H_ZERO
	var v := p.victim
	if p.cancelled or (v != null and ((v.only_damage_type != &"" and p.type != v.only_damage_type) or (v.element_body != &"" and p.type == v.element_body))):
		return H_STOPPED
	return &""
#endregion


#region the difference
## The day buff on [param who] (null = none)
static func day_buff(who: CombatantRuntime) -> BuffInstance:
	for b in who.buffs:
		if b.def != null and b.def.id == SunCycle.DAY:
			return b
	return null


## The raw a direct hit of [param p]'s item gets from damage stat [param stat]: the crit it already rolled (no new roll)
## and its type boost, as [DealDamage] and [DamageResolver] step 1b do
static func raw_from(who: CombatantRuntime, p: DamagePacket, stat: int) -> int:
	var raw := stat
	if p.crit and not who.crit_plain:
		raw = StatMath.mul(raw, maxi(0, who.item_stat(p.source_uid, BattleStats.CRIT_DAMAGE, BattleStats.default_base(BattleStats.CRIT_DAMAGE))))
	var axis: StringName = StatAxes.TYPE_AXIS.get(p.type, &"")
	if raw > 0 and axis != &"" and not p.pure:
		var boost := who.axis_factor(axis)
		if boost != StatMath.ONE:
			raw = maxi(0, StatMath.mul(raw, boost))
	return raw


## The difference the basic day increment [param basic_pct] makes to [param p] right now, with and without it for the same
## input (read only: the day buff's damage share is taken off, the item's damage read, put back): {ok, why, with,
## without, diff}. Not ok when the raw is not what the stats give (extra parts), or there is no share to give
static func diff_of(who: CombatantRuntime, p: DamagePacket, basic_pct: float) -> Dictionary:
	var buff := day_buff(who)
	if buff == null or buff.stacks != 1 or buff.def.mods.is_empty():
		return {"ok": false, "why": H_NO_SHARE}
	var mod := buff.def.mods[0] as StatModifier
	if mod == null or mod.stat != BattleStats.DAMAGE or mod.mode != StatModifier.Mode.MULT or mod.amount + 0.0001 < basic_pct:
		return {"ok": false, "why": H_NO_SHARE}
	var with_stat := who.item_stat(p.source_uid, BattleStats.DAMAGE, -1)
	var keep := mod.amount
	mod.amount = keep - basic_pct
	who.mark_dirty()
	var without_stat := who.item_stat(p.source_uid, BattleStats.DAMAGE, -1)
	mod.amount = keep
	who.mark_dirty()
	if with_stat < 0:
		return {"ok": false, "why": H_UNSURE}
	var w := raw_from(who, p, with_stat)
	var o := raw_from(who, p, without_stat)
	if w != p.raw:
		return {"ok": false, "why": H_UNSURE, "with": w, "raw": p.raw}
	if w - o <= 0:
		return {"ok": false, "why": H_NO_SHARE, "with": w, "without": o}
	return {"ok": true, "why": &"", "with": w, "without": o, "diff": w - o}
#endregion


#region the ledger (pure)
## A fresh ledger: what is held and since when, which day's slot is used, which night already showed a pass
static func ledger() -> Dictionary:
	return {"held": 0, "from_t": NONE, "from_phase": NONE, "from_uid": 0, "day_used": NONE, "pass_phase": NONE, "skip_phase": NONE, "seen": 0}


## Phase [param index] has come: a difference held since an earlier day and not taken in the night right after it is
## dropped ({} = nothing dropped; else {why, diff, from_t, from_uid, seen}; the ledger is cleared)
static func advance(led: Dictionary, index: int) -> Dictionary:
	if int(led["held"]) <= 0 or index < int(led["from_phase"]) + 2:
		return {}
	return drop(led, L_DAY_AGAIN)


## Drop what is held for [param why]: {why, diff, from_t, from_uid, from_phase, seen} ({} = nothing held)
static func drop(led: Dictionary, why: StringName) -> Dictionary:
	if int(led["held"]) <= 0:
		return {}
	var out := {"why": why, "diff": int(led["held"]), "from_t": int(led["from_t"]), "from_uid": int(led["from_uid"]),
		"from_phase": int(led["from_phase"]), "seen": int(led["seen"])}
	led["held"] = 0
	led["from_t"] = NONE
	led["from_uid"] = 0
	led["seen"] = 0
	return out


## What a hit does to the ledger: {act} with act one of [constant A_GIVE] (the caller works out the difference and calls
## [method give]), [constant A_CASH], [constant A_PASS], [constant A_SKIP] or &"" (nothing). [param hit] {phase, day,
## night, uid, why} (why = [method hit_why]); [param recv] = the picked weapon's uid
static func decide(led: Dictionary, hit: Dictionary, recv: int) -> Dictionary:
	var phase := int(hit["phase"])
	var why := StringName(hit.get("why", &""))
	if bool(hit["day"]) and not bool(hit["night"]):
		if int(led["day_used"]) == phase:
			return {"act": &""}
		if why != &"":
			return {"act": A_SKIP if why == H_STOPPED else &"", "why": why}
		return {"act": A_GIVE}
	if bool(hit["night"]) and not bool(hit["day"]):
		if int(led["held"]) <= 0 or phase != int(led["from_phase"]) + 1:
			return {"act": &""}
		var mine := int(hit["uid"]) == recv
		if mine:
			led["seen"] = int(led["seen"]) + 1
		if why != &"":
			return {"act": &"", "why": why}
		if not mine:
			return {"act": A_PASS if int(led["pass_phase"]) != phase else &""}
		return {"act": A_CASH}
	return {"act": &""}


## Book a give of [param diff] by [param uid] at [param t] in day [param phase]
static func give(led: Dictionary, diff: int, uid: int, t: int, phase: int) -> void:
	led["held"] = diff
	led["from_t"] = t
	led["from_phase"] = phase
	led["from_uid"] = uid
	led["day_used"] = phase
	led["seen"] = 0


## Book the cash: returns what was held (the ledger is cleared)
static func cash(led: Dictionary) -> int:
	var v := int(led["held"])
	led["held"] = 0
	return v
#endregion


#region what it did to the target
## What the target does to [param p] right now, read before the hit is settled: {block, aegis} it could stop (fixed-point)
## and the factors after the block: taken (the damage-taken axis), by_type (percent), body (element body)
static func guard_of(p: DamagePacket) -> Dictionary:
	var v := p.victim
	if v == null:
		return {"block": 0, "aegis": 0, "taken": StatMath.ONE, "by_type": 0.0, "body": StatMath.ONE}
	return {"block": v.stat(BattleStats.BLOCK, 0), "aegis": v.aegis_value(), "taken": v.axis_factor(StatAxes.DAMAGE_TAKEN),
		"by_type": v.taken_by_type_percent(p.type), "body": v.element_body_factor if DamageResolver.element_body_hits(v, p.type) else StatMath.ONE}


## A resolved packet as the numbers [method final_at] reads: the raw it was settled with, the room the target had (Health
## + armour before the hit), the guard it met ([method guard_of], taken before the hit) and the reductions it met
static func record_of(p: DamagePacket, room: int, guard: Dictionary) -> Dictionary:
	var block := int(guard.get("block", 0)) if p.type == DamageTypes.PHYSICAL else 0
	var aegis := int(guard.get("aegis", 0)) if DamageResolver.AEGIS_TYPES.has(p.type) else 0
	var cut := aegis if aegis > maxi(0, block) else block
	if cut > 0 and p.ignore_block and p.ignore_reduction > 0:
		cut = StatMath.mul(cut, StatMath.from_percent(maxi(0, 100 - p.ignore_reduction)))
	if not p.is_attack() or p.pure:
		cut = 0
	var taken := int(guard.get("taken", StatMath.ONE))
	if taken < StatMath.ONE and p.ignore_reduction > 0:
		taken = StatMath.ONE - StatMath.mul(StatMath.ONE - taken, StatMath.from_percent(maxi(0, 100 - p.ignore_reduction)))
	return {"raw": p.raw, "percent": p.percent, "flat": p.flat, "cut": cut, "taken": p.block if p.block != 0 else p.aegis,
		"post": [taken, float(guard.get("by_type", 0.0)), int(guard.get("body", StatMath.ONE))], "final": p.final,
		"cancelled": p.cancelled, "inverted": p.inverted, "odd": p.armor_bonus > 0 or p.ignore_flat > 0, "room": room}


## What [param rec]'s hit would have come to with raw [param x] instead (the same reductions): {final, sure}. sure = the
## recorded steps add up: the guard taken is what the guard says and the same steps give the real final
static func final_at(rec: Dictionary, x: int) -> Dictionary:
	if bool(rec["cancelled"]) or bool(rec["inverted"]):
		return {"final": 0, "sure": false}
	var cut := int(rec["cut"])
	var a1r := _stage1(rec, int(rec["raw"]))
	var a1 := _stage1(rec, x)
	var sure := not bool(rec["odd"])
	var taken := (mini(cut, a1r) if cut > 0 else cut) if a1r > 0 else 0
	if taken != int(rec["taken"]):
		sure = false
	var a2r := maxi(0, a1r - cut) if a1r > 0 else 0
	var a2 := maxi(0, a1 - cut) if a1 > 0 else 0
	if _post(rec, a2r) != int(rec["final"]):
		sure = false
	return {"final": _post(rec, a2), "sure": sure}


## The steps after the block (damage-taken axis, by-type weakness, element body), as [DamageResolver] runs them
static func _post(rec: Dictionary, amount: int) -> int:
	var a := amount
	if a <= 0:
		return 0
	var post: Array = rec["post"]
	if int(post[0]) != StatMath.ONE:
		a = maxi(0, StatMath.mul(a, int(post[0])))
	if float(post[1]) != 0.0:
		a = maxi(0, StatMath.mul(a, StatMath.ONE + StatMath.from_float(float(post[1]) / 100.0)))
	if int(post[2]) != StatMath.ONE:
		a = maxi(0, StatMath.mul(a, int(post[2])))
	return a


static func _stage1(rec: Dictionary, x: int) -> int:
	var a := maxi(0, x)
	if int(rec["percent"]) != 0:
		a = StatMath.mul(a, StatMath.ONE + int(rec["percent"]))
	return maxi(0, a + int(rec["flat"]))


## What the change [param delta] (already inside [param rec]'s raw; +held at night, -diff by day) did to the target: the
## loss of Health and armour with it minus without it, each capped by the room the target had: {effect, sure, final,
## final_other}. With [param applied] false the change was only previewed (rec is the hit without it)
static func effect_of(rec: Dictionary, delta: int, applied: bool = true) -> Dictionary:
	var room := int(rec["room"])
	var real := int(rec["final"]) if not bool(rec["cancelled"]) else 0
	var other := final_at(rec, int(rec["raw"]) - delta if applied else int(rec["raw"]) + delta)
	var with_it := real if applied else int(other["final"])
	var without := int(other["final"]) if applied else real
	return {"effect": mini(with_it, room) - mini(without, room), "sure": bool(other["sure"]), "final": with_it, "final_other": without}
#endregion


#region reading a fight's log
## The trial's lines in a fight's log [param events] (each a copy of the payload with "t")
static func lines_of(events: Array) -> Array:
	var out: Array = []
	for raw in events:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == KEY:
			var row := e.payload.duplicate()
			row["t"] = e.time
			out.append(row)
	return out


## The trial's account of a fight from its lines: {closed (why or ""), given, cashed, lapsed, gain (sum of landed cash
## effects), loss (sum of landed give effects, negative), sure, discovered, gives, cashes, lapses, passes, skips}.
## discovered = a cash landed with a sure, positive effect on the target
static func account(lines: Array) -> Dictionary:
	var out := {"closed": "", "given": 0, "cashed": 0, "lapsed": 0, "gain": 0, "loss": 0, "sure": true, "discovered": false,
		"gives": [], "cashes": [], "lapses": [], "passes": [], "skips": [], "undos": [], "dry": false}
	for raw in lines:
		var row := raw as Dictionary
		match StringName(String(row.get("act", ""))):
			A_OPEN:
				out["dry"] = bool(row.get("dry", false))
			A_CLOSED:
				out["closed"] = String(row.get("why", ""))
			A_GIVE:
				out["given"] = int(out["given"]) + int(row["diff"])
				(out["gives"] as Array).append(row)
			A_CASH:
				out["cashed"] = int(out["cashed"]) + int(row["diff"])
				(out["cashes"] as Array).append(row)
			A_LAPSE:
				out["lapsed"] = int(out["lapsed"]) + int(row["diff"])
				(out["lapses"] as Array).append(row)
			A_PASS:
				(out["passes"] as Array).append(row)
			A_SKIP:
				(out["skips"] as Array).append(row)
			A_UNDO:
				(out["undos"] as Array).append(row)
				if String(row.get("of", "")) == String(A_GIVE):
					out["given"] = int(out["given"]) - int(row.get("diff", 0))
				else:
					out["cashed"] = int(out["cashed"]) - int(row.get("diff", 0))
			A_LANDED:
				var eff := int(row.get("change", 0))
				if not bool(row.get("sure", false)):
					out["sure"] = false
				if String(row.get("of", "")) == String(A_CASH):
					out["gain"] = int(out["gain"]) + eff
					if eff > 0 and bool(row.get("sure", false)) and not bool(out["dry"]):
						out["discovered"] = true
				else:
					out["loss"] = int(out["loss"]) + eff
	return out
#endregion

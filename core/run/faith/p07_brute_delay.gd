## P07-L2-04: the brute's held rage, the pure rules (no battle, no save, no UI).
##
## In a fight, the first batch of rage that really comes from taking damage and is at least [constant MIN_GAIN] stacks
## (N stacks, the rage's own duration T) is split: floor(N / 2) is held, the rest stays in the batch with its own clock.
## The held part comes in T / 2 after the gain (on the rage's own beat) and lasts T from then. Every other batch keeps
## its own clock. The gain counts once: the held part coming in takes no damage again, adds nothing toward
## "blood for blood", writes no new gain line, is not refreshed and does not linger.
##
## Closed (the fight runs as without the trial; one line says why) when the rage's clock is changed by a card
## (refresh on every hit) or rage comes again when a batch ends (linger). With no per-stack damage source the stacks are
## still shown, but no damage change is claimed.
##
## In battle: [P07BruteDelayEffect] (two rules put around the rage rule, [method attach]).
class_name P07BruteDelay
extends RefCounted

const KEY := "p07_brute_delay"
## The smallest batch that is split
const MIN_GAIN := 2

#region reasons
## Why the trial is closed for a fight
const R_OK := &""
const R_NO_RAGE := &"no_rage"         # no rage rule on this side
const R_NO_TIME := &"no_duration"     # the rage does not last
const R_REFRESH := &"refresh"         # every hit restarts every batch's clock
const R_LINGER := &"linger"           # a batch that ends gives rage again
const R_CAP := &"capped"              # an old capped rage: a held part could be lost to the cap

## Why a new batch is not the one held
const G_ONE := "one_stack"            # fewer than two stacks
const G_HATE := "uncapped"            # the uncapped +1 (spite)
const G_TAKEN := "taken"              # the fight's batch is already held

## Why a held part never came in / was not cashed
const L_DEAD := "dead"
const L_END := "fight_end"

## Per-stack sources that change a hit
const S_DAMAGE := "damage"            # more damage per stack (Hot Temper, Sunder's damage part)
const S_ARMOR := "armor"              # more against armour per stack (Sunder)
#endregion


#region the rage rule
## The rage on [param who]: {rt, effect} (empty = none)
static func rage_of(who: CombatantRuntime) -> Dictionary:
	if who == null:
		return {}
	for r in who.rules:
		var rt := r as RuleRuntime
		var fx := rage_effect(rt.rule)
		if fx != null:
			return {"rt": rt, "effect": fx}
	return {}


## The rage effect inside [param rule] (null = not the rage rule)
static func rage_effect(rule: AbilityRule) -> BruteRage:
	if rule != null:
		for fx in rule.effects:
			if fx is BruteRage:
				return fx as BruteRage
	return null


## Where the rage rule is in [param rules] (-1 = none)
static func rage_index(rules: Array[AbilityRule]) -> int:
	for i in rules.size():
		if rage_effect(rules[i]) != null:
			return i
	return -1


## Put the trial around the rage rule in [param rules]: one rule right before it (it looks at the batches before the rage
## hears a damage), one right after (it acts). Returns false (nothing changed) when there is no rage rule
static func attach(rules: Array[AbilityRule]) -> bool:
	var at := rage_index(rules)
	if at < 0:
		return false
	var pair := P07BruteDelayEffect.rules_for()
	rules.insert(at + 1, pair[1])
	rules.insert(at, pair[0])
	return true


## Why the trial cannot run with [param rage] ([constant R_OK] = it can)
static func refusal(rage: BruteRage) -> StringName:
	if rage == null:
		return R_NO_RAGE
	if rage.duration_sec <= 0.0:
		return R_NO_TIME
	if rage.refresh_on_hit:
		return R_REFRESH
	if rage.linger_percent > 0.0:
		return R_LINGER
	if rage.cap > 0:
		return R_CAP
	return R_OK


## The per-stack sources [param rage] has that change a hit ([constant S_DAMAGE], [constant S_ARMOR]; empty = only
## the stacks can be shown)
static func sources_of(rage: BruteRage) -> Array[String]:
	var out: Array[String] = []
	if rage == null:
		return out
	if rage.damage_per > 0.0:
		out.append(S_DAMAGE)
	if rage.armor_per > 0.0:
		out.append(S_ARMOR)
	return out
#endregion


#region the two parts
## The split of a batch of [param n]: {now, later} (later = floor(n / 2); nothing held below [constant MIN_GAIN])
static func split(n: int) -> Dictionary:
	if n < MIN_GAIN:
		return {"now": maxi(0, n), "later": 0}
	@warning_ignore("integer_division")
	var later := n / 2
	return {"now": n - later, "later": later}


## When a held part of a gain at [param t0] comes in, and when it ends ([param dur] = the rage's duration; fixed point)
static func times_of(t0: int, dur: int) -> Dictionary:
	@warning_ignore("integer_division")
	var due := t0 + dur / 2
	return {"t0": t0, "now_end": t0 + dur, "due": due, "end": due + dur}


## Stacks at [param t] of gains [param gains] ([[t0, n], ...] fixed point) lasting [param dur] each, without the trial
## ([param held] false) or with the first gain of at least two held. A plain model: a batch counts from its gain to
## just before its end (the fight's own beat is not modelled here)
static func stacks_at(gains: Array, dur: int, t: int, held: bool) -> int:
	var out := 0
	var done := false
	for g in gains:
		var t0 := int(g[0])
		var n := int(g[1])
		if held and not done and n >= MIN_GAIN:
			done = true
			var parts := split(n)
			var w := times_of(t0, dur)
			if t >= t0 and t < int(w["now_end"]):
				out += int(parts["now"])
			if t >= int(w["due"]) and t < int(w["end"]):
				out += int(parts["later"])
			continue
		if t >= t0 and t < t0 + dur:
			out += n
	return out


## The stacks a hit would have had without the trial, from what it has now: [param active] = stacks now,
## [param later] = the held part, [param now_alive] = the split batch still runs, [param held_alive] = the held part is
## in and still runs
static func plain_stacks(active: int, later: int, now_alive: bool, held_alive: bool) -> int:
	return maxi(0, active + (later if now_alive else 0) - (later if held_alive else 0))
#endregion


#region reading a fight
## The trial's lines of a fight log ([constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant KEY]):
## [{t, act, ...}]
static func lines_of(events: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		var ev := e as BattleEvent
		if ev == null or ev.name != BattleEvent.EFFECT_RESOLVED or String(ev.payload.get("effect", "")) != KEY:
			continue
		var row := ev.payload.duplicate()
		row["t"] = ev.time
		out.append(row)
	return out


## The rage's own gain lines of side [param side] ([constant BattleEvent.EFFECT_RESOLVED], key "brute_strike"):
## [[t, n], ...]
static func gains_of(events: Array, side: int) -> Array:
	var out: Array = []
	for e in events:
		var ev := e as BattleEvent
		if ev == null or ev.name != BattleEvent.EFFECT_RESOLVED or ev.side != side:
			continue
		if String(ev.payload.get("effect", "")) == String(SkillMomentum.MECHANIC) and String(ev.payload.get("key", "")) == "brute_strike":
			out.append([ev.time, int(ev.payload.get("count", 0))])
	return out


## The sum of a fight: {open, closed, split, entered, lapse, hits, found, gave, got}: gave / got = damage a hit lost /
## gained to the trial (fixed point, before defence), found = the first hit after the plain end that the held part really
## changed (empty = none)
static func account(lines: Array) -> Dictionary:
	var out := {"open": {}, "closed": {}, "split": {}, "entered": {}, "lapse": {}, "hits": [], "found": {}, "gave": 0, "got": 0, "skips": []}
	for l in lines:
		var row := l as Dictionary
		match String(row.get("act", "")):
			P07BruteDelayEffect.A_OPEN:
				out["open"] = row
			P07BruteDelayEffect.A_CLOSED:
				out["closed"] = row
			P07BruteDelayEffect.A_SPLIT:
				out["split"] = row
			P07BruteDelayEffect.A_SKIP:
				(out["skips"] as Array).append(row)
			P07BruteDelayEffect.A_ENTER:
				out["entered"] = row
			P07BruteDelayEffect.A_LAPSE:
				out["lapse"] = row
			P07BruteDelayEffect.A_HIT:
				(out["hits"] as Array).append(row)
				var d := int(row.get("delta", 0))
				if d < 0:
					out["gave"] = int(out["gave"]) - d
				else:
					out["got"] = int(out["got"]) + d
			P07BruteDelayEffect.A_FOUND:
				if (out["found"] as Dictionary).is_empty():
					out["found"] = row
	return out
#endregion

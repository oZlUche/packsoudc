## P07-T02 sun trial ("把白昼的增量留到夜里"): an optional goal on top of the L2-02 carry-the-light practice. The player
## looks at both weapons' strike times and where day turns to night, picks the weapon that takes the light at night and
## how long the fight goes, and only after pressing it sees what happened: the same start twice, the original path (no
## trial) and the carry, each with the day's first hit and the picked weapon's night hit as the target really took them,
## what the day gave up, what the night really added and the net over the fight. The goal is met when the picked weapon
## really dealt more at night than the same hit on the original path (a landed cash with a sure, positive change), read
## from the fight's own trial lines; never from the keys pressed, a fixed answer, total damage or who won.
##
## Every sample is a real [BattleSim] fight with the sun god's real core rule and [P07SunCarryEffect] (the L2-02 samples
## of the "pair" group; p_a1 borrows two weapons' numbers onto copies). Nothing here writes a run, a save, a discovery
## or a reward; items take the practice's uids and the game's counter is put back; the global random stream is not used.
class_name P07TrialSun
extends RefCounted

const KEYS: Array[String] = ["a", "b"]

#region samples (the L2-02 pair group)
const S_A1 := "p_a1"          # borrowed numbers 40 / 2 s and 80 / 7 s, nothing reduces them
const S_EVEN := "p_even"      # the real pendulum blade and meteor maul, nothing reduces them
const S_BLOCK := "p_block"    # a flat block 38 all fight
const S_GUARD := "p_guard"    # a shield whose block grows at night
const S_SHORT := "p_short"    # falls by day (170 Health)
## One weapon whose stamina runs dry: it gives by day and never strikes at night (the single group's drained sample)
const S_DRAINED := "s_drained"
const SAMPLES: Array[String] = [S_A1, S_EVEN, S_BLOCK, S_GUARD, S_SHORT, S_DRAINED]
#endregion

#region lengths
const L_DAY := "day"          # ends inside the first day
const L_NIGHT := "night"      # one day and one night
const L_LONG := "long"        # two days and two nights
const LENGTHS: Array[String] = [L_DAY, L_NIGHT, L_LONG]
const SECONDS := {L_DAY: 5.0, L_NIGHT: 12.0, L_LONG: 24.0}
#endregion

#region gaps (why the goal was not met, the most basic first)
const G_CLOSED := "closed"            # the trial is off this fight (see the reason)
const G_NO_NIGHT := "no_night"        # the fight ended before the night came
const G_NOT_GIVEN := "not_given"      # no day hit gave anything up
const G_NOT_TAKEN := "not_taken"      # given, but the picked weapon did not strike in that night: never received
const G_BLOCKED := "blocked"          # received, but the guard took all of it: the target lost the same
const G_OVERKILL := "overkill"        # received, but the foe fell from that hit anyway: nothing more to take
const G_UNSURE := "unsure"            # received, but the change can not be checked
#endregion

const HINT_MAX := 2


## The weapons of [param sample] ("a", and "b" for two)
static func keys_of(sample: String) -> Array[String]:
	return P07SunCarryPractice.keys_of(sample)


static func run_seconds(length: String) -> float:
	return float(SECONDS.get(length, SECONDS[L_LONG]))


## The sun rule's day and night (fixed-point starts of phases 0..3 and their lengths)
static func phases() -> Array:
	var sun := P07SunCarryPractice.sun_effect(P07SunCarryPractice.sun_rule())
	var out: Array = []
	for i in 4:
		out.append({"index": i, "day": i % 2 == 0, "from": P07SunCarry.phase_start(sun, i), "to": P07SunCarry.phase_start(sun, i + 1)})
	return out


## When the first night starts (fixed point)
static func night_start() -> int:
	return int((phases()[1] as Dictionary)["from"])


## Weapon [param key] of [param sample]: {damage, cooldown} (seconds, the numbers the fight uses)
static func weapon(sample: String, key: String) -> Dictionary:
	var d := P07SunCarryPractice.weapon_def(sample, key)
	var cd := 0.0
	for r in d.combat.rules:
		if (r as AbilityRule).cadence is CooldownCadence:
			cd = ((r as AbilityRule).cadence as CooldownCadence).seconds
			break
	return {"damage": float(d.combat.base_stats.get("damage", 0.0)), "cooldown": cd, "def": d}


## The foe of [param sample]: {hp, block, shield, veil}
static func foe(sample: String) -> Dictionary:
	var row: Dictionary = P07SunCarryPractice.SCENES.get(sample, {})
	return {"hp": float(row.get("hp", 5000.0)), "block": float(row.get("block", 0.0)), "shield": bool(row.get("shield", false)), "veil": float(row.get("veil", 0.0))}


## Each weapon's strike times on the original path over the long fight (fixed point) — the visible schedule the player
## reads before choosing; the trial never changes when anything strikes
static func timeline(sample: String) -> Dictionary:
	var r := run(sample, "a", P07SunCarryPractice.MODE_BASE, L_LONG)
	var out := {}
	for k in keys_of(sample):
		out[k] = []
	for f in r["fires"]:
		(out[String((f as Array)[1])] as Array).append(int((f as Array)[0]))
	out["end"] = int(r["end"])
	out["dead_at"] = int(r["dead_at"])
	return out


## One fight of [param sample] lasting [param length], with pick [param recv] in [param mode] (MODE_BASE / MODE_CARRY):
## the shape of [method P07SunCarryPractice.run]
static func run(sample: String, recv: String, mode: String, length: String) -> Dictionary:
	var mine := P07SunCarryPractice.me(sample, recv, mode)
	var rng := RandomNumberGenerator.new()
	rng.seed = P07SunCarryPractice.SEED
	var res := BattleSim.run(mine["spec"] as CombatantSpec, P07SunCarryPractice.foe_spec(sample), rng, run_seconds(length))
	var uids: Dictionary = mine["uids"]
	var keys := {}
	for k in uids:
		keys[int(uids[k])] = String(k)
	var out := {"sample": sample, "recv": recv, "mode": mode, "length": length, "uids": uids, "end": res.duration, "winner": res.winner, "dead_at": -1,
		"fires": [], "hits": [], "dealt": 0}
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.ITEM_FIRED:
				if e.side == 0 and keys.has(e.get_int(&"uid")):
					(out["fires"] as Array).append([e.time, keys[e.get_int(&"uid")]])
			BattleEvent.DAMAGE:
				if e.side == 1 and e.get_int(&"source_side", -1) == 0 and keys.has(e.get_int(&"uid")) and not e.get_bool(&"pure"):
					var landed := e.get_int(&"absorbed") + e.get_int(&"amount")
					(out["hits"] as Array).append({"t": e.time, "key": keys[e.get_int(&"uid")], "raw": e.get_int(&"raw"), "landed": landed,
						"cancelled": e.get_bool(&"cancelled")})
					out["dealt"] = int(out["dealt"]) + landed
			BattleEvent.DIED:
				if e.side == 1 and int(out["dead_at"]) < 0:
					out["dead_at"] = e.time
	out["lines"] = P07SunCarry.lines_of(res.log)
	out["account"] = P07SunCarry.account(out["lines"])
	out["sig"] = P07SunCarryPractice._sig(res.log)
	return out


## The first hit of weapon [param key] at time [param t] in a run ({} = none)
static func hit_at(r: Dictionary, t: int, key: String) -> Dictionary:
	return P07SunCarryPractice.hit_at(r, t, key)


#region attempt
## The player's choice put to the test: the original path and the carry on the same start. {sample, recv, length,
## base, carry, account (the carry's), day {t, key, base, carry} (the first give: what that hit landed each way),
## night {t, key, base, carry, change, sure, final, final_other} (the picked weapon's cash), passes [{t, key}] (other
## weapons that struck in that night first and left it), lost (day, negative), gained (night), net, met, gaps}
static func attempt(sample: String, recv: String, length: String) -> Dictionary:
	var base := run(sample, recv, P07SunCarryPractice.MODE_BASE, length)
	var carry := run(sample, recv, P07SunCarryPractice.MODE_CARRY, length)
	var acc: Dictionary = carry["account"]
	var out := {"sample": sample, "recv": recv, "length": length, "base": base, "carry": carry, "account": acc, "day": {}, "night": {}, "nights": [], "passes": [],
		"lost": int(acc["loss"]), "gained": int(acc["gain"]), "net": int(acc["loss"]) + int(acc["gain"])}
	var gives: Array = acc["gives"]
	if not gives.is_empty():
		var g := gives[0] as Dictionary
		var k := P07SunCarryPractice.key_of(carry, int(g["uid"]))
		out["day"] = {"t": int(g["t"]), "key": k, "base": int(hit_at(base, int(g["t"]), k).get("landed", 0)),
			"carry": int(hit_at(carry, int(g["t"]), k).get("landed", 0)), "diff": int(g["diff"])}
	var nights := nights_of(carry, base)
	out["nights"] = nights
	for n in nights:
		if int((n as Dictionary)["change"]) > 0 and bool((n as Dictionary)["sure"]):
			out["night"] = n
			break
	if (out["night"] as Dictionary).is_empty() and not nights.is_empty():
		out["night"] = nights[0]
	for p in acc["passes"]:
		(out["passes"] as Array).append({"t": int((p as Dictionary)["t"]), "key": P07SunCarryPractice.key_of(carry, int((p as Dictionary)["uid"]))})
	out["met"] = met(out)
	out["gaps"] = [] if bool(out["met"]) else gaps(out)
	return out


## Each night cash of the carry run with what it did to the target (the landed line right after it) and the same hit on
## the original path: [{t, key, base, carry, diff, change, sure, final, final_other}], by time
static func nights_of(carry: Dictionary, base: Dictionary) -> Array:
	var out: Array = []
	var open := -1
	for raw in carry["lines"]:
		var row := raw as Dictionary
		match StringName(String(row.get("act", ""))):
			P07SunCarry.A_CASH:
				var k := P07SunCarryPractice.key_of(carry, int(row["uid"]))
				out.append({"t": int(row["t"]), "key": k, "base": int(hit_at(base, int(row["t"]), k).get("landed", 0)),
					"carry": int(hit_at(carry, int(row["t"]), k).get("landed", 0)), "diff": int(row["diff"]), "change": 0, "sure": false, "final": 0,
					"final_other": 0})
				open = out.size() - 1
			P07SunCarry.A_UNDO:
				if String(row.get("of", "")) == String(P07SunCarry.A_CASH) and open >= 0:
					out.remove_at(open)
					open = -1
			P07SunCarry.A_LANDED:
				if String(row.get("of", "")) == String(P07SunCarry.A_CASH) and open >= 0:
					var n := out[open] as Dictionary
					n["change"] = int(row.get("change", 0))
					n["sure"] = bool(row.get("sure", false))
					n["final"] = int(row.get("final", 0))
					n["final_other"] = int(row.get("final_other", 0))
					open = -1
	return out


## The goal: the picked weapon took the light at night and the target really lost more for it (sure)
static func met(a: Dictionary) -> bool:
	for raw in a.get("nights", []):
		var n := raw as Dictionary
		if String(n["key"]) == String(a["recv"]) and int(n["change"]) > 0 and bool(n["sure"]):
			return true
	return false


## Why an attempt missed the goal (G_*), the most basic first
static func gaps(a: Dictionary) -> Array:
	var acc: Dictionary = a["account"]
	var carry: Dictionary = a["carry"]
	if String(acc["closed"]) != "":
		return [G_CLOSED]
	var stop := int(carry["dead_at"]) if int(carry["dead_at"]) >= 0 else int(carry["end"])
	if stop < night_start():
		return [G_NO_NIGHT]
	if (acc["gives"] as Array).is_empty():
		return [G_NOT_GIVEN]
	var n: Dictionary = a["night"]
	if n.is_empty():
		return [G_NOT_TAKEN]
	if not bool(n["sure"]):
		return [G_UNSURE]
	if int(n["change"]) <= 0:
		return [G_OVERKILL] if int(n["final"]) > int(n["final_other"]) else [G_BLOCKED]
	return []
#endregion


#region hints
## The hint at [param level] for a missed attempt (1 = who can still strike once night falls; 2 = whether the picked hit
## gets through the guard and what can be changed): [{key, ...}] for the caller to word. Never picks for the player
static func hint(a: Dictionary, level: int) -> Array:
	var out: Array = []
	if a.is_empty() or bool(a.get("met", false)) or level <= 0:
		return out
	var carry: Dictionary = a["carry"]
	var from := night_start()
	var to := int((phases()[2] as Dictionary)["from"])
	var stop := int(carry["dead_at"]) if int(carry["dead_at"]) >= 0 else int(carry["end"])
	if level == 1:
		out.append({"key": "night_at", "t": from})
		if stop < from:
			out.append({"key": "ends_before", "t": stop})
			return out
		for k in keys_of(String(a["sample"])):
			var first := -1
			for f in carry["fires"]:
				var t := int((f as Array)[0])
				if String((f as Array)[1]) == k and t >= from and t < to and t <= stop:
					first = t
					break
			out.append({"key": "strikes" if first >= 0 else "no_strike", "weapon": k, "t": first, "picked": k == String(a["recv"])})
		return out
	var gs: Array = a.get("gaps", [])
	if G_NO_NIGHT in gs:
		out.append({"key": "change_length"})
	elif G_NOT_TAKEN in gs or G_NOT_GIVEN in gs:
		out.append({"key": "change_receiver"})
		out.append({"key": "change_length"})
	elif G_BLOCKED in gs:
		var n: Dictionary = a["night"]
		out.append({"key": "guard", "diff": int(n["diff"]), "final": int(n["final"]), "base": int(n["base"])})
		out.append({"key": "change_receiver"})
	elif G_OVERKILL in gs:
		out.append({"key": "overkill"})
		out.append({"key": "change_sample"})
	else:
		out.append({"key": "change_sample"})
	return out
#endregion


## A read-only example: the borrowed sample, the heavy weapon takes it, one day and one night
static func example() -> Dictionary:
	return attempt(S_A1, "b", L_NIGHT)

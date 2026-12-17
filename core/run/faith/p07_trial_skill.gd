## P07-T05 skill trial ("在耐力刚好时让手"): an optional goal on top of the L2-06 yield practice. The player looks at a
## sample's weapons (stamina cost, first ready time), picks two, which of them goes first and how much stamina the fight
## starts with, and only after pressing it sees what happened: the same start run twice by [P07SkillYieldPractice], the
## plain fight and the fight where the first gives way to the second ([P07SkillYield] on the pair, the first as the
## yielder). The goal is met when, at the instant judged, the plain fight has the second miss its turn for want of
## stamina and break the combo, while the chosen fight has the first let its turn go (its normal cooldown, nothing paid,
## no fire) and the second pay its own cost and fire on its own turn, the combo unbroken there and no more fires at that
## instant than the plain fight had. It is judged from the two fights' own turns (the scheduler's raw times), the combo
## ledger and the yield's own lines, never from the keys pressed, a fixed answer, damage or who won.
##
## The instant judged: where the chosen fight gave way; else the first instant both were due and it did not (the yield's
## pass line, with its reason); else the first instant both took their own turn in the plain fight; else none (they were
## never due together: the scheduler's own times say so even where the screen, to the hundredth, shows the same).
##
## Nothing here writes a run, a save, a discovery or a reward; items take the practice's uids and the game's counter is
## put back; the global random stream is not used.
class_name P07TrialSkill
extends RefCounted

#region samples
## Three weapons ready at 1 s; you carry the two you pick (the practice's 5-stamina sample)
const S_RACK := "rack"
## The same, but the sword is ready one scheduler step later, at 1.0001 s (the practice's step sample)
const S_LATE := "late"
## All three carried: the one you do not pick is due at the same instant too (the practice's third-item sample)
const S_CROWD := "crowd"
## Stamina comes back 5 a second and the fight lasts 2.5 s: due together at 1 s and again at 2 s (the practice's
## second-instant sample)
const S_AGAIN := "again"
const A1_SAMPLES: Array[String] = [S_RACK]
const A2_SAMPLES: Array[String] = [S_LATE, S_CROWD, S_AGAIN]
const SAMPLES: Array[String] = [S_RACK, S_LATE, S_CROWD, S_AGAIN]
## The practice sample each one is run on ([constant P07SkillYieldPractice.SCENES])
const SCENE := {S_RACK: "a1_five", S_LATE: "a2_step", S_CROWD: "a2_third", S_AGAIN: "a2_second"}
## The weapons on offer, by the practice's short names, cheapest first
const RACK: Array[String] = ["knife", "third", "sword"]
const STAMINA_MIN := 1
const STAMINA_MAX := 9
## What each sample opens with (the player changes all three)
const START := {
	S_RACK: {"first": "knife", "second": "sword", "stamina": 7},
	S_LATE: {"first": "knife", "second": "sword", "stamina": 5},
	S_CROWD: {"first": "knife", "second": "sword", "stamina": 5},
	S_AGAIN: {"first": "knife", "second": "sword", "stamina": 5},
}
#endregion

#region why the goal was not met (the most basic first)
const G_BAD_SAMPLE := "bad_sample"
const G_BAD_PICK := "bad_pick"            # a weapon not on offer
const G_SAME_PICK := "same_pick"          # the same weapon picked twice
const G_BAD_STAMINA := "bad_stamina"      # outside STAMINA_MIN..STAMINA_MAX
const G_NOT_TOGETHER := String(P07SkillYield.R_NOT_TOGETHER)   # never due at the same instant
## The yield's own reasons at an instant both were due ([constant P07SkillYield.INSTANT_REASONS]) are used as they are:
## third, zero_cost, short_yielder, short_receiver, both_afford, used
const G_CLOSED := "closed"                # the pair was closed before the fight (the reason follows)
const G_MISSED := "missed"                # gave way, but the second did not pay and fire on its own turn
const G_NOT_SHORT := "not_short"          # the plain fight did not have the second miss for stamina there
const G_KEPT := "kept"                    # the plain fight's combo was not broken there (nothing to keep)
const G_BROKE := "broke"                  # the chosen fight's combo broke there all the same
const G_EXTRA := "extra"                  # the chosen fight fired more there than the plain one
#endregion

#region hints (one level at a time)
const HINT_MAX := 2
## Level 2 names what the player can change, never the value
const V_STAMINA := "stamina"
const V_PICK := "pick"
const V_SAMPLE := "sample"
#endregion

const WHAT_FIRED := "fired"
const WHAT_SKIPPED := "skipped"
const WHAT_YIELD := "yield"


static func scene_of(sample: String) -> String:
	return String(SCENE.get(sample, SCENE[S_RACK]))


static func is_a2(sample: String) -> bool:
	return sample in A2_SAMPLES


## The start of [param sample] as the practice has it: {weapons: [{short, cost, ready}] (fixed point; ready = the first
## time it is due, its cooldown), regen (a second), seconds, carry_all (the one not picked is carried too)}
static func facts(sample: String) -> Dictionary:
	var row := P07SkillYieldPractice.tuned(scene_of(sample))
	var costs: Dictionary = row.get("cost", {})
	var cds: Dictionary = row.get("cd", {})
	var weapons: Array = []
	for s in RACK:
		var w: Dictionary = P07SkillYieldPractice.WEAPONS[s]
		weapons.append({"short": s, "cost": StatMath.from_float(float(costs.get(s, w["cost"]))),
			"ready": StatMath.from_float(float(cds.get(s, P07SkillYieldPractice.COOLDOWN)))})
	return {"weapons": weapons, "regen": StatMath.from_float(float(row.get("regen", 0.0))),
		"seconds": StatMath.from_float(float(row.get("seconds", P07SkillYieldPractice.SECONDS))), "carry_all": sample == S_CROWD}


## One weapon's start facts in [param f] ({} = not on offer)
static func weapon_of(f: Dictionary, short: String) -> Dictionary:
	for w in f.get("weapons", []):
		if String((w as Dictionary)["short"]) == short:
			return w
	return {}


## Why the choice cannot be run at all ("" = it can)
static func choice_why(sample: String, first: String, second: String, stamina: int) -> String:
	if not sample in SAMPLES:
		return G_BAD_SAMPLE
	if not first in RACK or not second in RACK:
		return G_BAD_PICK
	if first == second:
		return G_SAME_PICK
	if stamina < STAMINA_MIN or stamina > STAMINA_MAX:
		return G_BAD_STAMINA
	return ""


## The practice overrides for the choice: placed first then second (the scheduler's order at one instant), the first
## gives way to the second, [param stamina] to start with, no cards; in the crowd sample the one not picked is placed last
static func tune_for(sample: String, first: String, second: String, stamina: int) -> Dictionary:
	var order: Array = [first, second]
	if sample == S_CROWD:
		for s in RACK:
			if not s in order:
				order.append(s)
	return {"order": order, "yielder": first, "receiver": second, "stamina": float(stamina), "cards": {}}


#region reading a fight
## The times [param uid] took its own turn in [param run] (fired on its own, missed it, or let it go), in order
static func own_times(run: Dictionary, uid: int) -> Array[int]:
	var out: Array[int] = []
	for x in run.get("turns", []):
		if int(x[1]) == uid and _own_what(String(x[2]), String(x[3])) and not (int(x[0]) in out):
			out.append(int(x[0]))
	return out


static func _own_what(what: String, kind: String) -> bool:
	return what == WHAT_SKIPPED or what == WHAT_YIELD or (what == WHAT_FIRED and kind == String(RuleEngine.KIND_AUTO))


## The first instant both took their own turn in [param run] (-1 = never)
static func shared(run: Dictionary, a: int, b: int) -> int:
	var tb := own_times(run, b)
	for t in own_times(run, a):
		if t in tb:
			return t
	return -1


## [param uid]'s own turn among [param turns] ([method P07SkillYieldPractice.turns_full] rows): {what, kind, paid, next,
## combo} ({} = none)
static func own_turn(turns: Array, uid: int) -> Dictionary:
	for x in turns:
		if int(x[0]) == uid and _own_what(String(x[1]), String(x[2])):
			return {"what": String(x[1]), "kind": String(x[2]), "paid": int(x[3]), "next": int(x[4]), "combo": int(x[5])}
	return {}


## Fires (own and extra) among [param turns]
static func fires(turns: Array) -> int:
	var n := 0
	for x in turns:
		if String(x[1]) == WHAT_FIRED:
			n += 1
	return n


## Did [param uid] fire (in any way) among [param turns]
static func fired(turns: Array, uid: int) -> bool:
	for x in turns:
		if int(x[0]) == uid and String(x[1]) == WHAT_FIRED:
			return true
	return false


## Combo breaks at [param t]: [how many, stacks cleared]
static func breaks_at(run: Dictionary, t: int) -> Array[int]:
	var n := 0
	var cleared := 0
	for r in run.get("resets", []):
		if int(r[0]) == t:
			n += 1
			cleared += int(r[1])
	return [n, cleared]


## Damage your side dealt at [param t] ({uid: amount}, fixed point), from the fight's own lines
static func dealt_at(run: Dictionary, t: int) -> Dictionary:
	var out := {}
	for raw in run.get("log", []):
		var e := raw as BattleEvent
		if e == null or e.time != t or e.name != BattleEvent.DAMAGE or e.side != 1:
			continue
		var uid := e.get_int(&"uid")
		out[uid] = int(out.get(uid, 0)) + absi(e.get_int(&"amount"))
	return out


static func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


## The yield's line at [param t] in [param lines]: the pass or the give-way line ({} = none)
static func line_at(lines: Array, t: int) -> Dictionary:
	for raw in lines:
		var l := raw as Dictionary
		var act := String(l.get("act", ""))
		if int(l.get("t", -1)) == t and (act == P07SkillYield.A_PASS or act == P07SkillYield.A_YIELD):
			return l
	return {}


## The receiver's verdict line at [param t] (found / missed; {} = none)
static func verdict_at(lines: Array, t: int) -> Dictionary:
	for raw in lines:
		var l := raw as Dictionary
		var act := String(l.get("act", ""))
		if int(l.get("t", -1)) == t and (act == P07SkillYield.A_FOUND or act == P07SkillYield.A_MISSED):
			return l
	return {}
#endregion


#region attempt
## The player's choice put to the test on [param sample]: [param first] and [param second] (short names; the first goes
## first and gives way), [param stamina] to start with. {sample, scene, choice {first, second, stamina}, facts, ok,
## base / trial (the two fights as [method P07SkillYieldPractice.run] gives them: their own turns, combo, lines and log),
## uids {short: uid}, times {first, second: own turn times in the plain fight}, at (the instant judged, -1 = none),
## turns {base, trial} (every turn at that instant, in the scheduler's order), line (the yield's line there), verdict
## (found / missed there), changed [{short, base, trial}] (the turns that went another way), diff {left, combo, breaks,
## cleared, fires, paid, dealt: [plain, chosen]}, next {first, second: [plain, chosen]} (next ready after that instant),
## gave_up (what the first would have dealt there), short (the second missed for stamina in the plain fight), passes
## [[t, why]] (every instant both were due and it did not give way), met, why [G_* / yield reasons]}
static func attempt(sample: String, first: String, second: String, stamina: int) -> Dictionary:
	var out := {"sample": sample, "scene": scene_of(sample), "choice": {"first": first, "second": second, "stamina": stamina},
		"facts": facts(sample) if sample in SAMPLES else {}, "ok": false, "met": false, "at": -1}
	var bad := choice_why(sample, first, second, stamina)
	if bad != "":
		out["why"] = [bad]
		return out
	out["ok"] = true
	var c := P07SkillYieldPractice.play(scene_of(sample), P07SkillYieldPractice.SEED, tune_for(sample, first, second, stamina))
	var base: Dictionary = c["base"]
	var trial: Dictionary = c["yield"]
	out["base"] = base
	out["trial"] = trial
	out["uids"] = (base["uids"] as Dictionary).duplicate()
	var a := int(base["uids"][first])
	var b := int(base["uids"][second])
	out["times"] = {"first": own_times(base, a), "second": own_times(base, b)}
	var acc: Dictionary = trial["account"]
	out["passes"] = (acc["passes"] as Array).duplicate(true)
	var at := int(acc["yield_at"])
	if at < 0 and not (acc["passes"] as Array).is_empty():
		at = int(acc["passes"][0][0])
	if at < 0:
		at = shared(base, a, b)
	out["at"] = at
	if at < 0:
		out["why"] = [G_NOT_TOGETHER] if String(acc["closed"]) == "" else [G_CLOSED, String(acc["closed"])]
		return out
	var bt := P07SkillYieldPractice.turns_full(base, at)
	var tt := P07SkillYieldPractice.turns_full(trial, at)
	out["turns"] = {"base": bt, "trial": tt}
	out["line"] = line_at(trial["lines"], at)
	out["verdict"] = verdict_at(trial["lines"], at)
	var b1 := own_turn(bt, a)
	var b2 := own_turn(bt, b)
	var t1 := own_turn(tt, a)
	var t2 := own_turn(tt, b)
	var bb := breaks_at(base, at)
	var tb := breaks_at(trial, at)
	var bd := dealt_at(base, at)
	var td := dealt_at(trial, at)
	out["diff"] = {"left": [P07SkillYieldPractice.stamina_at(base, at), P07SkillYieldPractice.stamina_at(trial, at)],
		"combo": [P07SkillYieldPractice.combo_at(base, at), P07SkillYieldPractice.combo_at(trial, at)], "breaks": [bb[0], tb[0]],
		"cleared": [bb[1], tb[1]], "fires": [fires(bt), fires(tt)], "paid": [_paid(bt), _paid(tt)], "dealt": [_sum(bd), _sum(td)]}
	out["next"] = {"first": [int(b1.get("next", -1)), int(t1.get("next", -1))], "second": [int(b2.get("next", -1)), int(t2.get("next", -1))]}
	out["gave_up"] = int(bd.get(a, 0)) - int(td.get(a, 0))
	out["changed"] = changed(base, bt, tt)
	out["short"] = String(b2.get("what", "")) == WHAT_SKIPPED and String(b2.get("kind", "")) == String(BattleStats.RES_STAMINA)
	var why := _why(out, t1, t2, bb, tb, tt, a)
	out["why"] = why
	out["met"] = why.is_empty()
	return out


static func _paid(turns: Array) -> int:
	var n := 0
	for x in turns:
		n += int(x[3])
	return n


## Why the goal was not met at the instant judged (empty = met), the yield's own reason first
static func _why(out: Dictionary, t1: Dictionary, t2: Dictionary, bb: Array[int], tb: Array[int], tt: Array, a: int) -> Array:
	var line: Dictionary = out["line"]
	var act := String(line.get("act", ""))
	if act == P07SkillYield.A_PASS:
		return [String(line.get("why", ""))]
	if act != P07SkillYield.A_YIELD:
		var closed := String((out["trial"] as Dictionary)["account"]["closed"])
		return [G_CLOSED, closed] if closed != "" else [G_NOT_TOGETHER]
	var why: Array = []
	var took := String(t2.get("what", "")) == WHAT_FIRED and String(t2.get("kind", "")) == String(RuleEngine.KIND_AUTO) and int(t2.get("paid", 0)) > 0
	if String(t1.get("what", "")) != WHAT_YIELD or not took or String((out["verdict"] as Dictionary).get("act", "")) != P07SkillYield.A_FOUND:
		why.append(G_MISSED)
	if not bool(out["short"]):
		why.append(G_NOT_SHORT)
	if bb[0] <= 0:
		why.append(G_KEPT)
	if tb[0] > 0:
		why.append(G_BROKE)
	var d: Dictionary = out["diff"]
	if int(d["fires"][1]) > int(d["fires"][0]) or fired(tt, a):
		why.append(G_EXTRA)
	return why


## The turns at the instant that went another way, by weapon: [{short, base, trial}] ({} = no turn of its own there)
static func changed(base: Dictionary, bt: Array, tt: Array) -> Array:
	var out: Array = []
	var seen: Array[int] = []
	for rows in [bt, tt]:
		for x in rows:
			if not (int(x[0]) in seen):
				seen.append(int(x[0]))
	for uid in seen:
		var p := own_turn(bt, uid)
		var q := own_turn(tt, uid)
		if p == q:
			continue
		out.append({"short": short_of(base, uid), "base": p, "trial": q})
	return out


static func short_of(run: Dictionary, uid: int) -> String:
	var uids: Dictionary = run.get("uids", {})
	for k in uids:
		if int(uids[k]) == uid:
			return String(k)
	return ""
#endregion


#region hints
## The hint at [param level] for a missed attempt [param a] (1 = the key condition, 2 = the single taker and what can be
## changed): a list of {key, ...} for the caller to word. Level 1 says whether the two can pay together at the instant
## (or, where they never were due together, the scheduler's own times; where a third was due, which one); level 2 says
## whether the second can pay alone (and the first, when it cannot) and names what can be changed, never the value
static func hint(a: Dictionary, level: int) -> Array:
	var out: Array = []
	if a.is_empty() or not bool(a.get("ok", false)) or bool(a.get("met", false)) or level <= 0:
		return out
	var why: Array = a.get("why", [])
	var g := String(why[0]) if not why.is_empty() else ""
	var line: Dictionary = a.get("line", {})
	var choice: Dictionary = a["choice"]
	if level == 1:
		match g:
			G_NOT_TOGETHER:
				out.append({"key": "times", "first": _first_of(a["times"]["first"]), "second": _first_of(a["times"]["second"])})
			String(P07SkillYield.R_THIRD):
				out.append({"key": "third", "others": others_at(a)})
			_:
				if line.has("have"):
					var need := int(line["ny"]) + int(line["nr"])
					out.append({"key": "together", "have": int(line["have"]), "ny": int(line["ny"]), "nr": int(line["nr"]),
						"ok": int(line["have"]) >= need})
				else:
					out.append({"key": "no_line"})
		return out
	match g:
		G_NOT_TOGETHER:
			out.append({"key": "vary", "what": V_PICK})
			return out
		String(P07SkillYield.R_THIRD):
			out.append({"key": "vary", "what": V_SAMPLE})
			return out
	if line.has("have"):
		var have := int(line["have"])
		out.append({"key": "taker", "short": String(choice["second"]), "have": have, "need": int(line["nr"]), "ok": have >= int(line["nr"])})
		if have < int(line["ny"]):
			out.append({"key": "first", "short": String(choice["first"]), "have": have, "need": int(line["ny"]), "ok": false})
		out.append({"key": "vary", "what": V_STAMINA})
	else:
		out.append({"key": "vary", "what": V_SAMPLE})
	return out


static func _first_of(times: Array) -> int:
	return int(times[0]) if not times.is_empty() else -1


## The weapons other than the pick that took their own turn at the instant judged (short names)
static func others_at(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var choice: Dictionary = a["choice"]
	var base: Dictionary = a.get("base", {})
	for x in (a.get("turns", {}) as Dictionary).get("base", []):
		var s := short_of(base, int(x[0]))
		if s != String(choice["first"]) and s != String(choice["second"]) and _own_what(String(x[1]), String(x[2])) and not (s in out):
			out.append(s)
	return out
#endregion


#region time
## Seconds to the hundredth (1.9708 → 1.97), but to the scheduler's own step where the hundredth would make it look like
## another time of [param among] that is not the same instant (1.0 and 1.0001 → 1.0000 and 1.0001)
static func secs(fp: int, among: Array = []) -> String:
	var short := "%.2f" % StatMath.to_float(fp)
	for o in among:
		if int(o) != fp and "%.2f" % StatMath.to_float(int(o)) == short:
			return "%.4f" % StatMath.to_float(fp)
	return short
#endregion


## A read-only example: the rack, the knife first and giving way to the sword, 5 stamina
static func example() -> Dictionary:
	return attempt(S_RACK, "knife", "sword", 5)

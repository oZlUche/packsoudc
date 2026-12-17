## P07-T15: a free practice "get there light, carry enough" for Brutus (practice only).
##
## A constructed road start → A → B → C → D ([P07TrialBrutusRoad]): each step costs 1, A, B and C are different
## normal nodes reached first by walking, D is the end, where the fight is started by the player after arriving.
## Brutus holds 03P1 以身护货 and 03P2 轻装赶路, nothing counted, stored or cashed; capacity 64, 31 on his body. One
## good of 21 lies at C and one at D; at most one is taken on the whole road, after arriving and before the next act.
##
## The goal: walk the four steps in at most 3 time and have at least 16 opening shield from the load when the fight
## starts. The bill (departure weight first, then the arrival, then a pickup), the count, the store and the shield are
## the L2-10 ones ([P07BrutusLoad]); the trial keeps the player's acts and replays them on a fresh road, so an undo,
## a retry, a sample switch or a reopen is the same replay. Before the end is reached and the fight confirmed, all is
## a preview.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was (no
## time, gold, good or store is spent). A quote ([method quote]) never moves anything either.
class_name P07TrialBrutus
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const ROAD := preload("res://core/run/faith/p07_trial_brutus_road.gd")

const SHIELD := 16
const GOAL_STEPS := 4

#region refusals ("" = done)
const W_OK := ""
const W_FOUGHT := "fought"           # the fight is started: nothing more moves
const W_ONE_ONLY := "one_only"       # one good is carried already: at most one on the whole road
const W_NOT_END := "not_end"         # the fight starts only at D
const W_NO_ACT := "no_act"           # nothing to undo
const W_HINTS := "hints"             # both hints shown
const W_NO_DASH := "no_dash"         # 03S2 is not held
const W_NOT_ARMED := "not_armed"     # nothing to cancel
const W_ARMED := "armed"             # 03S2 is armed already
#endregion

#region gaps and states
const G_END := "end"                 # D is not reached
const G_TIME := "time"               # more than the time allowed
const G_SHIELD := "shield"           # less than 16 opening shield
const ST_NONE := "none"              # nothing done yet
const ST_PREVIEW := "preview"        # moving, the fight is not started: a preview only
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
#endregion

## The original way (「原样」) of each sample: walk to C, take the good there, walk on to D, start the fight
const ORIGINAL: Array = [["step", 1], ["step", 2], ["step", 3], ["pick", "c_crate"], ["step", 4], ["fight"]]


#region the trial
static func fresh(sample := ROAD.S_ROAD) -> Dictionary:
	return {"sample": sample if ROAD.SAMPLES.has(sample) else ROAD.S_ROAD, "acts": [], "dash": false, "hint": 0,
		"goal": false}


## Replay [param acts] on a fresh road: {p, rows, why} ([code]why[/code] = the first refusal, "" = all done)
static func play(sample: String, acts: Array) -> Dictionary:
	var p := ROAD.make(sample)
	var rows: Array = []
	var why := W_OK
	for a in acts:
		var r := _do(p, a, rows)
		if r != W_OK:
			why = r
			break
	return {"p": p, "rows": rows, "why": why}


static func copy_of(t: Dictionary) -> P07TrialBrutusRoad:
	return play(String(t["sample"]), t["acts"])["p"]


static func _fought(rows: Array) -> bool:
	for row in rows:
		if String(row["act"]) == "fight":
			return true
	return false


## One act on [param p]; on success a row is added to [param rows]
static func _do(p: P07TrialBrutusRoad, a: Array, rows: Array) -> String:
	if _fought(rows):
		return W_FOUGHT
	match String(a[0]):
		"step":
			var dash := a.size() > 2 and bool(a[2])
			var gold0 := p.gold()
			var stored0 := int(p.p2()["stored"])
			var w := p.weight()
			var b := p.step_to(int(a[1]), {"s2": dash})
			if not bool(b.get("made", false)):
				return String(b["why"]) if String(b["why"]) != "" else "no_road"
			rows.append({"act": "step", "from": int(p.travel().history[p.travel().history.size() - 2]),
				"to": int(a[1]), "kind": String(b["kind"]), "weight": w, "light": bool(b["light"]),
				"base": int(b["base"]), "extra": int(b["extra"]), "old": int(b["old"]), "time": int(b["time"]),
				"fee": int(b["fee"]), "dash": dash, "s2_cut": int(b["s2"]["cut"]), "p2": String(b["p2"]["why"]),
				"cut": int(b["p2"]["cut"]), "count": String(b["counted"]), "stored0": stored0,
				"stored": int(b["stored"]), "counted": int(p.p2()["count"]), "gold0": gold0, "gold": p.gold(),
				"clock": p.clock(), "at": p.here()})
		"pick":
			for row in rows:
				if String(row["act"]) == "pick":
					return W_ONE_ONLY
			var key := String(a[1])
			var why := p.pick(key)
			if why != "":
				return why
			rows.append({"act": "pick", "key": key, "at": p.here(), "weight": p.weight(), "good": p.good_weight(key),
				"clock": p.clock()})
		"fight":
			if p.here() != ROAD.END:
				return W_NOT_END
			p._fight(p.here())
			var f: Dictionary = (p.record["fights"] as Array).back()
			rows.append({"act": "fight", "at": p.here(), "weight": int(f["weight"]), "tier": int(f["tier"]),
				"shield": int(f["shield"]), "clock": p.clock()})
		_:
			return "bad"
	return W_OK


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": null}


static func _try(t: Dictionary, a: Array, extra := {}) -> Dictionary:
	var acts: Array = (t["acts"] as Array).duplicate(true)
	acts.append(a)
	var out := play(String(t["sample"]), acts)
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	n["acts"] = acts
	n.merge(extra, true)
	return _ok(n, (out["rows"] as Array).back())


## The bill a step to [param to] would get now (03S2 when armed); nothing moves
static func quote(t: Dictionary, to: int) -> Dictionary:
	var out := play(String(t["sample"]), t["acts"])
	if _fought(out["rows"]):
		return {"why": W_FOUGHT, "time": 0, "fee": 0}
	var p: P07TrialBrutusRoad = out["p"]
	return p.look(to, {"s2": bool(t["dash"])})


## Walk to [param to] (a neighbour). 03S2 is used when armed; it is disarmed after the step either way.
static func step(t: Dictionary, to: int) -> Dictionary:
	return _try(t, ["step", to, bool(t["dash"])], {"dash": false})


## Take the good lying here (at most one on the whole road)
static func pick(t: Dictionary, key: String) -> Dictionary:
	return _try(t, ["pick", key])


## Start the fight at D: the opening shield is read at this weight
static func fight(t: Dictionary) -> Dictionary:
	return _try(t, ["fight"])


## Arm 03S2 for the next step (paid only when that step is made); [method disarm] cancels for free
static func arm(t: Dictionary) -> Dictionary:
	if bool(t["dash"]):
		return _no(t, W_ARMED)
	var p := copy_of(t)
	if _fought(play(String(t["sample"]), t["acts"])["rows"]):
		return _no(t, W_FOUGHT)
	if not p.holds("03S2"):
		return _no(t, W_NO_DASH)
	var n := t.duplicate(true)
	n["dash"] = true
	return _ok(n)


static func disarm(t: Dictionary) -> Dictionary:
	if not bool(t["dash"]):
		return _no(t, W_NOT_ARMED)
	var n := t.duplicate(true)
	n["dash"] = false
	return _ok(n)


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	n["dash"] = false
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(String(t["sample"]))
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func switch_sample(t: Dictionary, sample: String) -> Dictionary:
	if not ROAD.SAMPLES.has(sample):
		return _no(t, "bad")
	var n := fresh(sample)
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func show_goal(t: Dictionary, on: bool = true) -> Dictionary:
	var n := t.duplicate(true)
	n["goal"] = on
	return _ok(n)


static func hint(t: Dictionary) -> Dictionary:
	if int(t["hint"]) >= 2:
		return _no(t, W_HINTS)
	var n := t.duplicate(true)
	n["hint"] = int(t["hint"]) + 1
	return _ok(n, hints(n))
#endregion


#region reading
## The time, shield and weight of a finished replay
static func sum_of(out: Dictionary) -> Dictionary:
	var p: P07TrialBrutusRoad = out["p"]
	var rows: Array = out["rows"]
	var shield := -1
	var fweight := -1
	var steps := 0
	for row in rows:
		if String(row["act"]) == "fight":
			shield = int(row["shield"])
			fweight = int(row["weight"])
		elif String(row["act"]) == "step":
			steps += 1
	return {"time": p.clock(), "shield": shield, "fight_weight": fweight, "steps": steps, "at": p.here(),
		"weight": p.weight(), "preview": R.shield_of(p.weight(), p.cap()) if p.holds("03P1") else 0,
		"stored": int(p.p2()["stored"]), "counted": int(p.p2()["count"]), "cashed": p.cashed(), "gold": p.gold()}


## The original way on the same sample
static func original(sample: String) -> Dictionary:
	var out := play(sample, ORIGINAL)
	var s := sum_of(out)
	s["rows"] = out["rows"]
	return s


static func result(t: Dictionary) -> Dictionary:
	var out := play(String(t["sample"]), t["acts"])
	var p: P07TrialBrutusRoad = out["p"]
	var s := sum_of(out)
	var fought := _fought(out["rows"])
	var gaps: Array[String] = []
	if p.here() != ROAD.END:
		gaps.append(G_END)
	if p.clock() > p.limit():
		gaps.append(G_TIME)
	if (int(s["shield"]) if fought else int(s["preview"])) < SHIELD:
		gaps.append(G_SHIELD)
	var state := ST_NONE
	if fought:
		state = ST_MET if gaps.is_empty() else ST_NOT_YET
	elif not (t["acts"] as Array).is_empty():
		state = ST_PREVIEW
	var o := original(String(t["sample"]))
	s.merge({"state": state, "met": state == ST_MET, "gaps": gaps, "fought": fought, "rows": out["rows"],
		"limit": p.limit(), "cap": p.cap(), "body": p.body(), "need": SHIELD, "sample": p.sample,
		"original": {"time": int(o["time"]), "shield": int(o["shield"]), "stored": int(o["stored"])},
		"earlier": int(o["time"]) - p.clock(),
		"shield_diff": (int(s["shield"]) if fought else int(s["preview"])) - int(o["shield"])}, true)
	return s


## Per node: what lies there now (keys) and what was there at the start
static func goods(t: Dictionary) -> Array:
	var p := copy_of(t)
	var out: Array = []
	for node in p.spec["goods"]:
		for gd in p.spec["goods"][node]:
			var key := String(gd[0])
			var where := "ground" if p.ground_of(int(node)).has(key) else ("carried" if p.carried().has(key) else "gone")
			out.append({"key": key, "home": int(node), "weight": int(gd[1]), "where": where})
	return out


## What the window shows: here, the neighbours with their quotes, the goods, the cards, the result
static func snapshot(t: Dictionary) -> Dictionary:
	var out := play(String(t["sample"]), t["acts"])
	var p: P07TrialBrutusRoad = out["p"]
	var next: Array = []
	for id in [p.here() - 1, p.here() + 1]:
		if id < 0 or id > ROAD.END:
			continue
		var b := quote(t, id)
		next.append({"to": id, "why": String(b["why"]), "time": int(b.get("time", 0)), "fee": int(b.get("fee", 0)),
			"kind": String(b.get("kind", "")), "p2": String((b.get("p2", {}) as Dictionary).get("why", "")),
			"s2": int((b.get("s2", {}) as Dictionary).get("cut", 0))})
	var here_goods: Array = []
	for k in p.ground_of(p.here()):
		here_goods.append({"key": String(k), "weight": p.good_weight(String(k))})
	return {"sample": p.sample, "here": p.here(), "next": next, "ground": here_goods, "goods": goods(t),
		"held": p.held(), "dash": bool(t["dash"]), "gold": p.gold(), "weight": p.weight(), "cap": p.cap(),
		"light": p.light(), "types": p.spec["types"], "origins": p.spec["origins"], "roads": p.spec["roads"],
		"result": result(t), "hint": int(t["hint"]), "goal": bool(t["goal"])}


## The hints up to [param level] (the trial's own level when -1): [[key, args]]
static func hints(t: Dictionary, level: int = -1) -> Array:
	var lv := int(t["hint"]) if level < 0 else level
	var r := result(t)
	var out: Array = []
	if lv >= 1:
		out.append(["h_diff", [int(r["original"]["time"]), int(r["original"]["shield"]), int(r["time"]),
			int(r["shield"]) if bool(r["fought"]) else int(r["preview"])]])
		if (r["gaps"] as Array).is_empty() and bool(r["fought"]):
			out.append(["h_met", []])
		for g in r["gaps"]:
			match String(g):
				G_END:
					out.append(["h_end", []])
				G_TIME:
					out.append(["h_time", [int(r["time"]), int(r["limit"])]])
				G_SHIELD:
					out.append(["h_shield", [int(r["shield"]) if bool(r["fought"]) else int(r["preview"]), SHIELD]])
	if lv >= 2:
		out.append(["h_rule", []])
		for row in r["rows"]:
			if String(row["act"]) == "step":
				out.append(["h_step", [int(row["to"]), int(row["weight"]), int(row["time"]), String(row["p2"]),
					String(row["count"])]])
	return out
#endregion

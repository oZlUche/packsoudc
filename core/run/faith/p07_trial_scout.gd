## P07-T08 Faithless scouting · get the first move with limited time (optional challenge, practice only).
##
## The player holds Marked Ground (01P4) and Peek (01S3) and always uses the plain ambush. Known conditions: foe Health
## 200, foe first move 1.2 s, own first move 2.4 s. Goal (only once the player opens it): at most 4 more than the
## direct route, the foe left with at most 130 Health after the ambush, and moving strictly first. The time limit only
## judges; it never changes map costs or which ways can be walked.
##
## Everything is read from [P07AndreusCombosScout] (links, walking, Marks, Peek, [method P07AndreusCombosScout.compare])
## and [P07AndreusCombos] (raid, first strikes): this file keeps a practice state, an undo stack and the judgement.
## Judged only after the player reached the foe and settled on their own: never by a route name, never with a made-up
## comparison when the map has no way in. Same second does not count as first here; the real order is not changed.
## Pure state ops: each takes a trial dictionary and returns {ok, why, trial, res}. Nothing global is touched.
class_name P07TrialScout
extends RefCounted

const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const C := preload("res://core/run/faith/p07_andreus_combos.gd")

const FOE_HP := 200
## First moves in tenths of a second (12 = 1.2 s)
const FOE0 := 12
const ME0 := 24
## Goal: extra cost over the direct route, Health left after the ambush
const BUDGET := 4
const LEFT_MAX := 130
const CARDS := {"mark": true, "probe": true}

## Samples (maps of the L2-17 two-way picture and its variants)
const SAMPLES: Array[String] = ["two_ways", "dead_end", "second_past", "bad_entry", "no_way"]
## Where each place sits on the little board (column, row)
const SPOTS := {
	"two_ways": {"S": [0, 1], "A": [1, 1], "C": [1, 0], "B": [3, 0], "E": [3, 1]},
	"dead_end": {"S": [0, 0], "A": [1, 0], "E": [2, 0]},
	"second_past": {"S": [0, 0], "A": [1, 0], "E": [2, 0], "B": [3, 0]},
	"bad_entry": {"S": [0, 0], "X": [1, 0], "E": [2, 0]},
	"no_way": {"S": [0, 0], "A": [1, 0], "E": [3, 0]},
}

# why (beyond the scout module's own reasons)
const X_SETTLED := "settled"
const X_NOTHING := "nothing"
const X_NOT_AT := "not_at"
const X_QUOTE := "quote"

# verdict states
const NONE := "none"
const MET := "met"
const NOT_YET := "not_yet"
const NO_ROUTE := "no_route"

# gaps
const G_BUDGET := "budget"
const G_LEFT := "left"
const G_SAME := "same"
const G_LATE := "late"


#region state
static func fresh(sample: String) -> Dictionary:
	var id := sample if sample in SAMPLES else SAMPLES[0]
	return {"sample": id, "rec": SC.fresh(id, CARDS), "undo": [], "quote": 0, "settled": {}, "goal": false, "hint": 0}


static func map_of(t: Dictionary) -> Dictionary:
	return SC.map_of(String(t["sample"]))


## Places next to where the player stands, each with why it cannot be walked ("" = can)
static func moves(t: Dictionary) -> Array:
	var m := map_of(t)
	var rec: Dictionary = t["rec"]
	var out: Array = []
	for n in (m["nodes"] as Dictionary):
		var why := ""
		if not (t["settled"] as Dictionary).is_empty():
			why = X_SETTLED
		elif String(n) == String(rec["at"]) or not SC.linked(m, String(rec["at"]), String(n)):
			why = SC.X_NOT_NEXT
		out.append({"to": String(n), "why": why})
	return out


## Walk to [param to] (one step). Clears any pending Peek quote and the hints
static func walk(t0: Dictionary, to: String) -> Dictionary:
	if not (t0["settled"] as Dictionary).is_empty():
		return _no(t0, X_SETTLED)
	var r := SC.walk(t0["rec"], to)
	if not bool(r["ok"]):
		return _no(t0, String(r["why"]))
	return _push(t0, r["state"], r["res"])


## What a Peek of [param n] would cost and give, before paying (nothing changes)
static func quote(t: Dictionary, n: int) -> Dictionary:
	if not (t["settled"] as Dictionary).is_empty():
		return _no(t, X_SETTLED)
	var rec: Dictionary = t["rec"]
	var why := SC.probe_why(rec, n)
	if why != SC.X_OK:
		return _no(t, why)
	var marks := (rec["marks"] as Array).size()
	var fs := C.first_strikes(FOE0, ME0, marks, n, false)
	var t1 := t.duplicate(true)
	t1["quote"] = n
	return _yes(t1, {"pay": n, "insight": int(fs["insight"]), "foe": int(fs["foe"]), "me": int(fs["me"]),
		"extra": _extra(t, rec) + n})


## Pay the quoted Peek (only after [method quote])
static func confirm(t0: Dictionary) -> Dictionary:
	var n := int(t0["quote"])
	if n <= 0:
		return _no(t0, X_QUOTE)
	var r := SC.probe(t0["rec"], n)
	if not bool(r["ok"]):
		return _no(t0, String(r["why"]))
	return _push(t0, r["state"], r["res"])


## Drop the quote without paying
static func skip(t0: Dictionary) -> Dictionary:
	var t := t0.duplicate(true)
	t["quote"] = 0
	return _yes(t, {})


## Undo the last step or payment (a settled result goes with it)
static func undo(t0: Dictionary) -> Dictionary:
	if (t0["undo"] as Array).is_empty():
		return _no(t0, X_NOTHING)
	var t := t0.duplicate(true)
	t["rec"] = (t["undo"] as Array).pop_back()
	t["quote"] = 0
	t["settled"] = {}
	t["hint"] = 0
	return _yes(t, {})


## Start again from the same conditions (the goal stays open or closed as it was)
static func retry(t0: Dictionary) -> Dictionary:
	var t := fresh(String(t0["sample"]))
	t["goal"] = bool(t0["goal"])
	return _yes(t, {})


## Another sample: a fresh start there (the goal stays open or closed as it was)
static func change_sample(t0: Dictionary, sample: String) -> Dictionary:
	if not sample in SAMPLES:
		return _no(t0, SC.X_BAD)
	var t := fresh(sample)
	t["goal"] = bool(t0["goal"])
	return _yes(t, {})


## Open or fold the goal (the route and any result stay; folding clears the hints)
static func set_goal(t0: Dictionary, on: bool) -> Dictionary:
	var t := t0.duplicate(true)
	t["goal"] = on
	t["hint"] = 0
	return _yes(t, {})


## Settle at the foe with the plain ambush: only where the player stands in front of it and has not acted yet
static func settle(t0: Dictionary) -> Dictionary:
	if not (t0["settled"] as Dictionary).is_empty():
		return _no(t0, X_SETTLED)
	var rec: Dictionary = t0["rec"]
	if String(rec["at"]) != String(rec["enemy"]):
		return _no(t0, X_NOT_AT)
	if bool(rec["acted"]):
		return _no(t0, SC.X_ACTED)
	var t := t0.duplicate(true)
	t["quote"] = 0
	t["hint"] = 0
	t["settled"] = result(t)
	return _yes(t, t["settled"])


## One more hint level (two at most); needs a settled try or a map without a way in
static func hint(t0: Dictionary) -> Dictionary:
	var t := t0.duplicate(true)
	t["hint"] = mini(2, int(t["hint"]) + 1)
	return _yes(t, {"level": int(t["hint"])})
#endregion


#region judgement
## The walked route as the scout module takes it (strings = places, ints = Peek points)
static func route(rec: Dictionary) -> Array:
	var out: Array = []
	for row in rec["log"]:
		var r := row as Array
		if String(r[0]) == "walk":
			out.append(String(r[1]))
		elif String(r[0]) == "probe":
			out.append(int(r[1]))
	return out


static func _extra(t: Dictionary, rec: Dictionary) -> int:
	return int(rec["steps"]) + int(rec["paid"]) - (map_of(t)["direct"] as Array).size()


## Direct route with the same cards and no Peek, and this route, side by side; the goal judged on this route
static func result(t: Dictionary) -> Dictionary:
	var m := map_of(t)
	var id := String(t["sample"])
	var direct: Array = m["direct"]
	if direct.is_empty():
		return {"state": NO_ROUTE, "met": false, "gaps": [], "base": {}, "mine": {}}
	var base := SC.compare(id, CARDS, direct, FOE_HP, FOE0, ME0)
	var mine := SC.compare(id, CARDS, route(t["rec"]), FOE_HP, FOE0, ME0)
	base["steps"] = direct.size()
	base["paid"] = 0
	mine["steps"] = int(t["rec"]["steps"])
	mine["paid"] = int(t["rec"]["paid"])
	var gaps: Array = []
	if int(mine["extra"]) > BUDGET:
		gaps.append({"key": G_BUDGET, "have": int(mine["extra"]), "need": BUDGET})
	if int(mine["left"]) > LEFT_MAX:
		gaps.append({"key": G_LEFT, "have": int(mine["left"]), "need": LEFT_MAX})
	if int(mine["foe"]) == int(mine["me"]):
		gaps.append({"key": G_SAME, "have": int(mine["foe"]), "need": int(mine["me"])})
	elif int(mine["foe"]) < int(mine["me"]):
		gaps.append({"key": G_LATE, "have": int(mine["foe"]), "need": int(mine["me"])})
	var ok := bool(mine["ok"]) and gaps.is_empty()
	return {"state": MET if ok else NOT_YET, "met": ok, "gaps": gaps, "base": base, "mine": mine}


## The verdict on show: NONE until a settle (or NO_ROUTE when the map has no way in)
static func verdict(t: Dictionary) -> String:
	if (map_of(t)["direct"] as Array).is_empty():
		return NO_ROUTE
	var r: Dictionary = t["settled"]
	return NONE if r.is_empty() else String(r["state"])


## What the hints say at [param level] (keys and numbers; the window words them). Never picks a place or a payment
static func hints(t: Dictionary, level: int) -> Array:
	var out: Array = []
	if level <= 0:
		return out
	var m := map_of(t)
	if (m["direct"] as Array).is_empty():
		out.append({"key": "h_no_way"})
		return out
	var r: Dictionary = t["settled"]
	if r.is_empty():
		out.append({"key": "h_settle_first"})
		return out
	var mine: Dictionary = r["mine"]
	out.append({"key": "h_road", "n": int(mine["steps"]) - (m["direct"] as Array).size()})
	out.append({"key": "h_paid", "n": int(mine["paid"])})
	for g in r["gaps"]:
		out.append({"key": "h_gap_" + String(g["key"]), "have": int(g["have"]), "need": int(g["need"])})
	if bool(r["met"]):
		out.append({"key": "h_met"})
	if level >= 2:
		var reach := SC.reach(m)
		out.append({"key": "h_sides", "n": int(reach["marks"]), "step": C.INSIGHT_STEP, "pct": C.MARK_PCT})
		out.append({"key": "h_together", "max": C.INSIGHT_MAX})
	return out
#endregion


static func _push(t0: Dictionary, rec: Dictionary, res: Dictionary) -> Dictionary:
	var t := t0.duplicate(true)
	(t["undo"] as Array).append(t0["rec"])
	t["rec"] = rec
	t["quote"] = 0
	t["hint"] = 0
	return _yes(t, res)


static func _yes(t: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "trial": t, "res": res}


static func _no(t: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": {}}

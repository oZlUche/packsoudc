## P07-T34: a free practice "reach node 6 with two waymarks" for the astrologer (practice only).
##
## The standard sample map (FULL) of [code]P07StarRerollPractice[/code] (L2-07), start 0, two star changes this chapter,
## holding 04P2 (a change from 2 or 3 edges gives a waymark) and 04S2 (also exactly three edges, when asked for). The
## goal: reach 6 in exactly two steps, really using two different waymarks, the walking time adding up to 0. No node
## type is asked for. Fights on the way are not walking; arriving is checked at once.
##
## Everything runs on L2-07: [code]rows / preview / confirm / adopt / keep[/code] for the changes, [code]markers /
## dist_between / marker_for / step_to[/code] for the walk, [code]next_chapter[/code], and [code]to_dict / restore[/code]
## for a read back. The player picks the targets, the order and every step; nothing is planned for them. The original is
## another copy with the same seed, choices and route, without 04P2. The verdict reads step_to's why, marker and time
## and the clock, never which keys were pressed.
##
## Every confirming act carries its own id: the same id again returns the first answer and records nothing. A callback
## from an older copy (before a retry or a sample switch) is refused. Every op takes a trial (a Dictionary) and returns
## {ok, why, trial, res}; a refusal keeps the trial as it was. The trial keeps its acts and replays them from a fresh copy.
class_name P07TrialWaymark
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")

const GOAL_AT := 6
const GOAL_STEPS := 2
const GOAL_MARKS := 2
## The targets offered at the start (the card asks for at least 1, 5, 6 and 9; 8 shows a refusal)
const TARGETS: Array[int] = [1, 5, 6, 8, 9]

## Samples
const SM_MAIN := "main"         # 04P2 and 04S2
const SM_REGRET := "regret"     # also 04S3: a single result waits, keeping the old type gives no waymark
const SAMPLES: Array[String] = [SM_MAIN, SM_REGRET]

## Ways through the main sample ([kind, …]; confirms: ["confirm", id, far])
const ROUTES := {
	"six_nine": [["confirm", 6, false], ["confirm", 9, true], ["step", 3], ["step", 6]],
	"nine_six": [["confirm", 9, true], ["confirm", 6, false], ["step", 3], ["step", 6]],
	"six_only": [["confirm", 6, false], ["step", 3], ["step", 6]],
	"one_only": [["confirm", 1, false], ["step", 3], ["step", 6]],
	"six_back": [["confirm", 6, false], ["step", 2], ["step", 0]],
}
const ROUTE_ORDER: Array[String] = ["six_nine", "nine_six", "six_only", "one_only", "six_back"]

## Refusals of the trial itself (the module's own reasons pass through)
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
const W_NO_PICK := "no_pick"
const W_REPLAY := "replay"
const W_STALE := "stale"
const W_NONE := "no_confirm"
const W_STAY := "stay"            # a step to where you stand: nothing moves

## Verdict
const G_WHERE := "where"
const G_STEPS := "steps"
const G_MARKS := "marks"
const G_TIME := "time"
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const ST_COMPARE := "compare"


#region copies
static func cards_of(sample: String, p2 := true) -> Array:
	var out: Array = [K.P2] if p2 else []
	out.append(P.S_FAR)
	if sample == SM_REGRET:
		out.append(P.S_REGRET)
	return out


static func base(sample: String, p2 := true) -> P07StarRerollPractice:
	return P.open(M.FULL, cards_of(sample, p2))
#endregion


#region running
## Copies already played, by sample, 04P2 and acts (a fresh map costs a lot to build); read only, except that
## [method _act] takes one out to play the next act on it
static var _cache := {}
static var _order: Array = []
const CACHE_MAX := 24


static func _key(sample: String, acts: Array, p2: bool) -> String:
	return "%s|%s|%s" % [sample, str(p2), JSON.stringify(acts)]


static func _keep(key: String, entry: Dictionary) -> void:
	_cache[key] = entry
	_order.erase(key)
	_order.append(key)
	while _order.size() > CACHE_MAX:
		_cache.erase(_order.pop_front())


## Run [param acts] on a fresh copy: {p, rows, done: {id: seq}, last}. The answer is shared: do not change it
static func run(sample: String, acts: Array, p2 := true) -> Dictionary:
	var key := _key(sample, acts, p2)
	if _cache.has(key):
		return _cache[key]
	var out := _play(sample, acts, p2)
	_keep(key, out)
	return out


static func _play(sample: String, acts: Array, p2: bool) -> Dictionary:
	var box := {"p": base(sample, p2)}
	var rows: Array = []
	var done := {}
	var last := ""
	for a in acts:
		var out := apply(box, a, done, rows.size())
		var id := _id_of(a)
		if String(out["why"]) == W_OK and id != "":
			done[id] = rows.size() + 1
			last = id
		if out.has("row"):
			rows.append(out["row"])
	return {"p": box["p"], "rows": rows, "done": done, "last": last}


static func _id_of(a: Array) -> String:
	match String(a[0]):
		"confirm":
			return String(a[3]) if a.size() > 3 else ""
		"adopt", "keep":
			return String(a[1]) if a.size() > 1 else ""
	return ""


## Distances from [param at] to every waymark's target
static func dists(p: P07StarRerollPractice, at: int) -> Dictionary:
	var out := {}
	for m in p.markers():
		var target := int((m as Dictionary)["target"])
		out[target] = p.dist_between(at, target)
	return out


## One act on box.p: ["confirm", id, far, cid] / ["adopt", cid] / ["keep", cid] / ["step", to] / ["save"] / ["chapter"].
## Returns {why, row?}; a read back puts a restored copy into the box
static func apply(box: Dictionary, a: Array, done: Dictionary, seq: int) -> Dictionary:
	var p: P07StarRerollPractice = box["p"]
	var kind := String(a[0])
	var id := _id_of(a)
	if id != "" and done.has(id):
		return {"why": W_REPLAY}
	var row := {"seq": seq + 1, "kind": kind}
	match kind:
		"confirm":
			var r := p.confirm(int(a[1]), {"far": bool(a[2])})
			if String(r["why"]) != R.W_OK:
				return {"why": String(r["why"])}
			var types: Array = []
			for ty in r["types"]:
				types.append(String(ty))
			row.merge({"id": int(a[1]), "far": bool(a[2]), "types": types, "applied": bool(r["applied"])})
		"adopt", "keep":
			var w := p.pending()
			var r := p.adopt() if kind == "adopt" else p.keep()
			if String(r["why"]) != R.W_OK:
				return {"why": String(r["why"])}
			row.merge({"id": int(w.get("node", -1)), "type": String(r["type"])})
		"step":
			var to := int(a[1])
			var from := p.here()
			if to == from:
				return {"why": W_STAY}
			var before := dists(p, from)
			var c0 := p.travel().clock.total
			var r := p.step_to(to)
			if String(r["why"]) != "":
				return {"why": String(r["why"])}
			var after := {}
			for target in before:
				after[target] = p.dist_between(to, int(target))
			row.merge({"from": from, "to": to, "marker": int(r["marker"]), "time": int(r["time"]),
				"clock": int(p.travel().clock.total - c0), "before": before, "after": after, "first": bool(r["first"])})
		"save":
			var parsed: Variant = JSON.parse_string(JSON.stringify(p.to_dict()))
			box["p"] = P.restore(parsed if parsed is Dictionary else {})
			p = box["p"]
		"chapter":
			var r := p.next_chapter()
			if String(r["why"]) != "":
				return {"why": String(r["why"])}
		_:
			return {"why": W_BAD}
	row.merge({"here": p.here(), "left": p.left(), "markers": p.markers().duplicate(true), "clock_total": int(p.travel().clock.total),
		"pending": not p.pending().is_empty(), "ch": p.chapter()})
	return {"why": W_OK, "row": row}
#endregion


#region trial
static func fresh(sample := SM_MAIN, gen := 1) -> Dictionary:
	return {"sample": sample if SAMPLES.has(sample) else SM_MAIN, "acts": [], "target": -1, "far": false, "n": 0, "gen": gen,
		"hint": 0, "goal": false}


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func _cid(t: Dictionary) -> String:
	return "c%d" % (int(t["n"]) + 1)


## Choose a change target (nothing is spent)
static func choose(t: Dictionary, id: int) -> Dictionary:
	var n := t.duplicate(true)
	n["target"] = id
	return _ok(n)


## 04S2 asked for (only a confirm with it on may reach three edges)
static func set_far(t: Dictionary, on: bool) -> Dictionary:
	var n := t.duplicate(true)
	n["far"] = on
	return _ok(n)


static func cancel(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["target"] = -1
	n["far"] = false
	return _ok(n)


## The chosen target before a confirm (free): L2-07's preview, chances only, no result
static func preview(t: Dictionary) -> Dictionary:
	if int(t["target"]) < 0:
		return {"why": W_NO_PICK, "chances": [], "dist": -1}
	var p: P07StarRerollPractice = run(String(t["sample"]), t["acts"])["p"]
	return p.preview(int(t["target"]), {"far": bool(t["far"])})


static func confirm(t: Dictionary) -> Dictionary:
	if int(t["target"]) < 0:
		return _no(t, W_NO_PICK)
	return _act(t, ["confirm", int(t["target"]), bool(t["far"]), _cid(t)], true)


static func adopt(t: Dictionary) -> Dictionary:
	return _act(t, ["adopt", _cid(t)], true)


static func keep(t: Dictionary) -> Dictionary:
	return _act(t, ["keep", _cid(t)], true)


static func step(t: Dictionary, to: int) -> Dictionary:
	return _act(t, ["step", to], false)


static func save(t: Dictionary) -> Dictionary:
	return _act(t, ["save"], false)


static func next_chapter(t: Dictionary) -> Dictionary:
	return _act(t, ["chapter"], false)


## Send the last confirm again under its own id (a second confirm of the same choice)
static func resend(t: Dictionary) -> Dictionary:
	var out := run(String(t["sample"]), t["acts"])
	var last := String(out["last"])
	if last == "":
		return _no(t, W_NONE)
	for a in t["acts"]:
		if _id_of(a) == last:
			# the same id is already done: apply answers with the replay before touching the copy
			var again := apply({"p": out["p"]}, a, out["done"], (out["rows"] as Array).size())
			return _no(t, String(again["why"]))
	return _no(t, W_NONE)


## A callback carrying [param gen] (the copy it was made for): an older copy's is refused and changes nothing
static func callback(t: Dictionary, gen: int, op: Callable) -> Dictionary:
	if gen != int(t["gen"]):
		return _no(t, W_STALE)
	return op.call(t)


static func _act(t: Dictionary, a: Array, numbered: bool) -> Dictionary:
	var sample := String(t["sample"])
	var key := _key(sample, t["acts"], true)
	# take the copy out: the act plays on it (a refusal may still have logged on it, so it is not put back)
	var before: Dictionary = _cache[key] if _cache.has(key) else _play(sample, t["acts"], true)
	_cache.erase(key)
	_order.erase(key)
	var box := {"p": before["p"]}
	var done: Dictionary = (before["done"] as Dictionary).duplicate()
	var out := apply(box, a, done, (before["rows"] as Array).size())
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a.duplicate(true))
	var rows: Array = (before["rows"] as Array).duplicate()
	rows.append(out["row"])
	var last := String(before["last"])
	var id := _id_of(a)
	if id != "":
		done[id] = rows.size()
		last = id
	_keep(_key(sample, n["acts"], true), {"p": box["p"], "rows": rows, "done": done, "last": last})
	if numbered:
		n["n"] = int(n["n"]) + 1
		if String(a[0]) == "confirm":
			n["target"] = -1
			n["far"] = false
	return _ok(n, out["row"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(String(t["sample"]), int(t["gen"]) + 1)
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func switch_sample(t: Dictionary, sample: String) -> Dictionary:
	if not SAMPLES.has(sample):
		return _no(t, W_BAD)
	var n := fresh(sample, int(t["gen"]) + 1)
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
## The walk so far: steps taken, waymarks used (targets, in order), the walking time
static func walk_of(rows: Array) -> Dictionary:
	var steps := 0
	var used: Array = []
	var time := 0
	for r in rows:
		var d: Dictionary = r
		if String(d["kind"]) == "chapter":
			steps = 0
			used = []
			time = 0
		if String(d["kind"]) != "step":
			continue
		steps += 1
		time += int(d["time"])
		if int(d["marker"]) >= 0:
			used.append(int(d["marker"]))
	return {"steps": steps, "used": used, "time": time}


## The targets offered with their state now: [{id, type, dist, why, why_far}]
static func targets(p: P07StarRerollPractice) -> Array:
	var out: Array = []
	for id in TARGETS:
		var row := p.row_of(id, false)
		var far := p.row_of(id, true)
		out.append({"id": id, "type": String(row.get("type", "")), "dist": int(row.get("dist", -1)), "why": String(row.get("why", "")),
			"why_far": String(far.get("why", ""))})
	return out


## The main run's verdict from step_to's receipts and the clock
static func judge(p: P07StarRerollPractice, rows: Array) -> Dictionary:
	var w := walk_of(rows)
	var gaps: Array = []
	if p.here() != GOAL_AT:
		gaps.append(G_WHERE)
	if int(w["steps"]) != GOAL_STEPS:
		gaps.append(G_STEPS)
	var used: Array = w["used"]
	var different := {}
	for u in used:
		different[int(u)] = true
	if used.size() != GOAL_MARKS or different.size() != GOAL_MARKS:
		gaps.append(G_MARKS)
	if int(w["time"]) != 0:
		gaps.append(G_TIME)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps, "walk": w}


static func result(t: Dictionary) -> Dictionary:
	var sample := String(t["sample"])
	var out := run(sample, t["acts"])
	var p: P07StarRerollPractice = out["p"]
	var o := run(sample, t["acts"], false)
	var op: P07StarRerollPractice = o["p"]
	var j := judge(p, out["rows"])
	var res := {"sample": sample, "rows": out["rows"], "here": p.here(), "left": p.left(), "ch": p.chapter(), "markers": p.markers().duplicate(true),
		"pending": p.pending().duplicate(true), "clock": int(p.travel().clock.total), "targets": targets(p), "neighbors": p.graph().neighbors(p.here()),
		"walk": j["walk"], "held": p.held(),
		"original": {"rows": o["rows"], "here": op.here(), "clock": int(op.travel().clock.total), "walk": walk_of(o["rows"])}}
	if (t["acts"] as Array).is_empty():
		res["state"] = ST_NONE
		res["gaps"] = []
	elif sample != SM_MAIN:
		res["state"] = ST_COMPARE
		res["gaps"] = []
	else:
		res["state"] = String(j["state"])
		res["gaps"] = j["gaps"]
	return res


static func snapshot(t: Dictionary) -> Dictionary:
	var r := result(t)
	r["acts"] = (t["acts"] as Array).duplicate(true)
	r["hint"] = int(t["hint"])
	return r


## A way through the main sample (or [param sample]) act by act
static func route_trial(id: String, sample := SM_MAIN) -> Dictionary:
	var t := fresh(sample)
	for st in ROUTES[id]:
		match String(st[0]):
			"confirm":
				t = choose(t, int(st[1]))["trial"]
				t = set_far(t, bool(st[2]))["trial"]
				t = confirm(t)["trial"]
				if sample == SM_REGRET:
					t = adopt(t)["trial"]
			"step":
				t = step(t, int(st[1]))["trial"]
	return t


static func route(id: String, sample := SM_MAIN) -> Dictionary:
	return result(route_trial(id, sample))


## Hints by level. Level 1: the end, the steps, the walking time and the waymarks against the goal; level 2: for each
## step, which waymark targets came closer (from → to)
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	if int(t["hint"]) < 1:
		return out
	var r := result(t)
	var w: Dictionary = r["walk"]
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	elif String(r["sample"]) != SM_MAIN:
		out.append(["h_compare", []])
	else:
		out.append(["h_short", [int(r["here"]), int(w["steps"]), int(w["time"]), (w["used"] as Array).size()]])
	if int(t["hint"]) >= 2:
		var lines: Array = []
		var k := 0
		for row in r["rows"]:
			var d: Dictionary = row
			if String(d["kind"]) != "step":
				continue
			k += 1
			for target in d["before"]:
				lines.append([k, int(target), int(d["before"][target]), int((d["after"] as Dictionary).get(target, -1))])
		out.append(["h_dist", lines])
	return out
#endregion

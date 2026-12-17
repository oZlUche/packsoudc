## P07-T16 A1: a challenge on L2-07's star change, "go around a fight, keep the first fight's shield". The astrologer
## holds 04P3 Hold Fast (the chapter's first fight: 8 shield a use left) and stands at the start of L2-07's FULL sample
## map with both uses of the chapter left. The route is given: 0 → 1 → 5 → 10 → 11. Goal: the fight that used to come
## early on the way is gone, 11 is the chapter's first fight, and Hold Fast gives there at least 8 shield.
##
## Everything runs on one [P07StarRerollPractice] (its map, travel, node events, record and draws): the trial only
## limits the choice to two normal battle points (1 on the route, 6 on a side road), keeps a draft before confirming,
## ends the planning and walks the route with the practice's own [method P07StarRerollPractice.step_to]. Looking at a
## node ([method look]) is the practice's preview plus why each type is missing from the table; a confirm is the
## practice's confirm (one use spent, the result at once). A fight met on the way is the practice's own fight row
## (node, uses left, shield): the judgement reads that row and the record's changes and arrivals, never a planned
## shield, a node number or a button order. A fight is only recorded, never played.
##
## The original run of the same start (no change, the whole route walked on a fresh copy of the same seed) is the
## comparison: its first fight, uses and shield against this run's.
##
## Samples: standard (the trial), other_seed (the same trial with another seed: other types drawn, the same verdicts),
## and boundaries with no goal: two_results (04S1 held: a revealed pair waits for a choice and stays when read back),
## battle_only (nothing but the old type to become), special_only (special points only) and build_fail (a constructed
## world where a battle cannot be built: 10 drawn into a battle with 04S2).
class_name P07TrialStar
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")

const V := 1
## The given route on the FULL map and the node that should be the first fight there
const ROUTE: Array[int] = [0, 1, 5, 10, 11]
const GOAL_NODE := 11
## Hold Fast's shield the first fight should start with at least
const NEED := 8
const SEED_B := 20261217

#region samples
const S_STD := "standard"
const S_SEED := "other_seed"
const S_TWO := "two_results"
const S_ONLY := "battle_only"
const S_SPECIAL := "special_only"
const S_FAIL := "build_fail"
const ORDER := [S_STD, S_SEED, S_TWO, S_ONLY, S_SPECIAL, S_FAIL]
## Samples with the goal (the rest are boundaries: practice only)
const GOAL := [S_STD, S_SEED]
const MAIN := [S_STD, S_SEED]

## sample → map, cards held, seed, the nodes listed as keys (shown), those the trial allows (choices), the route,
## the cards each change uses (far, two), a constructed world without foes (no_enemies)
const SAMPLES := {
	S_STD: {"map": M.FULL, "cards": [K.P3], "seed": P.SEED, "shown": [1, 6, 11, 14, 17, 19], "choices": [1, 6],
		"route": ROUTE},
	S_SEED: {"map": M.FULL, "cards": [K.P3], "seed": SEED_B, "shown": [1, 6, 11, 14, 17, 19], "choices": [1, 6],
		"route": ROUTE},
	S_TWO: {"map": M.FULL, "cards": [K.P3, K.S1], "seed": P.SEED, "shown": [1, 6, 11, 14, 17, 19], "choices": [1, 6],
		"route": ROUTE, "two": true},
	S_ONLY: {"map": M.BATTLE_ONLY, "cards": [K.P3], "seed": P.SEED, "shown": [1, 2, 3, 5], "choices": [1, 2, 3, 5],
		"route": [0, 1, 3, 5, 6]},
	S_SPECIAL: {"map": M.SPECIAL_ONLY, "cards": [K.P3], "seed": P.SEED, "shown": [1, 2, 3, 4], "choices": [1, 2, 3, 4],
		"route": [0, 1, 4, 5]},
	S_FAIL: {"map": M.FULL, "cards": [K.P3, K.S2], "seed": P.SEED, "shown": [10], "choices": [10], "route": ROUTE,
		"far": true, "no_enemies": true},
}
#endregion

#region phases and refusals besides the practice's (P07StarReroll.W_* / N_*, P07StarRerollPractice.X_*)
const PH_PLAN := "plan"
const PH_WALK := "walk"
const X_OFF := "off_list"          # not one of this trial's two points
const X_WALKING := "walking"       # the planning is over: changes only before setting off
const X_PLANNING := "planning"     # end the planning first
const X_NO_PICK := "no_pick"       # pick a node first
const X_NO_DRAFT := "no_draft"     # nothing unconfirmed to take back (a revealed change stays)
const X_STALE := "stale"           # the pick changed since the confirm was asked for
const X_END := "route_end"
const X_START := "route_start"
const X_SAMPLE := "sample"
#endregion

#region verdicts
const V_PLAN := "plan"            # no first fight yet
const V_EARLY := "early"          # the first fight came before 11
const V_SHORT := "short"          # 11 was the first fight, the shield is short
const V_MET := "met"
#endregion

#region why a type is not in the table
const O_SAME := "same"            # the node's own type
const O_ADJACENT := "adjacent"    # the map forbids it next to a neighbour
const O_DANGER := "danger"        # a haven in a danger zone
const O_AVOID := "avoid"          # struck by 04S4
const O_NOT_POOL := "not_pool"    # not a type the random pool gives
#endregion

const HINT_MAX := 2

var sample := S_STD
var practice: P07StarRerollPractice = null
var phase := PH_PLAN
## The node picked and not confirmed yet (-1 = none)
var draft := -1
## Bumped by every change of the draft or the phase: a confirm asked for an older one is stale
var ver := 0
## Confirms handled: request id → the answer (the same id again changes nothing)
var reqs := {}
## The last confirm's answer
var last := {}
var _base: Dictionary = {}


static func fresh(at: String = S_STD) -> P07TrialStar:
	var t := P07TrialStar.new()
	t._open(at if SAMPLES.has(at) else S_STD)
	return t


func _open(at: String) -> void:
	sample = at
	var s := spec()
	practice = P.open(String(s["map"]), s["cards"], {"seed": int(s["seed"]), "no_enemies": bool(s.get("no_enemies", false))})
	phase = PH_PLAN
	draft = -1
	ver = 0
	reqs = {}
	last = {}
	_base = {}


func spec() -> Dictionary:
	return SAMPLES[sample]


func route() -> Array:
	return spec()["route"]


func choices() -> Array:
	return spec()["choices"]


func shown() -> Array:
	return spec()["shown"]


func goal() -> bool:
	return GOAL.has(sample)


func left() -> int:
	return practice.left()


func here() -> int:
	return practice.here()


## The cards a change of this sample uses
func opts() -> Dictionary:
	var o := {}
	if bool(spec().get("far", false)):
		o["far"] = true
	if bool(spec().get("two", false)):
		o["two"] = true
	return o


static func _done(res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": "", "res": res}


static func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "res": {}}


#region looking
## Why [param id] cannot be picked in this trial now ("" = it can): the planning must be open, then the practice's
## own answer (the skill, then the node), then the trial's list
func why_of(id: int) -> String:
	if phase != PH_PLAN:
		return X_WALKING
	var why := String(practice.preview(id, opts())["why"])
	if why != R.W_OK:
		return why
	if not choices().has(id):
		return X_OFF
	return ""


## One node as it stands: {id, why (this trial), type, origin, dist, choice, picked, changed {from, to} or {}}
func row_of(id: int) -> Dictionary:
	var n := practice.graph().get_node(id)
	var c := R.change_of(practice.record, id)
	return {"id": id, "why": why_of(id), "type": String(NodeEvents.effective_type(n)) if n != null else "",
		"origin": R.origin_of(practice.origins(), id), "dist": int(practice.row_of(id, bool(opts().get("far", false))).get("dist", -1)),
		"choice": choices().has(id), "picked": id == draft,
		"changed": {} if c.is_empty() else {"from": String(c["from"]), "to": String(c["to"])}}


func rows() -> Array:
	var out: Array = []
	for id in shown():
		out.append(row_of(int(id)))
	return out


## Look at a node (free, changes nothing): the practice's preview, the table's real denominator, and why each type of
## the map's own weights is not in it. {id, why (this trial), from, dist, left, chances [[type, weight, total]],
## total, base [[type, weight, total]] (the map's weights), out [{type, why, by}]}
func look(id: int) -> Dictionary:
	var pv := practice.preview(id, opts())
	var out := {"id": id, "why": why_of(id), "from": String(pv.get("from", "")), "dist": int(pv.get("dist", -1)),
		"left": left(), "chances": pv.get("chances", []), "total": 0.0, "base": [], "out": []}
	var total := 0.0
	for row in out["chances"]:
		total = float(row[2])
	out["total"] = total
	var n := practice.graph().get_node(id)
	if n != null:
		out["base"] = R.chances(_weights_table())
		out["out"] = excluded(practice.graph(), n, practice.weights())
	return out


func _weights_table() -> Dictionary:
	var t := {}
	for k in practice.weights():
		if float(practice.weights()[k]) > 0.0:
			t[StringName(String(k))] = float(practice.weights()[k])
	return t


## The types of the map's own weights missing from [method P07StarReroll.table] at [param node] and why, in the pool's
## order: [{type, why (O_*), by (the neighbour for O_ADJACENT, else -1)}]
static func excluded(g: MapGraph, node: MapNode, weights: Dictionary, avoid: StringName = &"") -> Array:
	var out: Array = []
	var from := NodeEvents.effective_type(node)
	var rules := R.type_rules(g)
	var pairs: Array = rules.get("no_adjacent", [])
	var keys: Array = []
	for t in R.ALLOWED:
		if weights.has(String(t)) or weights.has(t):
			keys.append(t)
	for k in weights:
		var t := StringName(String(k))
		if not keys.has(t):
			keys.append(t)
	for t in keys:
		var w := float(weights.get(String(t), weights.get(t, 0.0)))
		if w <= 0.0:
			continue
		if not R.ALLOWED.has(t):
			out.append({"type": String(t), "why": O_NOT_POOL, "by": -1})
		elif t == from:
			out.append({"type": String(t), "why": O_SAME, "by": -1})
		else:
			var by := -1
			for nb in g.neighbors(node.id):
				if MapNodeTypes.pair_forbidden(pairs, t, NodeEvents.effective_type(g.get_node(nb))):
					by = nb
					break
			if by >= 0:
				out.append({"type": String(t), "why": O_ADJACENT, "by": by})
			elif rules.has("no_haven_in_danger_above") and node.danger > int(rules["no_haven_in_danger_above"]) \
					and (rules.get("coverage", {}) as Dictionary).has(String(t)):
				out.append({"type": String(t), "why": O_DANGER, "by": -1})
			elif avoid != &"" and t == avoid:
				out.append({"type": String(t), "why": O_AVOID, "by": -1})
	return out
#endregion


#region planning
func pick(id: int) -> Dictionary:
	if id == draft and phase == PH_PLAN:
		return _done({"id": id, "same": true})
	var why := why_of(id)
	if why != "":
		return _no(why)
	draft = id
	ver += 1
	return _done({"id": id})


## Take back the unconfirmed pick (free). A revealed change is not taken back
func cancel() -> Dictionary:
	if draft < 0:
		return _no(X_NO_DRAFT)
	draft = -1
	ver += 1
	return _done()


## Confirm the pick: the practice spends one use and reveals at once. [param req]: {id, ver}; the same id again
## answers the same and spends nothing; a ver that is not the current one is stale.
## The answer: {id, from, types, applied, left, pending, repeat}
func confirm(req: Dictionary = {}) -> Dictionary:
	var rid := String(req.get("id", ""))
	if rid != "" and reqs.has(rid):
		var again: Dictionary = (reqs[rid] as Dictionary).duplicate(true)
		again["repeat"] = true
		return _done(again)
	if req.has("ver") and int(req["ver"]) != ver:
		return _no(X_STALE)
	if phase != PH_PLAN:
		return _no(X_WALKING)
	if draft < 0:
		return _no(X_NO_PICK)
	var id := draft
	var from := String(NodeEvents.effective_type(practice.graph().get_node(id)))
	var r := practice.confirm(id, opts())
	if String(r["why"]) != R.W_OK:
		return _no(String(r["why"]))
	var types: Array = []
	for ty in r["types"]:
		types.append(String(ty))
	var res := {"id": id, "from": from, "types": types, "applied": bool(r["applied"]), "left": left(),
		"pending": not practice.pending().is_empty(), "repeat": false}
	draft = -1
	ver += 1
	last = res
	if rid != "":
		reqs[rid] = res.duplicate(true)
	return _done(res)


## A revealed pair waiting (04S1): take one of the two
func choose(i: int) -> Dictionary:
	var r := practice.choose(i)
	if String(r["why"]) != R.W_OK:
		return _no(String(r["why"]))
	ver += 1
	last = last.duplicate(true)
	last["pending"] = false
	last["chosen"] = String(r["type"])
	return _done({"type": String(r["type"])})


## End the planning (with no change: "leave it") and stand at the start of the route
func end_plan() -> Dictionary:
	if phase != PH_PLAN:
		return _no(X_WALKING)
	if not practice.pending().is_empty():
		return _no(R.W_PENDING)
	phase = PH_WALK
	draft = -1
	ver += 1
	return _done()
#endregion


#region walking
func at_index() -> int:
	return route().find(here())


## One step forward along the route (the practice's own step)
func step() -> Dictionary:
	if phase != PH_WALK:
		return _no(X_PLANNING)
	var i := at_index()
	if i < 0 or i >= route().size() - 1:
		return _no(X_END)
	return _walk(int(route()[i + 1]))


## One step back along the route: a node reached before is not arrived at again
func back() -> Dictionary:
	if phase != PH_WALK:
		return _no(X_PLANNING)
	var i := at_index()
	if i <= 0:
		return _no(X_START)
	return _walk(int(route()[i - 1]))


## Walk on to the end of the route
func walk_all() -> Dictionary:
	if phase != PH_WALK:
		return _no(X_PLANNING)
	var steps: Array = []
	while at_index() >= 0 and at_index() < route().size() - 1:
		var r := step()
		if not bool(r["ok"]):
			return r
		steps.append(r["res"])
	return _done({"steps": steps})


func _walk(to: int) -> Dictionary:
	var fights := (practice.record["battles"] as Array).size()
	var r := practice.step_to(to)
	if String(r["why"]) != "":
		return _no(String(r["why"]))
	ver += 1
	var res := {"id": to, "first": bool(r["first"]), "time": int(r["time"]), "fight": {}}
	var battles: Array = practice.record["battles"]
	if battles.size() > fights:
		res["fight"] = (battles.back() as Dictionary).duplicate()
	return _done(res)
#endregion


#region whole trial
## Retry under the same conditions: a new copy from the same seed
func reset() -> Dictionary:
	_open(sample)
	return _done()


func switch(at: String) -> Dictionary:
	if not SAMPLES.has(at):
		return _no(X_SAMPLE)
	_open(at)
	return _done()


## What a window keeps when it closes: the practice (its map, record, a revealed result waiting) and the phase.
## The unconfirmed pick is not kept.
func save() -> Dictionary:
	return {"v": V, "sample": sample, "phase": phase, "ver": ver, "practice": practice.to_dict(), "last": last.duplicate(true)}


## Read a kept trial back (also after a JSON round trip): the locked results stay as they were
static func load_back(d: Dictionary) -> P07TrialStar:
	if int(d.get("v", 0)) != V or not SAMPLES.has(String(d.get("sample", ""))):
		return fresh()
	var t := P07TrialStar.new()
	t.sample = String(d["sample"])
	t.practice = P.restore(d["practice"])
	t.phase = PH_WALK if String(d.get("phase", PH_PLAN)) == PH_WALK else PH_PLAN
	t.ver = int(d.get("ver", 0)) + 1
	t.last = (d.get("last", {}) as Dictionary).duplicate(true)
	return t
#endregion


#region judging
## What a run met on its way: {first: {chapter, id, first, left, shield, bonus, ref} or {}, later: [...],
## changed: [{id, from, to}], arrived: [ids], ref = the fight's line in the practice log}
static func facts_of(p: P07StarRerollPractice) -> Dictionary:
	var first := {}
	var later: Array = []
	var refs: Array = []
	var lines: Array = p.record.get("log", [])
	for k in lines.size():
		if String((lines[k] as Dictionary).get("act", "")) == "fight":
			refs.append(k)
	var battles: Array = p.record.get("battles", [])
	for k in battles.size():
		var b: Dictionary = (battles[k] as Dictionary).duplicate()
		if int(b["chapter"]) != 1:
			continue
		b["ref"] = int(refs[k]) if k < refs.size() else -1
		if bool(b["first"]) and first.is_empty():
			first = b
		else:
			later.append(b)
	var changed: Array = []
	var keys: Array = (p.record.get("changed", {}) as Dictionary).keys()
	keys.sort()
	for k in keys:
		var c: Dictionary = p.record["changed"][k]
		if int(c["chapter"]) == 1:
			changed.append({"id": int(c["id"]), "from": String(c["from"]), "to": String(c["to"]), "kept": bool(c.get("kept", false))})
	changed.sort_custom(func(a, b) -> bool: return int(a["id"]) < int(b["id"]))
	var arrived: Array = []
	for k in (p.record.get("arrived", {}) as Dictionary):
		arrived.append(int(p.record["arrived"][k]["id"]))
	arrived.sort()
	return {"first": first, "later": later, "changed": changed, "arrived": arrived}


## The original run of this start: a fresh copy of the same seed, nothing changed, the whole route walked
func base() -> Dictionary:
	if _base.is_empty():
		var t := P07TrialStar.new()
		t._open(sample)
		t.end_plan()
		t.walk_all()
		_base = facts_of(t.practice)
	return _base


## The judgement, read from the practice record only. {sample, goal, state (V_*), met, first {...}, base {...},
## node (where the first fight was, -1 none), shield, short (shield missing to NEED), used, changed, arrived,
## diff {node_from, node_to, shield_from, shield_to, uses}, why [codes]}
func judge() -> Dictionary:
	var mine := facts_of(practice)
	var b := base()
	var first: Dictionary = mine["first"]
	var out := {"sample": sample, "goal": goal(), "state": V_PLAN, "met": false, "first": first, "base": b["first"],
		"later": mine["later"], "node": -1, "shield": 0, "short": NEED, "used": R.PER_CHAPTER - left(),
		"changed": mine["changed"], "arrived": mine["arrived"], "diff": {}, "why": []}
	if first.is_empty():
		(out["why"] as Array).append("no_fight")
		return out
	var node := int(first["id"])
	var shield := int(first["shield"])
	out["node"] = node
	out["shield"] = shield
	out["short"] = maxi(0, NEED - shield)
	var bf: Dictionary = b["first"]
	out["diff"] = {"node_from": int(bf.get("id", -1)), "node_to": node, "shield_from": int(bf.get("shield", 0)),
		"shield_to": shield, "uses": R.PER_CHAPTER - int(first["left"])}
	if node != GOAL_NODE:
		out["state"] = V_EARLY
		(out["why"] as Array).append("early")
	elif shield < NEED:
		out["state"] = V_SHORT
		(out["why"] as Array).append("short")
	else:
		out["state"] = V_MET
		out["met"] = goal()
		(out["why"] as Array).append("met")
	return out


## Hints, one level at a time: 1 = where the first fight was and how much shield is missing (two lines), 2 = the
## rule that sets it. [{level, code, args}]; never names a node to change
func hint(level: int) -> Array:
	var out: Array = []
	if level <= 0 or not goal():
		return out
	var j := judge()
	if String(j["state"]) == V_PLAN:
		out.append({"level": 1, "code": "walk", "args": []})
	else:
		if int(j["node"]) == GOAL_NODE:
			out.append({"level": 1, "code": "where_ok", "args": [GOAL_NODE]})
		else:
			out.append({"level": 1, "code": "where_early", "args": [int(j["node"]), GOAL_NODE]})
		if int(j["short"]) > 0:
			out.append({"level": 1, "code": "short", "args": [int(j["shield"]), NEED, int(j["short"])]})
		else:
			out.append({"level": 1, "code": "enough", "args": [int(j["shield"]), NEED]})
	if level >= 2:
		out.append({"level": 2, "code": "rule", "args": [int(K.NUMBERS["p3_first"]), int(K.NUMBERS["p3_later"])]})
	return out
#endregion


#region A1 table
## [key, changes in order, seed, expected first fight node, uses left, shield, verdict] (the card's four rows, the
## last change order turned round, the same four on another seed)
const TABLE := [
	["none", [], P.SEED, 1, 2, 16, V_EARLY],
	["only_6", [6], P.SEED, 1, 1, 8, V_EARLY],
	["only_1", [1], P.SEED, 11, 1, 8, V_MET],
	["both", [1, 6], P.SEED, 11, 0, 0, V_SHORT],
	["both_turned", [6, 1], P.SEED, 11, 0, 0, V_SHORT],
	["b_none", [], SEED_B, 1, 2, 16, V_EARLY],
	["b_only_6", [6], SEED_B, 1, 1, 8, V_EARLY],
	["b_only_1", [1], SEED_B, 11, 1, 8, V_MET],
	["b_both", [1, 6], SEED_B, 11, 0, 0, V_SHORT],
	["b_both_turned", [6, 1], SEED_B, 11, 0, 0, V_SHORT],
]


## Play one row: the changes picked and confirmed in order, the planning ended, the route walked.
## {key, seed, changes, events (practice log acts), judge}
static func play(changes: Array, seed_used: int = P.SEED) -> Dictionary:
	var t := fresh(S_STD if seed_used == P.SEED else S_SEED)
	var steps: Array = []
	for id in changes:
		var pk := t.pick(int(id))
		var cf := t.confirm({"id": "row-%d" % int(id), "ver": t.ver})
		steps.append({"pick": String(pk["why"]), "confirm": String(cf["why"]), "res": cf["res"]})
	t.end_plan()
	t.walk_all()
	return {"seed": seed_used, "changes": changes, "steps": steps, "events": events_of(t.practice), "judge": t.judge(), "trial": t}


## The practice log as short lines: [act, ...]
static func events_of(p: P07StarRerollPractice) -> Array:
	var out: Array = []
	for line in p.record.get("log", []):
		var l: Dictionary = line
		match String(l.get("act", "")):
			"reveal":
				out.append("reveal %d %s→%s" % [int(l["id"]), String(l["from"]), "/".join(PackedStringArray(l["types"]))])
			"apply":
				out.append("apply %d %s→%s left %d" % [int(l["id"]), String(l["from"]), String(l["to"]), int(l["left"])])
			"step":
				out.append("step %d→%d" % [int(l["from"]), int(l["to"])])
			"arrive_changed":
				out.append("arrive %d (%s)" % [int(l["id"]), String(l["to"])])
			"fight":
				out.append("fight %d first=%s left %d shield %d" % [int(l["id"]), str(bool(l["first"])), int(l["left"]), int(l["shield"])])
			"fail":
				out.append("fail %d %s" % [int(l["id"]), String(l["type"])])
			"refuse":
				out.append("refuse %d %s" % [int(l["id"]), String(l["why"])])
	return out


## Every A1 row with what it expects and what was met: [{key, seed, changes, want, got, ok, events, types}]
static func table_a1() -> Array:
	var out: Array = []
	for row in TABLE:
		var got := play(row[1], int(row[2]))
		var j: Dictionary = got["judge"]
		var first: Dictionary = j["first"]
		var have := [int(first.get("id", -1)), int(first.get("left", -1)), int(first.get("shield", -1)), String(j["state"])]
		var want := [int(row[3]), int(row[4]), int(row[5]), String(row[6])]
		var types := {}
		for c in j["changed"]:
			types[int(c["id"])] = String(c["to"])
		out.append({"key": String(row[0]), "seed": int(row[2]), "changes": row[1], "want": want, "got": have,
			"ok": want == have, "events": got["events"], "types": types, "ref": int(first.get("ref", -1)),
			"base_ref": int((j["base"] as Dictionary).get("ref", -1))})
	return out


## The chances at the two points from the start: [{id, from, total, chances, out}]
static func chances_a1(seed_used: int = P.SEED) -> Array:
	var t := fresh(S_STD if seed_used == P.SEED else S_SEED)
	var out: Array = []
	for id in t.choices():
		var lk := t.look(int(id))
		out.append({"id": int(id), "from": String(lk["from"]), "total": float(lk["total"]), "chances": lk["chances"], "out": lk["out"],
			"why": String(lk["why"])})
	return out
#endregion


#region A2: steps and boundaries
## Run [param steps] from a fresh [param at]. A step: [op, arg]; ops: pick, cancel, confirm (a new request for the
## pick shown), again (the last request once more), stale (a request for the pick before the last change), choose,
## end, step, back, walk, reset, reload (save, a JSON round trip, read back), switch.
## {trial, whys (one per step), got {...} (see [method got_of])}
static func run_steps(steps: Array, at: String = S_STD) -> Dictionary:
	var t := fresh(at)
	var start := JSON.stringify(t.practice.graph().to_dict())
	var whys: Array = []
	var draws: Array = []
	var repeat := false
	var same_back := true
	var last_req := {}
	var vers: Array = [t.ver]
	var k := 0
	for raw in steps:
		var st: Array = raw
		var op := String(st[0])
		var r := {}
		match op:
			"pick":
				r = t.pick(int(st[1]))
			"cancel":
				r = t.cancel()
			"confirm":
				k += 1
				last_req = {"id": "s%d" % k, "ver": t.ver}
				r = t.confirm(last_req)
				if bool(r["ok"]) and not bool(r["res"].get("repeat", false)):
					draws.append("%d:%s" % [int(r["res"]["id"]), "/".join(PackedStringArray(r["res"]["types"]))])
			"again":
				r = t.confirm(last_req)
				repeat = repeat or bool(r["res"].get("repeat", false))
			"stale":
				k += 1
				r = t.confirm({"id": "s%d" % k, "ver": int(vers[maxi(0, vers.size() - 2)])})
			"choose":
				r = t.choose(int(st[1]))
			"end":
				r = t.end_plan()
			"step":
				r = t.step()
			"back":
				r = t.back()
			"walk":
				r = t.walk_all()
			"reset":
				r = t.reset()
			"reload":
				var before := JSON.stringify([t.practice.record["changed"], t.practice.pending(), t.left(), t.phase])
				t = load_back(JSON.parse_string(JSON.stringify(t.save())))
				var after := JSON.stringify([t.practice.record["changed"], t.practice.pending(), t.left(), t.phase])
				same_back = same_back and before == after
				r = _done()
			"switch":
				r = t.switch(String(st[1]))
		whys.append(String(r.get("why", "")))
		if vers.back() != t.ver:
			vers.append(t.ver)
	var got := got_of(t)
	got["draws"] = draws
	got["repeat"] = repeat
	got["same_back"] = same_back
	got["graph_same"] = JSON.stringify(t.practice.graph().to_dict()) == start
	return {"trial": t, "whys": whys, "got": got}


## What a row checks, read from the trial: uses left, verdict, first fight node and shield, later fights' shields,
## changed nodes, nodes arrived at, fight rows, arrivals logged, a result waiting, the phase
static func got_of(t: P07TrialStar) -> Dictionary:
	var j := t.judge()
	var later: Array = []
	for b in j["later"]:
		later.append(int(b["shield"]))
	var changed: Array = []
	for c in j["changed"]:
		changed.append(int(c["id"]))
	var arrivals := 0
	for line in t.practice.record.get("log", []):
		if String((line as Dictionary).get("act", "")) == "arrive_changed":
			arrivals += 1
	return {"left": t.left(), "state": String(j["state"]), "met": bool(j["met"]), "node": int(j["node"]),
		"shield": int(j["shield"]), "later": later, "changed": changed, "arrived": j["arrived"],
		"fights": (t.practice.record["battles"] as Array).size(), "arrivals": arrivals,
		"pending": not t.practice.pending().is_empty(), "phase": t.phase, "here": t.here()}


## A2 rows: {name, sample, steps, whys, want {...}}. A want key "draws_repeat": every confirm drew the same.
const A2 := [
	{"name": "cancel_free", "sample": S_STD, "steps": [["pick", 1], ["cancel"], ["end"], ["walk"]],
		"whys": ["", "", "", ""], "want": {"left": 2, "state": V_EARLY, "node": 1, "shield": 16, "changed": []}},
	{"name": "no_undo_after_reveal", "sample": S_STD, "steps": [["pick", 1], ["confirm"], ["cancel"]],
		"whys": ["", "", X_NO_DRAFT], "want": {"left": 1, "changed": [1], "state": V_PLAN}},
	{"name": "read_back_locked", "sample": S_STD, "steps": [["pick", 1], ["confirm"], ["reload"], ["pick", 1], ["end"], ["walk"]],
		"whys": ["", "", "", R.N_CHANGED, "", ""], "want": {"left": 1, "changed": [1], "same_back": true, "state": V_MET, "node": 11, "shield": 8}},
	{"name": "retry_same_seed", "sample": S_STD, "steps": [["pick", 1], ["confirm"], ["reset"], ["pick", 1], ["confirm"]],
		"whys": ["", "", "", "", ""], "want": {"left": 1, "changed": [1], "draws_repeat": true}},
	{"name": "two_waits_read_back", "sample": S_TWO, "steps": [["pick", 1], ["confirm"], ["reload"], ["end"], ["choose", 0], ["end"], ["walk"]],
		"whys": ["", "", "", R.W_PENDING, "", "", ""], "want": {"left": 1, "changed": [1], "same_back": true, "pending": false, "state": V_MET, "met": false}},
	{"name": "later_fight", "sample": S_STD, "steps": [["pick", 6], ["confirm"], ["end"], ["walk"]],
		"whys": ["", "", "", ""], "want": {"state": V_EARLY, "node": 1, "shield": 8, "later": [4], "fights": 2}},
	{"name": "later_fight_none", "sample": S_STD, "steps": [["end"], ["walk"]],
		"whys": ["", ""], "want": {"state": V_EARLY, "node": 1, "shield": 16, "later": [8], "fights": 2}},
	{"name": "arrive_back_again", "sample": S_STD, "steps": [["pick", 1], ["confirm"], ["end"], ["step"], ["back"], ["step"], ["walk"]],
		"whys": ["", "", "", "", "", "", ""], "want": {"arrived": [1], "arrivals": 1, "fights": 1, "state": V_MET, "node": 11}},
	{"name": "fight_back_again", "sample": S_STD, "steps": [["end"], ["step"], ["back"], ["step"], ["walk"]],
		"whys": ["", "", "", "", ""], "want": {"fights": 2, "state": V_EARLY, "node": 1, "shield": 16, "later": [8]}},
	{"name": "repeat_click", "sample": S_STD, "steps": [["pick", 1], ["pick", 1], ["confirm"], ["again"], ["pick", 1]],
		"whys": ["", "", "", "", R.N_CHANGED], "want": {"left": 1, "repeat": true, "changed": [1]}},
	{"name": "stale", "sample": S_STD, "steps": [["pick", 1], ["pick", 6], ["stale"]],
		"whys": ["", "", X_STALE], "want": {"left": 2, "changed": []}},
	{"name": "protected", "sample": S_STD, "steps": [["pick", 14], ["pick", 17], ["confirm"]],
		"whys": [R.N_HUNTER, R.N_ANCHOR, X_NO_PICK], "want": {"left": 2, "changed": [], "graph_same": true}},
	{"name": "too_far", "sample": S_STD, "steps": [["pick", 11], ["pick", 19], ["pick", 5]],
		"whys": [R.N_FAR, R.N_NEEDS_FAR, X_OFF], "want": {"left": 2, "graph_same": true}},
	{"name": "walk_first", "sample": S_STD, "steps": [["step"], ["pick", 1], ["end"], ["pick", 1], ["confirm"]],
		"whys": [X_PLANNING, "", "", X_WALKING, X_WALKING], "want": {"left": 2, "changed": [], "phase": PH_WALK}},
	{"name": "battle_only", "sample": S_ONLY, "steps": [["pick", 1], ["pick", 3], ["confirm"]],
		"whys": [R.N_NO_CANDIDATE, R.N_NO_CANDIDATE, X_NO_PICK], "want": {"left": 2, "changed": [], "graph_same": true}},
	{"name": "special_only", "sample": S_SPECIAL, "steps": [["pick", 1], ["pick", 4], ["confirm"]],
		"whys": [R.N_SPECIAL, R.N_SPECIAL, X_NO_PICK], "want": {"left": 2, "changed": [], "graph_same": true}},
	{"name": "build_fail", "sample": S_FAIL, "steps": [["pick", 10], ["confirm"], ["confirm"]],
		"whys": ["", P.X_BUILD, P.X_BUILD], "want": {"left": 2, "changed": [], "graph_same": true}},
]


## What a row missed: [key, want, got] (empty = met)
static func misses(row: Dictionary) -> Array:
	var ran := run_steps(row["steps"], String(row["sample"]))
	var out: Array = []
	if str(ran["whys"]) != str(row["whys"]):
		out.append(["whys", row["whys"], ran["whys"]])
	var got: Dictionary = ran["got"]
	var want: Dictionary = row["want"]
	for k in want:
		if k == "draws_repeat":
			var d: Array = got["draws"]
			var same := d.size() >= 2
			for x in d:
				same = same and x == d[0]
			if same != bool(want[k]):
				out.append([k, want[k], d])
		elif str(got.get(k, null)) != str(want[k]):
			out.append([k, want[k], got.get(k, null)])
	return out
#endregion

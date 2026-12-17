## P07-T10: a free practice "the scavenger's way back, at most one point of time more" (practice only).
##
## The trial copies a fixed start: the L2-08 sample map, the scavenger holding 07S4 (翻口袋) and 07S2 (再找一遍), the
## walk 0 → 4 → 8 already made this chapter (4 and 8 are first visits, nothing judged). The segment starts at 8 and
## ends at the exit 6; the shortest way 8 → 4 → 5 → 6 passes 4 once more: a normal node's first walking return this
## chapter, one judgement. The rules, rolls, pool, landing and item identities are the real L2-08 practice
## ([P07ScavengerReturnPractice]); the trial only keeps the player's acts and replays them on a fresh copy, so
## an undo, a retry or a change of sample is the same replay without the last act (or with none).
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was (no
## time, roll or item is spent). The verdict reads only what the replay really did: reached the end, at least one new
## item really found in this segment (no older ground items, pick-ups or last chapter's finds), extra time (the
## segment's time minus the plain run's time on the same copy) at most 1. Never the sample's name, the keys pressed or
## a guessed chance.
class_name P07TrialReturn
extends RefCounted

const PR := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

const CARDS: Array[String] = ["07S4", "07S2"]
## Walked before the segment (first visits, never judged)
const PRELUDE: Array[int] = [4, 8]
const START := 8
const END := 6
## The normal node the plain way passes again
const SPOT := 4
const EXTRA_MAX := 1
const PAY := 1
const LEFT := 5            # time left at the segment's start (the plain way costs 3)

#region samples (the seeds are found by the local streams of L2-08; see tools/p07/p07_trial_return.gd --seeds)
const S_LATE := "late"      # first roll in [35%, 50%), the second try misses: the pocket finds, waiting does not
const S_WAIT := "wait"      # first roll above 50%, second below 20%: waiting for the miss finds
const S_DRY := "dry"        # both miss
const S_LUCKY := "lucky"    # the plain judgement finds
const S_THIRD := "third"    # two hits this chapter already: a find is the third
const S_FULL := "full"      # three hits this chapter: no judgement
const S_EMPTY := "empty"    # the constructed empty pool: a hit finds nothing
const S_TIGHT := "tight"    # time left = the plain way: nothing can be paid
const SAMPLES: Array[String] = [S_LATE, S_WAIT, S_DRY, S_LUCKY, S_THIRD, S_FULL, S_EMPTY, S_TIGHT]
const SAMPLE := {
	S_LATE: {"seed": 0},
	S_WAIT: {"seed": 14},
	S_DRY: {"seed": 5},
	S_LUCKY: {"seed": 1},
	S_THIRD: {"seed": 1, "hits": 2},
	S_FULL: {"seed": 1, "hits": 3},
	S_EMPTY: {"seed": 1, "map": "empty"},
	S_TIGHT: {"seed": 0, "left": 3},
}
#endregion

#region refusals ("" = done)
const W_OK := ""
const W_NO_ROAD := "no_road"         # not a neighbour / no way there
const W_NO_TIME := "no_time"         # after this the end is out of reach
const W_PENDING := "pending"         # the empty return waits: try again or let it be
const W_NO_PENDING := "no_pending"   # nothing waits (a second confirm)
const W_ARMED := "armed"             # the pocket is set already
const W_NOT_ARMED := "not_armed"
const W_FULL := "full"               # three hits this chapter: the pocket is off
const W_JUDGED := "judged"           # no judgement left on this segment
const W_AT_END := "at_end"           # the end is reached: the result is in
const W_NO_ACT := "no_act"           # nothing to undo
const W_SAMPLE := "sample"           # unknown sample
const W_NO_WALK := "no_walk"         # no walk under way
const W_HINTS := "hints"             # both hints shown
#endregion

#region states and gaps
const ST_GOING := "going"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const G_NO_CHANCE := "no_chance"     # no judgement happened on this segment
const G_NOT_FOUND := "not_found"     # judged, nothing new found
const G_OVER := "over"               # more than one point of extra time
#endregion


#region the trial
static func fresh(sample: String = S_LATE) -> Dictionary:
	return {"sample": sample if SAMPLE.has(sample) else S_LATE, "acts": [], "hint": 0, "goal": false}


## The practice copy the trial runs on, before any act
static func base_copy(sample: String) -> P07ScavengerReturnPractice:
	var cfg: Dictionary = SAMPLE.get(sample, SAMPLE[S_LATE])
	var p := PR.open(String(cfg.get("map", "loop")), CARDS, {"seed": int(cfg["seed"])})
	for id in PRELUDE:
		p.step_to(id)
	if cfg.has("hits"):
		(p.record["hits"] as Dictionary)[str(p.chapter())] = int(cfg["hits"])
	return p


static func left0(sample: String) -> int:
	return int((SAMPLE.get(sample, {}) as Dictionary).get("left", LEFT))


## Replays [param acts] on a fresh copy: {p, c0, left, end}
static func run(sample: String, acts: Array) -> Dictionary:
	var p := base_copy(sample)
	var c0 := p.clock()
	for a in acts:
		_apply(p, a as Dictionary)
	return {"p": p, "c0": c0, "left": left0(sample) - (p.clock() - c0), "end": p.here() == END and p.pending().is_empty()}


static func _apply(p: P07ScavengerReturnPractice, a: Dictionary) -> void:
	match String(a["a"]):
		"arm":
			p.arm_pocket(true)
		"disarm":
			p.arm_pocket(false)
		"step":
			p.step_to(int(a["to"]))
		"walk":
			p.walk_to(int(a["to"]), true)
		"on":
			p.walk_on()
		"stop":
			p.stop_walk()
		"again":
			p.again()
		"pass":
			p.pass_again()


## The shortest time from [param from] to the end (any node; -1 = no way)
static func fee_from(p: P07ScavengerReturnPractice, from: int) -> int:
	var g := p.graph()
	var cost := {from: 0}
	var frontier: Array[int] = [from]
	while not frontier.is_empty():
		var best := 0
		for i in frontier.size():
			if int(cost[frontier[i]]) < int(cost[frontier[best]]):
				best = i
		var at: int = frontier.pop_at(best)
		if at == END:
			return int(cost[at])
		for nb in MapNavigator.available_moves(g, at):
			var intent := MapNavigator.resolve_step(g, at, nb)
			if intent == null:
				continue
			var c := int(cost[at]) + p.travel().cost_of(intent)
			if not cost.has(nb) or c < int(cost[nb]):
				cost[nb] = c
				if not frontier.has(nb):
					frontier.append(nb)
	return -1


## Would entering [param id] now be judged with the pocket set (then it pays 1 more)
static func _pays_at(p: P07ScavengerReturnPractice, id: int) -> int:
	if not bool(p.record["pocket"]):
		return 0
	return PAY if String(p.look(id)["judge"]) == R.J_OK else 0


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": null}


static func _with(t: Dictionary, act: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	(n["acts"] as Array).append(act)
	return n


## Why [param act] is refused now ("" = it can be done)
static func why_not(t: Dictionary, act: Dictionary) -> String:
	var s := run(String(t["sample"]), t["acts"])
	var p: P07ScavengerReturnPractice = s["p"]
	var left := int(s["left"])
	var kind := String(act.get("a", ""))
	if bool(s["end"]):
		return W_AT_END
	match kind:
		"arm":
			if bool(p.record["pocket"]):
				return W_ARMED
			if p.busy_why() != "":
				return W_PENDING
			if p.hits() >= R.MAX_HITS:
				return W_FULL
			if left - PAY < fee_from(p, p.here()):
				return W_NO_TIME
			return W_OK
		"disarm":
			return W_OK if bool(p.record["pocket"]) else W_NOT_ARMED
		"step":
			if p.busy_why() != "":
				return W_PENDING
			var to := int(act.get("to", -1))
			var intent := MapNavigator.resolve_step(p.graph(), p.here(), to)
			if intent == null:
				return W_NO_ROAD
			if left - p.travel().cost_of(intent) - _pays_at(p, to) < fee_from(p, to):
				return W_NO_TIME
			return W_OK
		"walk":
			if p.busy_why() != "":
				return W_PENDING
			var to := int(act.get("to", -1))
			var route := p.walk_path(to)
			if route.is_empty():
				return W_NO_ROAD
			var need := 0
			var at := p.here()
			for id in route:
				need += p.travel().cost_of(MapNavigator.resolve_step(p.graph(), at, id))
				at = id
			need += _route_pays(p, route)
			if left - need < fee_from(p, to):
				return W_NO_TIME
			return W_OK
		"on":
			if p.busy_why() != "":
				return W_PENDING
			return W_OK if p.walking() else W_NO_WALK
		"stop":
			return W_OK if p.walking() else W_NO_WALK
		"again":
			if String(p.pending().get("kind", "")) != "again":
				return W_NO_PENDING
			if left - PAY < fee_from(p, p.here()):
				return W_NO_TIME
			return W_OK
		"pass":
			return W_OK if String(p.pending().get("kind", "")) == "again" else W_NO_PENDING
	return W_NO_ROAD


## The pocket's pay on a walk: 1 if one of the route's nodes would be judged (the first such one pays)
static func _route_pays(p: P07ScavengerReturnPractice, route: Array) -> int:
	if not bool(p.record["pocket"]):
		return 0
	var at := p.here()
	for id in route:
		var seen: bool = p.travel().arrivals.has(id)
		var judged := not p.judged_of(id).is_empty()
		var intent := MapNavigator.resolve_step(p.graph(), at, int(id))
		var walked := intent != null and intent.kind == MoveIntent.STEP
		if R.judge_why(p.origin_of(int(id)), walked, seen, judged, p.hits(), int(id) == 0) == R.J_OK:
			return PAY
		at = int(id)
	return 0


static func act(t: Dictionary, a: Dictionary) -> Dictionary:
	var why := why_not(t, a)
	if why != W_OK:
		return _no(t, why)
	var n := _with(t, a)
	return _ok(n, result(n))


static func step(t: Dictionary, to: int) -> Dictionary:
	return act(t, {"a": "step", "to": to})


static func walk(t: Dictionary, to: int) -> Dictionary:
	return act(t, {"a": "walk", "to": to})


static func walk_on(t: Dictionary) -> Dictionary:
	return act(t, {"a": "on"})


static func stop(t: Dictionary) -> Dictionary:
	return act(t, {"a": "stop"})


## 07S4 before the judgement (pays when it is judged, not now)
static func arm(t: Dictionary) -> Dictionary:
	return act(t, {"a": "arm"})


static func disarm(t: Dictionary) -> Dictionary:
	return act(t, {"a": "disarm"})


## 07S2 on the empty return: pay 1, one more try
static func again(t: Dictionary) -> Dictionary:
	return act(t, {"a": "again"})


## Let the empty return be (nothing paid)
static func pass_again(t: Dictionary) -> Dictionary:
	return act(t, {"a": "pass"})


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	return _ok(n, result(n))


## Back to the same start (the sample, the hints read and the goal kept)
static func retry(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["acts"] = []
	return _ok(n, result(n))


static func change_sample(t: Dictionary, sample: String) -> Dictionary:
	if not SAMPLE.has(sample):
		return _no(t, W_SAMPLE)
	var n := fresh(sample)
	n["goal"] = bool(t.get("goal", false))
	return _ok(n, result(n))


## The goal shown (the practice opens with it folded)
static func show_goal(t: Dictionary, on: bool = true) -> Dictionary:
	var n := t.duplicate(true)
	n["goal"] = on
	return _ok(n)


static func hint(t: Dictionary) -> Dictionary:
	if int(t.get("hint", 0)) >= 2:
		return _no(t, W_HINTS)
	var n := t.duplicate(true)
	n["hint"] = int(t.get("hint", 0)) + 1
	return _ok(n, hints(n))
#endregion


#region reading a run
## What one run did on the segment: {time, extra?, left, end, judges, agains, paid, hits, found: [{uid, id, node,
## where}], gaps, why_none}
static func account(s: Dictionary) -> Dictionary:
	var p: P07ScavengerReturnPractice = s["p"]
	var c0 := int(s["c0"])
	var judges := 0
	var agains := 0
	var paid := 0
	var hit_rows := 0
	var passes: Array = []
	var started := false
	for line in p.record["log"]:
		var act_name := String(line.get("act", ""))
		if not started:
			if act_name == "step" and int(line.get("from", -1)) == START:
				started = true
			elif act_name == "walk":
				started = true
			else:
				continue
		match act_name:
			"judge":
				judges += 1
				if bool(line.get("pocket", false)):
					paid += PAY
			"again":
				agains += 1
				paid += PAY
			"hit":
				hit_rows += 1
			"pass":
				passes.append({"id": int(line["id"]), "why": String(line["why"])})
	var found: Array = []
	for b in p.record["batches"]:
		for u in b["uids"]:
			var row: Dictionary = (p.record["trace"] as Dictionary)[str(int(u))]
			found.append({"uid": int(u), "id": String(row["id"]), "node": int(row["node"]), "where": String(row["where"])})
	var why_none := ""
	for ps in passes:
		if p.origin_of(int(ps["id"])) == "pool" and String(ps["why"]) != R.J_FIRST:
			why_none = String(ps["why"])
	var empty := false
	var jr: Dictionary = p.judged_of(SPOT)
	if String(jr.get("result", "")) == "empty":
		empty = true
	return {
		"time": p.clock() - c0, "left": int(s["left"]), "end": bool(s["end"]), "at": p.here(),
		"judges": judges, "agains": agains, "paid": paid, "hits": hit_rows, "hits_chapter": p.hits(),
		"found": found, "why_none": why_none, "empty": empty, "pending": not p.pending().is_empty(),
		"pocket": bool(p.record["pocket"]),
	}


## The plain run on the same copy: walk the shortest way, let an empty return be, pay nothing
static func plain_acts() -> Array:
	return [{"a": "step", "to": 4}, {"a": "pass"}, {"a": "step", "to": 5}, {"a": "step", "to": 6}]


static func plain(sample: String) -> Dictionary:
	var p := base_copy(sample)
	var c0 := p.clock()
	for a in plain_acts():
		if String(a["a"]) == "pass" and String(p.pending().get("kind", "")) != "again":
			continue
		_apply(p, a)
	return account({"p": p, "c0": c0, "left": left0(sample) - (p.clock() - c0), "end": p.here() == END and p.pending().is_empty()})


## The two runs side by side and the verdict: {state, met, gaps, base, mine, fee, extra}
static func result(t: Dictionary) -> Dictionary:
	var sample := String(t["sample"])
	var base := plain(sample)
	var mine := account(run(sample, t["acts"]))
	var fee := int(base["time"])
	var extra := int(mine["time"]) - fee
	base["extra"] = 0
	mine["extra"] = extra
	var gaps: Array[String] = []
	if not bool(mine["end"]):
		return {"state": ST_GOING, "met": false, "gaps": gaps, "base": base, "mine": mine, "fee": fee, "extra": extra}
	if int(mine["judges"]) == 0:
		gaps.append(G_NO_CHANCE)
	elif (mine["found"] as Array).is_empty():
		gaps.append(G_NOT_FOUND)
	if extra > EXTRA_MAX:
		gaps.append(G_OVER)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "met": gaps.is_empty(), "gaps": gaps, "base": base,
		"mine": mine, "fee": fee, "extra": extra}


## What the screen shows now: {here, left, fee_left, pocket, chance, again, hits, spot, pending, can: {act: why}}
static func snapshot(t: Dictionary) -> Dictionary:
	var s := run(String(t["sample"]), t["acts"])
	var p: P07ScavengerReturnPractice = s["p"]
	var spot_look: Dictionary = p.look(SPOT) if p.here() != SPOT else {"judge": ""}
	var jr := p.judged_of(SPOT)
	var spot := "open"
	if not jr.is_empty():
		spot = "judged"
	elif p.hits() >= R.MAX_HITS:
		spot = "full"
	var moves: Array = []
	for nb in MapNavigator.available_moves(p.graph(), p.here()):
		moves.append({"to": nb, "why": why_not(t, {"a": "step", "to": nb})})
	return {
		"sample": String(t["sample"]), "here": p.here(), "left": int(s["left"]), "fee_left": fee_from(p, p.here()),
		"pocket": bool(p.record["pocket"]), "chance": R.chance_of(bool(p.record["pocket"])), "again": R.AGAIN_CHANCE,
		"hits": p.hits(), "max_hits": R.MAX_HITS, "spot": spot, "spot_judge": String(spot_look.get("judge", "")),
		"pending": String(p.pending().get("kind", "")), "end": bool(s["end"]), "moves": moves,
		"visited": p.travel().arrivals.keys(), "judged": jr.duplicate(), "acts": (t["acts"] as Array).size(),
		"can": {
			"arm": why_not(t, {"a": "arm"}), "disarm": why_not(t, {"a": "disarm"}),
			"again": why_not(t, {"a": "again"}), "pass": why_not(t, {"a": "pass"}),
			"on": why_not(t, {"a": "on"}), "stop": why_not(t, {"a": "stop"}),
		},
	}


## Two levels: [{key, args}]. 1: the chance on this segment and the time to spend; 2: before vs after the miss
static func hints(t: Dictionary, level: int = -1) -> Array:
	var lv := int(t.get("hint", 0)) if level < 0 else level
	var out: Array = []
	if lv <= 0:
		return out
	var p := base_copy(String(t["sample"]))
	var spare := left0(String(t["sample"])) - fee_from(p, START)
	if p.hits() >= R.MAX_HITS:
		out.append({"key": "h_full", "args": [R.MAX_HITS]})
	else:
		out.append({"key": "h_chance", "args": [SPOT, int(R.CHANCE * 100)]})
	out.append({"key": "h_spare" if spare > 0 else "h_no_spare", "args": [fee_from(p, START), spare]})
	if lv >= 2:
		out.append({"key": "h_pocket", "args": [PAY, int(R.CHANCE * 100), int(R.POCKET_CHANCE * 100)]})
		out.append({"key": "h_again", "args": [PAY, int(R.AGAIN_CHANCE * 100)]})
		out.append({"key": "h_both", "args": [PAY * 2, EXTRA_MAX]})
	return out
#endregion

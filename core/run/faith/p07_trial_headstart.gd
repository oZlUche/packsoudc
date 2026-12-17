## P07-T23: a free practice "block the first blow, let Head Start add once more" for Andreus (practice only).
##
## Andreus holds Head Start (01P1) and one Seeing Through (识破), with a fixed run of three acts: his own hit, the foe's
## direct blow (8 still to take after the original defence, sample roll 99 so no chance dodge), his own hit again.
## Insight is a given pre-fight state (1 or 2 layers), never switched mid-fight and not a free scouting. The player
## picks a start sample, predicts the second hit's extra damage, then reveals the acts one by one or all at once; a pick
## can be changed to compare, and a wrong guess never touches the verdict.
##
## Insight 1 is the original; the player's pick is its own copy. Each copy calls [code]P07AndreusCombosDodge.fresh[/code]
## (head on, see 1, insight 1 or 2, the rest default: no Wait, no Feint) and then the module's events in order with their
## own ids. The goal: Seeing Through blocks this blow, no life lost, and the two own hits add 3 and 6. It is read from
## the receipts (the absorbed amount, the real loss, Seeing Through used, insight unchanged, both Head Start sources),
## never from the total, the keys or the insight number. Both columns always run the same event sequence.
##
## Other scenes (A2) change one step of the run (a self loss, a lost first point, a fully blocked blow, a counter or a
## miss, a multi-segment hit, a trailing blow) and are only compared, with a conclusion of their own.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was. The
## trial keeps the acts and replays them from a fresh state, so an undo, a re-pick, a scene switch or a reopen is the same
## replay: no Seeing Through, hit count or old hint is carried over.
class_name P07TrialHeadstart
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const ORIGINAL_INSIGHT := 1
const PICKS: Array[int] = [1, 2]
const GUESSES: Array[int] = [0, 3, 6, 9]
const ROLL := 99
const BLOW := 8

## Scenes: the main run (A1) and the A2 comparisons
const SC_MAIN := "main"
const SC_SELF := "self_loss"      # own hit, other_loss 1, blow, own hit
const SC_PREFIX := "prefix"       # other_loss 1, own hit, blow, own hit
const SC_ZERO := "zero"           # own hit, a blow fully held by the original defence (0), own hit
const SC_COUNTER := "counter"     # own hit, blow, a counter, then one more own hit
const SC_MISS := "miss"           # own hit, blow, an own miss, then one more own hit
const SC_MULTI := "multi"         # own 3-segment hit, blow, own hit
const SC_TAIL := "tail"           # the main run, then another direct blow of 1 (roll 99)
const SCENES: Array[String] = [SC_MAIN, SC_SELF, SC_PREFIX, SC_ZERO, SC_COUNTER, SC_MISS, SC_MULTI, SC_TAIL]

## Refusals
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
const W_ALL := "all_shown"        # every act is shown already
const W_NONE := "none_shown"      # nothing shown yet to send again

## Verdict
const G_SHOW := "show"            # not all acts revealed
const G_BLOCK := "block"          # the blow was not fully held by Seeing Through
const G_LOSS := "loss"            # life was lost
const G_SECOND := "second"        # the two hits did not add 3 and 6
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const ST_COMPARE := "compare"     # an A2 scene: compared only


static func _hit(id: String, segments := 1) -> Dictionary:
	return {"side": "me", "id": id, "kind": D.M_OWN, "hit": true, "segments": segments}


static func _blow(id: String, loss: int) -> Dictionary:
	return {"side": "foe", "id": id, "kind": D.F_HIT, "loss": loss, "roll": ROLL}


static func _self(id: String) -> Dictionary:
	return {"side": "loss", "id": id, "amount": 1}


## The event run of a scene (ids differ; times rise by one second)
static func events(scene: String) -> Array:
	var out: Array = []
	match scene:
		SC_MAIN:
			out = [_hit("m1"), _blow("f1", BLOW), _hit("m2")]
		SC_SELF:
			out = [_hit("m1"), _self("x1"), _blow("f1", BLOW), _hit("m2")]
		SC_PREFIX:
			out = [_self("x1"), _hit("m1"), _blow("f1", BLOW), _hit("m2")]
		SC_ZERO:
			out = [_hit("m1"), _blow("f1", 0), _hit("m2")]
		SC_COUNTER:
			out = [_hit("m1"), _blow("f1", BLOW), {"side": "me", "id": "c1", "kind": D.M_COUNTER, "hit": true}, _hit("m2")]
		SC_MISS:
			out = [_hit("m1"), _blow("f1", BLOW), {"side": "me", "id": "m2", "kind": D.M_OWN, "hit": false}, _hit("m3")]
		SC_MULTI:
			out = [_hit("m1", 3), _blow("f1", BLOW), _hit("m2")]
		SC_TAIL:
			out = [_hit("m1"), _blow("f1", BLOW), _hit("m2"), _blow("f2", 1)]
	for i in out.size():
		(out[i] as Dictionary)["t"] = (i + 1) * 10
	return out


#region trial
static func fresh(scene := SC_MAIN) -> Dictionary:
	return {"scene": scene if SCENES.has(scene) else SC_MAIN, "pick": 0, "guess": -1, "acts": [], "hint": 0, "goal": false}


## The module's start for one copy
static func start(insight: int) -> Dictionary:
	return D.fresh({"head": true, "see": 1, "insight": insight})


## Run the shown acts on a fresh copy: {s, shown, rows: [{ev, res}], why}
static func run(scene: String, insight: int, acts: Array) -> Dictionary:
	var evs := events(scene)
	var s := start(insight)
	var shown := 0
	var last := -1
	var rows: Array = []
	for a in acts:
		var idxs: Array = []
		match String(a[0]):
			"step":
				if shown >= evs.size():
					return {"s": s, "shown": shown, "rows": rows, "why": W_ALL}
				idxs = [shown]
			"all":
				if shown >= evs.size():
					return {"s": s, "shown": shown, "rows": rows, "why": W_ALL}
				idxs = range(shown, evs.size())
			"resend":
				if last < 0:
					return {"s": s, "shown": shown, "rows": rows, "why": W_NONE}
				idxs = [last]
			_:
				return {"s": s, "shown": shown, "rows": rows, "why": W_BAD}
		for i in idxs:
			var ev: Dictionary = evs[i]
			var r := send(s, ev)
			s = r["state"]
			rows.append({"ev": ev, "res": r["res"]})
			if String(a[0]) != "resend":
				shown = int(i) + 1
				last = int(i)
	return {"s": s, "shown": shown, "rows": rows, "why": W_OK}


static func send(s: Dictionary, ev: Dictionary) -> Dictionary:
	match String(ev["side"]):
		"me":
			return D.mine(s, ev)
		"foe":
			return D.foe(s, ev)
	return D.other_loss(s, ev)


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func _try(t: Dictionary, a: Array) -> Dictionary:
	var acts: Array = (t["acts"] as Array).duplicate(true)
	acts.append(a)
	var out := run(String(t["scene"]), ORIGINAL_INSIGHT, acts)
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	n["acts"] = acts
	return _ok(n)
#endregion


#region ops
## Pick the start sample (insight 1 or 2); the shown acts stay and are replayed on the new copy
static func pick(t: Dictionary, insight: int) -> Dictionary:
	if not PICKS.has(insight):
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["pick"] = insight
	return _ok(n)


## Predict the second hit's extra damage (never judged)
static func guess(t: Dictionary, value: int) -> Dictionary:
	if not GUESSES.has(value):
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["guess"] = value
	return _ok(n)


static func step(t: Dictionary) -> Dictionary:
	return _try(t, ["step"])


static func reveal_all(t: Dictionary) -> Dictionary:
	return _try(t, ["all"])


## Send the last shown act again (same id: the module returns its first answer)
static func resend(t: Dictionary) -> Dictionary:
	return _try(t, ["resend"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(String(t["scene"]))
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func switch_scene(t: Dictionary, scene: String) -> Dictionary:
	if not SCENES.has(scene):
		return _no(t, W_BAD)
	var n := fresh(scene)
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
## One copy read from its receipts
static func side(scene: String, insight: int, acts: Array) -> Dictionary:
	var out := run(scene, insight, acts)
	var s: Dictionary = out["s"]
	var gains: Array = []
	var blows: Array = []
	var lines: Array = []
	for row in out["rows"]:
		var ev: Dictionary = row["ev"]
		var res: Dictionary = row["res"]
		var again := bool(res.get("replay", false))
		lines.append({"id": String(ev["id"]), "side": String(ev["side"]), "kind": String(ev.get("kind", "")), "replay": again,
			"head": int(res.get("head", 0)), "head_n": int(res.get("head_n", 0)), "hit": bool(ev.get("hit", false)),
			"segments": int(ev.get("segments", 1)), "loss_in": int(res.get("loss_in", ev.get("amount", 0))),
			"absorbed": int(res.get("absorbed", 0)), "loss": int(res.get("loss", 0)), "src": String(res.get("src", "")),
			"roll": int(res.get("roll", -1)), "pct": int(res.get("pct", -1))})
		if again:
			continue
		if String(ev["side"]) == "me" and String(ev.get("kind", "")) == D.M_OWN and bool(ev.get("hit", false)):
			gains.append(int(res.get("head", 0)))
		if String(ev["side"]) == "foe":
			blows.append({"id": String(ev["id"]), "loss_in": int(res["loss_in"]), "absorbed": int(res["absorbed"]), "loss": int(res["loss"])})
	return {"insight": insight, "insight_after": int(s["insight"]), "see_used": bool(s["see_used"]), "lost": int(s["lost"]),
		"head_over": bool(s["head_over"]), "head_n": int(s["head_n"]), "gains": gains, "total": D.head_total(s),
		"blows": blows, "lines": lines, "shown": int(out["shown"]), "count": events(scene).size(),
		"see_cap": D.SEE_BASE + D.SEE_PER_INSIGHT * insight}


## The main run's verdict on one copy
static func judge(sd: Dictionary) -> Dictionary:
	if int(sd["shown"]) == 0:
		return {"state": ST_NONE, "gaps": [G_SHOW]}
	var gaps: Array = []
	if int(sd["shown"]) < int(sd["count"]):
		gaps.append(G_SHOW)
	var blows: Array = sd["blows"]
	if blows.is_empty() or int(blows[0]["absorbed"]) <= 0 or int(blows[0]["loss"]) > 0:
		if not blows.is_empty():
			gaps.append(G_BLOCK)
	if int(sd["lost"]) > 0:
		gaps.append(G_LOSS)
	if int(sd["shown"]) >= int(sd["count"]) and sd["gains"] != [3, 6]:
		gaps.append(G_SECOND)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps}


static func result(t: Dictionary) -> Dictionary:
	var scene := String(t["scene"])
	var orig := side(scene, ORIGINAL_INSIGHT, t["acts"])
	var mine := side(scene, int(t["pick"]), t["acts"]) if int(t["pick"]) > 0 else {}
	var out := {"scene": scene, "original": orig, "mine": mine, "pick": int(t["pick"]), "guess": int(t["guess"]),
		"shown": int(orig["shown"]), "count": int(orig["count"])}
	if mine.is_empty():
		out["state"] = ST_NONE
		out["gaps"] = []
	elif scene != SC_MAIN:
		out["state"] = ST_COMPARE
		out["gaps"] = []
	else:
		var j := judge(mine)
		out["state"] = String(j["state"])
		out["gaps"] = j["gaps"]
	# the second own hit's extra on the player's copy (the guess is checked against it, never judged)
	var second := -1
	if not mine.is_empty() and (mine["gains"] as Array).size() >= 2:
		second = int(mine["gains"][1])
	out["second"] = second
	out["guess_right"] = second >= 0 and int(t["guess"]) == second
	return out


static func snapshot(t: Dictionary) -> Dictionary:
	var r := result(t)
	r["acts"] = (t["acts"] as Array).duplicate(true)
	r["hint"] = int(t["hint"])
	return r


## The hints by level: [[key, args], …]. Level 1 marks the breaking event and the real loss; level 2 sets
## "4 + 2 per insight" against the blow and what is missing.
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	if int(t["hint"]) < 1:
		return out
	var r := result(t)
	var sd: Dictionary = r["mine"] if not (r["mine"] as Dictionary).is_empty() else r["original"]
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	elif int(sd["shown"]) < int(sd["count"]):
		out.append(["h_show", [int(sd["count"]) - int(sd["shown"])]])
	var broke := ""
	var lost := 0
	for line in sd["lines"]:
		if bool(line["replay"]):
			continue
		if int(line["loss"]) > 0:
			broke = String(line["id"])
			lost = int(line["loss"])
			break
	if broke != "":
		out.append(["h_break", [broke, lost]])
	elif String(r["state"]) != ST_MET:
		out.append(["h_kept", []])
	if int(t["hint"]) >= 2:
		var blow := BLOW
		for b in sd["blows"]:
			blow = int(b["loss_in"])
			break
		out.append(["h_see", [D.SEE_BASE, D.SEE_PER_INSIGHT, int(sd["insight"]), int(sd["see_cap"]), blow, maxi(0, blow - int(sd["see_cap"]))]])
	return out
#endregion

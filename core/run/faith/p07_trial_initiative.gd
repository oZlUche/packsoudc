## P07-T26: a free practice "cut more with the ambush, or land the first hit first" for Andreus (practice only).
##
## Andreus carries one Wait (乘机, 01S? "wait"), meets a foe of 200 life and picks a plain ambush or one with Rush
## (抢先一步). After the pick he predicts who acts first, then the acts are revealed in time order (tenths of a second):
## the ambush, both first acts and his second own hit. The goal: an own hit lands before the foe's first act and takes
## Wait's 8. The ambush cut and the total damage are only compared, never judged.
##
## The fixed numbers come from L2-17 [code]P07AndreusCombosScout.compare("two_ways", {}, ["A","E"], 200, 12, 24, rush)[/code]
## (no marks, no probe): plain → foe left 140, foe 1.2 s, me 2.4 s; rush → 160, me 0.9 s, foe 1.2 s. The first acts go to
## a copy made by [code]P07AndreusCombosDodge.fresh({"wait": 1})[/code], in time order, through its [code]mine[/code] and
## [code]foe[/code]. The ambush is not an own hit and is never sent to the module; the foe's plain blow takes roll 99.
## Each Wait receipt is kept.
##
## The original column is the plain ambush; the player's pick is its own copy. Both columns run the same scene; only the
## times and the ambush follow each column's choice. Scenes other than the main run (A2) are compared only.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was. The trial
## keeps its acts and replays them from a fresh state, so an undo, a re-pick, a scene switch or a reopen rebuilds the
## hit marks.
class_name P07TrialInitiative
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const S := preload("res://core/run/faith/p07_andreus_combos_scout.gd")

const FOE_HP := 200
const FOE0 := 12
const ME0 := 24
const ROLL := 99
const SECOND_GAP := 21            # the second own hit comes 2.1 s after the first (constructed: rush → 3.0 s)
const PICK_PLAIN := "plain"
const PICK_RUSH := "rush"
const PICKS: Array[String] = [PICK_PLAIN, PICK_RUSH]
const ORIGINAL := PICK_PLAIN
const GUESS_ME := "me"
const GUESS_FOE := "foe"
const GUESSES: Array[String] = [GUESS_ME, GUESS_FOE]

## Scenes: the main run (A1) and the A2 comparisons
const SC_MAIN := "main"
const SC_MISS := "miss"           # the first own hit misses; another own hit at first + 2.1 s
const SC_DODGED := "dodged"       # the foe's first blow is dodged (roll 0)
const SC_DOT := "dot"             # the foe only has damage over time before the first own hit, no act of its own
const SC_EXTRA := "extra"         # an extra hit before, a counter after the foe's blow
const SC_EARLY := "early"         # my start time 10: rush makes it 0
const SC_TIE_FOE := "tie_foe"     # my start time 27: rush makes 12 against 12, the foe's input first
const SC_TIE_ME := "tie_me"       # the same tie, my input first
const SCENES: Array[String] = [SC_MAIN, SC_MISS, SC_DODGED, SC_DOT, SC_EXTRA, SC_EARLY, SC_TIE_FOE, SC_TIE_ME]

## Refusals
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
const W_NO_PICK := "no_pick"      # nothing to reveal before a pick
const W_ALL := "all_shown"
const W_NONE := "none_shown"

## Verdict
const G_SHOW := "show"            # not all acts revealed
const G_ORDER := "order"          # the foe acted before the first own hit
const G_WAIT := "wait"            # the first own hit did not take 8
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const ST_COMPARE := "compare"


#region scenes
## The fixed numbers of one choice in one scene: {pct, left, foe, me, insight}
static func numbers(scene: String, which: String) -> Dictionary:
	var me0 := ME0
	if scene == SC_EARLY:
		me0 = 10
	elif scene == SC_TIE_FOE or scene == SC_TIE_ME:
		me0 = 27
	var c := S.compare("two_ways", {}, ["A", "E"], FOE_HP, FOE0, me0, which == PICK_RUSH)
	return {"pct": int(c["pct"]), "left": int(c["left"]), "foe": int(c["foe"]), "me": int(c["me"]),
		"insight": int(c["insight"]), "me0": me0}


static func _own(id: String, t: int, hit := true) -> Dictionary:
	return {"side": "me", "id": id, "t": t, "kind": D.M_OWN, "hit": hit}


static func _blow(id: String, t: int, roll := ROLL) -> Dictionary:
	return {"side": "foe", "id": id, "t": t, "kind": D.F_HIT, "loss": 0, "roll": roll}


## The event run of a scene for one choice, sorted by time (ties keep the listed order)
static func events(scene: String, which: String) -> Array:
	var n := numbers(scene, which)
	var me := int(n["me"])
	var fo := int(n["foe"])
	var out: Array = [{"side": "raid", "id": "a1", "t": 0, "pct": int(n["pct"]), "left": int(n["left"])}]
	var acts: Array = []
	match scene:
		SC_MISS:
			acts = [_own("m1", me, false), _blow("f1", fo), _own("m2", me + SECOND_GAP)]
		SC_DODGED:
			acts = [_blow("f1", fo, 0), _own("m1", me), _own("m2", me + SECOND_GAP)]
		SC_DOT:
			acts = [{"side": "foe", "id": "d1", "t": fo, "kind": D.F_DOT, "loss": 0}, _own("m1", me), _own("m2", me + SECOND_GAP)]
		SC_EXTRA:
			acts = [{"side": "me", "id": "e1", "t": 5, "kind": D.M_EXTRA, "hit": true}, _blow("f1", fo),
				{"side": "me", "id": "c1", "t": fo + 1, "kind": D.M_COUNTER, "hit": true}, _own("m1", me), _own("m2", me + SECOND_GAP)]
		SC_TIE_FOE:
			acts = [_blow("f1", fo), _own("m1", me), _own("m2", me + SECOND_GAP)]
		SC_TIE_ME:
			acts = [_own("m1", me), _blow("f1", fo), _own("m2", me + SECOND_GAP)]
		_:
			acts = [_blow("f1", fo), _own("m1", me), _own("m2", me + SECOND_GAP)]
	# stable sort by time: equal times keep the scene's listed order
	var keyed: Array = []
	for i in acts.size():
		keyed.append([int(acts[i]["t"]), i, acts[i]])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for k in keyed:
		out.append(k[2])
	return out
#endregion


#region trial
static func fresh(scene := SC_MAIN) -> Dictionary:
	return {"scene": scene if SCENES.has(scene) else SC_MAIN, "pick": "", "guess": "", "acts": [], "hint": 0, "goal": false}


static func start() -> Dictionary:
	return D.fresh({"wait": 1})


## Run the shown acts on a fresh copy: {s, shown, rows: [{ev, res}], why}
static func run(scene: String, which: String, acts: Array) -> Dictionary:
	var evs := events(scene, which)
	var s := start()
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
			var r := send(s, ev, String(a[0]) == "resend")
			s = r["state"]
			rows.append({"ev": ev, "res": r["res"]})
			if String(a[0]) != "resend":
				shown = int(i) + 1
				last = int(i)
	return {"s": s, "shown": shown, "rows": rows, "why": W_OK}


## One event to the module; the ambush stays outside it (not an own hit)
static func send(s: Dictionary, ev: Dictionary, again := false) -> Dictionary:
	match String(ev["side"]):
		"me":
			return D.mine(s, ev)
		"foe":
			return D.foe(s, ev)
	return {"ok": true, "why": "", "state": s, "res": {"side": "raid", "id": String(ev["id"]), "t": 0, "pct": int(ev["pct"]),
		"left": int(ev["left"]), "replay": again}}


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func _try(t: Dictionary, a: Array) -> Dictionary:
	if String(t["pick"]) == "":
		return _no(t, W_NO_PICK)
	var acts: Array = (t["acts"] as Array).duplicate(true)
	acts.append(a)
	var out := run(String(t["scene"]), String(t["pick"]), acts)
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	n["acts"] = acts
	return _ok(n)
#endregion


#region ops
## Pick the ambush (plain or rush); shown acts stay and are replayed on the new copy
static func pick(t: Dictionary, which: String) -> Dictionary:
	if not PICKS.has(which):
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["pick"] = which
	return _ok(n)


## Predict who acts first (never judged)
static func guess(t: Dictionary, who: String) -> Dictionary:
	if not GUESSES.has(who):
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["guess"] = who
	return _ok(n)


static func step(t: Dictionary) -> Dictionary:
	return _try(t, ["step"])


static func reveal_all(t: Dictionary) -> Dictionary:
	return _try(t, ["all"])


## Send the last shown event again (same id: the module returns its first answer)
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
## One column read from its receipts. first_me / first_foe: time of the first own act that hit or missed (own kind) and
## of the foe's first act of its own (hit or undodgeable); -1 when not shown yet
static func side(scene: String, which: String, acts: Array) -> Dictionary:
	var n := numbers(scene, which)
	var out := run(scene, which, acts)
	var s: Dictionary = out["s"]
	var waits: Array = []
	var lines: Array = []
	var first_me := -1
	var first_foe := -1
	var first_wait := -1
	var raid_shown := false
	for row in out["rows"]:
		var ev: Dictionary = row["ev"]
		var res: Dictionary = row["res"]
		var again := bool(res.get("replay", false))
		var sd := String(ev["side"])
		var kind := String(ev.get("kind", ""))
		lines.append({"id": String(ev["id"]), "side": sd, "kind": kind, "t": int(ev["t"]), "replay": again,
			"hit": bool(ev.get("hit", false)), "wait": int(res.get("wait", 0)), "foe_acted": false,
			"src": String(res.get("src", "")), "dodged": bool(res.get("dodged", false)), "roll": int(res.get("roll", -1)),
			"pct": int(res.get("pct", -1)), "left": int(res.get("left", -1))})
		if again:
			continue
		if sd == "raid":
			raid_shown = true
		elif sd == "me" and kind == D.M_OWN:
			if first_me < 0:
				first_me = int(ev["t"])
			if bool(ev.get("hit", false)):
				waits.append(int(res.get("wait", 0)))
				if first_wait < 0:
					first_wait = int(res.get("wait", 0))
		elif sd == "foe" and kind in [D.F_HIT, D.F_UNDODGEABLE] and first_foe < 0:
			first_foe = int(ev["t"])
	var total := 0
	for w in waits:
		total += int(w)
	return {"pick": which, "pct": int(n["pct"]), "left": int(n["left"]), "cut": FOE_HP - int(n["left"]),
		"raid_shown": raid_shown, "me_at": int(n["me"]), "foe_at": int(n["foe"]), "lead": int(n["foe"]) - int(n["me"]),
		"first_me": first_me, "first_foe": first_foe, "waits": waits, "first_wait": first_wait, "wait_total": total,
		"wait_done": bool(s["wait_done"]), "foe_acted": bool(s["foe_acted"]), "lines": lines, "shown": int(out["shown"]),
		"count": events(scene, which).size()}


## Who acts first by the fixed times (ties: the scene's listed order)
static func first_actor(scene: String, which: String) -> String:
	for ev in events(scene, which):
		var e: Dictionary = ev
		if String(e["side"]) == "me" and String(e["kind"]) == D.M_OWN:
			return GUESS_ME
		if String(e["side"]) == "foe" and String(e["kind"]) in [D.F_HIT, D.F_UNDODGEABLE]:
			return GUESS_FOE
	return ""


## The main run's verdict on one column, from its receipts
static func judge(sd: Dictionary) -> Dictionary:
	if int(sd["shown"]) == 0:
		return {"state": ST_NONE, "gaps": [G_SHOW]}
	var gaps: Array = []
	if int(sd["shown"]) < int(sd["count"]):
		gaps.append(G_SHOW)
	if int(sd["first_foe"]) >= 0 and (int(sd["first_wait"]) < 0 or int(sd["first_foe"]) <= int(sd["first_me"])):
		gaps.append(G_ORDER)
	if int(sd["first_wait"]) >= 0 and int(sd["first_wait"]) != D.WAIT_EARLY:
		gaps.append(G_WAIT)
	elif int(sd["first_wait"]) < 0 and int(sd["shown"]) >= int(sd["count"]):
		gaps.append(G_WAIT)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps}


static func result(t: Dictionary) -> Dictionary:
	var scene := String(t["scene"])
	var which := String(t["pick"])
	var orig := side(scene, ORIGINAL, t["acts"]) if which != "" else side(scene, ORIGINAL, [])
	var mine := side(scene, which, t["acts"]) if which != "" else {}
	var out := {"scene": scene, "original": orig, "mine": mine, "pick": which, "guess": String(t["guess"]),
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
	var actual := first_actor(scene, which) if which != "" else ""
	out["first"] = actual
	out["guess_right"] = actual != "" and String(t["guess"]) == actual
	if not mine.is_empty():
		# the two columns side by side: life kept by the ambush, the head start and Wait's extra
		out["diff"] = {"left": int(mine["left"]) - int(orig["left"]), "lead": int(mine["lead"]) - int(orig["lead"]),
			"wait": int(mine["wait_total"]) - int(orig["wait_total"])}
	return out


static func snapshot(t: Dictionary) -> Dictionary:
	var r := result(t)
	r["acts"] = (t["acts"] as Array).duplicate(true)
	r["hint"] = int(t["hint"])
	return r


## Hints by level: [[key, args], …]. Level 1 asks who acts first (times of both); level 2 says rush is 1.5 s earlier.
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	if int(t["hint"]) < 1:
		return out
	var r := result(t)
	var which := String(t["pick"]) if String(t["pick"]) != "" else ORIGINAL
	var n := numbers(String(t["scene"]), which)
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	out.append(["h_who", [int(n["foe"]), int(n["me"])]])
	if int(t["hint"]) >= 2:
		var plain := numbers(String(t["scene"]), PICK_PLAIN)
		var rush := numbers(String(t["scene"]), PICK_RUSH)
		out.append(["h_rush", [int(plain["me"]) - int(rush["me"]), int(plain["me"]), int(rush["me"]), int(rush["foe"])]])
	return out
#endregion

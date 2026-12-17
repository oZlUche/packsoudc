## P07-T14 A1: a challenge on L2-12's appraiser prechecks, "the last precheck". Of the chapter's three prechecks two
## already went on two other pieces (a chain mail and a kite shield), so one is left, and the trip's one appraisal is
## still unused. 08P2 is held: one precheck may look at two different slots of one piece. Two pieces of the same name
## were found by search this trip and carry stable numbers: No.1 has two random slots with real candidates, No.2 only
## one (its other slot is fixed). Goal: one precheck gives two slots of new information on one piece, and the
## appraisal stays.
##
## The player picks a piece, then its slots. Before confirming only the slots' legality, the cost and the prechecks
## left are shown; the categories and counts of each slot come only with the confirm. Confirming re-checks on a copy
## of the record with L2-12's own [method P07AppraiserCheck.check_why], takes what is shown from
## [method P07AppraiserCheck.check_look] and writes with [method P07AppraiserCheck.note_check]; slot legality is
## [method P07AppraiserCheck.slot_why] / [method P07AppraiserCheck.legal_slots] (a slot without a real candidate is no
## slot to check). Nothing here calls the appraisal, writes a processing count, changes a price or a real item, run or
## save; L2-12's own practice is not touched.
##
## Judged by comparing the record with the start (no action): the set of slots seen per piece, the charges, the
## appraisal's state and every piece's appraisal eligibility. Met: two different new slots on one piece, one charge,
## the appraisal untouched. One slot is a legal choice: it charges as usual and the judgement says one slot is missing.
## A retry rebuilds the start. Slots of two pieces, the same slot twice, a fixed slot or a stale selection never count.
##
## Samples: pair (the start), swapped (the two pieces listed the other way round), moved (the fixed slot is on No.1,
## so No.2 is the right piece: the choice follows the instance, not the place in the list), no_p2 (08P2 not held: one
## slot per precheck, kept as practice with no goal) and empty (two knight plates: No.1 has three affixes but only one
## slot with a real candidate, No.2 two).
##
## A state: {"v", "sample", "pieces", "rec", "held", "order", "pick" {uid, slots}, "ver", "last", "log", "start"
##   {rec, elig}}. Every operation answers {"ok", "why", "state", "res"} and never changes the state it was given.
class_name P07TrialAppraiser
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")

const V := 1
const CHAPTER := 1

#region samples
const S_PAIR := "pair"
const S_SWAPPED := "swapped"
const S_MOVED := "moved"
const S_NO_P2 := "no_p2"
const S_EMPTY := "empty"
const ORDER := [S_PAIR, S_SWAPPED, S_MOVED, S_NO_P2, S_EMPTY]
## Samples with a goal (no_p2 is practice only)
const GOAL := [S_PAIR, S_SWAPPED, S_MOVED, S_EMPTY]

## Practice uids (stable numbers: the same instance keeps its uid and its number in every list order)
const U_SW1 := 1401
const U_SW2 := 1402
const U_MAIL := 1403
const U_KITE := 1404
const U_PL1 := 1411
const U_PL2 := 1412

## A piece: [uid, key, def id, rolls, fixed slots, number among the same-name pair (0 = not of the pair)]
const _SW1 := [U_SW1, "sw1", "bone_broadsword", ["flat", "edge"], [], 1]
const _SW2 := [U_SW2, "sw2", "bone_broadsword", ["flat", "pct"], [0], 2]
const _SW1_FIXED := [U_SW1, "sw1", "bone_broadsword", ["flat", "edge"], [0], 1]
const _SW2_FREE := [U_SW2, "sw2", "bone_broadsword", ["flat", "pct"], [], 2]
const _MAIL := [U_MAIL, "mail", "chain_mail", ["pct"], [], 0]
const _KITE := [U_KITE, "kite", "kite_shield", ["flat", "room"], [], 0]
const _PL1 := [U_PL1, "pl1", "knight_plate", ["flat", "pct", "edge"], [], 1]
const _PL2 := [U_PL2, "pl2", "knight_plate", ["flat", "pct"], [], 2]

## The two prechecks already spent this chapter: [uid, slots]
const PRIOR := [[U_MAIL, [0]], [U_KITE, [1]]]

## sample → {pieces, order (the list as shown), held, want (the piece that can meet the goal; 0 = none)}
const SAMPLES := {
	S_PAIR: {"pieces": [_SW1, _SW2, _MAIL, _KITE], "order": [U_SW1, U_SW2, U_MAIL, U_KITE], "held": [R.P2],
		"want": U_SW1},
	S_SWAPPED: {"pieces": [_SW1, _SW2, _MAIL, _KITE], "order": [U_SW2, U_SW1, U_MAIL, U_KITE], "held": [R.P2],
		"want": U_SW1},
	S_MOVED: {"pieces": [_SW1_FIXED, _SW2_FREE, _MAIL, _KITE], "order": [U_SW1, U_SW2, U_MAIL, U_KITE],
		"held": [R.P2], "want": U_SW2},
	S_NO_P2: {"pieces": [_SW1, _SW2, _MAIL, _KITE], "order": [U_SW1, U_SW2, U_MAIL, U_KITE], "held": [],
		"want": 0},
	S_EMPTY: {"pieces": [_PL1, _PL2, _MAIL, _KITE], "order": [U_PL1, U_PL2, U_MAIL, U_KITE], "held": [R.P2],
		"want": U_PL2},
}
#endregion

#region refusals (besides L2-12's own: fixed, slot_empty, bad_slot, too_many, no_checks, gone, source ...)
const X_NO_PIECE := "no_piece"  # no such piece in the list
const X_CROSS := "cross"        # a slot of another piece while this one has slots picked
const X_NO_PICK := "no_pick"    # nothing picked to confirm
const X_STALE := "stale"        # the selection the confirm was made for has changed since
const X_SAMPLE := "sample"      # no such sample
#endregion

#region gaps
const G_NONE := ""              # met
const G_UNTRIED := "untried"    # the last precheck has not been used (looks again do not count)
const G_ONE := "one_slot"       # it was used on one new slot: one slot is missing
const G_APPRAISE := "appraise"  # the appraisal is not where it was
#endregion


#region state
static func fresh(sample: String = S_PAIR) -> Dictionary:
	var spec: Dictionary = SAMPLES.get(sample, SAMPLES[S_PAIR])
	var pieces: Array = []
	for raw in spec["pieces"]:
		pieces.append(_piece(raw))
	var held: Array = (spec["held"] as Array).duplicate()
	var rec := {"chapter": CHAPTER, "checks": [], "spent": {}, "appraise": {}}
	for pr in PRIOR:
		var slots: Array = (pr[1] as Array).duplicate()
		## the earlier prechecks go through the same rules: a sample that broke them would say so
		var why := R.check_why(rec, pieces, [R.P2], int(pr[0]), slots)
		if why != R.X_OK:
			push_error("P07TrialAppraiser: prior precheck %s %s refused: %s" % [pr[0], slots, why])
		R.note_check(rec, int(pr[0]), slots, {})
	var s := {"v": V, "sample": sample if SAMPLES.has(sample) else S_PAIR, "pieces": pieces, "rec": rec,
		"held": held, "order": (spec["order"] as Array).duplicate(), "pick": {"uid": 0, "slots": []}, "ver": 0,
		"last": {}, "log": []}
	s["start"] = {"rec": rec.duplicate(true), "elig": eligibility(pieces)}
	return s


static func _piece(raw: Array) -> Dictionary:
	var id := String(raw[2])
	return {"uid": int(raw[0]), "key": String(raw[1]), "id": id, "rolls": PC.roll_rows(id, raw[3]),
		"src": R.SRC_SEARCH, "ch": CHAPTER, "fixed": (raw[4] as Array).duplicate(), "proc": 0, "on": true,
		"held": true, "no": int(raw[5])}


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func want(sample: String) -> int:
	return int((SAMPLES.get(sample, {}) as Dictionary).get("want", 0))


static func piece(s: Dictionary, uid: int) -> Dictionary:
	if not (s["order"] as Array).has(uid):
		return {}
	return R.piece(s["pieces"], uid)


static func top(s: Dictionary) -> int:
	return int(R.NUMBERS["p2_slots"]) if (s["held"] as Array).has(R.P2) else 1


static func left(s: Dictionary) -> int:
	return R.left(s["rec"])


## Every piece's appraisal eligibility, by uid ("" = could take the appraisal)
static func eligibility(pieces: Array) -> Dictionary:
	var out := {}
	for p in pieces:
		out[int((p as Dictionary)["uid"])] = A.piece_why(p)
	return out


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": {}}
#endregion


#region the list
## The list as shown: [{uid, key, id, no, why (piece), picked, slots [{i, aff, why ("" = can be looked at), seen,
## picked}]}]. Only legality and what was seen: never a candidate, a weight or a count.
static func rows(s: Dictionary) -> Array:
	var out: Array = []
	var pick: Dictionary = s["pick"]
	for u in s["order"]:
		var p := piece(s, int(u))
		var seen := R.seen_slots(s["rec"], int(u))
		var slot_rows: Array = []
		for i in (p.get("rolls", []) as Array).size():
			slot_rows.append({"i": i, "aff": String((p["rolls"][i] as Dictionary)["id"]), "why": R.slot_why(p, i),
				"seen": seen.has(i), "picked": int(pick["uid"]) == int(u) and (pick["slots"] as Array).has(i)})
		out.append({"uid": int(u), "key": String(p.get("key", "")), "id": String(p.get("id", "")),
			"no": int(p.get("no", 0)), "why": R.piece_why(p), "picked": int(pick["uid"]) == int(u),
			"slots": slot_rows})
	return out


## Before confirming: {uid, slots, why (L2-12's check_why), cost, left, again, new (slots not seen before), seen
## (picked slots seen before), top}. No categories, counts, candidates or weights.
static func preview(s: Dictionary) -> Dictionary:
	var pick: Dictionary = s["pick"]
	var uid := int(pick["uid"])
	var slots: Array = (pick["slots"] as Array).duplicate()
	var out := {"uid": uid, "slots": slots, "why": X_NO_PICK, "cost": 0, "left": left(s), "again": false,
		"new": [], "seen": [], "top": top(s)}
	if uid == 0 or slots.is_empty():
		return out
	var seen := R.seen_slots(s["rec"], uid)
	for i in slots:
		(out["seen" if seen.has(int(i)) else "new"] as Array).append(int(i))
	out["why"] = R.check_why(s["rec"], s["pieces"], s["held"], uid, slots)
	if String(out["why"]) == R.X_OK:
		out["again"] = R.is_again(s["rec"], uid, slots)
		out["cost"] = 0 if bool(out["again"]) else 1
	return out
#endregion


#region choosing
## Choose a piece: a different piece drops the slots picked on the one before
static func pick_piece(s: Dictionary, uid: int) -> Dictionary:
	var p := piece(s, uid)
	if p.is_empty():
		return _no(s, X_NO_PIECE)
	var why := R.piece_why(p)
	if why != R.X_OK:
		return _no(s, why)
	var t := copy(s)
	if int(t["pick"]["uid"]) != uid:
		t["pick"] = {"uid": uid, "slots": []}
		t["ver"] = int(t["ver"]) + 1
	return _done(t, {"uid": uid})


## Pick or drop slot [param i] of [param uid]. With nothing picked the piece is chosen with it; a slot of another
## piece while this one has slots picked is refused; the same slot again drops it.
static func toggle_slot(s: Dictionary, uid: int, i: int) -> Dictionary:
	var p := piece(s, uid)
	if p.is_empty():
		return _no(s, X_NO_PIECE)
	var why := R.piece_why(p)
	if why != R.X_OK:
		return _no(s, why)
	var pick: Dictionary = s["pick"]
	var mine := int(pick["uid"]) == uid
	if not mine and not (pick["slots"] as Array).is_empty():
		return _no(s, X_CROSS)
	if mine and (pick["slots"] as Array).has(i):
		var t := copy(s)
		(t["pick"]["slots"] as Array).erase(i)
		t["ver"] = int(t["ver"]) + 1
		return _done(t, {"uid": uid, "slot": i, "on": false})
	var sw := R.slot_why(p, i)
	if sw != R.X_OK:
		return _no(s, sw)
	if mine and (pick["slots"] as Array).size() >= top(s):
		return _no(s, R.X_TOO_MANY)
	var t2 := copy(s)
	if not mine:
		t2["pick"] = {"uid": uid, "slots": []}
	(t2["pick"]["slots"] as Array).append(i)
	(t2["pick"]["slots"] as Array).sort()
	t2["ver"] = int(t2["ver"]) + 1
	return _done(t2, {"uid": uid, "slot": i, "on": true})


static func cancel(s: Dictionary) -> Dictionary:
	var t := copy(s)
	t["pick"] = {"uid": 0, "slots": []}
	t["ver"] = int(t["ver"]) + 1
	return _done(t)


## Retry: the start of the same sample
static func reset(s: Dictionary) -> Dictionary:
	return _done(fresh(String(s["sample"])))


static func switch(s: Dictionary, sample: String) -> Dictionary:
	if not SAMPLES.has(sample):
		return _no(s, X_SAMPLE)
	return _done(fresh(sample))
#endregion


#region confirming
## Confirm the picked slots. [param req]: {"id" (a request id: the same id again answers the same result and changes
## nothing), "ver" (the selection's version the confirm was made for; another version is stale)}.
## res: {req, uid, slots, cost, again, rows [{slot, aff, view {numeric, space}}], left, repeat}
static func confirm(s: Dictionary, req: Dictionary = {}) -> Dictionary:
	var id := String(req.get("id", ""))
	if id != "" and String((s["last"] as Dictionary).get("req", "")) == id:
		var again: Dictionary = (s["last"] as Dictionary).duplicate(true)
		again["repeat"] = true
		return _done(s, again)
	if req.has("ver") and int(req["ver"]) != int(s["ver"]):
		return _no(s, X_STALE)
	var pick: Dictionary = s["pick"]
	if int(pick["uid"]) == 0 or (pick["slots"] as Array).is_empty():
		return _no(s, X_NO_PICK)
	return _apply(s, int(pick["uid"]), (pick["slots"] as Array).duplicate(), id)


## A request without the list: [param slots] as given (to show that the rules, not only the list, refuse two of the
## same slot, a fixed slot or more slots than one precheck shows)
static func confirm_raw(s: Dictionary, uid: int, slots: Array, id: String = "") -> Dictionary:
	if piece(s, uid).is_empty():
		return _no(s, X_NO_PIECE)
	return _apply(s, uid, slots.duplicate(), id)


static func _apply(s: Dictionary, uid: int, slots: Array, id: String) -> Dictionary:
	var rec: Dictionary = (s["rec"] as Dictionary).duplicate(true)
	var why := R.check_why(rec, s["pieces"], s["held"], uid, slots)
	if why != R.X_OK:
		return _no(s, why)
	var look := R.check_look(rec, s["pieces"], s["held"], uid, slots)
	R.note_check(rec, uid, slots, {})
	var t := copy(s)
	t["rec"] = rec
	var res := {"req": id, "uid": uid, "slots": slots, "cost": int(look["cost"]), "again": bool(look["again"]),
		"rows": (look["rows"] as Array).duplicate(true), "left": R.left(rec), "repeat": false}
	t["last"] = res.duplicate(true)
	(t["log"] as Array).append({"uid": uid, "slots": slots, "cost": int(look["cost"])})
	t["pick"] = {"uid": 0, "slots": []}
	t["ver"] = int(t["ver"]) + 1
	return _done(t, res)
#endregion


#region judging
## {met, gap, uid (the piece with most new slots, 0 = none), new {uid: [slots]}, charged, left, kept (appraisal state,
## use and every piece's eligibility as at the start), goal (the sample has one)}
static func judge(s: Dictionary) -> Dictionary:
	var before: Dictionary = s["start"]["rec"]
	var after: Dictionary = s["rec"]
	var news := {}
	var best := 0
	var most := 0
	for u in s["order"]:
		var old := R.seen_slots(before, int(u))
		var got: Array = []
		for i in R.seen_slots(after, int(u)):
			if not old.has(i):
				got.append(i)
		got.sort()
		news[int(u)] = got
		if got.size() > most:
			most = got.size()
			best = int(u)
	var charged := R.spent(after, CHAPTER) - R.spent(before, CHAPTER)
	var kept := A.state(after) == A.state(before) and A.used(after) == A.used(before) \
		and str(eligibility(s["pieces"])) == str(s["start"]["elig"])
	var met := kept and charged == 1 and most >= 2
	var gap := G_NONE
	if not kept:
		gap = G_APPRAISE
	elif charged == 0:
		gap = G_UNTRIED
	elif most < 2:
		gap = G_ONE
	return {"met": met, "gap": gap, "uid": best, "new": news, "charged": charged, "left": R.left(after),
		"kept": kept, "goal": GOAL.has(String(s["sample"]))}
#endregion


#region A1 table
## The checked choices. Steps: ["slot", uid, i] / ["pick", uid] / ["confirm"] / ["stale"] (confirm for the version
## before the last change) / ["raw", uid, slots] / ["cancel"] / ["reset"]. "refuse" = the first refusal ("" none);
## the rest is the judgement after the last step.
const A1 := [
	{"name": "start", "sample": S_PAIR, "steps": [], "refuse": "", "gap": G_UNTRIED, "left": 1, "charged": 0},
	{"name": "no1_both", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["slot", U_SW1, 1], ["confirm"]],
		"refuse": "", "met": true, "uid": U_SW1, "new": [0, 1], "left": 0, "charged": 1},
	{"name": "no1_one", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["confirm"]], "refuse": "", "gap": G_ONE,
		"uid": U_SW1, "new": [0], "left": 0, "charged": 1},
	{"name": "no2_one", "sample": S_PAIR, "steps": [["slot", U_SW2, 1], ["confirm"]], "refuse": "", "gap": G_ONE,
		"uid": U_SW2, "new": [1], "left": 0, "charged": 1},
	{"name": "no2_fixed", "sample": S_PAIR, "steps": [["slot", U_SW2, 0]], "refuse": R.X_FIXED},
	{"name": "cross", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["slot", U_SW2, 1]], "refuse": X_CROSS},
	{"name": "same_twice", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["slot", U_SW1, 0], ["confirm"]],
		"refuse": X_NO_PICK},
	{"name": "raw_same_slot", "sample": S_PAIR, "steps": [["raw", U_SW1, [0, 0]]], "refuse": R.X_BAD_SLOT},
	{"name": "raw_fixed", "sample": S_PAIR, "steps": [["raw", U_SW2, [0, 1]]], "refuse": R.X_FIXED},
	{"name": "stale", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["slot", U_SW1, 1], ["stale"]],
		"refuse": X_STALE},
	{"name": "switch_drops", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["pick", U_SW2], ["slot", U_SW2, 1],
		["confirm"]], "refuse": "", "gap": G_ONE, "uid": U_SW2, "new": [1], "left": 0, "charged": 1},
	{"name": "one_then_both", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["confirm"], ["slot", U_SW1, 0],
		["slot", U_SW1, 1], ["confirm"]], "refuse": R.X_NO_CHECKS},
	{"name": "retry", "sample": S_PAIR, "steps": [["slot", U_SW1, 0], ["confirm"], ["reset"]], "refuse": "",
		"gap": G_UNTRIED, "left": 1, "charged": 0},
	{"name": "mail_again", "sample": S_PAIR, "steps": [["slot", U_MAIL, 0], ["confirm"]], "refuse": "",
		"gap": G_UNTRIED, "left": 1, "charged": 0},
	{"name": "kite_slot0_empty", "sample": S_PAIR, "steps": [["slot", U_KITE, 0]], "refuse": R.X_SLOT_EMPTY},
	{"name": "swapped_no1_both", "sample": S_SWAPPED, "steps": [["slot", U_SW1, 0], ["slot", U_SW1, 1],
		["confirm"]], "refuse": "", "met": true, "uid": U_SW1, "new": [0, 1], "left": 0, "charged": 1},
	{"name": "moved_no1_fixed", "sample": S_MOVED, "steps": [["slot", U_SW1, 0]], "refuse": R.X_FIXED},
	{"name": "moved_no2_both", "sample": S_MOVED, "steps": [["slot", U_SW2, 0], ["slot", U_SW2, 1], ["confirm"]],
		"refuse": "", "met": true, "uid": U_SW2, "new": [0, 1], "left": 0, "charged": 1},
	{"name": "no_p2_two", "sample": S_NO_P2, "steps": [["slot", U_SW1, 0], ["slot", U_SW1, 1]],
		"refuse": R.X_TOO_MANY},
	{"name": "no_p2_one", "sample": S_NO_P2, "steps": [["slot", U_SW1, 0], ["confirm"]], "refuse": "",
		"gap": G_ONE, "uid": U_SW1, "new": [0], "left": 0, "charged": 1},
	{"name": "empty_no1_slot0", "sample": S_EMPTY, "steps": [["slot", U_PL1, 0]], "refuse": R.X_SLOT_EMPTY},
	{"name": "empty_no1_slot2", "sample": S_EMPTY, "steps": [["slot", U_PL1, 2], ["confirm"]], "refuse": "",
		"gap": G_ONE, "uid": U_PL1, "new": [2], "left": 0, "charged": 1},
	{"name": "empty_no2_both", "sample": S_EMPTY, "steps": [["slot", U_PL2, 0], ["slot", U_PL2, 1], ["confirm"]],
		"refuse": "", "met": true, "uid": U_PL2, "new": [0, 1], "left": 0, "charged": 1},
]


## Runs [param steps] from the start of [param sample]: {"state", "res" (the last), "refused" (the first refusal)}
static func run_steps(steps: Array, sample: String = S_PAIR) -> Dictionary:
	var s := fresh(sample)
	var last := {}
	var before_ver := int(s["ver"])
	for st in steps:
		var step: Array = st
		var r := {}
		match String(step[0]):
			"slot":
				r = toggle_slot(s, int(step[1]), int(step[2]))
			"pick":
				r = pick_piece(s, int(step[1]))
			"confirm":
				r = confirm(s, {"ver": int(s["ver"])})
			"stale":
				r = confirm(s, {"ver": before_ver})
			"raw":
				r = confirm_raw(s, int(step[1]), step[2])
			"cancel":
				r = cancel(s)
			"reset":
				r = reset(s)
		if not bool(r.get("ok", false)):
			return {"state": s, "res": last, "refused": String(r.get("why", "?"))}
		before_ver = int(s["ver"])
		s = r["state"]
		last = r["res"]
	return {"state": s, "res": last, "refused": ""}


## The A1 row against a run: [] = matches
static func misses(row: Dictionary) -> Array:
	var out: Array = []
	var run := run_steps(row["steps"], String(row["sample"]))
	if String(run["refused"]) != String(row["refuse"]):
		out.append("refused %s, want %s" % [run["refused"], row["refuse"]])
		return out
	if String(row["refuse"]) != "":
		return out
	var j := judge(run["state"])
	for k in ["met", "gap", "uid", "left", "charged"]:
		if row.has(k) and str(j[k]) != str(row[k]):
			out.append("%s: want %s, got %s" % [k, str(row[k]), str(j[k])])
	if not row.has("met") and bool(j["met"]):
		out.append("met: want false")
	if row.has("new"):
		var got: Array = (j["new"] as Dictionary).get(int(row["uid"]), [])
		if str(got) != str(row["new"]):
			out.append("new: want %s, got %s" % [str(row["new"]), str(got)])
	if not bool(j["kept"]):
		out.append("appraisal not kept")
	return out


## "met uid=1401 new=0+1 charged=1 left=0" (for the table and replays)
static func sig(j: Dictionary) -> String:
	var news: Array = (j["new"] as Dictionary).get(int(j["uid"]), [])
	var parts := PackedStringArray()
	for i in news:
		parts.append(str(i))
	return "%s uid=%d new=%s charged=%d left=%d kept=%s" % ["met" if bool(j["met"]) else "gap=" + String(j["gap"]),
		int(j["uid"]), "+".join(parts), int(j["charged"]), int(j["left"]), str(bool(j["kept"]))]
#endregion

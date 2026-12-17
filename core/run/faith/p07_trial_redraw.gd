## P07-T31: a free practice "give up the first results and appraise another piece" for the appraiser (practice only).
##
## Holding 08S3, three bone broadswords of one name (A, B, C: three pieces with their own ids) and a chain mail that
## does not fit in the trunk. The goal: keep A's own affix, give up every first result of A, and take one new result
## on another qualified piece instead. No particular affix is asked for.
##
## Everything runs on [code]P07AppraiserCheckPractice[/code] (L2-12) and its appraisal rules
## ([code]P07AppraiserCheckAppraise[/code]): [code]appraise[/code] shows the first results, [code]appraise_take(-1)[/code]
## refuses them (with 08S3 the refusal stays open), [code]others()[/code] and [code]appraise_state[/code] tell what may be
## looked at, [code]appraise_other[/code] gives up every first result and draws one on another piece by the original
## weights, [code]appraise_take[/code] keeps or takes it, [code]appraise_end[/code] leaves an open refusal. The original is
## another copy where A 0 is shown and taken at once. The verdict reads the module's record and the pieces' final state,
## never which keys were pressed.
##
## Every confirming act carries its own id: the same id again returns the first answer and records nothing. A callback
## from an older copy (before a retry, a sample switch or a reopen) is refused. Every op takes a trial (a Dictionary)
## and returns {ok, why, trial, res}; a refusal keeps the trial as it was. The trial keeps its acts and replays them from
## a fresh copy, so an undo, a retry or a sample switch starts from the same state.
class_name P07TrialRedraw
extends RefCounted

const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")

const KEYS: Array[String] = ["sw_a", "sw_b", "sw_c", "mail"]
const FIRST := "sw_a"

## Samples
const SM_MAIN := "main"       # 08S3 alone
const SM_FULL := "full"       # 08S1, 08S2 and 08S3: A 0 drawn with a boosted category and two results
const SM_NO_S3 := "no_s3"     # no 08S3: a refusal ends the appraisal
const SM_ALONE := "alone"     # 08S3, but B and C were processed: no other qualified piece
const SAMPLES: Array[String] = [SM_MAIN, SM_FULL, SM_NO_S3, SM_ALONE]
const S1_CAT := "space"

## Ways through the main sample ([kind, …] in order; the confirm ids are added on the way)
const ROUTES := {
	"take_first": [["appraise", FIRST, 0], ["take", 0]],
	"keep": [["appraise", FIRST, 0], ["take", -1], ["end"]],
	"redraw": [["appraise", FIRST, 0], ["take", -1], ["other", "sw_c", 0], ["take", 0]],
	"refuse_twice": [["appraise", FIRST, 0], ["take", -1], ["other", "sw_c", 0], ["take", -1]],
}
const ROUTE_ORDER: Array[String] = ["take_first", "keep", "redraw", "refuse_twice"]

## Refusals of the trial itself (the module's own reasons pass through)
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
const W_NO_PICK := "no_pick"      # no piece or slot chosen
const W_REPLAY := "replay"        # the same confirm again: the first answer, nothing recorded
const W_STALE := "stale"          # a callback from an older copy
const W_NONE := "no_confirm"      # nothing confirmed yet to send again

## Verdict
const G_FIRST := "first"          # A 0 was not the first look
const G_KEEP := "keep"            # A's own affix did not stay
const G_GIVE := "give"            # the first results were not given up for another piece
const G_TAKE := "take"            # no new result was taken on the other piece
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const ST_COMPARE := "compare"


#region copies
static func cards_of(sample: String) -> Array:
	match sample:
		SM_FULL:
			return [R.S1, R.S2, R.S3]
		SM_NO_S3:
			return []
	return [R.S3]


## A fresh copy of the sample's start
static func base(sample: String) -> P07AppraiserCheckPractice:
	var p := P.open(cards_of(sample))
	if sample == SM_ALONE:
		p.process(p.uid_of("sw_b"))
		p.process(p.uid_of("sw_c"))
	return p


## The options a sample's first look uses (08S1 on space and 08S2 in the full sample)
static func first_opts(sample: String) -> Dictionary:
	return {"s1": S1_CAT, "s2": true} if sample == SM_FULL else {}


## The original: the same start, A 0 shown and taken at once
static func original(sample: String) -> Dictionary:
	var p := base(sample)
	var u := p.uid_of(FIRST)
	var w1 := p.appraise(u, 0, first_opts(sample))
	var w2 := p.appraise_take(0) if w1 == R.X_OK else w1
	return {"p": p, "why": w2, "a": (p.record["appraise"] as Dictionary).duplicate(true)}
#endregion


#region running
## Run [param acts] on a fresh copy: {p, rows, done: {id: seq}, last}
static func run(sample: String, acts: Array) -> Dictionary:
	var p := base(sample)
	var rows: Array = []
	var done := {}
	var last := ""
	for a in acts:
		var out := apply(p, sample, a, done, rows.size())
		var id := String(a[a.size() - 1]) if a.size() > 0 and String(a[0]) in ["appraise", "take", "other", "end"] else ""
		if String(out["why"]) == W_OK and id != "":
			done[id] = rows.size() + 1
			last = id
		if out.has("row"):
			rows.append(out["row"])
	return {"p": p, "rows": rows, "done": done, "last": last}


## The appraisal's state as rows show it
static func snap(p: P07AppraiserCheckPractice) -> Dictionary:
	var a: Dictionary = p.record.get("appraise", {})
	return {"state": p.appraise_state(), "used": A.used(p.record), "round": int(a.get("round", 0)), "shown": A.shown(p.record).duplicate(true),
		"gave_up": (a.get("gave_up", []) as Array).duplicate(true), "took": (a.get("took", {}) as Dictionary).duplicate(true),
		"others": p.others(), "can_other": can_other(p)}


## Whether 08S3 can look at another piece now
static func can_other(p: P07AppraiserCheckPractice) -> bool:
	return p.appraise_state() == A.ST_REFUSED and p.holds(R.S3) and not p.others().is_empty()


## One act on [param p]: ["appraise", key, slot, id] / ["take", k, id] / ["other", key, slot, id] / ["end", id] /
## ["chapter"] / ["save"]. Returns {why, row?}; [param p] is replaced in place for a read back
static func apply(p: P07AppraiserCheckPractice, sample: String, a: Array, done: Dictionary, seq: int) -> Dictionary:
	var kind := String(a[0])
	if kind in ["appraise", "take", "other", "end"]:
		var id := String(a[a.size() - 1])
		if done.has(id):
			return {"why": W_REPLAY}
	var why := W_BAD
	var row := {"seq": seq + 1, "kind": kind}
	match kind:
		"appraise":
			var u := p.uid_of(String(a[1]))
			why = p.appraise(u, int(a[2]), first_opts(sample))
			row.merge({"key": String(a[1]), "uid": u, "slot": int(a[2]), "opts": first_opts(sample)})
		"take":
			var cur := A.current(p.record)
			why = p.appraise_take(int(a[1]))
			row.merge({"k": int(a[1]), "uid": int(cur.get("uid", 0)), "slot": int(cur.get("slot", -1)), "round": int(p.record["appraise"].get("round", 0)) if not (p.record["appraise"] as Dictionary).is_empty() else 0})
		"other":
			var u := p.uid_of(String(a[1]))
			why = p.appraise_other(u, int(a[2]))
			row.merge({"key": String(a[1]), "uid": u, "slot": int(a[2])})
			if why == R.X_OK:
				var pc := p.piece(u)
				# the same draw worked out apart: the original weights and the second round's own seed
				var want := A.draw(A.slot_chances(pc, int(a[2])), 1, A.seed_of(p.trip_seed(), u, int(a[2]), 2))
				var got: Array = A.shown(p.record)
				row["plain"] = A.slot_chances(pc, int(a[2]))
				row["expect"] = want
				row["agree"] = got.size() == 1 and want.size() == 1 and String((got[0] as Dictionary)["id"]) == want[0]
		"end":
			why = p.appraise_end()
		"chapter":
			why = p.next_chapter()
		"save":
			var back := p.round_trip()
			p.pieces = back.pieces
			p.record = back.record
			p.picks = back.picks
			p.acts = back.acts
			why = R.X_OK
	if why != R.X_OK:
		return {"why": why}
	row.merge(snap(p))
	return {"why": W_OK, "row": row}
#endregion


#region trial
static func fresh(sample := SM_MAIN, gen := 1) -> Dictionary:
	return {"sample": sample if SAMPLES.has(sample) else SM_MAIN, "acts": [], "key": "", "slot": -1, "n": 0, "gen": gen,
		"hint": 0, "goal": false}


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


## Choose a piece (the slot is cleared)
static func choose(t: Dictionary, key: String) -> Dictionary:
	if not KEYS.has(key):
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["key"] = key
	n["slot"] = -1
	return _ok(n)


static func pick_slot(t: Dictionary, slot: int) -> Dictionary:
	if String(t["key"]) == "":
		return _no(t, W_NO_PICK)
	var n := t.duplicate(true)
	n["slot"] = slot
	return _ok(n)


## What the chosen piece and slot would draw from, nothing drawn or spent: {why, kind (appraise / other), rows, n}.
## No result is shown here
static func preview(t: Dictionary) -> Dictionary:
	if String(t["key"]) == "" or int(t["slot"]) < 0:
		return {"why": W_NO_PICK, "kind": "", "rows": [], "n": 0}
	var p: P07AppraiserCheckPractice = run(String(t["sample"]), t["acts"])["p"]
	var u := p.uid_of(String(t["key"]))
	if p.appraise_state() == A.ST_REFUSED:
		var w := A.other_why(p.record, p.pieces, p.held(), u, int(t["slot"]))
		var pc := p.piece(u)
		var rows: Array = A.slot_chances(pc, int(t["slot"])) if not pc.is_empty() and R.slot_why(pc, int(t["slot"])) == R.X_OK else []
		return {"why": w, "kind": "other", "rows": rows, "n": 1 if w == R.X_OK else 0}
	var look := p.appraise_look(u, int(t["slot"]), first_opts(String(t["sample"])))
	return {"why": String(look["why"]), "kind": "appraise", "rows": look["rows"], "n": int(look["n"])}


static func _id(t: Dictionary) -> String:
	return "c%d" % (int(t["n"]) + 1)


## Appraise the chosen piece and slot (spends the trip's appraisal)
static func appraise(t: Dictionary) -> Dictionary:
	if String(t["key"]) == "" or int(t["slot"]) < 0:
		return _no(t, W_NO_PICK)
	return _act(t, ["appraise", String(t["key"]), int(t["slot"]), _id(t)], true)


## Keep the original (-1) or take result [param k]
static func take(t: Dictionary, k: int) -> Dictionary:
	return _act(t, ["take", k, _id(t)], true)


## 08S3: give up the first results and look at the chosen piece and slot instead
static func other(t: Dictionary) -> Dictionary:
	if String(t["key"]) == "" or int(t["slot"]) < 0:
		return _no(t, W_NO_PICK)
	return _act(t, ["other", String(t["key"]), int(t["slot"]), _id(t)], true)


## Leave an open refusal without 08S3
static func end(t: Dictionary) -> Dictionary:
	return _act(t, ["end", _id(t)], true)


static func next_chapter(t: Dictionary) -> Dictionary:
	return _act(t, ["chapter"], false)


## Save and read back
static func save(t: Dictionary) -> Dictionary:
	return _act(t, ["save"], false)


## Send the last confirm again under its own id (a repeated callback)
static func resend(t: Dictionary) -> Dictionary:
	var out := run(String(t["sample"]), t["acts"])
	var last := String(out["last"])
	if last == "":
		return _no(t, W_NONE)
	for a in t["acts"]:
		if String(a[a.size() - 1]) == last:
			var again := apply(out["p"], String(t["sample"]), a, out["done"], (out["rows"] as Array).size())
			return _no(t, String(again["why"]))
	return _no(t, W_NONE)


## A callback carrying [param gen] (the copy it was made for): an older copy's is refused and changes nothing
static func callback(t: Dictionary, gen: int, op: Callable) -> Dictionary:
	if gen != int(t["gen"]):
		return _no(t, W_STALE)
	return op.call(t)


static func _act(t: Dictionary, a: Array, numbered: bool) -> Dictionary:
	var before := run(String(t["sample"]), t["acts"])
	var out := apply(before["p"], String(t["sample"]), a, before["done"], (before["rows"] as Array).size())
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a.duplicate(true))
	if numbered:
		n["n"] = int(n["n"]) + 1
		if String(a[0]) in ["appraise", "other"]:
			n["key"] = ""
			n["slot"] = -1
	return _ok(n, out["row"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	n["key"] = ""
	n["slot"] = -1
	return _ok(n)


## A fresh copy of the same sample: older callbacks no longer reach it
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
## The pieces with their stable ids, what they are now and whether they may be appraised
static func pieces(p: P07AppraiserCheckPractice) -> Array:
	var out: Array = []
	for r in p.appraise_rows():
		var row: Dictionary = r
		if not KEYS.has(String(row["key"])):
			continue
		var pc := p.piece(int(row["uid"]))
		out.append({"key": String(row["key"]), "uid": int(row["uid"]), "id": String(row["id"]), "why": String(row["why"]),
			"slots": row["slots"], "rolls": (pc["rolls"] as Array).duplicate(true), "proc": int(pc.get("proc", 0)),
			"hist": (pc.get("hist", []) as Array).duplicate(true)})
	return out


## Which pieces changed from the start: [{key, uid, from, to}]
static func changed(sample: String, p: P07AppraiserCheckPractice) -> Array:
	var b := base(sample)
	var out: Array = []
	for key in KEYS:
		var was: Array = b.piece(b.uid_of(key))["rolls"]
		var now: Array = p.piece(p.uid_of(key))["rolls"]
		if was != now:
			out.append({"key": key, "uid": p.uid_of(key), "from": was.duplicate(true), "to": now.duplicate(true)})
	return out


## The two items of what is left: the trip's appraisal used, and another piece may be looked at
static func left(p: P07AppraiserCheckPractice) -> Dictionary:
	return {"used": A.used(p.record), "other": can_other(p)}


## The main run's verdict from the record and the pieces
static func judge(sample: String, p: P07AppraiserCheckPractice) -> Dictionary:
	var a: Dictionary = p.record.get("appraise", {})
	var ua := p.uid_of(FIRST)
	var gaps: Array = []
	var first: Dictionary = a.get("first", {})
	if first.is_empty() or int(first.get("uid", 0)) != ua or int(first.get("slot", -1)) != 0:
		gaps.append(G_FIRST)
	var b := base(sample)
	if p.piece(ua)["rolls"] != b.piece(b.uid_of(FIRST))["rolls"]:
		gaps.append(G_KEEP)
	var gave: Array = a.get("gave_up", [])
	var second: Dictionary = a.get("second", {})
	if int(a.get("round", 0)) != 2 or second.is_empty() or int(second.get("uid", 0)) == ua or gave.is_empty() \
			or gave != (first.get("drawn", []) as Array):
		gaps.append(G_GIVE)
	var took: Dictionary = a.get("took", {})
	var sd: Array = second.get("drawn", [])
	var new_id := String((sd[0] as Dictionary)["id"]) if not sd.is_empty() else ""
	var taken_ok := not took.is_empty() and not second.is_empty() and int(took.get("uid", 0)) == int(second.get("uid", -1)) \
		and String(took.get("to", "")) == new_id and new_id != ""
	if taken_ok:
		# the final identity: the other piece's slot now holds the new result
		var rolls: Array = p.piece(int(took["uid"]))["rolls"]
		var at := int(took.get("slot", -1))
		taken_ok = at >= 0 and at < rolls.size() and String((rolls[at] as Dictionary)["id"]) == new_id
	if not taken_ok:
		gaps.append(G_TAKE)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps}


static func result(t: Dictionary) -> Dictionary:
	var sample := String(t["sample"])
	var out := run(sample, t["acts"])
	var p: P07AppraiserCheckPractice = out["p"]
	var o := original(sample)
	var res := {"sample": sample, "rows": out["rows"], "pieces": pieces(p), "left": left(p), "state_a": p.appraise_state(),
		"others": p.others(), "held": p.held(), "ch": p.chapter(), "record": (p.record.get("appraise", {}) as Dictionary).duplicate(true),
		"changed": changed(sample, p), "original": {"changed": changed(sample, o["p"]), "left": left(o["p"]), "a": o["a"]}}
	var j := judge(sample, p)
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
	for step in ROUTES[id]:
		match String(step[0]):
			"appraise", "other":
				t = choose(t, String(step[1]))["trial"]
				t = pick_slot(t, int(step[2]))["trial"]
				t = (appraise(t) if String(step[0]) == "appraise" else other(t))["trial"]
			"take":
				t = take(t, int(step[1]))["trial"]
			"end":
				t = end(t)["trial"]
	return t


static func route(id: String, sample := SM_MAIN) -> Dictionary:
	return result(route_trial(id, sample))


## Hints by level: [[key, args], …]. Level 1: at which step it stopped; level 2: "another piece" is read by its id
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	if int(t["hint"]) < 1:
		return out
	var r := result(t)
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	elif String(r["sample"]) != SM_MAIN:
		out.append(["h_compare", []])
	elif (r["gaps"] as Array).is_empty():
		out.append(["h_start", []])
	else:
		out.append(["h_" + String((r["gaps"] as Array)[0]), []])
	if int(t["hint"]) >= 2:
		out.append(["h_id", []])
	return out
#endregion

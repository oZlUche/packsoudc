## P07-T29: a free practice "three prechecks to lower the search's encounter chance" for the appraiser (practice only).
##
## Chapter 1, holding 08P4, three prechecks left, nothing prechecked yet. The player arranges prechecks on two bone
## broadswords of the same name (A and B, two pieces) and a kite shield, then presses "look at the search risk". The
## goal: the same next ordinary search's encounter chance falls by 3 percentage points. Nothing is drawn: no enemy is
## met or avoided.
##
## Everything runs on [code]P07AppraiserCheckPractice.open(cards)[/code] (L2-12): [code]uid_of / piece_rows[/code] give
## the real identities and the slots a precheck may name, [code]check_look[/code] previews (the cost only is shown before
## a confirm), [code]check[/code] settles. The original is another copy with the same cards and nothing prechecked. Both
## sides read the same search index k from [code]P07AppraiserCheck.curve[/code] and the copy's own [code]chance(k)[/code].
## The verdict crosses three readings: [code]p4_cut[/code], the different uids prechecked this chapter without a look
## again, and the real fall of chance(k); internal values keep their precision, the display tells points from percent.
##
## A confirm carries its own id: the same id again returns the first answer and records nothing; an id from an earlier
## chapter is refused. Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial
## as it was. The trial keeps its acts and replays them from a fresh copy, so an undo, a retry or a sample switch starts
## from the same state.
class_name P07TrialSearchrisk
extends RefCounted

const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const KEYS: Array[String] = ["sw_a", "sw_b", "kite"]
const KS: Array[int] = [0, 1, 2]
const GOAL := 3

## Samples
const SM_MAIN := "main"           # 08P4 alone
const SM_BOTH := "both"           # 08P2 and 08P4: two slots of one piece in one precheck
const SM_NONE := "none"           # no 08P4: practice only, no fall to aim for
const SM_CARRY := "carry"         # a copy where only B 0 was prechecked, then the next chapter
const SAMPLES: Array[String] = [SM_MAIN, SM_BOTH, SM_NONE, SM_CARRY]

## The card's table: the acts in order ([key, slots])
const ROUTES := {
	"none": [],
	"a0_b0_b1": [["sw_a", [0]], ["sw_b", [0]], ["sw_b", [1]]],
	"a0_a0_b1": [["sw_a", [0]], ["sw_a", [0]], ["sw_b", [1]]],
	"a0_b1_k1": [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]],
}
const ROUTE_ORDER: Array[String] = ["none", "a0_b0_b1", "a0_a0_b1", "a0_b1_k1"]

## Refusals of the trial itself (the module's own reasons pass through)
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
const W_NO_PICK := "no_pick"      # no piece or slot chosen
const W_REPLAY := "replay"        # the same confirm again: the first answer, nothing recorded
const W_OLD := "old_confirm"      # a confirm from an earlier chapter
const W_NONE := "no_confirm"      # nothing confirmed yet to send again

## Verdict
const G_LOOK := "look"            # the search risk was not looked at yet
const G_FALL := "fall"            # the fall is short of 3 points
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const ST_COMPARE := "compare"


#region copies
static func cards_of(sample: String) -> Array:
	match sample:
		SM_BOTH:
			return [R.P2, R.P4]
		SM_NONE:
			return []
	return [R.P4]


## A fresh copy of the sample's start
static func base(sample: String) -> P07AppraiserCheckPractice:
	var p := P.open(cards_of(sample))
	if sample == SM_CARRY:
		p.check(p.uid_of("sw_b"), [0])
		p.next_chapter()
	return p


## The original: the same cards, nothing prechecked (the carry sample: the same chapter, no precheck in it)
static func original(sample: String) -> P07AppraiserCheckPractice:
	if sample == SM_CARRY:
		return base(sample)
	return P.open(cards_of(sample))
#endregion


#region running
## Run [param acts] on a fresh copy: {p, rows: [{seq, kind, key, uid, slots, again, cost, left, cut_from, cut_to, aff, why,
## replay}], done: {id: seq}, last}
static func run(sample: String, acts: Array) -> Dictionary:
	var p := base(sample)
	var rows: Array = []
	var done := {}
	var last := ""
	for a in acts:
		var out := apply(p, a, done, rows.size())
		if String(out["kind"]) == "check" and String(out["why"]) == W_OK:
			done[String(a[3])] = {"seq": rows.size() + 1, "ch": p.chapter()}
			last = String(a[3])
		if out.has("row"):
			rows.append(out["row"])
	return {"p": p, "rows": rows, "done": done, "last": last}


## One act on [param p]: ["check", key, slots, id] / ["chapter"] / ["look", k]. Returns {kind, why, row?}
static func apply(p: P07AppraiserCheckPractice, a: Array, done: Dictionary, seq: int) -> Dictionary:
	var kind := String(a[0])
	match kind:
		"check":
			var id := String(a[3])
			if done.has(id):
				return {"kind": kind, "why": W_OLD if int(done[id]["ch"]) != p.chapter() else W_REPLAY}
			var uid := p.uid_of(String(a[1]))
			var slots: Array = a[2]
			var seen := p.check_look(uid, slots)
			var from := R.p4_cut(p.record, p.held())
			var why := p.check(uid, slots)
			if why != R.X_OK:
				return {"kind": kind, "why": why}
			var affs: Array = []
			for r in seen["rows"]:
				affs.append(String((r as Dictionary)["aff"]))
			return {"kind": kind, "why": W_OK, "row": {"seq": seq + 1, "kind": kind, "key": String(a[1]), "uid": uid,
				"slots": slots.duplicate(), "again": bool(seen["again"]), "cost": int(seen["cost"]), "left": p.left(),
				"cut_from": from, "cut_to": R.p4_cut(p.record, p.held()), "aff": affs, "ch": p.chapter()}}
		"chapter":
			var why := p.next_chapter()
			if why != R.X_OK:
				return {"kind": kind, "why": why}
			return {"kind": kind, "why": W_OK, "row": {"seq": seq + 1, "kind": kind, "ch": p.chapter(), "left": p.left(),
				"cut_to": R.p4_cut(p.record, p.held())}}
		"look":
			return {"kind": kind, "why": W_OK if KS.has(int(a[1])) else W_BAD, "row": {"seq": seq + 1, "kind": kind, "k": int(a[1])}}
	return {"kind": kind, "why": W_BAD}
#endregion


#region trial
static func fresh(sample := SM_MAIN) -> Dictionary:
	return {"sample": sample if SAMPLES.has(sample) else SM_MAIN, "acts": [], "k": 0, "key": "", "slots": [], "n": 0,
		"looked": false, "hint": 0, "goal": false}


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


## Choose a piece (the slots chosen are cleared)
static func choose(t: Dictionary, key: String) -> Dictionary:
	if not KEYS.has(key):
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["key"] = key
	n["slots"] = []
	return _ok(n)


## Toggle a slot of the chosen piece (any slot index the piece has; the module judges it on confirm)
static func toggle_slot(t: Dictionary, slot: int) -> Dictionary:
	if String(t["key"]) == "":
		return _no(t, W_NO_PICK)
	var n := t.duplicate(true)
	var s: Array = n["slots"]
	if s.has(slot):
		s.erase(slot)
	else:
		s.append(slot)
		s.sort()
	return _ok(n)


## Cancel the choice before a confirm: nothing is spent
static func cancel(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["key"] = ""
	n["slots"] = []
	return _ok(n)


## What a confirm of the current choice would cost (nothing of the result is shown before it)
static func preview(t: Dictionary) -> Dictionary:
	if String(t["key"]) == "" or (t["slots"] as Array).is_empty():
		return {"why": W_NO_PICK, "cost": 0, "again": false}
	var p: P07AppraiserCheckPractice = run(String(t["sample"]), t["acts"])["p"]
	var seen := p.check_look(p.uid_of(String(t["key"])), t["slots"])
	return {"why": String(seen["why"]), "cost": int(seen["cost"]), "again": bool(seen["again"])}


## Confirm the chosen precheck under a new confirm id (c1, c2, …)
static func confirm(t: Dictionary) -> Dictionary:
	if String(t["key"]) == "" or (t["slots"] as Array).is_empty():
		return _no(t, W_NO_PICK)
	return _act(t, ["check", String(t["key"]), (t["slots"] as Array).duplicate(), "c%d" % (int(t["n"]) + 1)], true)


## Send the last confirm again under its own id (a repeated callback)
static func resend(t: Dictionary) -> Dictionary:
	var out := run(String(t["sample"]), t["acts"])
	var last := String(out["last"])
	if last == "":
		return _no(t, W_NONE)
	for a in t["acts"]:
		if String(a[0]) == "check" and String(a[3]) == last:
			var again := apply(out["p"], a, out["done"], (out["rows"] as Array).size())
			return _no(t, String(again["why"]))
	return _no(t, W_NONE)


static func next_chapter(t: Dictionary) -> Dictionary:
	return _act(t, ["chapter"], false)


## Look at the search risk at index [param k] (only reading; it opens the comparison)
static func look(t: Dictionary, k: int) -> Dictionary:
	if not KS.has(k):
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	n["k"] = k
	n["looked"] = true
	return _ok(n)


static func _act(t: Dictionary, a: Array, numbered: bool) -> Dictionary:
	var before := run(String(t["sample"]), t["acts"])
	var out := apply(before["p"], a, before["done"], (before["rows"] as Array).size())
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a.duplicate(true))
	if numbered:
		n["n"] = int(n["n"]) + 1
		n["key"] = ""
		n["slots"] = []
	return _ok(n, out["row"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(String(t["sample"]))
	n["goal"] = bool(t["goal"])
	n["k"] = int(t["k"])
	return _ok(n)


static func switch_sample(t: Dictionary, sample: String) -> Dictionary:
	if not SAMPLES.has(sample):
		return _no(t, W_BAD)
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
## The pieces with their stable ids, the slots a precheck may name, the slots seen (and seen this chapter)
static func pieces(p: P07AppraiserCheckPractice) -> Array:
	var out: Array = []
	for r in p.piece_rows():
		var row: Dictionary = r
		if not KEYS.has(String(row["key"])):
			continue
		var now: Array[int] = []
		for c in p.record["checks"]:
			var d: Dictionary = c
			if int(d["uid"]) == int(row["uid"]) and int(d["ch"]) == p.chapter():
				for s in d["slots"]:
					if not now.has(int(s)):
						now.append(int(s))
		out.append({"key": String(row["key"]), "uid": int(row["uid"]), "id": String(row["id"]), "why": String(row["why"]),
			"slots": row["slots"], "seen": row["seen"], "seen_now": now, "all": (p.piece(int(row["uid"]))["rolls"] as Array).size()})
	return out


## The different uids prechecked this chapter without a look again
static func counted(p: P07AppraiserCheckPractice) -> Array:
	var out: Array = []
	for c in p.record["checks"]:
		var d: Dictionary = c
		if int(d["ch"]) == p.chapter() and not bool(d.get("again", false)) and not out.has(int(d["uid"])):
			out.append(int(d["uid"]))
	out.sort()
	return out


## Both sides at search index [param k]: original and now (percent, full precision), the fall in points and percent
static func risk(sample: String, acts: Array, k: int) -> Dictionary:
	var p: P07AppraiserCheckPractice = run(sample, acts)["p"]
	var o := original(sample)
	var was := o.chance(k)
	var now := p.chance(k)
	var base_pct := float(R.curve()[clampi(k, 0, R.curve().size() - 1)])
	return {"k": k, "curve": base_pct, "was": was, "now": now, "fall": was - now, "rel": (was - now) / was * 100.0 if was > 0.0 else 0.0,
		"cut": R.p4_cut(p.record, p.held()), "counted": counted(p), "p4": p.holds(R.P4), "left": p.left(), "ch": p.chapter()}


## The main run's verdict, crossing p4_cut, the counted pieces and the real fall
static func judge(rk: Dictionary, looked: bool) -> Dictionary:
	var gaps: Array = []
	if not looked:
		gaps.append(G_LOOK)
	var cut := int(rk["cut"])
	var n := (rk["counted"] as Array).size()
	var fall := float(rk["fall"])
	var want := mini(n, GOAL) if bool(rk["p4"]) else 0
	var agree := cut == want and is_equal_approx(fall, float(cut))
	if not (cut >= GOAL and n >= GOAL and fall >= float(GOAL) - 0.0001):
		gaps.append(G_FALL)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps, "agree": agree, "short": maxf(0.0, float(GOAL) - fall)}


static func result(t: Dictionary) -> Dictionary:
	var sample := String(t["sample"])
	var out := run(sample, t["acts"])
	var p: P07AppraiserCheckPractice = out["p"]
	var rk := risk(sample, t["acts"], int(t["k"]))
	var res := {"sample": sample, "rows": out["rows"], "pieces": pieces(p), "risk": rk, "left": p.left(), "ch": p.chapter(),
		"held": p.held(), "looked": bool(t["looked"]), "k": int(t["k"])}
	var j := judge(rk, bool(t["looked"]))
	res["agree"] = bool(j["agree"])
	res["short"] = float(j["short"])
	if (t["acts"] as Array).is_empty() and not bool(t["looked"]):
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


## One of the card's rows on the main sample, confirmed act by act (not looked yet)
static func route_trial(id: String) -> Dictionary:
	var t := fresh()
	for step in ROUTES[id]:
		t = choose(t, String(step[0]))["trial"]
		for s in step[1]:
			t = toggle_slot(t, int(s))["trial"]
		t = confirm(t)["trial"]
	return t


## One of the card's rows on the main sample, looked at search index k
static func route(id: String, k := 0) -> Dictionary:
	return result(look(route_trial(id), k)["trial"])


## Hints by level: [[key, args], …]. Level 1: how many points are short and how many prechecks are left; level 2: in one
## chapter it counts by piece (no piece is named)
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	if int(t["hint"]) < 1:
		return out
	var r := result(t)
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	elif String(r["sample"]) != SM_MAIN:
		out.append(["h_compare", []])
	else:
		out.append(["h_short", [float(r["short"]), int(r["left"])]])
	if int(t["hint"]) >= 2:
		out.append(["h_piece", [GOAL]])
	return out
#endregion

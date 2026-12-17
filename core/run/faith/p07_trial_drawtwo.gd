## P07-T30 A1: a challenge on L2-12's appraisal, "one appraisal shows two, and the original stays". Only 08S2 is held;
## the trip's appraisal is not used yet. Goal: reveal two different options in one appraisal, compare them, then keep
## the original affix, so the piece keeps its affixes and its processing history. Taking either result is allowed and
## shows the difference; it just does not meet the goal.
##
## Every number and draw is L2-12's own: [method P07AppraiserCheckPractice.appraise_look] for the preview (nothing is
## drawn or spent), [method P07AppraiserCheckPractice.appraise] with {"s2": true} for the reveal (spends the trip's
## appraisal), [method P07AppraiserCheckPractice.appraise_take] (-1 / 0 / 1) for the choice. Opening a preview or
## backing out of it is free and is never judged.
##
## Judged on the receipts: a reveal that showed two different ids, then a keep (-1) on the same piece, with the piece's
## affixes, processing count and history as they were at the start. Nothing is met before the choice.
##
## A state: {"v", "sample", "prac" (the practice's to_dict), "start" (every piece's identity at the start), "sel"
## {uid, slot} or {}, "receipts", "log"}. Every operation answers {"ok", "why", "state", "res"} and never changes the
## state it was given.
class_name P07TrialDrawtwo
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")

const V := 1
const CARD := "08S2"
const OPTS := {"s2": true}
const KEEP := -1

#region samples
const S_TRIAL := "trial"       # the trial: 08S2 held, appraisal unused
const S_NO_CARD := "no_card"   # contrast: no card held (the reveal is refused), no goal
const ORDER: Array[String] = [S_TRIAL, S_NO_CARD]
#endregion

## The two same-named swords of the sample (L2-12 pieces): A has three legal options at slot 0, B two at slot 0 and one
## at slot 1
const SW_A := "sw_a"
const SW_B := "sw_b"

const X_OK := ""
const X_SAMPLE := "sample"
const X_NO_SEL := "no_sel"       # pick a piece and a slot first
const X_NO_PIECE := "no_piece"
const X_SHOWN := "shown"         # two results are shown: choose one of the three
const X_DONE := "done"           # the trip's appraisal is settled

const G_NONE := ""
const G_UNTRIED := "untried"     # nothing revealed yet
const G_SHOWN := "shown"         # two revealed, not chosen yet
const G_TOOK := "took"           # a result was taken: the affix changed
const G_ONE := "one"             # (not reachable with 08S2) fewer than two shown
const HINT_MAX := 2


#region state
static func has_goal(sample: String) -> bool:
	return sample == S_TRIAL


static func practice_of(s: Dictionary) -> P07AppraiserCheckPractice:
	return P07AppraiserCheckPractice.from_dict(s["prac"])


static func fresh(sample: String = S_TRIAL, sd: int = P07AppraiserCheckPractice.SEED) -> Dictionary:
	var at := sample if sample in ORDER else S_TRIAL
	var p := P07AppraiserCheckPractice.open([CARD] if at == S_TRIAL else [], {"seed": sd})
	var start := {}
	for piece in p.pieces:
		start[str(int(piece["uid"]))] = A.identity(piece)
	return {"v": V, "sample": at, "seed": sd, "prac": p.to_dict(), "start": start, "sel": {}, "receipts": [], "log": []}


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func uid_of(s: Dictionary, key: String) -> int:
	return practice_of(s).uid_of(key)


static func phase(s: Dictionary) -> String:
	var st := A.state(practice_of(s).record)
	if st == A.ST_SHOWN:
		return X_SHOWN
	if st != A.ST_IDLE:
		return X_DONE
	return X_OK


## Pieces with a name tag that tells same-named ones apart (A / B / C by order), the slots, why not: [{uid, key, id,
## name, tag, why, slots, rolls, proc}]
static func pieces(s: Dictionary, lang: String = "zh") -> Array:
	var p := practice_of(s)
	var seen := {}
	var count := {}
	for piece in p.pieces:
		count[String(piece["id"])] = int(count.get(String(piece["id"]), 0)) + 1
	var out: Array = []
	for row in p.appraise_rows():
		var id := String(row["id"])
		var n := int(seen.get(id, 0))
		seen[id] = n + 1
		var piece := p.piece(int(row["uid"]))
		out.append({"uid": int(row["uid"]), "key": String(row["key"]), "id": id, "name": name_of(id, lang),
			"tag": "ABCDEFGH".substr(n, 1) if int(count[id]) > 1 else "", "why": String(row["why"]), "slots": row["slots"],
			"rolls": (piece["rolls"] as Array).map(func(r: Dictionary) -> String: return String(r["id"])),
			"proc": int(piece.get("proc", 0))})
	return out


static func name_of(id: String, lang: String = "zh") -> String:
	var def := R.def_of(id)
	return Names.of(def, lang) if def != null else id
#endregion


#region preview (free)
static func select(s0: Dictionary, uid: int, slot: int = 0) -> Dictionary:
	var p := practice_of(s0)
	if p.piece(uid).is_empty():
		return _no(s0, X_NO_PIECE)
	if phase(s0) == X_SHOWN:
		return _no(s0, X_SHOWN)
	var s := copy(s0)
	s["sel"] = {"uid": uid, "slot": slot}
	(s["log"] as Array).append(["select", uid, slot])
	return _done(s, preview(s))


## Back out of a preview before the reveal: free. After a reveal nothing is chosen for the player
static func back(s0: Dictionary) -> Dictionary:
	if phase(s0) == X_SHOWN:
		return _no(s0, X_SHOWN)
	var s := copy(s0)
	s["sel"] = {}
	(s["log"] as Array).append(["back"])
	return _done(s)


## What the reveal on the selection would draw from: {uid, slot, orig, why, legal (count), left (this trip), rows [{id,
## cat, p (first draw), two (among the two)}]}. Nothing is drawn, nothing marked
static func preview(s: Dictionary) -> Dictionary:
	var sel: Dictionary = s["sel"]
	if sel.is_empty():
		return {}
	var p := practice_of(s)
	var uid := int(sel["uid"])
	var slot := int(sel["slot"])
	var look := p.appraise_look(uid, slot, OPTS)
	var piece := p.piece(uid)
	var rolls: Array = piece["rolls"]
	var rows: Array = []
	for r in look["plain"]:
		rows.append({"id": String(r["id"]), "cat": String(r["cat"]), "p": float(r["p"]), "two": float(r["two"])})
	return {"uid": uid, "slot": slot, "orig": String((rolls[slot] as Dictionary)["id"]) if slot >= 0 and slot < rolls.size() else "",
		"why": String(look["why"]), "legal": rows.size(), "left": 0 if A.used(p.record) else 1, "rows": rows}
#endregion


#region reveal and choose
static func reveal(s0: Dictionary) -> Dictionary:
	var sel: Dictionary = s0["sel"]
	if sel.is_empty():
		return _no(s0, X_NO_SEL)
	var p := practice_of(s0)
	var uid := int(sel["uid"])
	var slot := int(sel["slot"])
	var before := A.identity(p.piece(uid))
	var legal: Array = (p.appraise_look(uid, slot, OPTS)["plain"] as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
	var used_before := A.used(p.record)
	var why := p.appraise(uid, slot, OPTS)
	if why != R.X_OK:
		return _no(s0, why)
	var s := copy(s0)
	s["prac"] = p.to_dict()
	var shown: Array = A.shown(p.record).map(func(r: Dictionary) -> String: return String(r["id"]))
	var rc := {"kind": "reveal", "uid": uid, "key": String(before["key"]), "slot": slot, "orig": String((before["rolls"][slot] as Dictionary)["id"]),
		"legal": legal, "shown": shown, "used": [used_before, A.used(p.record)], "ch": p.chapter(), "hist": before["hist"]}
	(s["receipts"] as Array).append(rc)
	(s["log"] as Array).append(["reveal", uid, slot])
	return _done(s, rc)


## [param k]: -1 keep the original, 0 take the first, 1 take the second
static func choose(s0: Dictionary, k: int) -> Dictionary:
	var p := practice_of(s0)
	var cur := A.current(p.record)
	if A.state(p.record) != A.ST_SHOWN:
		return _no(s0, A.X_NOT_SHOWN)
	var uid := int(cur["uid"])
	var before := A.identity(p.piece(uid))
	var others := _others(p, uid)
	var why := p.appraise_take(k)
	if why != R.X_OK:
		return _no(s0, why)
	var s := copy(s0)
	s["prac"] = p.to_dict()
	s["sel"] = {}
	var after := A.identity(p.piece(uid))
	var rc := {"kind": "choose", "k": k, "uid": uid, "slot": int(cur["slot"]), "before": before, "after": after,
		"others_same": others == _others(p, uid), "used": A.used(p.record)}
	(s["receipts"] as Array).append(rc)
	(s["log"] as Array).append(["choose", k])
	return _done(s, rc)


static func _others(p: P07AppraiserCheckPractice, but: int) -> Array:
	var out: Array = []
	for piece in p.pieces:
		if int(piece["uid"]) != but:
			out.append(A.identity(piece))
	return out


## The practice's next chapter (the appraisal is not given back)
static func next_chapter(s0: Dictionary) -> Dictionary:
	var p := practice_of(s0)
	var why := p.next_chapter()
	if why != R.X_OK:
		return _no(s0, why)
	var s := copy(s0)
	s["prac"] = p.to_dict()
	(s["log"] as Array).append(["chapter"])
	return _done(s)


## Process a piece (L2-12's practice act): it can take no appraisal from then on
static func process(s0: Dictionary, uid: int) -> Dictionary:
	var p := practice_of(s0)
	var why := p.process(uid)
	if why != R.X_OK:
		return _no(s0, why)
	var s := copy(s0)
	s["prac"] = p.to_dict()
	(s["log"] as Array).append(["process", uid])
	return _done(s)


static func reset(s0: Dictionary) -> Dictionary:
	return _done(fresh(String(s0["sample"]), int(s0["seed"])))


static func switch(s0: Dictionary, sample: String) -> Dictionary:
	if not sample in ORDER:
		return _no(s0, X_SAMPLE)
	return _done(fresh(sample, int(s0["seed"])))


## Saved as JSON and read back through the practice's own round trip
static func read_back(s0: Dictionary) -> Dictionary:
	var s := copy(s0)
	s["prac"] = practice_of(s0).round_trip().to_dict()
	var v: Variant = JSON.parse_string(JSON.stringify({"start": s["start"], "sel": s["sel"], "receipts": s["receipts"], "log": s["log"]}))
	for k in ["start", "sel", "receipts", "log"]:
		s[k] = R.ints(v[k])
	return _done(s)
#endregion


#region judging
static func last(s: Dictionary, kind: String) -> Dictionary:
	var rs: Array = s["receipts"]
	for i in range(rs.size() - 1, -1, -1):
		if String(rs[i]["kind"]) == kind:
			return rs[i]
	return {}


## {met, gap, goal, shown, k}
static func judge(s: Dictionary) -> Dictionary:
	var rv := last(s, "reveal")
	var ch := last(s, "choose")
	var out := {"met": false, "gap": G_UNTRIED, "goal": has_goal(String(s["sample"])), "shown": [], "k": -2}
	if rv.is_empty():
		return out
	out["shown"] = rv["shown"]
	var two := (rv["shown"] as Array).size() == 2 and String(rv["shown"][0]) != String(rv["shown"][1])
	if not two:
		out["gap"] = G_ONE
		return out
	if ch.is_empty():
		out["gap"] = G_SHOWN
		return out
	out["k"] = int(ch["k"])
	var kept: bool = int(ch["k"]) == KEEP and ch["after"] == s["start"][str(int(ch["uid"]))]
	out["gap"] = G_NONE if kept else G_TOOK
	out["met"] = kept and bool(out["goal"])
	return out


static func gap_text(s: Dictionary, lang: String = "zh") -> String:
	var j := judge(s)
	if not bool(j["goal"]):
		return text("no_goal", lang)
	match String(j["gap"]):
		G_UNTRIED, G_ONE:
			return text("untried", lang)
		G_SHOWN:
			return text("g_shown", lang)
		G_TOOK:
			return text("g_took", lang)
	return text("met", lang)


## Level 1: not revealed two yet, or the affix was already changed; level 2: the count goes at the reveal
static func hint(s: Dictionary, level: int, lang: String = "zh") -> String:
	var j := judge(s)
	if level <= 0 or bool(j["met"]) or not bool(j["goal"]):
		return ""
	if level == 1:
		return text("h_took" if String(j["gap"]) == G_TOOK else "h_untried", lang)
	return text("h_count", lang)


## The difference a choice would make on the shown pair (empty once chosen): [{k, id, value, worth, orig, orig_worth}]
static func compare(s: Dictionary) -> Array:
	var p := practice_of(s)
	if A.state(p.record) != A.ST_SHOWN:
		return []
	var cur := A.current(p.record)
	var piece := p.piece(int(cur["uid"]))
	var id := String(piece["id"])
	var orig := String(cur["orig"])
	var out: Array = [{"k": KEEP, "id": orig, "worth": R.worth(id, orig)}]
	var drawn: Array = cur["drawn"]
	for k in drawn.size():
		var aid := String(drawn[k]["id"])
		out.append({"k": k, "id": aid, "value": drawn[k]["value"], "worth": R.worth(id, aid)})
	return out
#endregion


#region the table
## Every legal-or-not slot of the two swords with what the preview says: [{key, slot, orig, legal, why, ids}]
static func table() -> Array:
	var out: Array = []
	var s := fresh()
	for key in [SW_A, SW_B]:
		var uid := uid_of(s, key)
		var piece := practice_of(s).piece(uid)
		for slot in (piece["rolls"] as Array).size():
			var pv := preview(select(s, uid, slot)["state"])
			out.append({"key": key, "slot": slot, "orig": pv["orig"], "legal": int(pv["legal"]), "why": pv["why"],
				"ids": (pv["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["id"]))})
	return out


## The three endings on sw_a slot 0 from the same start: [{k, shown, met, after}]
static func endings() -> Array:
	var out: Array = []
	for k in [KEEP, 0, 1]:
		var s: Dictionary = select(fresh(), uid_of(fresh(), SW_A), 0)["state"]
		s = reveal(s)["state"]
		s = choose(s, k)["state"]
		var j := judge(s)
		var rc := last(s, "choose")
		out.append({"k": k, "shown": j["shown"], "met": j["met"], "gap": j["gap"],
			"after": ((rc["after"] as Dictionary)["rolls"] as Array).map(func(r: Dictionary) -> String: return String(r["id"])),
			"proc": int((rc["after"] as Dictionary)["proc"])})
	return out
#endregion


#region text
const TEXT := {
	"zh": {
		"goal": "一次鉴定揭晓两条，比较后仍留原条",
		"no_goal": "对照：没有持牌，揭晓不了两条，不设目标",
		"untried": "还没揭晓两条",
		"g_shown": "两条已揭晓，还没选",
		"g_took": "已经换了条，原条没留下",
		"met": "达成：看过两条，原条和加工记录都留着",
		"h_untried": "先选一件、一个槽，确认揭晓两条",
		"h_took": "这次换了条；要保住原条，揭晓后选「保留原条」",
		"h_count": "本趟的鉴定次数在揭晓时就用掉了；保留原条不退次数，也不算一次加工",
		"keep": "保留原条", "take0": "采用第一条", "take1": "采用第二条",
		"no_sel": "先选一件和一个槽", "no_piece": "没有这一件", "shown": "两条已揭晓，先从三项里选一项",
		"done": "本趟的鉴定已经用过", "sample": "没有这个样本",
	},
	"en": {
		"goal": "Reveal two in one appraisal, compare, and keep the original",
		"no_goal": "Contrast: no card held, two cannot be revealed, no goal",
		"untried": "Two not revealed yet",
		"g_shown": "Two revealed, nothing chosen yet",
		"g_took": "An affix was taken; the original is gone",
		"met": "Done: two seen, the original and its history kept",
		"h_untried": "Pick a piece and a slot, then confirm to reveal two",
		"h_took": "This time an affix was taken; to keep the original, choose Keep original after the reveal",
		"h_count": "The trip's appraisal is spent at the reveal; keeping the original gives no use back and adds no processing",
		"keep": "Keep original", "take0": "Take first", "take1": "Take second",
		"no_sel": "Pick a piece and a slot first", "no_piece": "No such piece", "shown": "Two are shown; choose one of the three",
		"done": "The trip's appraisal is used", "sample": "No such sample",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion

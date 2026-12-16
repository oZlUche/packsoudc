## P07-L2-12: the appraiser's practice copy (A1: the prechecks; A2: the one appraisal of the trip). Nothing here
## reaches a real run, the account, a file, the global random stream or the item uid counter: pieces have practice
## uids, the board and the fights build with temporary uids that are handed back, the appraisal draws on a stream of
## its own.
##
## State: [member pieces] ([P07AppraiserCheckPieces]), [member record] {chapter, checks, spent, p1_cat, layout, map,
## fights, seed, appraise}, [member picks] (cards at the five qual slots) and [member acts] (every act in order: an undo
## is the same start with all but the last act again). Each act returns its refusal ("" = done).
##
## The practice is one trip of three chapters: one appraisal in all. While a result waits for keep or take every
## other act is refused; any other act closes an open refusal (08S3 not used).
class_name P07AppraiserCheckPractice
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const K := preload("res://core/run/faith/p07_appraiser_check_cards.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")
const F := preload("res://core/run/faith/p07_appraiser_check_fight.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")

const CHAPTERS := 3
## The trip's own seed for the appraisal's draw (a sample)
const SEED := 20261217

#region refusals of the practice's own acts
const X_LAST := "last_chapter"   # the sample has three chapters
const X_SPOT := "spot"           # the piece's place in the equipment area is taken
const X_ON := "on"               # already in the equipment area
const X_OFF := "off"             # not in the equipment area
const X_NO_PIECE := "no_piece"   # no such piece
const X_CAT := "cat"             # 08P1: not a category this map can offer
const X_LAYOUT := "layout"       # no such layout
const X_NOT_ROLLED := "not_rolled" # processing needs a random slot
#endregion

var pieces: Array = []
var record: Dictionary = {}
var picks: Array = []
var faithless := true
var acts: Array = []


## A fresh practice with [param cards] taken in order. [param opts]: cat (08P1's category), map (the map's equipment
## ids, 08P1's categories come from these), faithless, seed (the appraisal's trip seed)
static func open(cards: Array = [], opts: Dictionary = {}) -> P07AppraiserCheckPractice:
	var p := P07AppraiserCheckPractice.new()
	p.pieces = PC.start()
	p.faithless = bool(opts.get("faithless", true))
	p.record = {"chapter": 1, "checks": [], "spent": {}, "p1_cat": "", "layout": "edge",
		"map": (opts.get("map", PC.MAP_IDS) as Array).duplicate(), "fights": [], "seed": int(opts.get("seed", SEED)),
		"appraise": {}}
	for c in cards:
		p.take(String(c), String(opts.get("cat", "")) if String(c) == R.P1 else "")
	return p


#region reading
func held() -> Array[String]:
	return K.held_of(picks)


func holds(card: String) -> bool:
	return held().has(card)


func chapter() -> int:
	return int(record["chapter"])


func layout() -> String:
	return String(record["layout"])


func left() -> int:
	return R.left(record)


func piece(uid: int) -> Dictionary:
	return R.piece(pieces, uid)


func uid_of(key: String) -> int:
	return PC.uid_of(pieces, key)


func p1_open() -> bool:
	return not R.p1_cats(record["map"]).is_empty()


func built() -> Dictionary:
	return PC.board_of(pieces, layout())


## What plays in a fight now ([method P07AppraiserCheckFight.plan_of])
func plan() -> Dictionary:
	return F.plan_of(built(), pieces, record, held(), String(record["p1_cat"]))


## The k-th later ordinary search's encounter chance now (percent)
func chance(k: int = 0) -> float:
	return R.chance(k, R.p4_cut(record, held()))


## Every piece with what a precheck can do there: [{uid, key, id, why, slots, seen, on, proc}]
func piece_rows() -> Array:
	var out: Array = []
	for p in pieces:
		out.append({"uid": int(p["uid"]), "key": String(p["key"]), "id": String(p["id"]), "why": R.piece_why(p),
			"slots": R.legal_slots(p), "seen": R.seen_slots(record, int(p["uid"])), "on": bool(p["on"]),
			"proc": int(p["proc"])})
	return out


func trip_seed() -> int:
	return int(record.get("seed", SEED))


## Every piece with what the appraisal can do there: [{uid, key, id, why, slots}]
func appraise_rows() -> Array:
	var out: Array = []
	for p in pieces:
		var slots: Array[int] = []
		for i in (p["rolls"] as Array).size():
			if R.slot_why(p, i) == R.X_OK:
				slots.append(i)
		out.append({"uid": int(p["uid"]), "key": String(p["key"]), "id": String(p["id"]), "why": A.piece_why(p),
			"slots": slots})
	return out


func appraise_state() -> String:
	return A.state(record)


func appraise_look(uid: int, slot: int, opts: Dictionary = {}) -> Dictionary:
	return A.look(record, pieces, held(), uid, slot, opts)


## The pieces 08S3 could look at now
func others() -> Array[int]:
	if A.state(record) != A.ST_REFUSED:
		return [] as Array[int]
	return A.ready_uids(pieces, int(record["appraise"]["first"]["uid"]))
#endregion


#region acts
## Other acts wait while a result is shown, and close an open refusal (kept as an act of its own)
func _gate() -> String:
	if A.state(record) == A.ST_SHOWN:
		return A.X_PENDING
	if A.close(record):
		acts.append(["appraise_end"])
	return R.X_OK


func take(card: String, cat: String = "") -> String:
	var gate := _gate()
	if gate != R.X_OK:
		return gate
	if card == R.P1:
		if not p1_open():
			return K.T_HIDDEN
		if not R.p1_cats(record["map"]).has(cat):
			return X_CAT
	var why := K.take_on(picks, card, p1_open(), faithless)
	if why == K.T_OK:
		if card == R.P1:
			record["p1_cat"] = cat
		acts.append(["take", card, cat])
	return why


func check_look(uid: int, slots: Array, s4: Dictionary = {}) -> Dictionary:
	return R.check_look(record, pieces, held(), uid, slots, s4)


func check(uid: int, slots: Array, s4: Dictionary = {}) -> String:
	var gate := _gate()
	if gate != R.X_OK:
		return gate
	var why := R.check_why(record, pieces, held(), uid, slots, s4)
	if why != R.X_OK:
		return why
	var look := check_look(uid, slots, s4)
	R.note_check(record, uid, slots, look["s4"])
	acts.append(["check", uid, slots.duplicate(), s4.duplicate(true)])
	return R.X_OK


func equip(uid: int) -> String:
	var gate := _gate()
	if gate != R.X_OK:
		return gate
	var p := piece(uid)
	if p.is_empty() or not bool(p.get("held", true)):
		return X_NO_PIECE
	if bool(p["on"]):
		return X_ON
	if PC.spot_taken_by(pieces, String(p["key"]), layout()) != 0:
		return X_SPOT
	p["on"] = true
	acts.append(["equip", uid])
	return R.X_OK


func unequip(uid: int) -> String:
	var gate := _gate()
	if gate != R.X_OK:
		return gate
	var p := piece(uid)
	if p.is_empty():
		return X_NO_PIECE
	if not bool(p["on"]):
		return X_OFF
	p["on"] = false
	acts.append(["unequip", uid])
	return R.X_OK


## A processing sample: the piece's affix processing count goes up (its affixes are kept; no real service, price or
## count is touched)
func process(uid: int) -> String:
	var gate := _gate()
	if gate != R.X_OK:
		return gate
	var p := piece(uid)
	if p.is_empty():
		return X_NO_PIECE
	if (p["rolls"] as Array).is_empty():
		return X_NOT_ROLLED
	p["proc"] = int(p["proc"]) + 1
	if not p.has("hist"):
		p["hist"] = []
	(p["hist"] as Array).append({"kind": "process", "ch": chapter()})
	acts.append(["process", uid])
	return R.X_OK


func set_layout(lay: String) -> String:
	var gate := _gate()
	if gate != R.X_OK:
		return gate
	if not PC.LAYOUTS.has(lay):
		return X_LAYOUT
	record["layout"] = lay
	acts.append(["layout", lay])
	return R.X_OK


func next_chapter() -> String:
	var gate := _gate()
	if gate != R.X_OK:
		return gate
	if chapter() >= CHAPTERS:
		return X_LAST
	record["chapter"] = chapter() + 1
	acts.append(["chapter"])
	return R.X_OK


## A fight on the equipment area as it is now: {why, out}
func fight(row: Dictionary = {}) -> Dictionary:
	var gate := _gate()
	if gate != R.X_OK:
		return {"why": gate, "out": {}}
	var out := F.play(pieces, layout(), record, held(), String(record["p1_cat"]), row)
	(record["fights"] as Array).append({"ch": chapter(), "shield": int(out["plan"]["shield"]), "pct": int(out["plan"]["pct"]),
		"dealt": int(out["dealt"]), "took": int(out["shield"])})
	acts.append(["fight", row.duplicate(true)])
	return {"why": R.X_OK, "out": out}


## The appraisal: draw and show (spends the trip's one appraisal). [param opts]: s1 (08S1's category), s2 (08S2)
func appraise(uid: int, slot: int, opts: Dictionary = {}) -> String:
	var why := A.reveal(record, pieces, held(), uid, slot, opts, trip_seed())
	if why == R.X_OK:
		acts.append(["appraise", uid, slot, opts.duplicate(true)])
	return why


## Keep the original (-1) or take result [param k]
func appraise_take(k: int) -> String:
	var why := A.take(record, pieces, held(), k)
	if why == R.X_OK:
		acts.append(["appraise_take", k])
	return why


## 08S3 right after a refusal: another piece, original weights
func appraise_other(uid: int, slot: int) -> String:
	var why := A.other(record, pieces, held(), uid, slot, trip_seed())
	if why == R.X_OK:
		acts.append(["appraise_other", uid, slot])
	return why


## Leave an open refusal without 08S3
func appraise_end() -> String:
	if not A.close(record):
		return A.X_NOT_REFUSED
	acts.append(["appraise_end"])
	return R.X_OK


## One stored act again (undo, read-back, routes)
func replay(a: Array) -> String:
	match String(a[0]):
		"take":
			return take(String(a[1]), String(a[2]))
		"check":
			return check(int(a[1]), a[2], a[3])
		"equip":
			return equip(int(a[1]))
		"unequip":
			return unequip(int(a[1]))
		"process":
			return process(int(a[1]))
		"layout":
			return set_layout(String(a[1]))
		"chapter":
			return next_chapter()
		"fight":
			return String(fight(a[1])["why"])
		"appraise":
			return appraise(int(a[1]), int(a[2]), a[3])
		"appraise_take":
			return appraise_take(int(a[1]))
		"appraise_other":
			return appraise_other(int(a[1]), int(a[2]))
		"appraise_end":
			return appraise_end()
	return X_NO_PIECE
#endregion


#region undo, save and read back
## The same start with every act but the last
func undone() -> P07AppraiserCheckPractice:
	var p := P07AppraiserCheckPractice.open([], {"map": record["map"], "faithless": faithless, "seed": trip_seed()})
	for i in acts.size() - 1:
		p.replay(acts[i])
	return p


func to_dict() -> Dictionary:
	return {"pieces": pieces.duplicate(true), "record": record.duplicate(true), "picks": picks.duplicate(true),
		"faithless": faithless, "acts": acts.duplicate(true)}


static func from_dict(d: Dictionary) -> P07AppraiserCheckPractice:
	var p := P07AppraiserCheckPractice.new()
	var n: Dictionary = R.ints(d)
	p.pieces = n.get("pieces", [])
	p.record = n.get("record", {})
	p.picks = n.get("picks", [])
	p.faithless = bool(n.get("faithless", true))
	p.acts = n.get("acts", [])
	return p


## Saved as JSON text and read back
func round_trip() -> P07AppraiserCheckPractice:
	var parsed: Variant = JSON.parse_string(JSON.stringify(to_dict()))
	return from_dict(parsed if parsed is Dictionary else {})
#endregion

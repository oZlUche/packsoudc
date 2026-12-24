## P07-L2-12 A2 "how to spend the one appraisal" ([P07AppraiserCheckAppraise], [P07AppraiserCheckPractice]): which
## pieces can take it (found this trip, a random slot, never processed, fits in the trunk beside the mirror; the fixed
## slot, the brought-along buckler, the shortsword with no slot), the game's own weights (a category by its weight,
## then evenly within it, checked against [method ItemAffixes.roll]), 08S1 (one category's weight doubled: 2/1/1 → 4/6),
## 08S2 (two different results without putting back, fewer than two refused), 08S3 (after a refusal, every first
## result given up, one result on another piece by the original weights, no way back), the look that spends nothing,
## the reveal that spends the trip's one appraisal, keep or take (same uid and item, one more processing, a line of
## history, the same-named other piece untouched), refusal, re-entry and the next chapter giving nothing back, a shown
## result kept through save and read back, undo, the three ids and all eight, and the practice leaving the uid
## counter, the global random stream and user:// alone.
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const C := preload("res://core/run/faith/p07_appraiser_check_check.gd")

const CARDS: Array[String] = ["08S1", "08S2", "08S3"]


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _ids(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(String((r as Dictionary)["id"]))
	return out


static func _p(rows: Array, id: String) -> float:
	for r in rows:
		if String((r as Dictionary)["id"]) == id:
			return float((r as Dictionary)["p"])
	return -1.0


static func run_eligible(t: TestCase) -> void:
	var p := P.open(CARDS)
	var why := {}
	for r in p.appraise_rows():
		why[String(r["key"])] = String(r["why"])
	t.eq([why["sw_a"], why["sw_b"], why["sw_c"]], [R.X_OK, R.X_OK, R.X_OK], "the three broadswords can take it")
	t.eq([why["kite"], why["mail"], why["plate"]], [A.X_TRUNK, A.X_TRUNK, A.X_TRUNK], "kite shield, mail, plate: too big for the trunk beside the mirror")
	t.eq(why["buckler"], R.X_SOURCE, "the brought-along buckler is no find of this trip")
	t.eq(why["short"], R.X_NO_SLOT, "the shortsword has no random slot: it cannot be processed")
	t.eq([A.fits_trunk("bone_broadsword"), A.fits_trunk("riposte_buckler"), A.fits_trunk("chain_mail"), A.fits_trunk("knight_plate")], [true, true, false, false], "fits: 3 or 2 cells turned; 6 or 8 cells do not")
	var fixed := (p.piece(p.uid_of("sw_a")) as Dictionary).duplicate(true)
	fixed["fixed"] = [0]
	t.eq(A.piece_why(fixed), R.X_EMPTY, "a piece whose only slot is fixed has nothing to appraise")
	t.eq(R.slot_why(fixed, 0), R.X_FIXED, "the fixed slot itself")
	t.eq(p.appraise_look(p.uid_of("sw_b"), 2)["why"], R.X_BAD_SLOT, "no third slot")
	p.process(p.uid_of("sw_a"))
	t.eq(p.appraise_look(p.uid_of("sw_a"), 0)["why"], R.X_PROCESSED, "processed since it was taken: no appraisal")
	t.eq(p.appraise(p.uid_of("mail"), 0), A.X_TRUNK, "refused on the mail")
	t.eq(p.appraise_state(), A.ST_IDLE, "no candidate drawn, nothing spent")


static func run_weights(t: TestCase) -> void:
	var p := P.open(CARDS)
	var u := p.uid_of("sw_a")
	var plain: Array = p.appraise_look(u, 0)["rows"]
	t.eq(_ids(plain), ["pct", "edge", "room"], "broadsword A's flat slot: pct, edge, room (the original left out)")
	t.check(is_equal_approx(_p(plain, "pct"), 40.0 / 65.0), "pct: numeric 40 of 65")
	t.check(is_equal_approx(_p(plain, "edge"), 12.5 / 65.0) and is_equal_approx(_p(plain, "room"), 12.5 / 65.0), "edge, room: space 25 shared by two")
	var s1: Array = p.appraise_look(u, 0, {"s1": "space"})["rows"]
	t.check(is_equal_approx(_p(s1, "edge") + _p(s1, "room"), 50.0 / 90.0), "08S1 space: 50 of 90")
	var s1n: Array = p.appraise_look(u, 0, {"s1": "numeric"})["rows"]
	t.check(is_equal_approx(_p(s1n, "pct"), 80.0 / 105.0), "08S1 numeric: 80 of 105")
	var made := [{"id": "a1", "cat": "A"}, {"id": "b1", "cat": "B"}, {"id": "b2", "cat": "B"}]
	var base := A.chances(made, {"A": 2, "B": 2})
	t.eq([base[0]["w"], base[1]["w"], base[2]["w"]], [2.0, 1.0, 1.0], "the card's sample: weights 2, 1, 1")
	var up := A.chances(made, {"A": 2, "B": 2}, "A", 2.0)
	t.check(is_equal_approx(float(up[0]["p"]), 4.0 / 6.0), "the first category doubled: 4/6")
	var two := A.in_two(plain)
	t.check(is_equal_approx(two[0] + two[1] + two[2], 2.0), "two drawn: the chances to be among them add up to two")
	var bs: Array = p.appraise_look(p.uid_of("sw_b"), 0)["rows"]
	t.eq(_ids(bs), ["flat", "room"], "B's edge slot: flat, room (pct is on the other slot)")
	t.eq(p.appraise_look(p.uid_of("sw_b"), 1, {"s2": true})["why"], A.X_S2_FEW, "B's pct slot has one option: 08S2 refused")
	t.eq(p.appraise_look(p.uid_of("sw_b"), 1, {"s1": "space"})["why"], A.X_S1_CAT, "no space option there: 08S1 refused")
	t.eq(P.open([]).appraise_look(u, 0, {"s1": "space"})["why"], R.X_NOT_HELD, "08S1 not held")
	t.eq(P.open([]).appraise_look(u, 0, {"s2": true})["why"], R.X_NOT_HELD, "08S2 not held")
	# the draw follows the chances
	var hits := {"pct": 0, "edge": 0, "room": 0}
	var n := 3000
	for k in n:
		hits[A.draw(plain, 1, A.seed_of(7, u, 0, k + 1))[0]] += 1
	t.check(absf(float(hits["pct"]) / n - 40.0 / 65.0) < 0.03, "3000 draws: pct %d" % hits["pct"])
	var pairs_ok := true
	for k in 200:
		var got := A.draw(plain, 2, A.seed_of(9, u, 0, k + 1))
		pairs_ok = pairs_ok and got.size() == 2 and got[0] != got[1]
	t.check(pairs_ok, "two drawn are always two different options")


static func run_reveal(t: TestCase) -> void:
	var p := P.open(CARDS)
	var u := p.uid_of("sw_a")
	var before := p.to_dict()
	p.appraise_look(u, 0, {"s1": "space", "s2": true})
	t.eq(p.to_dict(), before, "a look draws nothing and spends nothing (cancel before the reveal is free)")
	t.eq(p.appraise(u, 0, {"s2": true}), R.X_OK, "revealed")
	var shown := A.shown(p.record)
	t.eq(shown.size(), 2, "08S2: two results side by side")
	t.check(not _ids(shown).has("flat"), "never the original")
	var q := P.open(CARDS)
	q.appraise(u, 0, {"s2": true})
	t.eq(A.shown(q.record), shown, "the same choices give the same results")
	var one := P.open(CARDS)
	one.appraise(u, 0)
	var other_seed := 0
	for s in 12:
		var r := P.open(CARDS, {"seed": 500 + s})
		r.appraise(u, 0)
		if A.shown(r.record) != A.shown(one.record):
			other_seed += 1
	t.check(other_seed > 0, "another trip can draw something else (%d of 12)" % other_seed)
	t.eq([p.equip(p.uid_of("sw_c")), p.check(u, [0]), p.next_chapter(), p.fight()["why"]], [A.X_PENDING, A.X_PENDING, A.X_PENDING, A.X_PENDING], "while a result waits every other act is refused")
	var back := p.round_trip()
	t.eq(A.shown(back.record), shown, "saved and read back: the same results")
	t.eq(back.appraise(u, 0), A.X_PENDING, "and no second draw")
	var un := p.undone()
	t.eq(un.appraise_state(), A.ST_IDLE, "undo: before the reveal")
	un.appraise(u, 0, {"s2": true})
	t.eq(A.shown(un.record), shown, "revealed again after undo: the same results")


static func run_take(t: TestCase) -> void:
	var p := P.open(CARDS)
	var u := p.uid_of("sw_a")
	var twin_before := A.identity(p.piece(p.uid_of("sw_c")))
	var me_before := A.identity(p.piece(u))
	p.appraise(u, 0)
	var got: Dictionary = A.shown(p.record)[0]
	t.eq(p.appraise_take(5), A.X_PICK, "no such result")
	t.eq(p.appraise_take(0), R.X_OK, "taken")
	var me := A.identity(p.piece(u))
	t.eq([me["uid"], me["id"], me["key"], (me["rolls"] as Array).size()], [me_before["uid"], me_before["id"], me_before["key"], 1], "the same piece, the same item, no new slot")
	t.eq(me["rolls"][0], got, "the new affix in the same slot")
	t.eq(me["proc"], 1, "one more processing: an adopted result counts as one refresh")
	t.eq(me["hist"], [{"kind": "refresh", "by": "appraise", "slot": 0, "from": "flat", "to": String(got["id"]), "ch": 1}], "a line of history")
	t.eq(R.roll_problems("bone_broadsword", me["rolls"]), [], "still a legal roll by the game's own check")
	t.eq(A.identity(p.piece(p.uid_of("sw_c"))), twin_before, "the same-named broadsword C is untouched")
	t.eq(p.appraise_state(), A.ST_DONE, "done")
	t.eq(p.appraise(p.uid_of("sw_b"), 0), A.X_USED, "one a trip")
	p.next_chapter()
	t.eq(p.appraise(p.uid_of("sw_b"), 0), A.X_USED, "the next chapter gives nothing back")
	t.eq(p.round_trip().appraise(p.uid_of("sw_b"), 0), A.X_USED, "nor a read-back (re-entry)")
	t.eq(p.round_trip().to_dict(), p.to_dict(), "saved and read back: the same")
	# keep the original, no 08S3
	var k := P.open(["08S1", "08S2"])
	k.appraise(u, 0, {"s2": true})
	t.eq(k.appraise_take(-1), R.X_OK, "kept the original")
	t.eq([k.appraise_state(), A.identity(k.piece(u))], [A.ST_DONE, me_before], "done, the piece as it was, no processing")
	t.eq(k.appraise(p.uid_of("sw_c"), 0), A.X_USED, "a refusal gives nothing back")
	t.eq(k.appraise_end(), A.X_NOT_REFUSED, "no refusal open")


static func run_s3(t: TestCase) -> void:
	var p := P.open(CARDS)
	var u := p.uid_of("sw_a")
	t.eq(p.appraise_other(p.uid_of("sw_c"), 0), A.X_NOT_REFUSED, "08S3 only after a refusal")
	p.appraise(u, 0, {"s1": "space", "s2": true})
	var first := A.shown(p.record)
	t.eq(p.appraise_other(p.uid_of("sw_c"), 0), A.X_NOT_REFUSED, "not while the results wait")
	p.appraise_take(-1)
	t.eq(p.appraise_state(), A.ST_REFUSED, "refused with 08S3 held: another piece may be looked at")
	t.eq(p.others(), [p.uid_of("sw_b"), p.uid_of("sw_c")], "the other broadswords")
	t.eq(p.appraise_other(u, 0), A.X_SAME, "not the same piece")
	t.eq(p.appraise_other(p.uid_of("mail"), 0), A.X_TRUNK, "not one too big")
	t.eq(p.appraise_other(p.uid_of("sw_c"), 0), R.X_OK, "broadsword C looked at")
	var a: Dictionary = p.record["appraise"]
	t.eq(a["gave_up"], first, "every first result given up")
	t.eq(A.shown(p.record).size(), 1, "one result, no 08S2 on it")
	var c := p.piece(p.uid_of("sw_c"))
	var plain := A.slot_chances(c, 0)
	t.eq(A.shown(p.record)[0]["id"], A.draw(plain, 1, A.seed_of(p.trip_seed(), int(c["uid"]), 0, 2))[0], "drawn by the original weights (no 08S1 on it)")
	t.eq(p.appraise_take(-1), R.X_OK, "refused again")
	t.eq(p.appraise_state(), A.ST_DONE, "no way back to the first results, no other card")
	t.eq(A.identity(p.piece(u))["rolls"][0]["id"], "flat", "broadsword A kept its flat")
	t.eq(p.appraise_other(p.uid_of("sw_b"), 0), A.X_NOT_REFUSED, "no second 08S3")
	# without 08S3 a refusal ends it
	var n := P.open(["08S1", "08S2"])
	n.appraise(u, 0)
	n.appraise_take(-1)
	t.eq(n.appraise_state(), A.ST_DONE, "08S3 not held: a refusal ends it")
	# any other act closes an open refusal
	var m := P.open(CARDS)
	m.appraise(u, 0)
	m.appraise_take(-1)
	t.eq(m.unequip(m.uid_of("sw_b")), R.X_OK, "another act")
	t.eq([m.appraise_state(), m.acts[m.acts.size() - 2]], [A.ST_DONE, ["appraise_end"]], "the refusal closed, kept as an act")
	var again := P.open([], {})
	for act in m.acts:
		again.replay(act)
	t.eq(again.to_dict(), m.to_dict(), "the acts again from the start: the same")
	var e := P.open(CARDS)
	e.appraise(u, 0)
	e.appraise_take(-1)
	t.eq(e.appraise_end(), R.X_OK, "leave the refusal without 08S3")
	t.eq(e.appraise_state(), A.ST_DONE, "done")


static func run_a1(t: TestCase) -> void:
	var p := P.open(["08P3", "08S1", "08S2"])
	var u := p.uid_of("sw_a")
	p.check(u, [0])
	t.check((p.plan()["p3"]["rows"] as Array).has(u), "08P3 counts broadsword A, prechecked and unprocessed")
	p.appraise(u, 0)
	p.appraise_take(0)
	t.check(not (p.plan()["p3"]["rows"] as Array).has(u), "after taking a result it is processed: 08P3 lets it go")
	t.check(R.checked(p.record, u), "the precheck stays with the piece")


static func run_eight(t: TestCase) -> void:
	var e := C.eight_ids(C.A2_IDS)
	t.eq(e["diff"], [], "A2's three ids: held-unused equals no card, used differs")
	for r in e["rows"]:
		t.eq(r["held_unused"], r["none_unused"], "%s held, not used = no card" % r["card"])
		t.check(int(r["used"]) != int(r["none_used"]), "%s used: %d vs %d" % [r["card"], int(r["used"]), int(r["none_used"])])
	var all := C.eight_ids(C.ALL_IDS)
	t.eq([all["expected"].size(), all["diff"]], [8, []], "all eight ids")


static func run_old(t: TestCase) -> void:
	# the original weights are the game's own: the first roll of a fresh broadsword picks numeric 40 of 100 (AFFIX-01 added link 25 and price 10)
	var def := R.def_of("bone_broadsword")
	var numeric := 0
	var n := 2000
	for k in n:
		var got := ItemAffixes.roll(def, 1000 + k, "search")
		if (got.get("rolls", []) as Array).is_empty():
			continue
		if R.cat_of(String(got["rolls"][0]["id"])) == "numeric":
			numeric += 1
	t.check(absf(float(numeric) / n - 40.0 / 100.0) < 0.03, "the game's own roll: numeric first %d of %d" % [numeric, n])
	var p := P.open([])
	var plain: Array = p.appraise_look(p.uid_of("sw_c"), 0)["rows"]
	t.check(is_equal_approx(_p(plain, "flat"), 40.0 / 65.0), "the appraisal without cards uses the same weights")
	t.eq(ItemAffixes.roll(def, 4242, "search"), ItemAffixes.roll(def, 4242, "search"), "the game's roll is untouched")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var next := ItemInstance._next_uid
	seed(20261217)
	var want := randi()
	seed(20261217)
	var p := P.open(CARDS)
	p.appraise(p.uid_of("sw_a"), 0, {"s1": "space", "s2": true})
	p.round_trip()
	p.appraise_take(-1)
	p.appraise_other(p.uid_of("sw_c"), 0)
	p.appraise_take(0)
	p.undone()
	C.eight_ids(C.A2_IDS)
	t.eq(randi(), want, "the practice does not touch the global random stream")
	t.eq(ItemInstance._next_uid, next, "the uid counter is put back")
	t.eq(_user_files(), files, "user:// is untouched")

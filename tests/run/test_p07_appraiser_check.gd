## P07-L2-12 A1 "which slot to look at first" ([P07AppraiserCheck], [P07AppraiserCheckPractice],
## [P07AppraiserCheckEffect], [P07AppraiserCheckFight]): the game's own affix rules (four candidates, two categories,
## each once, edge and room exclusive, the complex cap), the sample rolls legal by those rules, a slot's legal
## replacements (the original, the other slots, the exclusive one, the cap left out), which pieces and slots can be
## prechecked (found this trip, a random slot, not fixed, a replacement there), three prechecks a chapter, a look again
## for free, 08P2 (two slots for one), 08S4 (lowest and highest legal value of a category), 08P4 (1 point off the
## encounter chance a different piece, 3 at most, a chapter), 08P1 (3 opening shield a prechecked piece with an affix
## of its category in force on the board, four at most; hidden when the map has none), 08P3 (2% weapon direct damage a
## prechecked unprocessed piece, four at most), the same piece looked at again, a same-named piece swapped in, taking
## off, processing, the next chapter, the fights, save and read back, undo, the five slots, the eight ids, the old
## path, and the practice leaving the uid counter, the global random stream and user:// alone.
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const K := preload("res://core/run/faith/p07_appraiser_check_cards.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const F := preload("res://core/run/faith/p07_appraiser_check_fight.gd")
const E := preload("res://core/run/faith/p07_appraiser_check_effect.gd")
const C := preload("res://core/run/faith/p07_appraiser_check_check.gd")

const LOOK: Array[String] = ["08P1", "08P2", "08P3", "08P4", "08S4"]


static func fx(v: float) -> int:
	return StatMath.from_float(v)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_rules(t: TestCase) -> void:
	var table := R.table()
	t.eq(table.keys(), ["flat", "pct", "edge", "room"], "the game's affix table: four candidates")
	t.eq([R.cat_of("flat"), R.cat_of("pct"), R.cat_of("edge"), R.cat_of("room")], ["numeric", "numeric", "space", "space"], "two categories")
	t.check(R.complex("edge") and R.complex("room") and not R.complex("flat"), "space affixes are the complex ones")
	t.check(R.excludes("edge").has("room") and R.excludes("room").has("edge"), "edge and room exclude each other")
	t.eq(PC.check_all(), {}, "every sample list of rolls passes the game's own affix check")
	t.check(not R.roll_problems("kite_shield", [{"id": "pct", "value": 5}]).is_empty(), "a percent on a shield is no legal roll")
	t.check(not R.roll_problems("bone_broadsword", [{"id": "edge", "value": 2}, {"id": "room", "value": 2}]).is_empty(), "edge with room is no legal roll")


static func run_options(t: TestCase) -> void:
	var ps := PC.start()
	var sw_a := R.piece(ps, PC.uid_of(ps, "sw_a"))
	var sw_b := R.piece(ps, PC.uid_of(ps, "sw_b"))
	var kite := R.piece(ps, PC.uid_of(ps, "kite"))
	var mail := R.piece(ps, PC.uid_of(ps, "mail"))
	t.eq(R.options("bone_broadsword", sw_a["rolls"], 0)["ok"], ["pct", "edge", "room"], "broadsword A's flat slot: pct, edge, room")
	t.eq(R.view("bone_broadsword", sw_a["rolls"], 0), {"numeric": 1, "space": 2}, "shown: numeric 1, space 2")
	t.eq(R.options("bone_broadsword", sw_b["rolls"], 0)["out"], {"edge": R.O_ORIG, "pct": R.O_PRESENT}, "B's edge slot: the original and the other slot's pct left out")
	t.eq(R.view("bone_broadsword", sw_b["rolls"], 1), {"numeric": 1, "space": 0}, "B's pct slot: only flat (edge is there, room excluded by it)")
	t.eq(R.options("bone_broadsword", sw_b["rolls"], 1)["out"]["room"], R.O_MUTEX, "room: excluded by the edge on the other slot")
	t.eq(R.options("kite_shield", kite["rolls"], 0)["ok"], [], "the kite's flat slot: nothing (pct is no shield affix, edge excluded by room)")
	t.eq(R.options("kite_shield", kite["rolls"], 0)["out"]["pct"], R.O_RULE, "pct: left out by the rules for a shield")
	t.eq(R.options("kite_shield", kite["rolls"], 1)["ok"], ["edge"], "the kite's room slot: edge")
	t.eq(R.options("bone_broadsword", [{"id": "edge", "value": 2}, {"id": "flat", "value": 1}], 1)["out"]["room"], R.O_MUTEX, "room again excluded next to edge")
	var two := [{"id": "flat", "value": 1}, {"id": "edge", "value": 2}]
	t.eq(R.options("bone_broadsword", two, 0)["ok"], ["pct"], "with edge on the other slot: room left out")
	var cap := [{"id": "room", "value": 2}, {"id": "flat", "value": 1}]
	t.eq(R.options("bone_broadsword", cap, 1)["out"].get("edge", ""), R.O_MUTEX, "edge next to room: excluded")
	t.eq(R.range_of("chain_mail", mail["rolls"], 0, "space"), {"min": fx(12.0), "max": fx(16.0), "ids": ["edge", "room"]}, "08S4: the mail's space range 12 to 16")
	t.eq(R.range_of("chain_mail", mail["rolls"], 0, "numeric")["min"], fx(8.0), "numeric: flat 8")
	t.eq(R.range_of("bone_broadsword", sw_a["rolls"], 0, "numeric")["max"], fx(0.9), "a percent is read as what it adds to this piece: 5% of 18 = 0.9")
	t.eq(R.range_of("bone_broadsword", sw_b["rolls"], 1, "space"), {}, "no space option there: nothing to show")


static func run_pieces(t: TestCase) -> void:
	var ps := PC.start()
	t.eq(R.piece_why(R.piece(ps, PC.uid_of(ps, "sw_a"))), R.X_OK, "a broadsword found this trip: can be prechecked")
	t.eq(R.piece_why(R.piece(ps, PC.uid_of(ps, "buckler"))), R.X_SOURCE, "the buckler brought along: not found this trip")
	t.eq(R.piece_why(R.piece(ps, PC.uid_of(ps, "short"))), R.X_NO_SLOT, "a white shortsword: no random slot")
	var plate := R.piece(ps, PC.uid_of(ps, "plate"))
	t.eq([R.slot_why(plate, 0), R.slot_why(plate, 1)], [R.X_FIXED, R.X_OK], "the plate's sample fixed slot is closed, the other open")
	var kite := R.piece(ps, PC.uid_of(ps, "kite"))
	t.eq([R.slot_why(kite, 0), R.legal_slots(kite)], [R.X_SLOT_EMPTY, [1]], "the kite's flat slot has no replacement")
	t.eq(R.slot_why(kite, 2), R.X_BAD_SLOT, "no third slot")
	var all_fixed := plate.duplicate(true)
	all_fixed["fixed"] = [0, 1]
	t.eq(R.piece_why(all_fixed), R.X_EMPTY, "all slots fixed: nothing to look at")


static func run_cards(t: TestCase) -> void:
	var p := P.open(LOOK, {"cat": "numeric"})
	t.eq(p.held(), LOOK, "the look trip: five cards at the five slots")
	t.eq([p.picks[0]["slot"], p.picks[4]["slot"]], [6, 30], "slots 6 to 30")
	t.eq(p.take("08S1"), K.T_NO_SLOT, "a sixth card refused")
	t.eq(p.record["p1_cat"], "numeric", "08P1's category named at the take")
	var q := P.open([], {})
	t.eq(q.take("08P1", "nonsense"), P.X_CAT, "08P1 with a category the map does not offer: refused")
	t.eq(q.take("08P1", "space"), K.T_OK, "space is offered")
	var bare := P.open([], {"map": PC.BARE_MAP_IDS})
	t.check(not bare.p1_open(), "a map of white pieces offers no category")
	t.eq(bare.take("08P1", "numeric"), K.T_HIDDEN, "08P1 hidden there")
	t.check(not K.offer_on([], false).has("08P1") and K.offer_on([], true).has("08P1"), "hidden from the offer, shown when a category exists")
	t.eq(P.open(LOOK, {"faithless": false, "cat": "numeric"}).held(), [], "not faithless: no card")


static func run_check(t: TestCase) -> void:
	var p := P.open([], {})
	var a := p.uid_of("sw_a")
	var b := p.uid_of("sw_b")
	var before := p.to_dict()
	var look := p.check_look(a, [0])
	t.eq([look["why"], look["cost"], look["rows"][0]["view"]], [R.X_OK, 1, {"numeric": 1, "space": 2}], "a look first: what it would show, at 1")
	t.eq(p.to_dict(), before, "the look changed nothing (not confirming is the cancel)")
	t.eq(p.check(a, [0]), R.X_OK, "precheck broadsword A")
	t.eq(p.left(), 2, "two left this chapter")
	t.eq([p.check_look(a, [0])["again"], p.check_look(a, [0])["cost"]], [true, 0], "the same slot again: a look again, free")
	t.eq(p.check(a, [0]), R.X_OK, "looked at again")
	t.eq(p.left(), 2, "still two left")
	t.eq(p.check(b, [0, 1]), R.X_TOO_MANY, "two slots without 08P2: refused")
	t.eq(p.check(b, [0, 0]), R.X_TOO_MANY, "named twice is more than one slot as well")
	t.eq(p.check(p.uid_of("plate"), [0]), R.X_FIXED, "a fixed slot: refused")
	t.eq(p.check(p.uid_of("kite"), [0]), R.X_SLOT_EMPTY, "a slot with no replacement: refused")
	t.eq(p.check(p.uid_of("buckler"), [1]), R.X_SOURCE, "the buckler brought along: refused")
	t.eq(p.check(p.uid_of("short"), [0]), R.X_NO_SLOT, "the white shortsword: refused")
	t.eq(p.check(b, [0], {"slot": 0, "cat": "space"}), R.X_NOT_HELD, "a range without 08S4: refused")
	t.eq(p.left(), 2, "refusals spend nothing")
	t.eq(p.check(b, [0]), R.X_OK, "B's first slot")
	t.eq(p.check(b, [1]), R.X_OK, "B's second slot: a new slot of a seen piece is a new precheck")
	t.eq(p.left(), 0, "three spent")
	t.eq(p.check(p.uid_of("mail"), [0]), R.X_NO_CHECKS, "a fourth: refused")
	t.eq(p.check(b, [0]), R.X_OK, "a look again needs no precheck left")
	var q := P.open(["08P2", "08S4"])
	var qb := q.uid_of("sw_b")
	t.eq(q.check(qb, [0, 1]), R.X_OK, "08P2: both slots of B in one precheck")
	t.eq([q.left(), R.seen_slots(q.record, qb)], [2, [0, 1]], "one spent, two slots seen")
	t.eq(q.check(qb, [0, 1], {"slot": 0, "cat": "numeric"}), R.X_S4_AGAIN, "08S4 on a look again: no new precheck, refused")
	var qm := q.uid_of("mail")
	t.eq(q.check(qm, [0], {"slot": 1, "cat": "space"}), R.X_S4_SLOT, "08S4 on a slot not looked at: refused")
	t.eq(q.check(qb, [0], {"slot": 0, "cat": "space"}), R.X_S4_AGAIN, "B's slot 0 again: refused")
	t.eq(q.check(q.uid_of("sw_a"), [0], {"slot": 0, "cat": "bogus"}), R.X_S4_CAT, "08S4 with no option of that category: refused")
	t.eq(q.check(qm, [0], {"slot": 0, "cat": "space"}), R.X_OK, "08S4 on the mail's space")
	var row: Dictionary = q.record["checks"][-1]
	t.eq([row["s4"]["min"], row["s4"]["max"]], [fx(12.0), fx(16.0)], "the range is kept with the precheck: 12 to 16")
	t.eq(q.left(), 1, "the range cost nothing extra")


static func run_p4(t: TestCase) -> void:
	t.eq(R.curve(), [10.0, 25.0, 50.0], "the real standard search: 10 / 25 / 50%")
	var p := P.open(["08P4"])
	t.eq(p.chance(0), 10.0, "nothing prechecked: 10")
	p.check(p.uid_of("sw_a"), [0])
	t.eq(p.chance(0), 9.0, "one piece: 9")
	p.check(p.uid_of("sw_a"), [0])
	t.eq(p.chance(0), 9.0, "the same piece again: still 9")
	p.check(p.uid_of("sw_b"), [0])
	p.check(p.uid_of("sw_b"), [1])
	t.eq(p.chance(0), 8.0, "B twice (two slots): one piece, 8")
	p.next_chapter()
	t.eq(p.chance(0), 10.0, "a new chapter: counted again from 0")
	p.check(p.uid_of("sw_a"), [0])
	t.eq(p.chance(0), 10.0, "A's slot seen in chapter 1: a look again, no new precheck, nothing off")
	for k in ["sw_c", "mail", "kite"]:
		p.check(p.uid_of(k), [0] if k != "kite" else [1])
	t.eq([p.chance(0), p.chance(1), p.chance(2)], [7.0, 22.0, 47.0], "three pieces: 3 points off every later ordinary search")
	p.check(p.uid_of("sw_b"), [0])
	t.eq(p.left(), 0, "three spent")
	t.eq(p.chance(0), 7.0, "a fourth piece cannot be prechecked this chapter: 3 at most")
	t.eq(R.chance(0, 30), 0.0, "never below 0")
	var q := P.open([])
	for k in ["sw_a", "mail"]:
		q.check(q.uid_of(k), [0])
	t.eq(q.chance(0), 10.0, "without 08P4 prechecks change nothing")


static func run_p1(t: TestCase) -> void:
	t.eq(R.p1_cats(PC.MAP_IDS), ["numeric", "space"], "the sample map can offer both categories")
	var p := P.open(["08P1"], {"cat": "numeric"})
	t.eq(p.plan()["shield"], 0, "nothing prechecked: no shield")
	for k in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(k), [0])
	t.eq(p.plan()["p1"]["rows"], [1, 2, 4], "numeric in force on broadswords A, B and the mail")
	t.eq(p.plan()["shield"], 9, "9")
	p.next_chapter()
	p.check(p.uid_of("kite"), [1])
	p.check(p.uid_of("plate"), [1])
	t.eq([p.plan()["p1"]["rows"].size(), p.plan()["p1"]["over"].size(), p.plan()["shield"]], [4, 1, 12], "five counted, four at most: 12")
	p.unequip(p.uid_of("sw_a"))
	t.eq(p.plan()["shield"], 12, "A taken off: the fifth moves in, still 12")
	p.unequip(p.uid_of("mail"))
	t.eq(p.plan()["shield"], 9, "the mail off too: 9")
	t.eq(p.equip(p.uid_of("sw_c")), R.X_OK, "a third broadsword of the same name in A's place")
	t.eq(p.plan()["shield"], 9, "the same name, another piece: not prechecked, nothing")
	t.eq(p.check(p.uid_of("sw_c"), [0]), R.X_OK, "precheck it")
	t.eq(p.plan()["shield"], 12, "now it counts")
	t.eq(p.equip(p.uid_of("sw_a")), P.X_SPOT, "A cannot go back into the same place")
	var s := P.open(["08P1"], {"cat": "space"})
	s.check(s.uid_of("sw_b"), [0])
	s.check(s.uid_of("kite"), [1])
	t.eq(s.plan()["shield"], 6, "space: B's edge on the rim and the kite's room in force: 6")
	s.set_layout("inner")
	t.eq(s.plan()["shield"], 3, "B moved off the rim: its edge sleeps, 3")
	s.set_layout("crowded")
	t.eq(s.plan()["shield"], 3, "the shortsword in the kite's bag: its room sleeps, 3")
	s.set_layout("edge")
	t.eq(s.plan()["shield"], 6, "back: 6")
	var none := P.open([], {})
	for k in ["sw_a", "sw_b", "mail"]:
		none.check(none.uid_of(k), [0])
	t.eq(none.plan()["shield"], 0, "the same prechecks without 08P1: nothing")


static func run_p3(t: TestCase) -> void:
	var p := P.open(["08P3"])
	for k in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(k), [0])
	t.eq(p.plan()["pct"], 6, "three prechecked pieces worn: 6%")
	t.eq(p.process(p.uid_of("sw_a")), R.X_OK, "a processing sample on A")
	t.eq(p.plan()["pct"], 4, "processed since it was taken: 4%")
	t.eq(p.process(p.uid_of("short")), P.X_NOT_ROLLED, "no processing without a random slot")
	p.next_chapter()
	p.check(p.uid_of("kite"), [1])
	p.check(p.uid_of("plate"), [1])
	p.check(p.uid_of("sw_c"), [0])
	t.eq(p.plan()["pct"], 8, "sw_c is not worn; B, mail, kite, plate: 8% (four at most)")
	t.eq(p.plan()["p3"]["over"], [], "nothing over")
	p.unequip(p.uid_of("plate"))
	t.eq(p.plan()["pct"], 6, "the plate off: 6%")


static func run_fight(t: TestCase) -> void:
	var bare := P.open([], {})
	var b0: Dictionary = bare.fight()["out"]
	t.check(int(b0["dealt"]) > 0 and int(b0["hits"]) > 0, "a plain fight: the broadswords and the shortsword hit")
	t.eq([b0["shield"], b0["boosted"]], [0, 0], "no card: no shield, nothing stronger")
	t.check(not (b0["taken"] as Array).is_empty(), "the constructed foe hits")
	var p := P.open(["08P1", "08P3"], {"cat": "numeric"})
	for k in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(k), [0])
	var f: Dictionary = p.fight()["out"]
	t.eq([f["plan"]["shield"], f["plan"]["pct"]], [9, 6], "9 shield, 6%")
	t.eq(int(f["shield"]), fx(9.0), "the pool took 9 of what would have cost Health")
	t.eq(int(f["dealt"]), StatMath.mul(int(b0["dealt"]), fx(1.06)), "the weapons' direct hits 6% more")
	t.eq(int(f["boosted"]), int(f["hits"]), "every weapon hit made stronger")
	t.eq(int(f["my_hp"]), int(b0["my_hp"]) + fx(9.0), "Health at the end 9 more")
	t.check(not (f["lines"] as Array).is_empty() and String(f["lines"][0]["act"]) == E.A_OPEN, "the lines say what played")
	t.eq((p.record["fights"] as Array).size(), 1, "the fight is noted")


static func run_chapter(t: TestCase) -> void:
	var p := P.open(["08P1"], {"cat": "numeric"})
	p.check(p.uid_of("sw_a"), [0])
	t.eq(p.next_chapter(), R.X_OK, "chapter 2")
	t.eq([p.chapter(), p.left()], [2, 3], "three prechecks again")
	t.check(R.checked(p.record, p.uid_of("sw_a")), "what was prechecked stays prechecked (kept by the piece itself)")
	t.eq(p.plan()["shield"], 3, "A still counts")
	p.next_chapter()
	t.eq(p.next_chapter(), P.X_LAST, "the sample has three chapters")


static func run_save(t: TestCase) -> void:
	var p := P.open(["08P1", "08P2", "08P3", "08P4", "08S4"], {"cat": "numeric"})
	p.check(p.uid_of("sw_b"), [0, 1])
	p.check(p.uid_of("mail"), [0], {"slot": 0, "cat": "space"})
	p.process(p.uid_of("mail"))
	p.unequip(p.uid_of("sw_a"))
	p.equip(p.uid_of("sw_c"))
	p.set_layout("inner")
	p.next_chapter()
	var back := p.round_trip()
	t.eq(back.to_dict(), p.to_dict(), "saved as JSON and read back: the same")
	t.eq([back.plan()["shield"], back.plan()["pct"], back.chance(0), back.left()], [p.plan()["shield"], p.plan()["pct"], p.chance(0), p.left()], "the same plan, chance and prechecks left")
	t.check(back.record["checks"][1]["s4"]["max"] is int, "numbers are whole numbers again")
	var u := p.undone()
	t.eq([u.chapter(), u.acts.size()], [1, p.acts.size() - 1], "undo: back in chapter 1")
	t.eq(u.layout(), "inner", "the layout kept")
	var again := P.open([], {})
	for a in p.acts:
		again.replay(a)
	t.eq(again.to_dict(), p.to_dict(), "the acts again from the start: the same")


static func run_eight(t: TestCase) -> void:
	var e := C.eight_ids()
	t.eq(e["diff"], [], "A1's five ids: held-unused equals no card, used differs")
	for r in e["rows"]:
		t.eq(r["held_unused"], r["none_unused"], "%s held, not used = no card" % r["card"])
		t.check(int(r["used"]) != int(r["none_used"]), "%s used: %d vs %d" % [r["card"], int(r["used"]), int(r["none_used"])])


static func run_old(t: TestCase) -> void:
	var p := P.open([], {})
	for k in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(k), [0])
	var plan := p.plan()
	t.eq([plan["shield"], plan["pct"], p.chance(0)], [0, 0, 10.0], "no card: prechecks are the base ability alone, no shield, no damage, the real chance")
	var f: Dictionary = p.fight()["out"]
	var g: Dictionary = P.open([], {}).fight()["out"]
	t.eq([f["dealt"], f["my_hp"]], [g["dealt"], g["my_hp"]], "the fight is the same as without any precheck")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var next := ItemInstance._next_uid
	seed(20261217)
	var want := randi()
	seed(20261217)
	var p := P.open(LOOK, {"cat": "numeric"})
	for k in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(k), [0])
	p.fight()
	p.round_trip()
	p.undone()
	C.eight_ids()
	t.eq(randi(), want, "the practice does not touch the global random stream")
	t.eq(ItemInstance._next_uid, next, "the uid counter is put back")
	t.eq(_user_files(), files, "user:// is untouched")

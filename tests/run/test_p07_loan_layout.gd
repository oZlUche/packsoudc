## P07-L2-18 A1 loan bags on a copy of the preparation board ([P07LoanLayout]): the three planned layouts (7x6, 8x6,
## 9x6; 17, 17, 22 bag cells; each cell checked by hand and on the real board; the design's grids), Marcus' phalera
## (its own base at (3,2) between the two long bags; fixed before setting out; moved into a bag once the run starts the
## bags hold 16 free cells), the reasons a layout is refused (off the board, missing cell, overlap, fixed item, unknown,
## not a bag, other shape, duplicate id, wrong loan tag), the steps on the copy (take a bag off with its contents moved,
## refused with nothing changed when they have no spot; put it back; swap a loan for an own bag of the same kind only;
## move a bag; back to the plan; undo), the room after sample start items (cells, not the board size), Hide's cells
## counted without needing to touch, and nothing outside touched.
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _ch(id: String) -> CharacterDef:
	return load("res://data/characters/%s.tres" % id) as CharacterDef


static func _ok(t: TestCase, r: Dictionary, msg: String) -> Dictionary:
	t.check(bool(r["ok"]), "%s (why %s)" % [msg, r["why"]])
	return r["state"]


static func _no(t: TestCase, s: Dictionary, r: Dictionary, why: String, msg: String) -> void:
	t.eq([bool(r["ok"]), String(r["why"])], [false, why], msg)
	t.eq(L.core_of(r["state"]), L.core_of(s), msg + ": layout and contents as before")


## QA-Loan-Ten-Checks A：调用前的快照（深拷贝，不和原状态共用任何数组或字典）
static func _snap(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


## [param s] 与快照 [param was] 不同的地方：布局（bags / off / mask / size）、内容（items）、借用身份（bags 的 loan / kind / slot、own）、
## 撤销历史（hist）、其余字段；一样 = []
static func _diff(s: Dictionary, was: Dictionary) -> Array:
	var out: Array = []
	for k in ["bags", "off", "items", "own", "hist", "mask", "size", "phase", "next", "trip", "ch"]:
		if s.get(k) != was.get(k):
			out.append(k)
	if out.is_empty() and s != was:
		out.append("other")
	return out


## QA-Loan-Ten-Checks A：预览（成功、无空位拒绝）都不写原状态；隔离负例证明误写会被比出来
static func run_preview_untouched(t: TestCase) -> void:
	var db := _db()
	var an := L.fresh(_ch("andreus"), 1)
	var salve := _ok(t, L.add_kit(an, db, &"salve", Vector2i(5, 1)), "a salve in C")
	t.check((salve["hist"] as Array).size() > 0, "history is not empty (%d)" % (salve["hist"] as Array).size())
	var was := _snap(salve)
	var ok := L.unload_preview(salve, db, "C")
	t.eq([ok["ok"], (ok["moves"] as Array).size()], [true, 1], "success preview: the salve would move")
	t.eq(_diff(salve, was), [], "success preview: layout, contents, loan tags and history as before")
	var full := L.fresh(_ch("andreus"), 1)
	for at in [Vector2i(3, 1), Vector2i(3, 2), Vector2i(4, 1), Vector2i(4, 2), Vector2i(5, 1), Vector2i(5, 2),
			Vector2i(6, 1), Vector2i(6, 2)]:
		full = _ok(t, L.add_kit(full, db, &"salve", at), "salve in a small bag")
	var big := _ok(t, L.unload(full, db, "B"), "B off: its salves move into A")
	var big_was := _snap(big)
	var no := L.unload_preview(big, db, "A")
	t.eq([no["ok"], String(no["why"]), (no["stuck"] as Array).is_empty()], [false, L.WHY_NO_ROOM, false], "no-room preview: refused, stuck items named")
	t.eq(_diff(big, big_was), [], "no-room preview: layout, contents, loan tags and history as before")
	# 隔离负例：在快照之外的那份上模拟预览误写，四类改动各自被比出来（只改局部副本，不碰游戏代码）
	var bad := _snap(salve)
	(bad["bags"] as Array)[2]["at"] = Vector2i(0, 4)
	t.eq(_diff(bad, was), ["bags"], "a moved bag is caught")
	bad = _snap(salve)
	(bad["items"] as Array).back()["at"] = Vector2i(0, 1)
	t.eq(_diff(bad, was), ["items"], "a moved item is caught")
	bad = _snap(salve)
	(bad["bags"] as Array)[0]["loan"] = "t9:A"
	t.eq(_diff(bad, was), ["bags"], "a changed loan tag is caught")
	bad = _snap(salve)
	(bad["hist"] as Array).append({})
	t.eq(_diff(bad, was), ["hist"], "a written undo step is caught")
	# 旧写法（同一个对象和自己比）对同一误写恒为真：负例里它看不出来
	t.eq(L.core_of(bad), L.core_of(bad), "old self-compare passes even on a miswrite")
	t.check(not _diff(bad, was).is_empty(), "the snapshot compare does not")


static func run_plans(t: TestCase) -> void:
	var db := _db()
	var want := {"andreus": [Vector2i(7, 6), 17, PackedStringArray([".......", "AAABBCC", "AAABBCC", "AAA....",
		".......", "......."])],
		"marcus": [Vector2i(8, 6), 17, PackedStringArray(["........", "AAABBBB.", "AAAM....", "AAACCCC.", "........",
			"........"])],
		"brutus": [Vector2i(9, 6), 22, PackedStringArray([".........", "AAABBBCC.", "AAABBBCC.", "AAABBB...",
			".........", "........."])]}
	for id in L.ORDER:
		var ch := _ch(id)
		var s := L.fresh(ch, 1)
		t.eq(ch.board_size, want[id][0], id + ": board size from the character")
		t.eq(ch.board_size, L.plan_of(id)["size"], id + ": plan board size")
		var a := L.audit(s, db)
		t.eq([a["ok"], a["real_ok"], a["covered"]], [true, true, want[id][1]], id + ": every cell checked by hand and on the real board")
		var r := L.room(s, db)
		t.eq([r["raw"], r["used"], r["free"], r["real_free"]], [want[id][1], 0, want[id][1], want[id][1]], id + ": room before anything is packed")
		t.ne(r["raw"], r["board"], id + ": bag room is not the board size")
		t.eq(L.diagram(s, db), want[id][2], id + ": the design's grid")
		t.eq((s["bags"] as Array).size(), 3, id + ": three bags")
		for e in s["bags"]:
			t.eq([e["kind"], e["loan"]], [L.LOAN, L.loan_tag(1, String(e["slot"]))], id + ": loan tag " + String(e["slot"]))
			t.check(int(e["uid"]) > L.LOAN_UID, id + ": loan uid from its own range")
	var m := L.fresh(_ch("marcus"), 1)
	var pin: Dictionary = (m["items"] as Array)[0]
	t.eq([pin["id"], pin["at"], pin["src"]], [&"legion_phalera", Vector2i(3, 2), L.PIN], "phalera on its own base")
	var rows := {}
	for row in L.audit(m, db)["rows"]:
		rows[row["slot"]] = row["cells"]
	t.eq(rows["B"], [Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1)], "long bag above the phalera")
	t.eq(rows["C"], [Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3)], "long bag below the phalera")
	t.eq(L.room(m, db)["base"], 1, "the phalera's cell is its own base, not bag room")
	var b: Dictionary = L.room(L.fresh(_ch("brutus"), 1), db)["per_bag"]
	t.eq([b["A"], b["B"], b["C"]], [[9, 9], [9, 9], [4, 4]], "Brutus: two nine-cell bags and a small one")
	var an: Dictionary = L.room(L.fresh(_ch("andreus"), 1), db)["per_bag"]
	t.eq([an["A"], an["B"], an["C"]], [[9, 9], [4, 4], [4, 4]], "Andreus: leather and two small bags")


static func run_marcus_move(t: TestCase) -> void:
	var db := _db()
	var s := L.fresh(_ch("marcus"), 1)
	var uid := int((s["items"] as Array)[0]["uid"])
	_no(t, s, L.move_item(s, db, uid, Vector2i(1, 2)), L.WHY_FIXED, "phalera fixed before setting out")
	s = _ok(t, L.enter_run(s), "the run starts")
	_no(t, s, L.unload(s, db, "A"), L.WHY_NOT_PREP, "no bag steps after setting out")
	var into := _ok(t, L.move_item(s, db, uid, Vector2i(1, 2)), "phalera into the leather bag's centre")
	var r := L.room(into, db)
	t.eq([r["raw"], r["used"], r["free"], r["real_free"], r["base"]], [17, 1, 16, 16, 0], "one bag cell taken: 16 left")
	t.eq(L.diagram(into, db)[2], "AMA.....", "phalera in A, its old cell now bare")
	t.eq(L.audit(into, db)["ok"], true, "still a valid layout")
	var on_b := _ok(t, L.move_item(s, db, uid, Vector2i(4, 1)), "phalera onto a long bag")
	t.eq(L.room(on_b, db)["free"], 16, "on a long bag: 16 too")
	var back := _ok(t, L.move_item(into, db, uid, Vector2i(3, 2)), "phalera back to its own base")
	t.eq([L.room(back, db)["free"], L.room(back, db)["real_free"]], [17, 17], "17 again")
	_no(t, into, L.move_item(into, db, uid, Vector2i(8, 2)), L.WHY_CANT, "not off the board")


static func _with_bag(s: Dictionary, slot: String, key: String, value) -> Dictionary:
	var c := L.core_of(s)
	for e in c["bags"]:
		if String(e["slot"]) == slot:
			e[key] = value
	return c


static func _whys(a: Dictionary) -> Array:
	var out: Array = []
	for row in a["rows"]:
		for p in row["problems"]:
			if not out.has(String(p["why"])):
				out.append(String(p["why"]))
	return out


static func run_layout_refusals(t: TestCase) -> void:
	var db := _db()
	var an := L.fresh(_ch("andreus"), 1)
	var out := L.audit(_with_bag(an, "C", "at", Vector2i(6, 1)), db)
	t.eq([out["ok"], out["real_ok"], _whys(out)], [false, false, [L.WHY_OUT]], "Andreus C one column right: off the board")
	var br := L.fresh(_ch("brutus"), 1)
	var ov := L.audit(_with_bag(br, "B", "at", Vector2i(2, 1)), db)
	t.eq([ov["ok"], ov["real_ok"], _whys(ov)], [false, false, [L.WHY_OVERLAP]], "Brutus B one column left: overlaps A")
	var hits: Array = []
	for row in ov["rows"]:
		for p in row["problems"]:
			hits.append([p["cell"], p["with"]])
	t.eq(hits, [[Vector2i(2, 1), "A"], [Vector2i(2, 2), "A"], [Vector2i(2, 3), "A"]], "the overlap names each cell and the other bag")
	var m := L.fresh(_ch("marcus"), 1)
	var pin := L.audit(_with_bag(m, "C", "at", Vector2i(3, 2)), db)
	t.eq([pin["ok"], pin["real_ok"], _whys(pin)], [false, false, [L.WHY_PINNED]], "Marcus C on the phalera's row")
	var masked := L.core_of(an)
	masked["mask"] = [Vector2i(4, 1)]
	var bl := L.audit(masked, db)
	t.eq([bl["ok"], bl["real_ok"], _whys(bl)], [false, false, [L.WHY_BLOCKED]], "a missing cell under B")
	t.eq(L.audit(_with_bag(an, "B", "id", &"shortsword"), db)["rows"][1]["problems"], [{"why": L.WHY_NOT_BAG}], "not a bag")
	t.eq(_whys(L.audit(_with_bag(an, "B", "id", &"no_such_bag"), db)), [L.WHY_NO_DEF], "unknown item")
	t.eq(_whys(L.audit(_with_bag(an, "A", "id", &"bag_small"), db)), [L.WHY_SHAPE], "a small bag where the leather goes")
	t.eq(_whys(L.audit(_with_bag(an, "A", "loan", "t2:A"), db)), [L.WHY_IDENTITY], "another trip's loan tag")
	var dup := L.core_of(an)
	dup["bags"][1]["uid"] = dup["bags"][0]["uid"]
	t.eq(_whys(L.audit(dup, db)), [L.WHY_DUP], "two bags, one id")
	var stray := _with_bag(an, "A", "kind", L.OWN)
	stray = _with_bag(stray, "A", "loan", "")
	t.eq(_whys(L.audit(stray, db)), [L.WHY_IDENTITY], "an own bag nobody offered")
	for w in L.LAYOUT_WHYS + L.STEP_WHYS:
		for lang in ["zh", "en"]:
			t.ne(L.text(w, lang), w, "%s text for %s" % [lang, w])


static func run_steps(t: TestCase) -> void:
	var db := _db()
	var owned := [{"uid": 501, "id": &"bag_leather"}, {"uid": 502, "id": &"bag_long"}]
	var m := L.fresh(_ch("marcus"), 1, owned)
	_no(t, m, L.swap_own(m, db, "B", 501), L.WHY_OTHER_DEF, "a leather bag can't take a long bag's place")
	_no(t, m, L.swap_own(m, db, "A", 999), L.WHY_NO_OWN, "only offered own bags")
	_no(t, m, L.swap_own(m, db, "D", 501), L.WHY_NO_SLOT, "no such slot")
	var sw := _ok(t, L.swap_own(m, db, "A", 501), "own leather bag in the loan's place")
	var c := L.carried(sw)
	t.eq([c["loans"].size(), c["owns"], c["left"].size()], [2, [{"uid": 501, "id": &"bag_leather"}], 1], "two loans and the own bag leave; loan A stays")
	t.eq(String(c["left"][0]["loan"]), "t1:A", "the loan left behind is known by its tag")
	t.eq([L.room(sw, db)["raw"], L.audit(sw, db)["ok"]], [17, true], "same room, still valid")
	_no(t, sw, L.swap_own(sw, db, "A", 502), L.WHY_NOT_LOAN, "an own bag is not swapped again this way")
	var sw2 := _ok(t, L.swap_own(sw, db, "B", 502), "own long bag above the phalera")
	t.eq(L.carried(sw2)["owns"].size(), 2, "two own bags by uid")
	var br := L.fresh(_ch("brutus"), 1)
	var off := _ok(t, L.unload(br, db, "C"), "small bag off")
	t.eq([L.room(off, db)["raw"], (off["off"] as Array).size()], [18, 1], "18 cells, the loan waits off the board")
	_no(t, off, L.unload(off, db, "C"), L.WHY_NO_SLOT, "already off")
	var on := _ok(t, L.put_back(off, db, "C"), "small bag back on its spot")
	t.eq(L.room(on, db)["raw"], 22, "22 again")
	_no(t, on, L.put_back(on, db, "C"), L.WHY_NOT_OFF, "nothing to put back")
	_no(t, off, L.put_back(off, db, "C", Vector2i(2, 1)), L.WHY_OVERLAP, "not on another bag")
	var moved := _ok(t, L.move_bag(br, db, "C", Vector2i(6, 3)), "small bag lower")
	t.eq(L.diagram(moved, db)[3], "AAABBBCC.", "moved with its cells")
	_no(t, br, L.move_bag(br, db, "C", Vector2i(8, 1)), L.WHY_OUT, "not off the board")
	var an := L.fresh(_ch("andreus"), 1)
	var salve := _ok(t, L.add_kit(an, db, &"salve", Vector2i(5, 1)), "a salve in C")
	var salve_was := _snap(salve)
	var pre := L.unload_preview(salve, db, "C")
	t.eq([pre["ok"], pre["moves"].size(), pre["stuck"]], [true, 1, []], "preview: the salve has a spot")
	t.eq(_diff(salve, salve_was), [], "preview changes nothing (snapshot taken before the call)")
	var no_c := _ok(t, L.unload(salve, db, "C"), "C off, the salve moved")
	t.eq([pre["moves"][0]["from"], pre["moves"][0]["to"]], [Vector2i(5, 1), Vector2i(0, 1)], "first free spot")
	t.eq([L.room(no_c, db)["raw"], L.room(no_c, db)["free"]], [13, 12], "13 cells, 12 free")
	var sword := _ok(t, L.add_kit(an, db, &"shortsword", Vector2i(0, 1)), "a sword down A's left column")
	var across := L.unload_preview(sword, db, "A")
	t.eq([across["ok"], across["moves"][0]["to"], across["moves"][0]["rot"]], [true, Vector2i(3, 1), 1], "preview: the sword lies across B and C")
	var mix := _ok(t, L.swap_own(L.fresh(_ch("marcus"), 1, owned), db, "A", 501), "swap")
	mix = _ok(t, L.unload(mix, db, "C"), "long bag off")
	mix = _ok(t, L.add_kit(mix, db, &"ration", Vector2i(2, 3)), "ration in the own bag")
	var back := _ok(t, L.restore(mix, db), "back to the plan")
	var cb := L.carried(back)
	t.eq([cb["loans"].size(), cb["owns"], cb["left"]], [3, [], []], "three loans on, own bag back in the pool")
	t.eq((back["own"] as Array).map(func(e): return int(e["uid"])), [502, 501], "pool holds both own bags")
	t.eq([L.diagram(back, db), L.audit(back, db)["ok"]], [PackedStringArray(["........", "AAABBBB.", "AAAM....", "AAaCCCC.",
		"........", "........"]), true], "plan grid, the ration where it was")
	var u1 := _ok(t, L.undo(back), "undo")
	t.eq(L.core_of(u1), L.core_of(mix), "undo gives the state before restore")
	_no(t, L.fresh(_ch("brutus"), 1), L.undo(L.fresh(_ch("brutus"), 1)), L.WHY_NOTHING, "nothing to undo")
	var full := L.fresh(_ch("andreus"), 1)
	for at in [Vector2i(3, 1), Vector2i(3, 2), Vector2i(4, 1), Vector2i(4, 2), Vector2i(5, 1), Vector2i(5, 2),
			Vector2i(6, 1), Vector2i(6, 2)]:
		full = _ok(t, L.add_kit(full, db, &"salve", at), "salve in a small bag")
	var big := _ok(t, L.unload(full, db, "B"), "B off: its salves move into A")
	t.eq(L.room(big, db)["free"], 5, "A keeps five free cells")
	var pack := L.core_of(big)
	_no(t, big, L.unload(big, db, "A"), L.WHY_NO_ROOM, "A's salves have nowhere to go")
	var rs := L.restore(pack, db)
	t.eq([rs["ok"], L.room(rs["state"], db)["free"]], [true, 9], "restore puts B back and keeps all eight")


static func run_kit_room(t: TestCase) -> void:
	var db := _db()
	var want := {"andreus": 11, "marcus": 11, "brutus": 16}
	for id in L.ORDER:
		var s := L.fresh(_ch(id), 1)
		s = _ok(t, L.add_kit(s, db, &"shortsword", Vector2i(0, 1)), id + ": sword")
		s = _ok(t, L.add_kit(s, db, &"salve", Vector2i(1, 1)), id + ": salve")
		s = _ok(t, L.add_kit(s, db, &"bandage", Vector2i(1, 2)), id + ": bandage")
		s = _ok(t, L.add_kit(s, db, &"ration", Vector2i(1, 3)), id + ": ration")
		var r := L.room(s, db)
		t.eq([r["used"], r["free"], r["real_free"]], [6, want[id], want[id]], id + ": six sample cells packed")
	var an := L.fresh(_ch("andreus"), 1)
	_no(t, an, L.add_kit(an, db, &"salve", Vector2i(0, 0)), L.WHY_CANT, "not outside the bags")
	_no(t, an, L.add_kit(an, db, &"nope", Vector2i(0, 1)), L.WHY_NO_DEF, "unknown sample")


## Hide counts every free bag cell once, scattered or not.
static func run_hide_cells(t: TestCase) -> void:
	var db := _db()
	var s := L.fresh(_ch("andreus"), 1)
	for at in [Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(0, 3), Vector2i(2, 3), Vector2i(4, 1),
			Vector2i(6, 1), Vector2i(3, 2), Vector2i(5, 2)]:
		s = _ok(t, L.add_kit(s, db, &"salve", at), "salve")
	var r := L.room(s, db)
	t.eq([r["free"], r["real_free"]], [8, 8], "eight scattered free cells")
	var touching := 0
	var cells: Array = r["free_cells"]
	for c in cells:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if cells.has((c as Vector2i) + d):
				touching += 1
	t.eq(touching, 0, "none of them touch, all counted")


static func run_clean(t: TestCase) -> void:
	var db := _db()
	var uid0 := ItemInstance._next_uid
	seed(20261218)
	var want := randi()
	seed(20261218)
	for id in L.ORDER:
		var s := L.fresh(_ch(id), 1, [{"uid": 501, "id": &"bag_leather"}])
		s = _ok(t, L.swap_own(s, db, "A", 501), id + ": swap")
		s = _ok(t, L.unload(s, db, "B"), id + ": unload")
		s = _ok(t, L.restore(s, db), id + ": restore")
		L.room(s, db)
		L.audit(s, db)
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "no global random draw, no item uid")

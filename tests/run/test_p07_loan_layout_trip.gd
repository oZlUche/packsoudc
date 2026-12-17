## P07-L2-18 A2 trips with per-trip loan bags on an isolated account copy ([P07LoanLayoutTrip]): a new save's first
## trip only lends (no first gift); closing, reopening or giving the preparation up lends nothing; setting out writes
## one issue record; maps and a save read back lend nothing again; leaving settles items first (warehouse, rack, sent
## home, lost) and then takes back the emptied loans, never into the warehouse, rack, codex or lost copies; a loan left
## on the map stays gone; settling twice changes nothing; the next trip lends a fresh set with new tags; an old save's
## first gift and a bought own bag of the same kind are never taken back; lent bags refuse sale, dismantling, crafting,
## delivery, sending home, protection, transformation, the codex, the lost bag and the warehouse, while own things keep
## their usual rights; a protected item goes home even in a defeat (simulated); an unfinished old expedition settles by
## the old rules; every sample's differences are empty.
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _ch(id: String) -> CharacterDef:
	return load("res://data/characters/%s.tres" % id) as CharacterDef


static func _ok(t: TestCase, r: Dictionary, msg: String) -> Dictionary:
	t.check(bool(r["ok"]), "%s (why %s)" % [msg, r["why"]])
	return r["acc"]


static func _no(t: TestCase, acc: Dictionary, r: Dictionary, why: String, msg: String) -> void:
	t.eq([bool(r["ok"]), String(r["why"])], [false, why], msg)
	t.eq(r["acc"], acc, msg + ": account as before")


static func _uids(list: Array) -> Array:
	return list.map(func(e): return int(e["uid"]))


static func run_first_trip(t: TestCase) -> void:
	var db := _db()
	var acc := T.account(_ch("marcus"), false)
	t.eq([(acc["rack"] as Array).size(), (acc["store"] as Array).size()], [0, 4], "new save: no first gift, four sample items")
	_no(t, acc, T.depart(acc), T.WHY_NOT_PREP, "nothing to set out with")
	acc = _ok(t, T.open(acc), "open the preparation page")
	var first: Dictionary = acc["trip"]["lay"]
	var again := T.open(acc)
	t.eq([again["ok"], again["note"].get("again", false), again["acc"]], [true, true, acc], "reopening shows the same copy")
	var closed := _ok(t, T.close(acc), "close the page")
	t.eq([closed["trip"], closed["issues"], closed["trips"]], [{}, [], 0], "closing lends nothing")
	var reopened := _ok(t, T.open(closed), "open again")
	t.eq(L.core_of(reopened["trip"]["lay"]), L.core_of(first), "same trip, same three loans, same ids")
	acc = _ok(t, T.carry(reopened, db, int(acc["store"][0]["uid"])), "pack the sword")
	acc = _ok(t, T.carry(acc, db, int(acc["store"][1]["uid"])), "pack the salve")
	acc = _ok(t, T.depart(acc), "set out")
	t.eq([(acc["issues"] as Array).size(), acc["issues"][0]["loans"].size(), acc["trips"]], [1, 3, 1], "one record, three loans")
	t.eq((acc["store"] as Array).size(), 2, "packed items left the warehouse copy")
	_no(t, acc, T.open(acc), T.WHY_IN_RUN, "no new preparation on the way")
	acc = _ok(t, T.move_pin(acc, db), "phalera into the leather bag")
	t.eq(L.room(acc["trip"]["lay"], db)["free"], 16 - 4, "16 minus the four packed cells")
	acc = _ok(t, T.pick(acc, db, &"copper_ingot"), "something found")
	acc = _ok(t, T.next_map(acc), "next map")
	acc = _ok(t, T.save(acc), "save")
	var before_load := acc
	acc = _ok(t, T.load_back(acc), "read back")
	t.eq(L.core_of(acc["trip"]["lay"]), L.core_of(before_load["trip"]["lay"]), "read back the same layout")
	t.eq([(acc["issues"] as Array).size(), acc["trip"]["map"]], [1, 2], "nothing lent again over maps and a read back")
	var r := T.settle(acc, db, T.EXTRACT)
	t.check(bool(r["ok"]), "extract")
	var done: Dictionary = r["acc"]
	var d := T.diff(done, 1, r["note"]["rows"], r["note"]["want"])
	t.check(T.diff_empty(d), "differences empty: %s" % [d])
	var to := {}
	for row in r["note"]["rows"]:
		to[String(row["kind"]) + ":" + String(row["id"])] = row["to"]
	t.eq([to["loan:bag_leather"], to["loan:bag_long"], to["pin:legion_phalera"], to["item:shortsword"], to["item:copper_ingot"]],
		[T.TO_RECOVER, T.TO_RECOVER, T.TO_STAY, T.TO_STORE, T.TO_STORE], "items home, fixed item stays, loans taken back")
	t.eq([(done["back"] as Array).size(), (done["rack"] as Array).size()], [3, 0], "three loans back, none on the rack")
	t.eq(done["codex"], {"shortsword": 1, "salve": 1, "copper_ingot": 1}, "only the items reach the codex")
	var stored: Array = done["store"].map(func(e): return StringName(e["id"]))
	t.eq(stored, [&"bandage", &"ration", &"shortsword", &"salve", &"copper_ingot"], "the warehouse copy holds the items home")
	_no(t, done, T.settle(done, db, T.EXTRACT), T.WHY_SETTLED, "settling twice")
	_no(t, done, T.load_back(done), T.WHY_SETTLED, "a save from before leaving can't be read back into a settled trip")
	var next := _ok(t, T.open(done), "next trip")
	var tags: Array = []
	for e in next["trip"]["lay"]["bags"]:
		tags.append(String(e["loan"]))
	t.eq(tags, ["t2:A", "t2:B", "t2:C"], "a fresh set with new tags")
	var ids1 := _uids(done["issues"][0]["loans"])
	for e in next["trip"]["lay"]["bags"]:
		t.check(not int(e["uid"]) in ids1, "trip 2 loan %d is a new id" % int(e["uid"]))


static func run_old_save(t: TestCase) -> void:
	var db := _db()
	var acc := T.account(_ch("marcus"), true)
	var gift := _uids(acc["rack"])
	t.eq(acc["rack"].map(func(e): return [e["id"], e["src"]]), [[&"bag_leather", "gift"], [&"bag_small", "gift"]], "old save: first gift on the rack")
	acc = _ok(t, T.open(acc), "open")
	t.eq(acc["trip"]["lay"]["bags"].size(), 3, "the full loan set as well")
	acc = _ok(t, T.lay(acc, db, "swap", ["A", gift[0]]), "first-gift leather bag in A")
	acc = _ok(t, T.depart(acc), "set out")
	t.eq([acc["issues"][0]["loans"].size(), acc["issues"][0]["left"].size()], [2, 1], "two loans out, loan A returned at once")
	t.eq(_uids(acc["rack"]), [gift[1]], "the small gift bag stays home")
	var r := T.settle(acc, db, T.EXTRACT)
	var done: Dictionary = r["acc"]
	t.check(T.diff_empty(T.diff(done, 1, r["note"]["rows"], r["note"]["want"])), "differences empty")
	t.eq(_uids(done["rack"]), [gift[1], gift[0]], "both gift bags home, neither taken back")
	var row: Dictionary = {}
	for x in r["note"]["rows"]:
		if int(x["uid"]) == gift[0]:
			row = x
	t.eq([row["kind"], row["src"], row["to"]], [T.K_BAG, "gift", T.TO_RACK], "the gift bag settles as an own bag")
	t.eq(done["codex"].get("bag_leather", 0), 1, "the own leather bag counts once; the loans never")
	var defeat := T.settle(acc, db, T.DEFEAT)
	var lost: Dictionary = defeat["acc"]
	t.check(T.diff_empty(T.diff(lost, 1, defeat["note"]["rows"], defeat["note"]["want"])), "defeat: differences empty")
	t.eq([_uids(lost["lost"]).has(gift[0]), (lost["back"] as Array).size()], [true, 3], "defeat: the gift bag is lost like any own bag, loans still taken back")


static func run_protect_and_bought(t: TestCase) -> void:
	var db := _db()
	# protection (simulated): an item protected on the way goes home even in a defeat; never a lent bag or a fixed item
	var acc := T.account(_ch("marcus"), false)
	acc = _ok(t, T.open(acc), "open")
	acc = _ok(t, T.carry(acc, db, int(acc["store"][1]["uid"])), "pack a salve")
	acc = _ok(t, T.carry(acc, db, int(acc["store"][3]["uid"])), "pack a ration")
	acc = _ok(t, T.depart(acc), "set out")
	var salve := int(acc["trip"]["lay"]["items"][1]["uid"])
	var loan_a := int(acc["trip"]["lay"]["bags"][0]["uid"])
	var pin := int(acc["trip"]["lay"]["items"][0]["uid"])
	_no(t, acc, T.protect(acc, loan_a), T.WHY_LOAN, "a lent bag can't be protected")
	_no(t, acc, T.protect(acc, pin), T.WHY_PIN, "the fixed item needs no protection")
	_no(t, acc, T.may(acc, "protect", loan_a), T.WHY_LOAN, "may: protecting a lent bag")
	acc = _ok(t, T.protect(acc, salve), "protect the salve")
	_no(t, acc, T.protect(acc, salve), T.WHY_GUARDED, "protected once")
	acc = _ok(t, T.save(acc), "save")
	acc = _ok(t, T.load_back(acc), "read back: the protection stays")
	var r := T.settle(acc, db, T.DEFEAT)
	var to := {}
	for row in r["note"]["rows"]:
		to[String(row["id"])] = row["to"]
	t.eq([to["salve"], to["ration"], to["legion_phalera"]], [T.TO_GUARD, T.TO_LOST, T.TO_STAY], "defeat: protected home, the rest lost, the fixed item stays")
	t.check(T.diff_empty(T.diff(r["acc"], 1, r["note"]["rows"], r["note"]["want"])), "differences empty")
	t.check(r["acc"]["store"].map(func(e): return int(e["uid"])).has(salve), "the protected salve is in the warehouse copy")
	var won := T.settle(acc, db, T.EXTRACT)
	var to2 := {}
	for row in won["note"]["rows"]:
		to2[String(row["id"])] = row["to"]
	t.eq([to2["salve"], to2["ration"]], [T.TO_STORE, T.TO_STORE], "extracted: protection changes nothing")
	# a bought bag of the same kind: an own bag, never taken back
	var b := T.account(_ch("brutus"), false, [&"bag_leather"])
	var bought := int(b["rack"][0]["uid"])
	t.eq([b["rack"][0]["src"], b["gift"], b["bought"]], ["bought", [], [bought]], "a bought leather bag on the rack")
	b = _ok(t, T.open(b), "open")
	b = _ok(t, T.lay(b, db, "swap", ["B", bought]), "bought leather bag in B")
	b = _ok(t, T.depart(b), "set out")
	t.check(bool(T.may(b, "sell", bought)["ok"]), "the bought bag may be sold by the usual rules (simulated)")
	var out_b := T.settle(b, db, T.EXTRACT)
	var row_b: Dictionary = {}
	for x in out_b["note"]["rows"]:
		if int(x["uid"]) == bought:
			row_b = x
	t.eq([row_b["kind"], row_b["src"], row_b["to"]], [T.K_BAG, "bought", T.TO_RACK], "the bought bag goes back to the rack")
	t.check(T.diff_empty(T.diff(out_b["acc"], 1, out_b["note"]["rows"], out_b["note"]["want"])), "differences empty")
	t.eq((out_b["acc"]["back"] as Array).map(func(x): return int(x["uid"])).has(bought), false, "never taken back")


static func run_refusals(t: TestCase) -> void:
	var db := _db()
	var acc := T.account(_ch("andreus"), true)
	acc = _ok(t, T.open(acc), "open")
	acc = _ok(t, T.carry(acc, db, int(acc["store"][1]["uid"])), "pack a salve")
	acc = _ok(t, T.depart(acc), "set out")
	var loan := int(acc["trip"]["lay"]["bags"][0]["uid"])
	for act in T.ACTS:
		_no(t, acc, T.may(acc, act, loan), T.WHY_LOAN, "a loan can't: " + act)
		var item := T.may(acc, act, int(acc["trip"]["lay"]["items"][0]["uid"]))
		t.eq([item["ok"], item["note"]["kind"], item["note"]["sim"]], [true, T.K_ITEM, true], "an own item keeps its usual rights: " + act)
	_no(t, acc, T.entrust(acc, loan), T.WHY_LOAN, "a loan can't be sent home")
	_no(t, acc, T.drop(acc, db, "A"), L.WHY_NOT_EMPTY, "a bag with something in it stays on")
	var drop := _ok(t, T.drop(acc, db, "C"), "drop the empty small bag")
	var r := T.settle(drop, db, T.DEFEAT)
	var done: Dictionary = r["acc"]
	t.check(T.diff_empty(T.diff(done, 1, r["note"]["rows"], r["note"]["want"])), "differences empty")
	var tos := {}
	for x in r["note"]["rows"]:
		tos[int(x["uid"])] = x["to"]
	t.eq(tos[int(acc["trip"]["lay"]["bags"][2]["uid"])], T.TO_GROUND, "the dropped loan stays gone")
	t.eq([done["codex"], (done["lost"] as Array).size()], [{}, 1], "defeat: the salve is lost, nothing in the codex")
	var sent := _ok(t, T.entrust(acc, int(acc["trip"]["lay"]["items"][0]["uid"])), "send the salve home")
	t.eq([(sent["home"] as Array).size(), sent["home"][0]["to"]], [1, T.TO_ENTRUST], "sent home before leaving")
	var after := T.settle(sent, db, T.DEFEAT)
	t.eq([(after["acc"]["home"] as Array).size(), (after["acc"]["lost"] as Array).size()], [1, 0], "nothing left to lose")
	var m := _ok(t, T.depart(_ok(t, T.open(T.account(_ch("marcus"), false)), "open")), "set out")
	var pin := int(m["trip"]["lay"]["items"][0]["uid"])
	_no(t, m, T.may(m, "sell", pin), T.WHY_PIN, "the phalera never leaves")
	var fresh := T.account(_ch("brutus"), false)
	_no(t, fresh, T.legacy_trip(fresh, db), T.WHY_NOT_OLD, "a new save has no old expedition")
	_no(t, fresh, T.settle(fresh, db, T.EXTRACT), T.WHY_NOT_RUN, "nothing to settle")
	_no(t, fresh, T.load_back(fresh), T.WHY_NO_SAVE, "nothing saved")
	for w in T.WHYS:
		for lang in ["zh", "en"]:
			t.ne(T.text(w, lang), w, "%s text for %s" % [lang, w])


static func run_legacy(t: TestCase) -> void:
	var db := _db()
	var acc := T.account(_ch("brutus"), true)
	acc = _ok(t, T.legacy_trip(acc, db), "an old expedition under way")
	t.eq([acc["trip"]["lay"]["bags"].size(), (acc["issues"] as Array).size(), (acc["rack"] as Array).size()], [2, 0, 0], "its two gift bags on the board, nothing lent")
	var r := T.settle(acc, db, T.EXTRACT)
	var done: Dictionary = r["acc"]
	t.check(T.diff_empty(T.diff(done, 0, r["note"]["rows"], r["note"]["want"])), "differences empty")
	t.eq([(done["rack"] as Array).size(), (done["back"] as Array).size()], [2, 0], "old rules: both bags home, nothing taken back")
	var next := _ok(t, T.open(done), "the next trip")
	t.eq([next["trip"]["n"], next["trip"]["lay"]["bags"].size()], [1, 3], "lends its first set")


static func run_clean(t: TestCase) -> void:
	var db := _db()
	var uid0 := ItemInstance._next_uid
	seed(20261219)
	var want := randi()
	seed(20261219)
	for id in L.ORDER:
		var acc := T.account(_ch(id), true)
		acc = T.open(acc)["acc"]
		acc = T.depart(acc)["acc"]
		acc = T.pick(acc, db, &"salve")["acc"]
		acc = T.save(acc)["acc"]
		acc = T.load_back(acc)["acc"]
		T.settle(acc, db, T.EXTRACT)
		var old := T.legacy_trip(T.account(_ch(id), true), db)     # the fixed items too (Marcus' phalera)
		T.settle(old["acc"], db, T.EXTRACT)
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "no global random draw, no item uid")

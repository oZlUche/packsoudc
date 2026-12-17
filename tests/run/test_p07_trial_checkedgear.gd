## P07-T32 ([P07TrialCheckedgear]): the card's four states, the trial's start, swapping in sw_c both orders, the goal
## on plan(), the hints; A2: the caps (12 shield, 8%, the fifth fills in), space by layout, same name not inherited,
## a taken spot, a look again, processing keeps the precheck, undo / read back / start over.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")


static func run_table(t: TestCase) -> void:
	var got: Array = T.table().map(func(r: Dictionary) -> Array: return [r["state"], r["shield"], r["pct"]])
	t.eq(got, [["before", 9, 6], ["processed", 9, 4], ["swapped", 6, 4], ["checked", 9, 6]], "the card's four states: 9/6, 9/4, 6/4, 9/6")


static func run_start(t: TestCase) -> void:
	var s := T.fresh()
	var p := T.practice_of(s)
	t.eq([p.chapter(), p.held()], [2, ["08P1", "08P3"]], "chapter 2, two cards held")
	var w := T.swords(s)
	t.eq(w.map(func(r: Dictionary) -> Array: return [r["key"], r["tag"], r["on"], r["proc"]]),
		[["sw_a", "A", true, 1], ["sw_b", "B", true, 0], ["sw_c", "C", false, 0]], "A on and processed, B on, C in reserve")
	t.eq([w[0]["p1"], w[0]["p3"]], ["", T.N_PROC], "A: counted for shield, not for damage (processed)")
	t.eq([T.plan(s)["shield"], T.plan(s)["pct"]], [9, 4], "start: 9 / 4%")
	t.eq(T.judge(s)["gap"], T.G_PCT, "start: damage short")
	t.eq(T.hint(s, 1), T.text("h_pct"), "hint 1: damage short")
	t.eq(T.hint(s, 2), T.text("h_cols"), "hint 2: what each column needs")


static func _swap(s: Dictionary, check_first: bool) -> Dictionary:
	var a := T.uid_of(s, T.OLD)
	var c := T.uid_of(s, T.NEW)
	if check_first:
		s = T.check(s, c, [0])["state"]
	s = T.unequip(s, a)["state"]
	s = T.equip(s, c)["state"]
	if not check_first:
		s = T.check(s, c, [0])["state"]
	return s


static func run_swap_orders(t: TestCase) -> void:
	for first in [true, false]:
		var s := _swap(T.fresh(), first)
		var j := T.judge(s)
		var tag := "check first" if first else "put on first"
		t.eq([j["shield"], j["pct"], j["new_p1"], j["new_p3"], j["met"]], [9, 6, true, true, true], "%s: 9 / 6%%, sw_c in both, met" % tag)
		var pl := T.plan(s)
		var c := T.uid_of(s, T.NEW)
		t.check((pl["inst"] as Dictionary).has(c) and int(pl["inst"][c]) > 0, "%s: sw_c has an instance on the board" % tag)
		t.eq(T.hint(s, 1), "", "%s: no hint once met" % tag)
	var half: Dictionary = T.equip(T.unequip(T.fresh(), T.uid_of(T.fresh(), T.OLD))["state"], T.uid_of(T.fresh(), T.NEW))["state"]
	t.eq([T.plan(half)["shield"], T.plan(half)["pct"]], [6, 4], "swapped, sw_c unchecked: 6 / 4%")
	t.eq(T.swords(half)[2]["p1"], T.N_UNCHECKED, "sw_c: not prechecked")
	t.eq(T.judge(half)["gap"], T.G_SHIELD, "shield short")
	t.eq(T.hint(half, 1), T.text("h_shield"), "hint 1: shield short")


static func run_keep_old(t: TestCase) -> void:
	var s := T.fresh()
	var c := T.uid_of(s, T.NEW)
	t.eq(T.equip(s, c)["why"], P.X_SPOT, "sw_c cannot take sw_a's spot while sw_a is on")
	s = T.check(s, c, [0])["state"]
	t.eq(T.swords(s)[2]["p1"], T.N_OFF, "prechecked in reserve: not counted (off)")
	t.eq(T.judge(s)["met"], false, "keeping sw_a: not met")


static func run_caps(t: TestCase) -> void:
	var s := T.fresh(T.S_FRESH)
	t.eq([T.plan(s)["shield"], T.plan(s)["pct"]], [9, 6], "fresh: 9 / 6%")
	s = T.check(s, T.uid_of(s, "kite"), [1])["state"]
	s = T.check(s, T.uid_of(s, "plate"), [1])["state"]
	var pl := T.plan(s)
	t.eq([pl["shield"], pl["pct"], (pl["p1"]["rows"] as Array).size(), (pl["p1"]["over"] as Array).size(),
		(pl["p3"]["rows"] as Array).size(), (pl["p3"]["over"] as Array).size()], [12, 8, 4, 1, 4, 1], "five prechecked: 12 / 8%, four each, one over")
	var fifth := int(pl["p1"]["over"][0])
	var gone := int(pl["p1"]["rows"][0])
	s = T.unequip(s, gone)["state"]
	var p2 := T.plan(s)
	t.check((p2["p1"]["rows"] as Array).has(fifth) and (p2["p3"]["rows"] as Array).has(fifth), "one off: the fifth (%d) fills in" % fifth)
	t.eq([p2["shield"], p2["pct"]], [12, 8], "still 12 / 8%")


static func run_space(t: TestCase) -> void:
	var s := T.fresh(T.S_SPACE)
	var got := {}
	for lay in ["edge", "inner", "crowded"]:
		s = T.layout(s, lay)["state"]
		got[lay] = [T.plan(s)["shield"], T.plan(s)["pct"]]
	t.eq([got["edge"][0], got["inner"][0], got["crowded"][0]], [6, 3, 3], "space: shield 6 / 3 / 3 by layout")
	t.eq([got["edge"][1], got["inner"][1], got["crowded"][1]], [4, 4, 4], "damage counted apart from the category: 4% each")


static func run_rules(t: TestCase) -> void:
	var s := T.fresh()
	var c := T.uid_of(s, T.NEW)
	t.check(not R.checked(T.practice_of(s).record, c), "same name does not inherit sw_a's precheck")
	var b := T.uid_of(s, "sw_b")
	var p0 := T.practice_of(s).left()
	var again := T.check(s, b, [0])
	t.check(again["ok"], "a look again")
	t.eq(T.practice_of(again["state"]).left(), p0, "a look again costs nothing")
	t.eq(T.plan(again["state"])["p1"]["rows"], T.plan(s)["p1"]["rows"], "and counts nothing twice")
	var pr: Dictionary = T.process(s, b)["state"]
	t.check(R.checked(T.practice_of(pr).record, b), "processing keeps the precheck")
	t.eq(T.swords(pr)[1]["p3"], T.N_PROC, "processing drops sw_b from damage")
	t.eq(T.swords(pr)[1]["p1"], "", "but not from shield")


static func run_undo_read(t: TestCase) -> void:
	var s := _swap(T.fresh(), true)
	var back: Dictionary = T.read_back(s)["state"]
	t.eq(T.plan(back), T.plan(s), "read back: same rows")
	t.eq(T.practice_of(back).left(), T.practice_of(s).left(), "read back: same prechecks left")
	var u: Dictionary = T.undo(s)["state"]
	t.eq([T.plan(u)["shield"], T.plan(u)["pct"]], [6, 4], "undo the put on: sw_c off, sw_a still off (6 / 4%)")
	var u2: Dictionary = T.undo(u)["state"]
	t.eq([T.plan(u2)["shield"], T.plan(u2)["pct"]], [9, 4], "undo again: sw_a back on (9 / 4%)")
	var r: Dictionary = T.reset(s)["state"]
	t.eq(T.undo(r)["why"], T.X_NO_UNDO, "start over: nothing to undo (the sample's own start stays)")
	t.eq(T.plan(r), T.plan(T.fresh()), "start over: as fresh")
	for k in (T.TEXT["zh"] as Dictionary):
		t.check((T.TEXT["en"] as Dictionary).has(k), "en has %s" % k)


static func run_untouched(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(3232)
	var want := randi()
	seed(3232)
	var s := _swap(T.fresh(), false)
	T.fight_compare(s)
	T.table()
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "global random stream and item uids untouched")

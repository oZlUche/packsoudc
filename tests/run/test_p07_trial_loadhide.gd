## P07-T24 A1 ([P07TrialLoadHide]): the card's five loads (weight, empty cells, Hide, first round, verdict), judged
## only after the confirm and by instance (the same-name B never stands in for A), the swapped sample, the gap lines
## and hints, the lock, and that nothing outside is touched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_loadhide.gd")


static func _row(s: Dictionary) -> Array:
	var c: Dictionary = T.confirm(s)["state"]
	var p: Dictionary = c["locked"]
	var j := T.judge(c)
	return [int(p["weight"]), int(p["cells"]), int(p["hide"]), int(p["pct"]), String(j["gap"])]


static func run_table(t: TestCase) -> void:
	for sample in T.ORDER_SAMPLES:
		var s := T.fresh(sample)
		var light: Dictionary = T.swap_light(s)["state"]
		var no_last: Dictionary = T.toggle(s, T.U_LAST)["state"]
		var no_a: Dictionary = T.toggle(s, T.U_A)["state"]
		var no_b: Dictionary = T.toggle(s, T.U_B)["state"]
		t.eq([_row(s), _row(light), _row(no_last), _row(no_a), _row(no_b)], [
			[25, 5, 19, 44, T.G_PCT],
			[24, 5, 20, 45, T.G_NONE],
			[23, 6, 21, 46, T.G_NONE],
			[23, 6, 21, 46, T.G_GOODS],
			[23, 6, 21, 46, T.G_NONE],
		], "%s: the card's five loads" % sample)
	var sw := T.fresh(T.S_SWAPPED)
	t.eq([sw["items"][T.U_A]["cells"], sw["items"][T.U_B]["cells"]], [[Vector2i(1, 1)], [Vector2i(0, 1)]], "swapped: A sits where B was; judged by instance")


static func run_flow(t: TestCase) -> void:
	var s := T.fresh()
	var pv := T.preview(s)
	t.eq([pv["weight"], pv["cells"], pv["by_cells"], pv["by_load"], pv["hide"], pv["layers"], pv["pct"]], [25, 5, 5, 4, 19, 5, 44], "the preview: 25/48, 5 cells, Hide 19, 1 + 4 layers, 44%")
	t.eq([T.judge(s)["gap"], T.gap_text(s)], [T.G_UNTRIED, T.text("untried")], "nothing judged before the confirm")
	var c: Dictionary = T.confirm(s)["state"]
	t.eq(T.gap_text(c), "首轮闪避 44%，还差 1 个百分点", "confirmed as is: 1 short")
	t.eq([T.toggle(c, T.U_LAST)["why"], T.swap_light(c)["why"], T.confirm(c)["why"]], [T.X_LOCKED, T.X_LOCKED, T.X_LOCKED], "after the confirm the load cannot change")
	var back: Dictionary = T.back_out(c)["state"]
	t.eq([back["locked"], back["held"], T.judge(back)["gap"]], [{}, T.ORDER, T.G_UNTRIED], "back out: the snapshot goes, the load stays")
	t.eq([T.toggle(s, T.U_FIXED)["why"], T.swap_light(T.toggle(s, T.U_LAST)["state"])["why"]], [T.X_FIXED, T.X_HELD], "the fixed piece stays; no light swap with the last piece unloaded")
	var met: Dictionary = T.confirm(T.swap_light(s)["state"])["state"]
	t.eq([T.judge(met)["met"], T.gap_text(met, "en")], [true, "Done: A kept, first-round dodge 45%"], "the light piece: met")
	var both: Dictionary = T.confirm(T.toggle(T.toggle(s, T.U_A)["state"], T.U_B)["state"])["state"]
	t.eq([T.judge(both)["gap"], int(both["locked"]["pct"])], [T.G_GOODS, 47], "the goods first: both unloaded is 47% and still missing A")
	t.eq(T.toggle(T.toggle(s, T.U_A)["state"], T.U_A)["state"]["held"], T.ORDER, "unload and keep again: back in its place")


static func run_hints(t: TestCase) -> void:
	var c: Dictionary = T.confirm(T.fresh())["state"]
	t.eq(T.hint(c, 1), T.text("h_rule"), "hint 1: the rule, rounded down")
	t.eq(T.hint(c, 2), "剩余负重 23/48 取 4，24/48 取 5：轻一点或空一格都可能多 1 点", "hint 2: 23/48 → 4, 24/48 → 5")
	var met: Dictionary = T.confirm(T.swap_light(T.fresh())["state"])["state"]
	t.eq(T.hint(met, 1), "", "met: no hint")
	for k in (T.TEXT["zh"] as Dictionary):
		t.eq((T.TEXT["en"] as Dictionary).has(k), true, "en text %s" % k)


static func run_clean(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(20261224)
	var r0 := randi()
	seed(20261224)
	var s := T.fresh()
	var keep := s.duplicate(true)
	T.toggle(s, T.U_A)
	T.swap_light(s)
	T.confirm(s)
	t.eq(s, keep, "the state passed in is never changed")
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")

## P07-L2-15 A2 steals hand by hand on the theft pool ([P07TheftPoolHand]): the rates (100 / 70 / 40 / 10 / 10, Case
## the Mark on the second hand only, +5 or +10 a copy with insight, at most 95) and the 0-99 samples (69 lands, 70
## misses; 84 / 85; 94 / 95; the fifth hand 9 / 10), one item without Eye for Loot and two with it, the unpicked one
## staying and showing up again, a miss taking nothing, an empty pool or too few chances paying nothing, the same
## request again, a read-back while picking, facing the same enemy again after slipping away, five items down to the
## floor, a new enemy's first hand, a batch paused when its identity is unclear, what L2-14 / L2-16 / L1-17 read, the practice,
## and that nothing outside is touched.
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const R := preload("res://core/run/faith/p07_theft_pool_practice.gd")
const BATCH := "s1:R1:m1:E1:loot"


static func _def(id: String) -> ItemDef:
	return load("res://data/items/%s.tres" % id) as ItemDef


static func _three() -> Array:
	return [P.entry_of_def(_def("shortsword"), 11, BATCH), P.entry_of_def(_def("shortsword"), 12, BATCH),
		P.entry_of_def(_def("salve"), 13, BATCH), P.entry_of_def(_def("bag_small"), 14, BATCH)]


## The first seed from 1 whose base-rate rolls give [param want] (hand → lands)
static func _seed(entries: Array, want: Dictionary) -> int:
	var sd := 1
	while true:
		var s := P.lock("E1", BATCH, entries, sd)
		var fits := true
		for h in want:
			fits = fits and H.lands(H.base_pct(int(h)), H.roll_of(s, int(h))) == bool(want[h])
		if fits:
			break
		sd += 1
	return sd


static func _q(s: Dictionary, enc: int, more: Dictionary = {}) -> Dictionary:
	var q := {"req": "q%d:%d" % [enc, H.next_hand(s)], "enc": enc, "hand": H.next_hand(s), "left": 3, "eye": false, "case": 0, "insight": false}
	q.merge(more, true)
	return q


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_rates(t: TestCase) -> void:
	t.eq([H.pct(1, 0, false), H.pct(2, 0, false), H.pct(3, 0, false), H.pct(4, 0, false), H.pct(5, 0, false), H.pct(9, 0, false)],
		[100, 70, 40, 10, 10, 10], "no card: 100 / 70 / 40 / 10, then 10 a hand")
	t.eq([H.pct(2, 1, false), H.pct(2, 3, false), H.pct(2, 1, true), H.pct(2, 3, true)], [75, 85, 80, 95], "Case the Mark: +5 a copy, +10 with insight, at most 95")
	t.eq([H.pct(1, 3, true), H.pct(3, 3, true), H.pct(5, 3, true)], [100, 40, 10], "Case the Mark changes only the second hand")
	var cases := [[H.pct(2, 0, false), 69, 70], [H.pct(2, 3, false), 84, 85], [H.pct(2, 3, true), 94, 95], [H.pct(5, 0, false), 9, 10]]
	var got: Array = []
	for c in cases:
		var n := 0
		for r in 100:
			if H.lands(int(c[0]), r):
				n += 1
		got.append([H.lands(int(c[0]), int(c[1])), H.lands(int(c[0]), int(c[2])), n])
	t.eq(got, [[true, false, 70], [true, false, 85], [true, false, 95], [true, false, 10]], "0-99: 69 lands 70 misses; 84 / 85; 94 / 95; the fifth hand 9 / 10")


static func run_hands(t: TestCase) -> void:
	var entries := _three()
	var s := P.lock("E1", BATCH, entries, _seed(entries, {2: true, 3: false}))
	var q1 := _q(s, 1, {"eye": true})     # 第一手的原包：之后原样重发用
	var r := H.request(s, q1)
	var res: Dictionary = r["res"]
	t.eq([r["ok"], res["hand"], res["pct"], res["hit"], (res["offer"] as Array).size(), res["pay"], res["input"]], [true, 1, 100, true, 2, 1, H.IN_HIT],
		"the first hand lands; Eye for Loot shows two")
	t.eq(res["offer"][0], P.draw(s, 1, 1)[0], "the first of the two is the one the mark would hint at")
	s = r["state"]
	t.eq(H.request(s, _q(s, 1))["why"], H.X_BUSY, "the next hand waits for this pick")
	# QA-Action-Ledger#theft-hand：只有原封重发回首次回执；同号换手、同号换遭遇都过期；同手只改能力参数仍按首次快照
	for side in ["as is", "read back"]:
		var sv: Dictionary = s if side == "as is" else P.read_back(s)
		var same := H.request(sv, q1)
		t.eq([same["ok"], same["res"]["replay"], same["res"]["hand"], same["res"]["offer"], same["state"] == sv], [true, true, 1, res["offer"], true],
			"%s: the first request sent again as it was: the first result again, nothing written" % side)
		var moved := H.request(sv, _q(sv, 1, {"req": "q1:1"}))
		t.eq([q1["hand"], H.next_hand(sv), moved["ok"], moved["why"], moved["state"] == sv], [1, 2, false, H.X_STALE, true],
			"%s: the same request number for the next hand: out of date, no old success handed back, nothing written" % side)
		var shifted := q1.duplicate()
		shifted["enc"] = 2
		t.eq([H.request(sv, shifted)["why"], H.request(sv, _q(sv, 2, {"req": "q1:1"}))["why"]], [H.X_STALE, H.X_STALE],
			"%s: the same request number from another encounter (first hand or next hand): out of date" % side)
		var traits := q1.duplicate()
		traits.merge({"eye": false, "case": 3, "insight": true, "left": 0}, true)
		var snap := H.request(sv, traits)
		t.eq([snap["res"]["replay"], snap["res"]["pct"], snap["res"]["eye"], snap["res"]["offer"], snap["state"] == sv], [true, 100, true, res["offer"], true],
			"%s: the first request with only Eye / Case / insight / chances changed: the first snapshot, nothing recomputed" % side)
	t.eq(H.pick(s, 1, P.key_of(BATCH, 14))["why"], H.X_NOT_OFFERED, "an item not offered can't be picked")
	var other := String(res["offer"][0])
	var chosen := String(res["offer"][1])
	var p := H.pick(s, 1, chosen)
	t.eq([p["ok"], p["state"]["pool"].has(other), p["state"]["pool"].has(chosen), p["res"]["left_in_pool"]], [true, true, false, [other]],
		"picking one leaves the other in the pool")
	s = p["state"]
	t.eq([H.pick(s, 1, other)["why"], H.pick(s, 1, chosen)["res"]["replay"]], [H.X_PICKED, true], "a second pick: refused; the same pick: the same result")
	r = H.request(s, _q(s, 1, {"eye": true}))
	t.eq([r["res"]["hand"], r["res"]["pct"], r["res"]["hit"], (r["res"]["offer"] as Array).has(other)], [2, 70, true, true], "the second hand (70%) lands and the unpicked one shows up again")
	s = H.pick(r["state"], 2, String(r["res"]["offer"][0]))["state"]
	var before_pool: Array = (s["pool"] as Array).duplicate()
	r = H.request(s, _q(s, 1, {"eye": true}))
	t.eq([r["res"]["pct"], r["res"]["hit"], r["res"]["offer"], r["res"]["input"], r["state"]["pool"]], [40, false, [], H.IN_MISS, before_pool],
		"the third hand (40%) misses: nothing taken, the pool as it was")
	t.eq([H.pick(r["state"], 3, String(before_pool[0]))["why"], H.request(r["state"], _q(r["state"], 1))["res"].get("hand", 4)], [H.X_MISSED, 4],
		"a missed hand has nothing to pick; the hand counter moved on")
	t.eq(H.request(s, _q(s, 1, {"hand": 4}))["why"], H.X_STALE, "a hand number that isn't next: out of date")
	var again := P.lock("E1", BATCH, entries, int(s["seed"]))
	t.eq(H.request(again, _q(again, 1))["res"]["offer"][0], P.draw(again, 1, 1)[0], "without Eye for Loot: one item, the same first one")


static func run_empty_left(t: TestCase) -> void:
	var empty := P.lock("E1", BATCH, [P.entry_of_def(_def("bag_small"), 1, BATCH)], 3)
	t.eq(P.known_empty(empty), false, "before any request an empty pool is not known to be empty")
	var r := H.request(empty, _q(empty, 1, {"left": 0}))
	var after: Dictionary = r["state"]
	t.eq([r["ok"], r["why"], r["res"]["pay"], r["res"]["empty"], P.known_empty(after), int(after["ver"]), int(after["hand"]), (after["offers"] as Dictionary).size()],
		[false, H.X_EMPTY, 0, true, true, 1, 0, 0], "an empty pool (checked before the chances): nothing paid, no hand, no roll; known empty, history, one version step")
	var r2 := H.request(after, _q(after, 1, {"req": "again"}))
	t.eq([r2["why"], r2["state"] == after], [H.X_EMPTY, true], "asked again: nothing more is written")
	t.eq(P.read_back(after)["known_empty"], true, "known empty survives a read-back")
	t.eq(H.for_ledger(r["res"]), {"hand": 1, "input": "", "empty": true}, "L2-14 is told the pool is empty")
	var s := P.lock("E1", BATCH, _three(), 3)
	r = H.request(s, _q(s, 1, {"left": 0}))
	t.eq([r["why"], r["res"]["pay"], r["state"] == s], [H.X_LEFT, 0, true], "no chance left: nothing paid, nothing changed")
	t.eq(H.request(s, _q(s, 1, {"req": ""}))["why"], H.X_BAD, "a request without a number")


## Codex pool-a1 #3: a batch whose identity or owner is unclear is paused (nothing can be stolen or hinted, nothing
## is paid or written); the original loot is untouched
static func run_hold(t: TestCase) -> void:
	var three := _three()
	var cases := {
		"no enemy": P.lock("", BATCH, three, 3),
		"no batch": P.lock("E1", "", three, 3),
		"another batch mixed in": P.lock("E1", BATCH, three + [P.entry_of_def(_def("salve"), 41, "s1:R1:m1:E2:loot")], 3),
	}
	for name in cases:
		var s: Dictionary = cases[name]
		var r := H.request(s, _q(s, 1))
		t.eq([P.held(s), P.pool_size(s), r["ok"], r["why"], r["res"]["pay"], r["state"] == s, P.known_empty(s)],
			[true, 0, false, H.X_HOLD, 0, true, false], "%s: paused, nothing paid or written, not called empty" % name)
		t.eq(P.mark_preview(s, 1)["why"], P.X_UNSEEN, "%s: the mark shows nothing (same line as empty or hidden)" % name)
		t.eq(P.read_back(s)["hold"], s["hold"], "%s: the pause survives a read-back" % name)
	var ok := P.lock("E1", BATCH, three, 3)
	t.eq([P.held(ok), P.pool_size(ok), H.snapshot(ok, 0, false)["hold"], H.snapshot(cases["no batch"], 0, false)["hold"]],
		[false, 3, false, true], "a clear batch is not paused; the snapshot says which is which")
	t.eq(P.entry((cases["another batch mixed in"] as Dictionary), BATCH + "#11")["id"], "shortsword", "a paused batch still records its items as they were")


static func run_reload(t: TestCase) -> void:
	var entries := _three()
	var s := P.lock("E1", BATCH, entries, _seed(entries, {2: true}))
	s = H.request(s, _q(s, 1, {"eye": true}))["state"]
	var back := P.read_back(s)
	t.eq([back, H.open_hand(back), H.hand_rec(back, 1)["offer"]], [s, 1, H.hand_rec(s, 1)["offer"]], "read back while picking: the same offer, still open")
	var k := String(H.hand_rec(back, 1)["offer"][1])
	var p := H.pick(back, 1, k)
	t.eq([p["ok"], H.pick(s, 1, k)["state"]], [true, p["state"]], "picking after the read-back: the same as before it")
	var r1 := H.request(P.read_back(p["state"]), _q(p["state"], 1))
	var r2 := H.request(p["state"], _q(p["state"], 1))
	t.eq([r1["res"]["roll"], r1["res"]["hit"], r1["res"]["offer"]], [r2["res"]["roll"], r2["res"]["hit"], r2["res"]["offer"]], "loading doesn't roll again")


## Slip away after a theft, face the same enemy again: the pool, the hand count and the used hint stay
static func run_reenter(t: TestCase) -> void:
	var entries := _three()
	var s := P.lock("E1", BATCH, entries, _seed(entries, {2: true}))
	t.eq(P.mark_preview(s, 1)["why"], P.X_OK, "before the first hand the mark hints")
	s = P.see_mark(s)["state"]
	s = H.request(s, _q(s, 1, {"eye": true}))["state"]
	var offer: Array = H.hand_rec(s, 1)["offer"]
	s = H.pick(s, 1, String(offer[0]))["state"]
	var kept := P.read_back(s)
	t.eq([H.next_hand(kept), H.pct(H.next_hand(kept), 0, false), P.mark_preview(kept, 1)["why"], kept["mark_seen"], kept["pool"].has(offer[1]), kept["pool"].has(offer[0])],
		[2, 70, P.X_USED, true, true, false], "facing it again: the second hand at 70%, no more hint, the unpicked one kept, the taken one not back")
	var r := H.request(kept, _q(kept, 2))
	t.eq([r["ok"], r["res"]["hand"], r["res"]["enc"]], [true, 2, 2], "the second hand in the second encounter")
	s = H.pick(r["state"], 2, String(r["res"]["offer"][0]))["state"]
	t.eq([P.taken_cells(s, 1), P.taken_cells(s, 2), H.taken_in(s, 1), H.taken_in(s, 2)],
		[int(P.entry(s, String(offer[0]))["cells"]), int(P.entry(s, String(r["res"]["offer"][0]))["cells"]), 1, 1], "L2-16: cells per encounter")
	var fresh := P.lock("E9", "s1:R1:m1:E9:loot", [P.entry_of_def(_def("salve"), 1, "s1:R1:m1:E9:loot")], 1)
	t.eq([H.next_hand(fresh), H.request(fresh, _q(fresh, 3))["res"]["pct"]], [1, 100], "a new enemy starts at its first hand, 100%")


static func run_five(t: TestCase) -> void:
	var b := "s1:R1:m1:E2:loot"
	var entries: Array = []
	var ids := ["shortsword", "salve", "arrows", "copper_ingot", "bandage"]
	for i in ids.size():
		entries.append(P.entry_of_def(_def(ids[i]), 21 + i, b))
	var sd := 1
	while true:
		var probe := P.lock("E2", b, entries, sd)
		if H.lands(70, H.roll_of(probe, 2)) and H.lands(40, H.roll_of(probe, 3)) and H.lands(10, H.roll_of(probe, 4)) and H.lands(10, H.roll_of(probe, 5)):
			break
		sd += 1
	var s := P.lock("E2", b, entries, sd)
	var rates: Array = []
	for i in 5:
		var r := H.request(s, _q(s, 1))
		rates.append([r["res"]["pct"], r["res"]["hit"]])
		s = H.pick(r["state"], int(r["res"]["hand"]), String(r["res"]["offer"][0]))["state"]
	t.eq(rates, [[100, true], [70, true], [40, true], [10, true], [10, true]], "five items, five hands: down to the 10%% floor (seed %d)" % sd)
	t.eq(P.known_empty(s), true, "taking the last one: known empty")
	var last := H.request(s, _q(s, 1))
	t.eq([last["why"], last["res"]["pay"], P.pool_size(s), (s["taken"] as Array).size(), last["state"] == s], [H.X_EMPTY, 0, 0, 5, true],
		"then a steal: nothing paid, nothing more written")


static func run_handoff(t: TestCase) -> void:
	var entries := _three()
	var s := P.lock("E1", BATCH, entries, _seed(entries, {2: true}))
	var r := H.request(s, _q(s, 1, {"eye": true}))
	t.eq(H.for_ledger(r["res"]), {"hand": 1, "input": H.IN_HIT, "empty": false}, "L2-14: the hand and its outcome")
	var k := String(r["res"]["offer"][0])
	var p := H.pick(r["state"], 1, k)
	t.eq(H.for_pick(p["state"], p["res"]), {"item": k, "cells": int(P.entry(s, k)["cells"])}, "L2-14 / L2-16: what was taken and its cells")
	var snap := H.snapshot(p["state"], 3, true)
	t.eq([snap["next_hand"], snap["next_pct"], (snap["remaining"] as Array).size(), (snap["hands"] as Array).size(), snap["hands"][0]["pick"]],
		[2, 95, 2, 1, k], "L1-17: what is left, the next hand and its rate, every hand")
	var missing: Array = []
	for lang in ["zh", "en"]:
		for key in H.REASONS + ["rate", "rate_first", "rate_case", "insight"]:
			if not (H.TEXT[lang] as Dictionary).has(key):
				missing.append([lang, key])
	t.eq(missing, [], "every reason has its zh and en text")
	t.eq([H.rate_text(P.lock("E1", BATCH, entries, 1), 0, false), H.rate_text(p["state"], 3, true)], ["偷取 100%", "再偷 95%（踩点 3 份，有洞察：70% → 95%）"],
		"the page's rate line")


static func run_practice(t: TestCase) -> void:
	var pr := R.open()
	t.eq([R.fits("E1", pr.pool("E1")), R.fits("E2", pr.pool("E2"))], [true, true], "the sample seeds give the route's outcomes")
	pr.face("E1")
	pr.toggle_eye()
	var r := pr.steal()
	t.eq([r["ok"], pr.left, (r["res"]["offer"] as Array).size()], [true, 2, 2], "practice: the first steal pays 1 and shows two")
	pr.save()
	var k := String(r["res"]["offer"][1])
	pr.pick(k)
	var after := pr.to_dict()
	pr.load_saved()
	t.eq([H.open_hand(pr.cur()), pr.left], [1, 2], "load: back to picking")
	pr.pick(k)
	var again := pr.to_dict()
	after.erase("log")
	again.erase("log")
	t.eq(again, after, "the same pick after loading: the same state")
	t.eq([pr.leave()["res"]["pay"], pr.left], [1, 1], "slipping away after a theft pays 1")
	pr.face("E1")
	t.eq([H.next_hand(pr.cur()), pr.steal()["res"]["pct"]], [2, 70], "facing E1 again: the second hand at 70%")
	var e := R.open()
	e.face("E3")
	t.eq([e.steal()["why"], e.left], [H.X_EMPTY, 3], "E3 has nothing to steal: nothing paid")
	# Codex pool-a1 #8: the win takes away only what was stolen; everything else of the original loot settles as usual
	var w := R.open()
	w.face("E1")
	var won := w.steal()
	var got := String(won["res"]["offer"][0])
	w.pick(got)
	w.drop_last()
	w.win()
	var want: Array = []
	for key in w.cur()["order"]:
		if String(key) != got:
			want.append(String(key))
	var keys: Array = []
	for row in w.won_loot:
		keys.append(String((row as Dictionary)["key"]))
	t.eq([keys, keys.size()], [want, 3], "won: the original loot less the stolen one (dropped or not), the bag that was never in the pool included")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261223)
	var r0 := randi()
	seed(20261223)
	var s := P.lock("E1", BATCH, _three(), 5)
	var keep: Dictionary = s.duplicate(true)
	var r := H.request(s, _q(s, 1, {"eye": true}))
	H.pick(r["state"], 1, String(r["res"]["offer"][0]))
	H.snapshot(s)
	var pr := R.open()
	pr.face("E2")
	pr.steal()
	t.eq(s, keep, "the state passed in is never changed")
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")

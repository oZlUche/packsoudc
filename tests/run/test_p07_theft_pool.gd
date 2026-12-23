## P07-L2-15 A1 the theft pool ([P07TheftPool]): what never enters (bullion, bags, tickets, commission items, one of a
## kind, personal items, protected, bonus chest), identity (same name different instance A / B, a stack, same shape
## different weight), drawing evenly per instance without putting back, the mark's hint matching the first steal's
## first item, 0 / 1 / 2 / 3 items, a fixed seed giving the same result again (also after a read-back), counts over
## many seeds, what L1-17 and L2-16 read, and that nothing outside is touched.
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const BATCH := "s1:R1:m1:E1:loot"
const SAMPLES := 3000
## a third of the samples, and the allowed miss (5% of all)
const THIRD := 1000
const SLACK := 150


static func _def(id: String) -> ItemDef:
	return load("res://data/items/%s.tres" % id) as ItemDef


static func _e(id: String, uid: int, extra: Dictionary = {}) -> Dictionary:
	return P.entry_of_def(_def(id), uid, BATCH, extra)


## A and B: two shortswords (same name, two instances); C: a small bag (never in the pool)
static func _abc() -> Array:
	return [_e("shortsword", 11), _e("shortsword", 12), _e("bag_small", 13)]


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_screen(t: TestCase) -> void:
	var entries: Array = [
		_e("shortsword", 1), _e("salve", 2),
		_e("gold_nugget", 3), _e("bag_small", 4), _e("ticket_standard", 5), _e("commission_letter", 6),
		_e("bengshan", 7), _e("bengshan_lesser", 8), _e("legion_phalera", 9), _e("forge_token", 10), _e("spyglass", 11),
		_e("salve", 12, {"guarded": true}), _e("salve", 13, {"src": P.SRC_CHEST}), _e("salve", 14, {"src": P.SRC_BOUNTY}),
	]
	var s := P.lock("E1", BATCH, entries, 7)
	t.eq(s["pool"], [P.key_of(BATCH, 1), P.key_of(BATCH, 2)], "only the two plain items enter the pool")
	var whys: Array = []
	for o in s["out"]:
		whys.append([int(P.entry(s, String(o["key"]))["uid"]), String(o["why"])])
	t.eq(whys, [[3, P.OUT_COIN], [4, P.OUT_BAG], [5, P.OUT_TICKET], [6, P.OUT_TASK], [7, P.OUT_UNIQUE], [8, P.OUT_UNIQUE],
		[9, P.OUT_OWN], [10, P.OUT_OWN], [11, P.OUT_OWN], [12, P.OUT_GUARDED], [13, P.OUT_CHEST], [14, P.OUT_CHEST]],
		"each kept-out item with the first reason that hits")
	# real instances: a player lock, an earth stone and a pinned item stay out; built with new(), so no uid is taken
	var locked := ItemInstance.new()
	locked.def = _def("salve")
	locked.uid = 21
	locked.set_locked(true)
	var pinned := ItemInstance.new()
	pinned.def = _def("shortsword")
	pinned.uid = 22
	pinned.set_pinned(true)
	var plain := ItemInstance.new()
	plain.def = _def("shortsword")
	plain.uid = 23
	var s2 := P.lock("E1", BATCH, [P.entry_of(locked, BATCH), P.entry_of(pinned, BATCH), P.entry_of(plain, BATCH)], 7)
	t.eq([s2["pool"], (s2["out"] as Array).map(func(o): return o["why"])], [[P.key_of(BATCH, 23)], [P.OUT_GUARDED, P.OUT_OWN]],
		"instances: player-locked is protected, pinned is personal, the plain one enters")
	t.eq(P.entry_of(plain, BATCH)["weight"], ItemWeight.of(_def("shortsword")), "an instance's weight is its own raw weight")


static func run_identity(t: TestCase) -> void:
	var s := P.lock("E1", BATCH, _abc(), 3)
	var a := P.key_of(BATCH, 11)
	var b := P.key_of(BATCH, 12)
	t.eq([s["pool"], a != b, P.entry(s, a)["id"] == P.entry(s, b)["id"]], [[a, b], true, true], "A and B: same name, two identities, both in; C stays out")
	# a seed whose first steal shows A first
	var sd := 0
	var abc := _abc()
	while P.draw(P.lock("E1", BATCH, abc, sd), 1, 1) != [a]:
		sd += 1
	s = P.lock("E1", BATCH, _abc(), sd)
	var hint := P.mark_preview(s, 1)
	t.eq(hint, {"tier": P.entry(s, a)["tier"], "why": P.X_OK}, "the mark hints at A's size")
	t.eq([P.draw(s, 1, 1), P.draw(s, 1, 2)[0], P.draw(s, 1, 1)], [[a], a, [a]], "the first steal's first item is A however many are shown and however often asked")
	s = P.see_mark(s)["state"]
	t.eq([P.see_mark(s)["res"], P.mark_preview(s, 1)["tier"]], [{"again": true}, hint["tier"]], "seeing the hint again changes nothing")
	var got := P.take(s, b, 1, 1)
	t.eq([got["ok"], got["state"]["pool"]], [true, [a]], "taking B leaves A in the pool")
	t.eq(P.take(got["state"], b, 2, 1)["why"], P.X_TAKEN, "B can't be taken twice")
	t.eq(P.take(got["state"], P.key_of(BATCH, 13), 2, 1)["why"], P.X_NOT_IN, "C can't be taken")
	t.eq(P.mark_preview(got["state"], 1)["why"], P.X_OK, "taking alone doesn't use the mark up (the hand counter does)")
	var after_hand: Dictionary = got["state"].duplicate(true)
	after_hand["hand"] = 1
	t.eq(P.mark_preview(after_hand, 1)["why"], P.X_USED, "after the first steal the mark gives nothing more")
	# a stack keeps its count; same shape, different weight keeps each weight
	var light := _e("salve", 31)
	var heavy := _e("salve", 32, {"weight_add": 2})
	var pile := _e("earth_crystal", 33, {"count": 5})
	var s3 := P.lock("E2", BATCH, [light, heavy, pile], 1)
	t.eq([light["cells"] == heavy["cells"], int(heavy["weight"]) - int(light["weight"])], [true, 2], "same shape, different weight")
	var r := P.take(s3, String(heavy["key"]), 1, 1)
	t.eq([r["res"]["cells"], r["res"]["weight"]], [heavy["cells"], heavy["weight"]], "taken: its own cells and weight")
	r = P.take(r["state"], String(pile["key"]), 2, 1)
	t.eq([r["res"]["count"], r["res"]["weight"]], [5, ItemWeight.of(_def("earth_crystal")) * 5], "a stack of 5: count and weight kept")
	t.eq(P.entry(P.lock("E3", "s1:R1:m1:E3:loot", [_e("salve", 31)], 1), "s1:R1:m1:E3:loot#31").is_empty(), true,
		"the same uid in another batch is another identity")


static func run_sizes(t: TestCase) -> void:
	for n in [0, 1, 2, 3]:
		var entries: Array = []
		for i in n:
			entries.append(_e("salve", 40 + i))
		var s := P.lock("E1", BATCH, entries, 5)
		var one := P.draw(s, 1, 1)
		var two := P.draw(s, 1, 2)
		var five := P.draw(s, 1, 5)
		var uniq := {}
		for k in five:
			uniq[k] = true
		t.eq([one.size(), two.size(), five.size(), uniq.size()], [mini(1, n), mini(2, n), n, n], "%d item(s): draws never repeat, never more than there are" % n)
	var empty := P.lock("E1", BATCH, [_e("bag_small", 50)], 5)
	var hidden := P.lock("E1", BATCH, [_e("salve", 51)], 5)
	var a := P.mark_preview(empty, 2)
	var b := P.mark_preview(hidden, 2, true)
	t.eq([a["why"], b["why"], a["tier"], b["tier"], P.text(a["why"]) == P.text(b["why"])], [P.X_UNSEEN, P.X_UNSEEN, "", "", true],
		"an empty pool and hidden enemy info read the same: nothing shown")
	t.eq(P.mark_preview(hidden, 0)["why"], P.X_NO_MARK, "no mark, no hint")
	t.eq([P.tier_of(1), P.tier_of(2), P.tier_of(3), P.tier_of(4), P.tier_of(9)], [P.TIER_ONE, P.TIER_SMALL, P.TIER_SMALL, P.TIER_BIG, P.TIER_BIG], "size tiers")


static func run_repeat(t: TestCase) -> void:
	var entries: Array = [_e("shortsword", 61), _e("salve", 62), _e("arrows", 63), _e("copper_ingot", 64), _e("bandage", 65)]
	var s := P.lock("E1", BATCH, entries, 424242)
	var first: Array = []
	for h in range(1, 6):
		first.append(P.draw(s, h, 2))
	var again: Array = []
	var back := P.read_back(s)
	for h in range(1, 6):
		again.append(P.draw(back, h, 2))
	t.eq([back, again], [s, first], "read back: the same state and the same draws")
	var shuffled := entries.duplicate()
	shuffled.reverse()
	var s2 := P.lock("E1", BATCH, shuffled, 424242)
	var flipped: Array = (s["order"] as Array).duplicate()
	flipped.reverse()
	t.eq([s2["pool"], P.draw(s2, 1, 2)], [s["pool"], first[0]], "the draw table is the batch's uid order, whatever order the copies come in")
	t.eq(s2["order"], flipped, "the batch order itself is kept as it came (QA-Action-Ledger pool-order: the win settles in it)")
	t.eq(P.draw(P.lock("E1", BATCH, entries, 424243), 1, 5) != P.draw(s, 1, 5) or P.draw(P.lock("E1", BATCH, entries, 424244), 1, 5) != P.draw(s, 1, 5),
		true, "another seed can give another order")
	var mid: Dictionary = P.take(s, String(first[0][0]), 1, 1)["state"]
	t.eq(P.draw(P.read_back(mid), 2, 2), P.draw(mid, 2, 2), "after a take: read back, the next steal draws the same")


## Counts over many seeds: per instance, not per name
static func run_weights(t: TestCase) -> void:
	var counts := {}
	var three: Array = [_e("shortsword", 11), _e("shortsword", 12), _e("salve", 13)]
	for sd in SAMPLES:
		var s := P.lock("E1", BATCH, three, sd)
		var k := String(P.draw(s, 1, 1)[0])
		counts[k] = int(counts.get(k, 0)) + 1
	var a := int(counts.get(P.key_of(BATCH, 11), 0))
	var b := int(counts.get(P.key_of(BATCH, 12), 0))
	var c := int(counts.get(P.key_of(BATCH, 13), 0))
	t.eq(a + b + c, SAMPLES, "every sample drew one")
	t.eq([absi(a - THIRD) < SLACK, absi(b - THIRD) < SLACK, absi(c - THIRD) < SLACK], [true, true, true],
		"each of three instances about a third (the salve is not half): %d / %d / %d" % [a, b, c])
	var twos := {}
	var same := 0
	for sd in SAMPLES:
		var s := P.lock("E1", BATCH, three, sd)
		var pair := P.draw(s, 1, 2)
		if pair[0] == pair[1]:
			same += 1
		var key := ",".join(PackedStringArray([String(pair[0]), String(pair[1])]))
		twos[key] = int(twos.get(key, 0)) + 1
	t.eq([same, twos.size()], [0, 6], "two shown: never the same one twice, all six ordered pairs happen")


static func run_handoff(t: TestCase) -> void:
	var s := P.lock("E1", BATCH, [_e("shortsword", 71), _e("salve", 72), _e("bag_small", 73), _e("copper_ingot", 74)], 9)
	var sword := P.key_of(BATCH, 71)
	var salve := P.key_of(BATCH, 72)
	s = P.take(s, sword, 1, 1)["state"]
	s = P.take(s, salve, 2, 2)["state"]
	var cs := int(P.entry(s, sword)["cells"])
	var cv := int(P.entry(s, salve)["cells"])
	t.eq([P.taken_cells(s, 1), P.taken_cells(s, 2), P.taken_cells(s)], [cs, cv, cs + cv], "L2-16: original cells per encounter, each item once")
	var d := P.drop(s, sword)
	t.eq([d["ok"], P.taken_cells(d["state"], 1), d["state"]["pool"]], [true, cs, [P.key_of(BATCH, 74)]], "dropped: not back in the pool, its cells still count")
	t.eq([P.drop(d["state"], sword)["why"], P.drop(s, P.key_of(BATCH, 74))["why"]], [P.X_DROPPED, P.X_NOT_TAKEN], "drop twice / drop what was never taken")
	t.eq(P.remaining(d["state"]).map(func(e): return e["key"]), [P.key_of(BATCH, 74)], "L1-17: what is left, in lock order")
	var missing: Array = []
	for lang in ["zh", "en"]:
		for key in P.REASONS + P.OUTS + [P.TIER_ONE, P.TIER_SMALL, P.TIER_BIG, "mark"]:
			if not (P.TEXT[lang] as Dictionary).has(key):
				missing.append([lang, key])
	t.eq(missing, [], "every reason, kept-out kind and size tier has zh and en text")


## QA-Action-Ledger pool-order: the win hands back the original batch in its own order minus what was taken; the draw
## table is uid order (ties by batch position) and doesn't depend on the batch order; a mixed batch with the same uid
## under two batches is held and both identities come back whole. Each as is and after a read-back
static func run_original_order(t: TestCase) -> void:
	var k14 := P.key_of(BATCH, 14)
	var k13 := P.key_of(BATCH, 13)
	var k12 := P.key_of(BATCH, 12)
	var k11 := P.key_of(BATCH, 11)
	var keys := func(rows: Array) -> Array: return rows.map(func(e): return e["key"])
	for how in ["as is", "read back"]:
		var s := P.lock("E1", BATCH, [_e("shortsword", 14), _e("salve", 12), _e("shortsword", 11)], 5)
		if how == "read back":
			s = P.read_back(s)
		t.eq([keys.call(P.settle(s)), s["pool"]], [[k14, k12, k11], [k11, k12, k14]], "%s: batch 14, 12, 11 settles in that order; draw table by uid" % how)
		var got := P.take(s, k11, 1, 1)
		var after: Dictionary = got["state"] if how == "as is" else P.read_back(got["state"])
		t.eq([got["ok"], keys.call(P.settle(after)), keys.call(P.remaining(after))], [true, [k14, k12], [k14, k12]],
			"%s: 11 taken -> the win gives 14, 12 (not 12, 14); what is left keeps the batch order" % how)
		# an item kept out of the pool keeps its place in the batch
		var s2 := P.lock("E1", BATCH, [_e("shortsword", 14), _e("bag_small", 13), _e("salve", 12), _e("shortsword", 11)], 5)
		s2 = P.take(s2, k11, 1, 1)["state"]
		if how == "read back":
			s2 = P.read_back(s2)
		t.eq(keys.call(P.settle(s2)), [k14, k13, k12], "%s: 14, bag 13, 12 after 11 is taken" % how)
		# the draw doesn't depend on the order the batch came in
		var same := true
		for sd in 20:
			var up := P.lock("E1", BATCH, [_e("shortsword", 11), _e("salve", 12), _e("shortsword", 14)], sd)
			var down := P.lock("E1", BATCH, [_e("shortsword", 14), _e("salve", 12), _e("shortsword", 11)], sd)
			if how == "read back":
				down = P.read_back(down)
			same = same and up["pool"] == down["pool"] and P.draw(up, 1, 3) == P.draw(down, 1, 3) and P.draw(up, 2, 2) == P.draw(down, 2, 2)
		t.check(same, "%s: 20 seeds, the same draws whichever order the batch came in" % how)
		# mixed batch: A#11 in this batch, B#11 from another batch -> held, nothing to steal, the original loot comes back whole
		var other := "s1:R1:m1:E9:loot"
		var a := _e("shortsword", 11)
		var b := P.entry_of_def(_def("salve"), 11, other)
		for pair in [[a, b], [b, a]]:
			var m := P.lock("E1", BATCH, pair, 5)
			if how == "read back":
				m = P.read_back(m)
			var want: Array = [String((pair[0] as Dictionary)["key"]), String((pair[1] as Dictionary)["key"])]
			var ids: Array = P.settle(m).map(func(e): return e["id"])
			t.eq([P.held(m), m["pool"], keys.call(P.settle(m)), ids], [true, [], want, [(pair[0] as Dictionary)["id"], (pair[1] as Dictionary)["id"]]],
				"%s: mixed batch with uid 11 twice is held; the win gives both, each its own item, in batch order %s" % [how, want])
			t.eq(P.take(m, String(a["key"]), 1, 1)["why"], P.X_NOT_IN, "%s: nothing can be taken from a held batch" % how)


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261221)
	var r0 := randi()
	seed(20261221)
	var entries := _abc()
	var keep_entries := entries.duplicate(true)
	var s := P.lock("E1", BATCH, entries, 11)
	var keep: Dictionary = s.duplicate(true)
	P.draw(s, 1, 2)
	P.mark_preview(s, 2)
	P.see_mark(s)
	P.take(s, P.key_of(BATCH, 11), 1, 1)
	P.drop(P.take(s, P.key_of(BATCH, 11), 1, 1)["state"], P.key_of(BATCH, 11))
	t.eq([s, entries], [keep, keep_entries], "the state and the copies passed in are never changed")
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")

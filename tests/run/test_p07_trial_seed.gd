## P07-T13 eat two, keep three (core): the start (pieces, sources, 9 shield); both orders met with 06P2; without the
## card 9 → 6 → 3; the gift pear in second place: 9 shield but one seed; the pumpkin refused raw; the same piece twice;
## pick / cancel / confirm; undo, retry, card switch; a third kind after two seeds keeps no seed (by the kinds list);
## three black beans count once; a new chapter drops the old kinds and seeds; the real fight's shield; hints; the
## global stream and item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_seed.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")

## The pieces of the start: 1 black bean (own), 2 honey pomelo (own), 3 mountain pear (gift); n4: 4 big pumpkin,
## 5 red berry cluster, 6 mountain pear (by hand)
const GIFT_PEAR := 3
const PUMPKIN := 4
const BERRY := 5
const PEAR := 6


static func _eat(t: Dictionary, uids: Array) -> Dictionary:
	for u in uids:
		var r := T.eat(t, int(u))
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


static func run_start(t) -> void:
	var p := T.base_copy(true)
	var rows: Array = T.rows(p).map(func(r): return [int(r["uid"]), String(r["id"]), String(r["src"]), bool(r["counts"])])
	t.eq(rows, [[1, "black_bean", "own", false], [2, "honey_pomelo", "own", false], [3, "mountain_pear", "gift", false],
		[4, "big_pumpkin", "natural", true], [5, "red_berry_cluster", "natural", true], [6, "mountain_pear", "natural", true]], "the start: pieces, sources, what counts")
	var r := T.result(T.fresh())
	t.eq([r["state"], r["shield"], r["pool"], r["kinds"]], [T.ST_NONE, 9, 9, ["big_pumpkin", "red_berry_cluster", "mountain_pear"]], "three kinds, 9 shield, the real fight gives 9")


static func run_card_rows(t) -> void:
	for order in [[BERRY, PEAR], [PEAR, BERRY]]:
		var g := _eat(T.fresh(), order)
		var r := T.result(g["trial"])
		t.eq([r["state"], (r["seeds"] as Array).size(), r["pool"], r["pumpkin"], r["paths"]["card"]], [T.ST_MET, 2, 9, true, [9, 9, 9]], "06P2, order %s: met" % str(order))
		t.eq(r["paths"]["plain"], [9, 6, 3], "the same acts without the card: 9 → 6 → 3")
	var plain := T.result(_eat(T.fresh(false), [BERRY, PEAR])["trial"])
	t.eq([plain["state"], plain["gaps"], plain["pool"], plain["seeds"]], [T.ST_NOT_YET, [T.G_SEEDS, T.G_SHIELD], 3, []], "no card: seeds missing, 3 shield")
	var gift := T.result(_eat(T.fresh(), [BERRY, GIFT_PEAR])["trial"])
	t.eq([gift["state"], gift["gaps"], gift["pool"], gift["seeds"]], [T.ST_NOT_YET, [T.G_TWO, T.G_SEEDS], 9, ["red_berry_cluster"]], "gift pear second: 9 shield, one seed only")
	var p := T.copy_of(_eat(T.fresh(), [BERRY, GIFT_PEAR])["trial"])
	t.eq([bool(p.piece(GIFT_PEAR)["held"]), bool(p.piece(PEAR)["held"])], [false, true], "the gift pear is gone, the pear found by hand is still carried")


static func run_refusals(t) -> void:
	var r := T.eat(T.fresh(), PUMPKIN)
	t.eq([r["ok"], r["why"]], [false, R.X_NOT_EDIBLE], "the pumpkin cannot be eaten raw")
	var g := _eat(T.fresh(), [BERRY])
	var again := T.eat(g["trial"], BERRY)
	t.eq([again["ok"], again["why"], (again["trial"]["acts"] as Array).size()], [false, R.X_GONE, 1], "the same piece twice: refused, nothing spent")
	var before: Dictionary = g["trial"].duplicate(true)
	T.eat(g["trial"], PUMPKIN)
	t.eq(g["trial"], before, "a refusal changes nothing")
	t.eq(String(T.confirm(T.fresh())["why"]), T.W_NO_PICK, "confirm with nothing picked")
	t.eq(String(T.cancel(T.fresh())["why"]), T.W_NO_PICK, "cancel with nothing picked")


static func run_pick(t) -> void:
	var pk := T.pick(T.fresh(), GIFT_PEAR)
	var pv: Dictionary = pk["res"]
	t.eq([pv["why"], pv["src"], pv["counted"], pv["from"], pv["to"], pv["seeds_after"]], ["", "gift", false, 9, 9, []], "preview of the gift pear: 9 stays, no seed")
	t.eq((pk["trial"]["acts"] as Array).size(), 0, "a pick changes nothing")
	var pv2: Dictionary = T.pick(T.fresh(), PEAR)["res"]
	t.eq([pv2["counted"], pv2["to"], pv2["seeds_after"]], [true, 9, ["mountain_pear"]], "preview of the hand-found pear: a seed")
	var c := T.cancel(pk["trial"])
	t.eq([int(c["trial"]["pick"]), (c["trial"]["acts"] as Array).size()], [0, 0], "cancel: nothing eaten")
	var done := T.confirm(T.pick(T.fresh(), PEAR)["trial"])
	t.eq([done["ok"], int(done["trial"]["pick"]), done["trial"]["acts"]], [true, 0, [["eat", PEAR]]], "confirm eats it")
	t.eq(T.pick(T.fresh(), PUMPKIN)["res"]["why"], R.X_NOT_EDIBLE, "the pumpkin's preview says why")


static func run_undo_switch(t) -> void:
	var g := _eat(T.fresh(), [BERRY, PEAR])
	var u := T.undo(g["trial"])
	t.eq([(u["trial"]["acts"] as Array).size(), u["res"]["seeds"]], [1, ["red_berry_cluster"]], "undo: one eaten, one seed")
	var sw := T.switch_card(g["trial"])
	t.eq([sw["res"]["state"], sw["res"]["pool"], sw["res"]["seeds"]], [T.ST_NOT_YET, 3, []], "switch to no card: the same acts, 3 shield")
	var back := T.switch_card(sw["trial"])
	t.eq([back["res"]["state"], back["res"]["pool"]], [T.ST_MET, 9], "switch back: met again")
	var rt := T.retry(g["trial"])
	t.eq([(rt["trial"]["acts"] as Array).size(), rt["res"]["state"], rt["res"]["pool"]], [0, T.ST_NONE, 9], "retry: the same start")
	t.eq(String(T.undo(rt["trial"])["why"]), T.W_NO_ACT, "nothing to undo")
	t.eq(T.result(_eat(T.fresh(), [BERRY, PEAR])["trial"]), T.result(_eat(T.fresh(), [BERRY, PEAR])["trial"]), "the replay is stable")


static func run_boundaries(t) -> void:
	# n3 after two seeds: the honeydew eaten keeps no third seed
	var g := _eat(T.fresh(), [BERRY, PEAR])
	var s3 := T.search(g["trial"], "n3")
	t.eq(s3["ok"], true, "search n3")
	var p := T.copy_of(s3["trial"])
	var dew := -1
	for row in T.rows(p):
		if String(row["id"]) == "honeydew":
			dew = int(row["uid"])
	var after := T.eat(s3["trial"], dew)
	t.eq([after["ok"], after["res"]["seeds"]], [true, ["red_berry_cluster", "mountain_pear"]], "the honeydew keeps no third seed (by the kinds list)")
	var ate: Array = after["res"]["eaten"]
	t.eq([bool(ate[2]["counted"]), bool(ate[2]["kept"])], [true, false], "it counted when eaten, but no seed")
	# n2: three black beans are one kind
	var s2 := T.search(T.fresh(), "n2")
	var kinds: Array = s2["res"]["kinds"]
	t.eq([kinds.count("black_bean"), (s2["res"]["kinds"] as Array).size(), s2["res"]["shield"]], [1, 4, 12], "three black beans count as one kind")
	var beans: Array = T.snapshot(s2["trial"])["kinds"].filter(func(k): return k["id"] == "black_bean")
	t.eq((beans[0]["uids"] as Array).size(), 3, "the kind row names all three beans")
	t.eq(String(T.search(T.fresh(), "o1")["why"]), T.W_NOT_MORE, "only the boundary points")
	t.eq(String(T.search(s2["trial"], "n2")["why"]), "searched", "a point searched twice: the real reason")
	# a new chapter: the old kinds and seeds give nothing
	var ch := T.end_chapter(g["trial"])
	t.eq([ch["ok"], ch["res"]["chapter"], ch["res"]["seeds"], ch["res"]["kinds"], ch["res"]["pool"]], [true, 2, [], [], 0], "next chapter: old kinds and seeds give nothing")


static func run_hints(t) -> void:
	var g := _eat(T.fresh(), [BERRY, GIFT_PEAR])
	var h := T.hint(g["trial"])
	t.eq((h["res"] as Array).map(func(x): return x["key"]), ["h_two", "h_seeds"], "first hint: what is missing")
	var h2 := T.hint(h["trial"])
	var keys: Array = (h2["res"] as Array).map(func(x): return x["key"])
	t.eq(keys, ["h_two", "h_seeds", "h_pear", "h_pear", "h_order"], "second hint: the two pears and the order")
	var pears: Array = (h2["res"] as Array).filter(func(x): return x["key"] == "h_pear").map(func(x): return [x["args"][0], x["args"][1], x["args"][3]])
	t.eq(pears, [[GIFT_PEAR, "gift", false], [PEAR, "natural", true]], "gift pear eaten, hand-found pear still carried")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	t.eq(h2["trial"]["acts"], g["trial"]["acts"], "hints pick nothing")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	T.result(_eat(T.fresh(), [BERRY, PEAR])["trial"])
	T.result(T.search(T.fresh(), "n2")["trial"])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")

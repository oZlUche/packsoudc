## P07-L2-09 A2 "the order of the blows" ([P07MarcusFormation], [P07MarcusFormationEffect],
## [P07MarcusFormationPractice], [P07MarcusFormationCards]): 02P1 dress ranks (two different weapons' autonomous hits
## in a row give 3 stamina back and clear the pair, four times at most; one weapon twice only waits), 02P3 change
## formation (a successful autonomous payment by another weapon than the last: the first only noted, then 2 back, three
## times at most), 02S3 stagger (one weapon's first fire 0.5 or 1 s later; its first autonomous payment comes back, 4 at
## most, never more than was paid), 02S4 relay (A then B as the first two autonomous hits: +8 on the second; A, A, B
## misses). Each against: stamina full, stamina short, an extra action, a counter, two weapons ready at once, a change
## of gear after the picks, a stopped hit, the 5 s / 6 s edges, pressing the same key twice, the state read back; the
## eight ids three ways; the five slots in two trips; the practice leaving the uid counter, the random stream and user://
## alone. What came back (want / got) and what really changed (fires, stamina, damage) are kept apart.
extends RefCounted

const F := preload("res://core/run/faith/p07_marcus_formation.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")
const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
const K := preload("res://core/run/faith/p07_marcus_formation_cards.gd")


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


## [t, key] of the lines with [param act] (key = the line's uid as a layout key)
static func acts(out: Dictionary, act: String, by: String = "uid") -> Array:
	var names := {}
	for k in out["keys"]:
		names[int(out["keys"][k])] = String(k)
	var res: Array = []
	for l in P.lines(out, act):
		res.append([int(l["t"]), String(names.get(int(l.get(by, 0)), "?"))])
	return res


## Field [param f] of every line with [param act]
static func field(out: Dictionary, act: String, f: String) -> Array:
	var res: Array = []
	for l in P.lines(out, act):
		res.append(l.get(f))
	return res


## The fires of [param key] ([t, kind, paid])
static func fires_of(out: Dictionary, key: String) -> Array:
	var res: Array = []
	for x in out["fires"]:
		if String((x as Array)[1]) == key:
			res.append([int(x[0]), String(x[2]), int(x[3])])
	return res


static func run_pair(t: TestCase) -> void:
	var st := {}
	var a := F.pair_step(st, 1)
	var b := F.pair_step(st, 1)
	var c := F.pair_step(st, 2)
	t.eq([a["pair"], b["pair"], b["waited"], c["pair"], c["with"], st["wait"], st["n"]], [false, false, true, true, 1, 0, 1],
		"pure: the same weapon twice only waits; the other one makes the pair and clears it")
	for i in 3:
		F.pair_step(st, 1)
		F.pair_step(st, 2)
	t.eq([st["n"], F.pair_step(st, 1)["pair"], F.pair_step(st, 2)["pair"]], [4, false, false], "pure: four pairs at most")
	var one := P.play("a2_pair", 1)
	t.eq(acts(one, E.A_PAIR), [[fx(1.0), "sword"], [fx(2.0), "sword"], [fx(3.0), "sword"], [fx(4.0), "sword"]],
		"fight 1: axe 0.9 + sword 1.0, 1.8 + 2.0, 2.7 + 3.0, 3.6 + 4.0 are four pairs; 4.5 + 5.0 is not counted")
	t.eq([field(one, E.A_PAIR, "want"), field(one, E.A_PAIR, "got")], [[fx(3), fx(3), fx(3), fx(3)], [fx(3), fx(3), fx(3), fx(3)]],
		"each pair: 3 due, 3 came (the sword's payment left room)")
	t.eq(int(P.line(one, E.A_END)["pairs"]), 4, "the fight's end says four pairs")
	var five := P.play("a2_pair", 5)
	t.eq(field(five, E.A_PAIR, "t"), [9523, 19046, 28569, 38092], "fight 5 (silver: faster): four pairs again, counted from 0 in this fight")
	var wait := P.play("a2_pair_wait", 1)
	t.eq(acts(wait, E.A_PAIR), [[fx(2.0), "sword"], [fx(4.0), "sword"], [fx(6.0), "sword"], [fx(8.0), "sword"]],
		"sword every 2 s (borrowed cooldown): the axe at 0.9 and 1.8 waits, the sword at 2.0 makes the pair (the axe's second hit is not a pair)")


static func run_full(t: TestCase) -> void:
	var r := P.effect_of("a2_pair_full", 1)
	t.eq([r["want"], r["got"]], [fx(12), fx(1.6)], "stamina nearly full (constructed cost 0.4 a fire): 12 due, 1.6 came (0.4 a pair)")
	t.eq(field(r["with"], E.A_PAIR, "got"), [fx(0.4), fx(0.4), fx(0.4), fx(0.4)], "each pair: only what the last payment left fits under the cap")
	t.eq(r["fires"][0], r["fires"][1], "full stamina: the card changes no fire")
	t.eq(r["stamina"][0] - r["stamina"][1], 0, "and the stamina at the end is the same (the regen would have filled it anyway)")
	var plain := P.effect_of("a2_pair", 1)
	t.eq([plain["got"], plain["fires"][0] - plain["fires"][1]], [fx(12), 0], "real costs at fight 1: all 12 came, no extra fire (10 a second regen covers both weapons)")


static func run_swap(t: TestCase) -> void:
	var st := {}
	var first := F.swap_step(st, 1)
	var same := F.swap_step(st, 1)
	var other := F.swap_step(st, 2)
	t.eq([first["first"], same["same"], same["back"], other["back"], st["n"]], [true, true, false, true, 1], "pure: the first payer is only noted; the same one again gives nothing; another gives back")
	F.swap_step(st, 1)
	F.swap_step(st, 2)
	t.eq([st["n"], F.swap_step(st, 1)["back"]], [3, false], "pure: three times at most")
	var one := P.play("a2_swap", 1)
	t.eq(acts(one, E.A_SWAP_NOTE), [[fx(0.9), "axe"]], "fight 1: the axe's payment at 0.9 is only noted")
	t.eq(acts(one, E.A_SWAP), [[fx(1.0), "sword"], [fx(1.8), "axe"], [fx(2.0), "sword"]], "then sword, axe, sword: 2 back each, three times")
	t.eq([field(one, E.A_SWAP, "paid"), field(one, E.A_SWAP, "got")], [[fx(4.0), fx(3.2), fx(4.0)], [fx(2), fx(2), fx(2)]],
		"the payments are Marcus's real ones (sword 5 x 0.8 = 4, axe 4 x 0.8 = 3.2: his drill stays)")
	var five := P.play("a2_swap", 5)
	t.eq(field(five, E.A_SWAP, "paid"), [fx(3.75), fx(3.0), fx(3.75)], "fight 5: the silver phalera takes 5% more off (sword 3.75, axe 3)")
	var same_run := P.play("a2_swap_same", 1)
	t.eq(acts(same_run, E.A_SWAP), [[fx(2.0), "sword"], [fx(2.7), "axe"], [fx(4.0), "sword"]],
		"the axe paying at 0.9 and 1.8 in a row: the second gives nothing; sword 2.0, axe 2.7, sword 4.0 give back")


static func run_short(t: TestCase) -> void:
	var r := P.effect_of("a2_short", 1)
	var with_cards: Dictionary = r["with"]
	var without: Dictionary = r["without"]
	t.check((with_cards["skipped"] as Array).size() > 0 and String(with_cards["skipped"][0][2]) == String(BattleStats.RES_STAMINA),
		"stamina short (constructed: 12 stamina, no regen): fires are missed for stamina")
	t.eq(fires_of(without, "sword").size() + fires_of(without, "axe").size(), 3, "without the cards: 3 fires, then nothing")
	t.eq(r["fires"], [7, 3], "with 02P1 + 02P3: 7 fires (the stamina that came back paid for 4 more)")
	t.eq([r["want"], r["got"]], [fx(15), fx(15)], "15 due, 15 came (3 pairs x 3 + 3 changes x 2): nothing was lost to the cap")
	var skipped_at: Array = []
	for x in with_cards["skipped"]:
		skipped_at.append(int(x[0]))
	var paired: Array = field(with_cards, E.A_PAIR, "t")
	var swapped: Array = field(with_cards, E.A_SWAP, "t")
	var counted := false
	for at in skipped_at:
		if paired.has(at) or swapped.has(at):
			counted = true
	t.check(not counted, "a missed fire never counts: no pair and no change at a missed time")
	t.eq(paired, [fx(1.0), fx(2.0), fx(3.0)], "pairs only from hits that were paid and landed (the sword missing at 4.0 leaves the axe at 3.6 waiting)")


static func run_stagger(t: TestCase) -> void:
	var one := P.play("a2_stagger", 1)
	var plain := P.play("a2_stagger", 1, {"held": []})
	t.eq([P.line(one, E.A_STAGGER)["from"], P.line(one, E.A_STAGGER)["to"]], [fx(0.9), fx(1.4)], "the axe's first fire moves from 0.9 to 1.4 (0.5 s)")
	t.eq(fires_of(one, "axe").slice(0, 3), [[fx(1.4), "auto", fx(3.2)], [fx(2.3), "auto", fx(3.2)], [fx(3.2), "auto", fx(3.2)]], "only the first moves: then every 0.9 s from there")
	t.eq(fires_of(one, "sword").slice(0, 3), fires_of(plain, "sword").slice(0, 3), "the other weapon keeps its own times")
	var back := P.line(one, E.A_STAGGER_BACK)
	t.eq([back["paid"], back["want"], back["got"]], [fx(3.2), fx(3.2), fx(3.2)], "fight 1: the axe paid 3.2, 3.2 comes back (4 at most, never more than paid)")
	var five := P.line(P.play("a2_stagger", 5), E.A_STAGGER_BACK)
	t.eq([five["paid"], five["want"]], [fx(3.0), fx(3.0)], "fight 5: the axe paid only 3, so 3 at most")
	var late := P.play("a2_stagger_late", 1)
	t.eq([P.line(late, E.A_STAGGER)["to"], P.line(late, E.A_STAGGER_BACK)["want"]], [fx(2.0), fx(4.0)], "the sword 1 s later (2.0): it paid 4, so the full 4")
	t.eq(P.line(P.play("a2_stagger_late", 5), E.A_STAGGER_BACK)["want"], fx(3.75), "fight 5: the sword paid 3.75 (silver), 3.75 comes back")
	t.eq(P.lines(one, E.A_STAGGER_BACK).size(), 1, "only the first payment")


static func run_relay(t: TestCase) -> void:
	var hit := P.play("a2_relay", 1)
	var relay := P.line(hit, E.A_RELAY)
	t.eq([relay["t"], relay["add"], relay["raw_before"], relay["raw_after"]], [fx(1.0), fx(8), fx(8), fx(16)], "axe (0.9) then sword (1.0): the sword's hit +8")
	t.eq(P.lines(hit, E.A_RELAY).size(), 1, "once a fight")
	var miss := P.play("a2_relay_miss", 1)
	t.eq([P.lines(miss, E.A_RELAY).size(), acts(miss, E.A_RELAY_MISS, "t").size()], [0, 1], "sword then axe picked, axe first: no bonus, a miss line")
	var aab := P.play("a2_relay_aab", 1)
	var aab_miss := P.line(aab, E.A_RELAY_MISS)
	t.eq([P.lines(aab, E.A_RELAY).size(), aab_miss["t"], (aab_miss["seen"] as Array).size()], [0, fx(1.8), 2],
		"the sword 1 s later: axe 0.9, axe 1.8, sword 2.0: A, A, B misses (decided at the second hit)")
	var keys: Dictionary = aab["keys"]
	t.eq(aab_miss["seen"], [int(keys["axe"]), int(keys["axe"])], "the two counted hits were both the axe")
	var flip := P.play("a2_relay_flip", 1)
	t.eq([P.line(flip, E.A_RELAY)["t"], P.line(flip, E.A_RELAY)["add"]], [fx(1.4), fx(8)], "the axe 0.5 s later turns the order: sword 1.0 then axe 1.4, +8 on the axe")
	t.eq(P.line(P.play("a2_relay", 5), E.A_RELAY)["raw_before"], fx(8.4), "fight 5: +8 onto the silver sword's 8.4")


static func run_twin(t: TestCase) -> void:
	var out := P.play("a2_twin", 1)
	var keys: Dictionary = out["keys"]
	t.eq(out["fires"].slice(0, 2), [[fx(1.0), "sword", "auto", fx(4.0)], [fx(1.0), "sword2", "auto", fx(4.0)]],
		"two short swords ready at 1.0: both fire at once, in the engine's own order (the left one first)")
	t.eq([P.line(out, E.A_SWAP_NOTE)["uid"], P.line(out, E.A_SWAP)["uid"], P.line(out, E.A_SWAP)["t"]], [int(keys["sword"]), int(keys["sword2"]), fx(1.0)],
		"02P3: the left one is noted, the right one at the same time is a change (2 back)")
	t.eq([P.line(out, E.A_PAIR)["t"], P.line(out, E.A_PAIR)["uid"]], [fx(1.0), int(keys["sword2"])], "02P1: two different swords at the same time are a pair")
	t.eq([P.line(out, E.A_RELAY)["uid"], P.line(out, E.A_RELAY)["t"]], [int(keys["sword2"]), fx(1.0)], "02S4 left then right: +8 on the right one at 1.0")
	t.eq(int(P.line(out, E.A_END)["swaps"]), 3, "three changes by 2.0 and none after")


static func run_extra(t: TestCase) -> void:
	var out := P.play("a2_extra", 1)
	t.eq(fires_of(out, "sword")[0], [fx(0.5), String(RuleEngine.KIND_EXTRA), 0], "stand-in extra action: the sword fires at 0.5, free, as an extra action")
	var first_hit: Dictionary = P.hits_of(out, "sword")[0]
	t.eq([first_hit["t"], first_hit["relay"], first_hit["step"], first_hit["cover"]], [fx(0.5), 0, 0, 0], "the extra hit takes no card bonus")
	t.eq([P.line(out, E.A_RELAY)["t"], P.line(out, E.A_SWAP_NOTE)["t"], P.line(out, E.A_PAIR)["t"]], [fx(1.0), fx(0.9), fx(1.0)],
		"not counted anywhere: 02S4 starts at the axe (0.9), 02P3 notes the axe, the first pair is at 1.0")
	t.eq(field(out, E.A_PAIR, "t"), field(P.play("a2_pair", 1), E.A_PAIR, "t"), "the pairs are the same as without the extra action")


static func run_counter(t: TestCase) -> void:
	var out := P.play("a2_counter", 1)
	var chain: Array = []
	for x in fires_of(out, "axe"):
		if String(x[1]) != String(RuleEngine.KIND_AUTO) and int(x[0]) <= fx(6.0):
			chain.append([x[0], x[1]])
	t.eq(chain, [[fx(2.5), String(RuleEngine.KIND_CHAIN)], [fx(5.0), String(RuleEngine.KIND_CHAIN)]], "stand-in counter: the axe hits back at 2.5 and 5.0 in the first 6 s (chained, free)")
	var same := P.play("a2_short", 1, {"stamina": 130.0, "regen": 10.0})
	t.eq([field(out, E.A_PAIR, "t"), field(out, E.A_SWAP, "t")], [field(same, E.A_PAIR, "t"), field(same, E.A_SWAP, "t")],
		"the counters change no pair and no change (the same times as without them)")


static func run_cancel(t: TestCase) -> void:
	var out := P.play("a2_cancel", 1)
	var keys: Dictionary = out["keys"]
	var first: Dictionary = out["hits"][0]
	t.eq([first["key"], first["cancelled"], first["undo"], first["amount"]], ["axe", true, true, 0], "the axe's 0.9 hit is stopped whole by the foe (stand-in): its +5 is taken back")
	t.eq(acts(out, E.A_STEP), [[fx(0.9), "axe"], [fx(1.0), "sword"], [fx(1.8), "axe"]], "02S1: the axe's +5 comes again on its first hit that lands (1.8)")
	t.eq(P.line(out, E.A_RELAY_MISS)["seen"], [int(keys["sword"]), int(keys["axe"])], "02S4: the stopped hit is not one of the first two; sword, axe misses the axe-then-sword order")
	t.eq(P.line(out, E.A_PAIR)["t"], fx(1.8), "02P1: the first pair is sword 1.0 + axe 1.8")


static func run_gear(t: TestCase) -> void:
	var out := P.play("a2_gear", 1)
	t.eq(out["dropped"], ["axe"], "the axe is taken off after the picks were made")
	var closed: Array = []
	for l in P.lines(out, E.A_CLOSED):
		closed.append([String(l["card"]), String(l["why"])])
	t.eq(closed, [["02S1", "none"], ["02S4", "none"], ["02S3", "none"]], "at the fight's start all three picks naming it are closed")
	t.eq([P.lines(out, E.A_STEP).size(), P.lines(out, E.A_RELAY).size(), P.lines(out, E.A_STAGGER).size(), P.lines(out, E.A_RELAY_MISS).size()], [0, 0, 0, 0],
		"no bonus and no move at all from a closed card")
	var moved := P.play("a2_relay", 5, {"held": ["02S1", "02S4"], "s1": ["sword", "axe"], "moves": {"axe": [Vector2i(5, 0), 0]}})
	t.eq([String(moved["plan"]["s1_why"]), (moved["plan"]["s1"] as Array).size(), P.line(moved, E.A_RELAY)["add"]], [String(F.W_NOT_NEXT), 0, fx(8)],
		"fight 5 with the axe moved away: 02S1 (next to the phalera) is closed, 02S4 (any two weapons) still plays")
	t.eq(int(P.line(P.play("a2_pair", 5), E.A_OPEN)["t"]), 0, "every fight opens on its own (nothing is carried from fight 1 to fight 5)")


static func run_edges(t: TestCase) -> void:
	var one := P.play("a2_edges", 1)
	var blocks := {}
	for h in one["taken"]:
		blocks[int(h["t"])] = int(h["block"])
	t.eq([blocks[fx(4.9)], blocks[fx(5.0)]], [fx(11), fx(9)], "02P2: a hit at 4.9 meets block 9 + 2; at 5.0 the plain 9")
	var covered := {}
	for h in one["hits"]:
		covered[int(h["t"])] = int(h["cover"])
	t.eq([covered[fx(5.4)], covered[fx(6.0)]], [fx(0.6), 0], "02P4: the axe at 5.4 gets +10% of 6; the sword at exactly 6.0 nothing")
	var five := P.play("a2_edges", 5)
	var last := {}
	for h in five["hits"]:
		if int(h["cover"]) > 0:
			last = h
	t.eq([last["t"], last["cover"]], [59997, fx(0.6)], "fight 5: the axe's hit at 5.9997 s (faster weapons) is still under 6 s")
	t.eq(P.line(five, E.A_GUARD_OFF)["at"], fx(5.0), "the block bonus goes at 5.0")


static func run_repeat(t: TestCase) -> void:
	var a := P.play("a2_twin", 1)
	var b := P.play("a2_twin", 1)
	t.eq([a["sig"], a["lines"].size()], [b["sig"], b["lines"].size()], "the same fight played twice: the same fight, the same lines (nothing adds up)")
	var st := P.state_of("a2_relay_flip", 5)
	var text := P.state_text(st)
	var back := P.state_from(JSON.parse_string(text) as Dictionary)
	t.eq(back, st, "the window's state read back from its text is the same state")
	var x := P.play(String(back["scene"]), int(back["fight"]), P.tune_of(back))
	var y := P.play("a2_relay_flip", 5)
	t.eq(x["sig"], y["sig"], "and plays the same fight")
	var bad := P.state_from({"scene": "nope", "layout": "x", "fight": 3.0, "held": ["02P1", "02P1", "99X"], "s3_sec": 0.7})
	t.eq([bad["scene"], bad["layout"], bad["fight"], bad["held"], bad.has("s3_sec")], ["a1_line", "line", 1, ["02P1"], false],
		"bad values read back are dropped (unknown scene, layout, fight, duplicate or unknown card, a delay that is not 0.5 / 1)")
	var cleared := P.tune_of(P.state_from({"scene": "a2_relay", "s4": []}))
	t.eq(P.play("a2_relay", 1, cleared)["plan"].has("s4_why"), false, "a pick cleared in the state stays cleared (the scene's own pick does not come back)")


static func run_cards(t: TestCase) -> void:
	var picks: Array = []
	t.eq([K.take(picks, K.ALL[0], false), K.offer(picks, false).size()], [K.T_NOT_FAITHLESS, 0], "a god chosen: none of the eight; the slots keep their original path")
	t.eq(K.offer(picks).size(), 9, "the first slot: the eight and the generic")
	t.eq(K.take(picks, "02P2"), K.T_OK, "6: 02P2")
	t.eq(K.take(picks, "02P2"), K.T_TAKEN, "the same card twice: no")
	t.eq(K.take(picks, K.GENERIC), K.T_OK, "12: generic")
	t.eq(K.take(picks, K.GENERIC), K.T_OK, "18: generic again")
	t.eq(K.take(picks, "02X9"), K.T_UNKNOWN, "not one of the eight")
	t.eq(K.take(picks, "02S4"), K.T_OK, "24: 02S4")
	t.eq(K.take(picks, "02S1"), K.T_OK, "30: 02S1")
	t.eq([K.take(picks, "02P1"), K.next_slot(picks), K.offer(picks).size()], [K.T_NO_SLOT, -1, 0], "five slots spent")
	t.eq(picks.map(func(r: Dictionary) -> int: return int(r["slot"])), [6, 12, 18, 24, 30], "the five normal qual slots in order")
	var covered: Array = []
	for key in K.TRIP_ORDER_KEYS:
		var trip := K.trip(key)
		t.eq(trip.size(), 5, "trip %s: five slots" % key)
		for c in K.held_of(trip):
			if not covered.has(c):
				covered.append(c)
	covered.sort()
	t.eq(covered, K.ALL, "two trips cover all eight")
	for c in K.ALL:
		t.eq(K.held_of(K.picks_for([c])), [c], "%s taken alone" % c)
		var out := P.play("a2_pair", 1, {"held": [c]})
		t.eq(String(P.line(out, E.A_OPEN).get("act", "")), "open", "%s alone opens in a fight" % c)


static func run_eight(t: TestCase) -> void:
	for c in F.CARDS:
		var r := P.three_way(c)
		t.check(bool(r["held_same"]), "%s held but not used (%s): the same fight as no card" % [c, r["held_layout"]])
		t.check(bool(r["used_differs"]), "%s used (%s): the fight changes" % [c, r["used_layout"]])
	var ids := P.eight_ids()
	t.eq([(ids["tested"] as Array).size(), ids["diff"]], [8, []], "eight expected, eight tested: the difference is empty")


static func run_old(t: TestCase) -> void:
	t.eq(E.rule_for({"held": []}), null, "no card held: no rule at all (the old path)")
	var plain := P.play("a2_pair", 1, {"held": []})
	t.eq([fires_of(plain, "sword")[0][2], fires_of(plain, "axe")[0][2]], [fx(4.0), fx(3.2)], "Marcus's drill stays: weapons pay a fifth less")
	t.eq(P.lines(plain, E.A_OPEN).size(), 0, "and the cards say nothing")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var next := ItemInstance._next_uid
	seed(20261216)
	var want := randi()
	seed(20261216)
	for s in P.A2_SCENES:
		P.play(s, 1)
	t.eq(randi(), want, "the practice does not touch the global random stream")
	t.eq(ItemInstance._next_uid, next, "the uid counter is put back")
	t.eq(_user_files(), files, "user:// is untouched")


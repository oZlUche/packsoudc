## P07-L2-10 A1 "is going light worth it" ([P07BrutusLoad], [P07BrutusLoadPractice]): 03P1's opening shield by whole
## numbers (the card's 49 / 50 / 79 / 80 / 99 / 100 at capacity 100, Brutus's real 64, no rounding up from a shown
## percent, no tier past 100%), half load, the game's own overweight extra time, the sample hard cap first, 03P2's
## count / store / cut / three a chapter, 03S1 and 03S2 with their fees and refusals (cancel, nothing to gain, too
## little gold), waiting in place, a portal, walking back, saving and reading back, the next chapter, the two sample
## routes with no card / held but not asked / used, and the practice leaving the uid counter, the global random
## stream and user:// alone.
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")

const LIGHT_KIT: Array[String] = ["log", "copper", "ore", "steel", "hide"]     # 28 of 64
const ROAD: Array = ["03P1", "03P2", "03S1", "03S2"]


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func move(base: int, weight: int, extra: Dictionary = {}) -> Dictionary:
	var m := {"kind": "step", "base": base, "weight": weight, "cap": 64, "gold": 10, "held": ROAD, "stored": 0,
		"cashed": 0}
	m.merge(extra, true)
	return m


## A light practice (28 of 64) holding the A1 cards
static func light_one(cards: Array = ROAD) -> P07BrutusLoadPractice:
	return P.open(cards, {"carry": LIGHT_KIT})


static func run_tiers(t: TestCase) -> void:
	var card := []
	for w in [49, 50, 79, 80, 99, 100, 130]:
		card.append(R.shield_of(w, 100))
	t.eq(card, [0, 8, 8, 16, 16, 24, 24], "capacity 100: 49 / 50 / 79 / 80 / 99 / 100 / 130 give 0 / 8 / 8 / 16 / 16 / 24 / 24")
	var real := []
	for w in [31, 32, 51, 52, 63, 64, 155]:
		real.append(R.shield_of(w, 64))
	t.eq(real, [0, 8, 8, 16, 16, 24, 24], "Brutus's 64: 32 is half, 52 the first past 80%, 64 full; overweight adds no tier")
	t.eq(roundi(51.0 * 100.0 / 64.0), 80, "51 of 64 shows as 80%...")
	t.eq(R.tier_of(51, 64), 1, "...but stays in the 50% tier: whole numbers, never the shown percent")
	t.eq([R.tier_floor(1, 64), R.tier_floor(2, 64), R.tier_floor(3, 64)], [32, 52, 64], "the least weight of each tier at 64")
	t.eq(R.shield_of(80, 0), 0, "no capacity: no shield")
	t.eq(M.brutus_cap(), 64, "Brutus's real capacity is read from the character data")


static func run_half(t: TestCase) -> void:
	t.eq([R.half_light(31, 64), R.half_light(32, 64)], [true, false], "below half load: 31 of 64 yes, 32 (exactly half) no")
	t.eq([R.half_light(49, 100), R.half_light(50, 100)], [true, false], "the same at 100")
	t.eq(M.weight_of(LIGHT_KIT), 28, "the light kit weighs 28")
	t.eq(M.weight_of(M.all_goods()), 167, "all the goods weigh 167 (real settled weights)")


static func run_extra(t: TestCase) -> void:
	t.eq([R.level_of(140, 64), R.level_of(141, 64)], [2, 3], "the game's rule: 141 of 64 is past 2.2x")
	t.eq([R.travel_mult(140, 64), R.travel_mult(141, 64)], [1, 2], "only the last level doubles a move")
	t.eq(R.extra_floor(64), 141, "extra time starts at 141")
	t.eq([R.extra_of(1, 155, 64), R.extra_of(2, 155, 64), R.extra_of(2, 140, 64)], [1, 2, 0], "the extra is base x (multiplier - 1)")
	t.eq(R.hard_cap(64), 160, "the sample hard cap: 2.5 x 64")
	t.eq([R.over_hard(160, 64), R.over_hard(161, 64)], [false, true], "160 may still move, 161 may not")
	# the old path: the game's own travel bill with its load multiplier
	for w in [28, 140, 155]:
		for base in [1, 2]:
			var g := M.graph_of(1)
			var walk := MapTravel.new(g, ActionClock.new())
			walk.start_at(0)
			walk.action_cost_mult = R.travel_mult(w, 64)
			var game := int(walk.quote(MoveIntent.step(0, 1, base), 0)["actions"])
			t.eq(int(R.bill(move(base, w, {"held": []}))["old"]), game, "weight %d base %d: the bill's old time is the game's own" % [w, base])


static func run_bill(t: TestCase) -> void:
	var b := R.bill(move(2, 155, {"s1": true}))
	t.eq([b["why"], b["extra"], b["s1"]["cut"], b["time"], b["fee"]], ["", 2, 1, 3, 1], "03S1: 1 gold cancels 1 of 2 extra")
	b = R.bill(move(1, 155, {"s1": true}))
	t.eq([b["time"], b["fee"]], [1, 1], "03S1 on a base-1 road: back to the base")
	t.eq(R.bill(move(1, 120, {"s1": true}))["why"], R.W_NOT_OVER, "03S1 with no extra time: refused")
	t.eq(R.bill(move(1, 155, {"s1": true, "gold": 0}))["why"], R.W_NO_GOLD, "03S1 with no gold: refused")
	t.eq(R.bill(move(1, 155, {"s1": true, "held": []}))["why"], R.W_NOT_HELD, "03S1 not held: refused")
	t.eq(R.bill(move(1, 155, {"s1": true, "kind": "teleport"}))["why"], R.W_NOT_NORMAL, "03S1 on a teleport: refused")
	b = R.bill(move(2, 28, {"s2": true}))
	t.eq([b["why"], b["s2"]["cut"], b["time"], b["fee"]], ["", 1, 1, 3], "03S2: 3 gold, a long road 2 -> 1")
	t.eq(R.bill(move(1, 28, {"s2": true}))["why"], R.W_NO_GAIN, "03S2 on a base-1 road: nothing to gain, refused")
	t.eq(R.bill(move(2, 32, {"s2": true}))["why"], R.W_NOT_LIGHT, "03S2 at exactly half load: refused")
	t.eq(R.bill(move(2, 28, {"s2": true, "gold": 2}))["why"], R.W_NO_GOLD, "03S2 with 2 gold: refused")
	b = R.bill(move(2, 28, {"s2": true, "stored": 1}))
	t.eq([b["time"], b["p2"]["why"], b["p2"]["cut"]], [1, R.P_S2, 0], "03S2 and a stored cut: only 03S2, the store stays")
	b = R.bill(move(2, 28, {"stored": 1}))
	t.eq([b["time"], b["p2"]["why"], b["fee"]], [1, R.P_OK, 0], "a stored cut: a long road 2 -> 1 for free")
	b = R.bill(move(1, 28, {"stored": 1}))
	t.eq([b["time"], b["p2"]["why"]], [0, R.P_OK], "a stored cut on a base-1 road: 0 (no floor)")
	t.eq(R.bill(move(1, 28, {"stored": 1, "cashed": 3}))["p2"]["why"], R.P_CHAPTER, "three cashed this chapter: the store waits")
	t.eq(R.bill(move(0, 28, {"stored": 1}))["p2"]["why"], R.P_ZERO, "a move costing 0 keeps the store")
	t.eq(R.bill(move(1, 40, {"stored": 1}))["p2"]["why"], R.P_NOT_LIGHT, "not below half load: the store waits")
	t.eq(R.bill(move(1, 28, {"stored": 1, "kind": "teleport"}))["p2"]["why"], R.P_NOT_NORMAL, "a teleport keeps the store")
	b = R.bill(move(2, 165, {"s1": true}))
	t.eq([b["why"], b["fee"], b["s1"]["why"]], [R.W_OVER_HARD, 0, ""], "over the hard cap: refused before any card is looked at")
	b = R.bill(move(2, 155, {"s1": true, "s2": true}))
	t.eq(b["why"], R.W_NOT_LIGHT, "03S1 and 03S2 cannot meet: heavy is not light")


static func run_count(t: TestCase) -> void:
	t.eq(R.count_why(ROAD, true, true, "pool", false, 0), R.C_OK, "a first walking arrival, light, at a normal node counts")
	t.eq(R.count_why([], true, true, "pool", false, 0), R.C_NOT_HELD, "not held: nothing counts")
	t.eq(R.count_why(ROAD, false, true, "pool", false, 0), R.C_NOT_WALK, "a teleport does not count")
	t.eq(R.count_why(ROAD, true, false, "pool", false, 0), R.C_NOT_LIGHT, "a heavy walk does not count")
	t.eq(R.count_why(ROAD, true, true, "special", false, 0), R.C_SPECIAL, "a shop or the exit does not count")
	t.eq(R.count_why(ROAD, true, true, "pool", true, 0), R.C_SEEN, "a node reached before does not count")
	t.eq(R.count_why(ROAD, true, true, "pool", false, 1), R.C_STORED, "one stored: nothing more counts")


static func run_routes(t: TestCase) -> void:
	var want := {
		"carry": {"none": [10, 0, [[2, 155, 0]]], "hold": [10, 0, [[2, 155, 24]]], "use": [6, 4, [[2, 155, 24]]]},
		"light": {"none": [18, 0, [[8, 28, 0], [2, 155, 0]]], "hold": [17, 0, [[8, 28, 0], [2, 155, 24]]],
			"use": [12, 7, [[8, 28, 0], [2, 155, 24]]]},
	}
	for route in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			var r := P.run_route(route, v).result()
			t.eq([r["time"], r["fee"], r["fights"]], want[route][v], "%s / %s: time, gold paid, fights (node, weight, shield)" % [route, v])
			t.eq([r["refused"], r["over"], r["peak"], r["hard"]], [0, false, 155, 160], "%s / %s: nothing refused, never over the hard cap" % [route, v])
	var use := P.run_route("light", "use").result()
	t.eq(use["uses"], {"03S2": 1, "03P2": 1, "03S1": 4}, "light / use: 03S2 once (4 -> 5), the stored cut once (9 -> 8), 03S1 four times")
	t.eq([use["got"], use["used"], use["stored"], use["old"]], [1, 1, 0, 18], "one cut stored and cashed; without cards it is 18")


static func run_hard(t: TestCase) -> void:
	var p := P.open(ROAD)
	t.eq(p.weight(), 167, "everything carried: 167")
	var before := [p.gold(), p.clock(), p.here(), p.p2().duplicate(true)]
	var b := p.step_to(1, {"s1": true})
	t.eq([b["why"], b["made"]], [R.W_OVER_HARD, false], "over the hard cap: no move")
	t.eq([p.gold(), p.clock(), p.here(), p.p2()], before, "and nothing charged, no time, no count")
	t.eq(p.record["uses"], [], "no card use written")
	p.drop("keg")
	b = p.step_to(1, {"s1": true})
	t.eq([b["why"], b["made"], b["time"], p.gold()], ["", true, 1, 9], "12 dropped (155): it moves; 03S1 pays 1")


static func run_cancel(t: TestCase) -> void:
	var p := P.open(ROAD, {"carry": ["maul", "plate", "tower", "mortar", "log", "copper", "ore", "steel", "hide", "cabbage"]})
	var snap := p.to_dict()
	var b := p.look(1, {"s1": true})
	t.eq([b["time"], b["fee"]], [1, 1], "a preview shows the price...")
	t.eq(p.to_dict(), snap, "...and changes nothing (cancelling is not stepping)")
	var poor := P.open(ROAD, {"gold": 0, "carry": ["maul", "plate", "tower", "mortar", "log", "copper", "ore", "steel", "hide", "cabbage"]})
	var snap2 := poor.to_dict()
	b = poor.step_to(1, {"s1": true})
	t.eq(b["why"], R.W_NO_GOLD, "too little gold: refused")
	snap2["record"]["log"] = poor.record["log"]
	t.eq(poor.to_dict(), snap2, "and nothing but the refusal line changes")
	b = poor.step_to(1)
	t.eq([b["made"], b["time"]], [true, 2], "without the card the same move goes, at the game's price")


static func run_repeat(t: TestCase) -> void:
	var p := light_one()
	p.step_to(4)
	var gold := p.gold()
	var clock := p.clock()
	var again := p.step_to(4)
	t.eq([again["why"], p.gold(), p.clock(), int(p.p2()["count"])], [P.X_NO_ROAD, gold, clock, 1], "the same confirm twice: the second does nothing")
	var s2 := p.step_to(5, {"s2": true})
	t.eq([s2["made"], p.gold()], [true, gold - 3], "03S2 on 4 -> 5")
	var s2b := p.step_to(5, {"s2": true})
	t.eq([s2b["why"], p.gold()], [P.X_NO_ROAD, gold - 3], "pressed again on arrival: not charged twice")
	t.eq(p.record["uses"].size(), 1, "one use written")


static func run_wait(t: TestCase) -> void:
	var p := light_one()
	p.step_to(4)
	p.step_to(5)
	var keep := p.p2().duplicate(true)
	var w := p.wait(3)
	t.eq([w["time"], p.here()], [3, 5], "waiting in place: time only")
	t.eq(p.p2(), keep, "no count, no store, no cut")
	t.eq(p.wait(0)["why"], P.X_BAD, "waiting 0 is refused")


static func run_portal(t: TestCase) -> void:
	var p := light_one()
	for id in [4, 5, 9]:
		p.step_to(id)
	t.eq(int(p.p2()["stored"]), 1, "three first light walks (4, 5, 9): one cut stored")
	var tp := p.look(3, {"s2": true})
	t.eq([tp["kind"], tp["why"]], ["teleport", R.W_NOT_NORMAL], "the portal road 9 -> 3 is a teleport: 03S2 refused")
	var b := p.step_to(3)
	t.eq([b["kind"], b["p2"]["why"], b["counted"], int(p.p2()["stored"])], ["teleport", R.P_NOT_NORMAL, R.C_NOT_WALK, 1], "the teleport neither cashes nor counts")
	var heavy := P.open(ROAD, {"carry": ["maul", "plate", "tower", "mortar", "log", "copper", "ore", "steel", "hide", "cabbage"]})
	for id in [4, 5, 9]:
		heavy.step_to(id, {"s1": true})
	var hb := heavy.look(3, {"s1": true})
	t.eq(hb["why"], R.W_NOT_NORMAL, "heavy: 03S1 refused on the portal too")
	t.eq(int(heavy.look(3)["time"]), 2, "the game doubles a heavy teleport as well (the old path)")


static func run_back(t: TestCase) -> void:
	var p := light_one()
	for id in [4, 5, 9]:
		p.step_to(id)
	var b := p.step_to(5)
	t.eq([b["p2"]["why"], b["time"], b["counted"]], [R.P_OK, 0, R.C_SEEN], "walking back to 5: a normal move, the cut makes it 0, no count")
	t.eq([int(p.p2()["stored"]), p.cashed()], [0, 1], "the store is cashed once this chapter")
	b = p.step_to(4)
	t.eq([b["time"], b["counted"]], [2, R.C_SEEN], "back again on the long road: full price, nothing counted")


static func run_save(t: TestCase) -> void:
	var whole := P.run_route("light", "use")
	var p := P.open(K.TRIPS[K.TRIP_ROAD])
	var steps: Array = P.ROUTES["light"]
	for i in 9:
		p.act(steps[i], true)
	t.eq([int(p.p2()["stored"]), p.here()], [1, 9], "half way (at 9): one cut stored")
	var text := JSON.stringify(p.to_dict())
	var back := P.restore(JSON.parse_string(text))
	t.not_null(back, "read back from text")
	t.eq([back.here(), back.gold(), back.clock(), int(back.p2()["stored"]), int(back.p2()["count"])], [9, p.gold(), p.clock(), 1, 0], "read back: place, gold, time, store and count as they were")
	t.eq(back.record["log"].size(), p.record["log"].size(), "reading back adds no event")
	t.eq(back.look(8), p.look(8), "the next bill is the same")
	for i in range(9, steps.size()):
		back.act(steps[i], true)
	t.eq(back.result(), whole.result(), "going on from the read-back copy ends as the unbroken route")
	t.is_null(P.restore({"v": 2}), "a save of another version is refused")


static func run_chapter(t: TestCase) -> void:
	var p := light_one()
	for id in [4, 5, 9]:
		p.step_to(id)
	p.drop("hide")
	p.next_chapter()
	t.eq([p.chapter(), p.here(), int(p.p2()["stored"]), p.record["left"]], [2, 0, 1, ["hide"]], "next chapter: a fresh map, the store kept, what lay on the ground left behind")
	var b := p.step_to(1)
	t.eq([b["p2"]["why"], b["time"], b["counted"]], [R.P_OK, 0, R.C_OK], "the kept store is cashed on chapter 2's first light walk, and node 1 counts there")
	t.eq([p.cashed(1), p.cashed(2)], [0, 1], "cuts are counted per chapter")
	# a chapter's three: the sample map has only 7 normal nodes (2 stores at most), so the count is set by hand
	var q := light_one()
	q.record["p2"]["stored"] = 1
	q.record["p2"]["cashed"] = {"1": 3}
	t.eq(q.step_to(4)["p2"]["why"], R.P_CHAPTER, "(constructed) three cashed in chapter 1: the store waits")
	q.next_chapter()
	t.eq(q.step_to(1)["p2"]["why"], R.P_OK, "and is cashed in chapter 2")


static func run_faith(t: TestCase) -> void:
	var p := P.open(ROAD, {"faithless": false, "carry": LIGHT_KIT})
	t.eq(p.held(), [] as Array[String], "a god chosen: no character card")
	t.eq(p.look(4, {"s2": true})["why"], R.W_NOT_HELD, "and no 03S2")
	p.step_to(4)
	t.eq(int(p.p2()["count"]), 0, "and no count")


static func run_cards(t: TestCase) -> void:
	t.eq(K.TRIPS[K.TRIP_ROAD], ["03P1", "03P2", "03S1", "03S2", K.GENERIC], "trip 1: the road cards + one generic")
	t.eq(K.TRIPS[K.TRIP_KEEP], ["03P3", "03P4", "03S3", "03S4", K.GENERIC], "trip 2: the keep-or-survive cards + one generic")
	var all := []
	for k in K.TRIP_KEYS:
		for c in K.TRIPS[k]:
			if c != K.GENERIC:
				all.append(c)
	all.sort()
	t.eq(all, K.ALL, "the two trips cover all eight once")
	var picks := K.trip(K.TRIP_ROAD)
	t.eq(picks.size(), 5, "five slots used")
	t.eq(K.take(picks, "03P3"), K.T_NO_SLOT, "a sixth is refused")
	var one: Array = []
	K.take(one, "03P1")
	t.eq(K.take(one, "03P1"), K.T_TAKEN, "a card twice is refused")
	t.eq(K.take(one, "02P1"), K.T_UNKNOWN, "another character's card is refused")
	t.eq(K.take([], "03P1", false), K.T_NOT_FAITHLESS, "not faithless: refused")


## No card / held but not asked / used, per A1 card, on the two routes
static func run_three(t: TestCase) -> void:
	var r := {}
	for route in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			r["%s/%s" % [route, v]] = P.run_route(route, v).result()
	t.eq([r["light/none"]["fights"][0][2], r["light/hold"]["fights"][0][2], r["carry/hold"]["fights"][0][2]], [0, 0, 24], "03P1: none 0 / held but light 0 / heavy 24")
	t.eq([r["carry/none"]["time"], r["carry/hold"]["time"], r["light/hold"]["time"]], [10, 10, 17], "03P2: none / held but heavy (no store) / light: one cut")
	t.eq([r["carry/hold"]["time"], r["carry/use"]["time"], r["carry/use"]["fee"]], [10, 6, 4], "03S1: held 10 / used 6 for 4 gold")
	var s2 := light_one(["03S2"])
	s2.step_to(4)
	var plain := s2.look(5)
	var used := s2.look(5, {"s2": true})
	t.eq([plain["time"], used["time"], used["fee"]], [2, 1, 3], "03S2: held 2 / used 1 for 3 gold")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var next := ItemInstance._next_uid
	seed(20261216)
	var want := randi()
	seed(20261216)
	for route in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			P.run_route(route, v)
	t.eq(randi(), want, "the practice does not touch the global random stream")
	t.eq(ItemInstance._next_uid, next, "no item is made")
	t.eq(_user_files(), files, "user:// is untouched")

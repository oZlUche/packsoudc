## MOD-73 负重移动的只读持牌接口（[Mod73LoadView]）：报价、走一步、进战斗点的盾记录用同一份有效牌视图（隔离副本），
## 真演练的持牌槽与存档里的持牌全程不变；只交回移动结果。沿用 MOD-20 各键。
## 核：默认全开与原演练逐字一致；报价、扣费、入战三处真持牌不变（对照 MOD-20 原实现调用中途换槽）；容量 64、负重 31/32/51/52；
## 轻装存次、疾走与超载付费互斥；关轻装冻结旧次；禁疾走不扣 3 金；超硬上限不走；入战时 03P1 盾 0/8/8/16，关盾全 0。
extends RefCounted

const L := preload("res://tests/run/test_p07_brutus_load.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const V := preload("res://core/run/mod_73/mod73_load_view.gd")

const ALL4 := ["03P1", "03P2", "03S1", "03S2"]


## 恰好这个重量的一组货（按原顺序找第一组）
static func kit(w: int) -> Array:
	var keys: Array = M.GOODS_ORDER
	for mask in range(1, 1 << keys.size()):
		var pick: Array = []
		for i in keys.size():
			if mask & (1 << i):
				pick.append(keys[i])
		if M.weight_of(pick) == w:
			return pick
	return []


## 同原 run_route，但每一步经本层
static func _route(route: String, auto: bool, cfg: Mod20Config, cards: Array) -> P07BrutusLoadPractice:
	var p := P.open(cards)
	for a in P.ROUTES[route]:
		match String(a[0]):
			"drop":
				p.drop(String(a[1]))
			"pick":
				p.pick(String(a[1]))
			"step":
				V.step_to(p, int(a[1]), cfg, {"auto": auto})
	return p


static func run_parity(t: TestCase) -> void:
	var on := Mod20Config.from({})
	for route in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			var raw := P.run_route(route, v)
			var mine := _route(route, v == P.USE, on, [] if v == P.NONE else K.TRIPS[K.TRIP_ROAD])
			t.eq(JSON.stringify(mine.to_dict()), JSON.stringify(raw.to_dict()), "%s / %s: same as the original" % [route, v])
	var cfg := Mod20Config.from({"load.dash": false, "guard.shield": false})
	var a := P.open(ALL4)
	var b := P.open(ALL4)
	for x in P.ROUTES[P.ROUTE_LIGHT]:
		for q in [a, b]:
			match String(x[0]):
				"drop":
					(q as P07BrutusLoadPractice).drop(String(x[1]))
				"pick":
					(q as P07BrutusLoadPractice).pick(String(x[1]))
		if String(x[0]) == "step":
			V.step_to(a, int(x[1]), cfg, {"auto": true})
			Mod20Move.step_to(b, int(x[1]), cfg, {"auto": true})
	t.eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()), "two keys off: same record as MOD-20's move")


static func run_slots(t: TestCase) -> void:
	var off := Mod20Config.from({"load.light": false, "load.dash": false, "guard.shield": false})
	var p := P.open(ALL4, {"carry": kit(32)})
	var slots0 := V.slots(p)
	var held0 := p.held()
	var mid: Array = []
	var peek := func() -> int:
		mid.append(JSON.stringify(p.picks))
		return 0
	Mod20Move._with(p, off, peek)
	t.check(mid[0] != slots0, "MOD-20's _with: the real slots are rewritten during the call")
	var quote := V.look(p, 1, off, {"s2": true})
	t.eq([V.slots(p), p.held()], [slots0, held0], "quote: real slots and save unchanged")
	var paid := V.step_to(p, 1, off, {"s2": true})
	t.eq([bool(paid["made"]), V.slots(p), p.held(), int(quote["time"]) == int(paid["time"])], [true, slots0, held0, true], "pay: real slots unchanged, the quote was the bill")
	V.step_to(p, 2, off)
	var f: Array = p.record["fights"]
	t.eq([f.size(), V.slots(p), p.held(), int(f[0]["shield"]), V.held(p, off)], [1, slots0, held0, 0, ["03S1"] as Array[String]],
		"fight entry: shield recorded from the effective view (03P1 off = 0), real slots unchanged")
	var back := P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq(back.held(), held0, "the save keeps every card")


static func run_shield(t: TestCase) -> void:
	var on := Mod20Config.from({})
	var off := Mod20Config.from({"guard.shield": false})
	var got: Array = []
	var got_off: Array = []
	for w in [31, 32, 51, 52]:
		for c in [[on, got], [off, got_off]]:
			var p := P.open(ALL4, {"carry": kit(w)})
			V.step_to(p, 1, c[0])
			V.step_to(p, 2, c[0])
			var f: Array = p.record["fights"]
			(c[1] as Array).append([int(f[0]["weight"]), int(f[0]["shield"])] if f.size() == 1 else [-1, -1])
	t.eq(got, [[31, 0], [32, 8], [51, 8], [52, 16]], "capacity 64: shield at fight entry 0 / 8 / 8 / 16")
	t.eq(got_off, [[31, 0], [32, 0], [51, 0], [52, 0]], "03P1 off: 0 everywhere")


static func run_rules(t: TestCase) -> void:
	var on := Mod20Config.from({})
	var no_dash := Mod20Config.from({"load.dash": false})
	var no_light := Mod20Config.from({"load.light": false})
	var p31 := P.open(ALL4, {"carry": kit(31)})
	var p32 := P.open(ALL4, {"carry": kit(32)})
	for q in [p31, p32]:
		for id in [4, 5, 9]:
			V.step_to(q, id, on)
	var to := _dash_to(p31, on)
	t.eq([to >= 0, String(V.look(p32, to, on, {"s2": true})["why"])], [true, R.W_NOT_LIGHT], "31 of 64 may dash (to %d), 32 not" % to)
	var g0 := p31.gold()
	var r := V.step_to(p31, maxi(to, 0), no_dash, {"s2": true})
	t.eq([bool(r["made"]), p31.gold(), r["off"]], [true, g0, {"s2": "disabled"}], "dash off: moves at the original price, no 3 gold")
	var on_dash := P.open(ALL4, {"carry": kit(31)})
	for id in [4, 5, 9]:
		V.step_to(on_dash, id, on)
	var rd := V.step_to(on_dash, maxi(to, 0), on, {"s2": true})
	t.eq([on_dash.gold(), g0 - 3, bool(rd["s2"]["asked"])], [g0 - 3, g0 - 3, true], "dash on: 3 gold")
	# 存次与疾走同一步互斥（原规则）；关轻装冻结
	var lp := L.light_one(ALL4)
	for id in [4, 5, 9]:
		V.step_to(lp, id, on)
	t.eq(int(lp.p2()["stored"]), 1, "light: three new points store one")
	var both := V.look(lp, 8, on, {"s2": true})
	t.eq([String(both["p2"]["why"]), bool(both["s2"]["asked"])], [R.P_S2, true], "dash and stored cut on one step: the store stays")
	var fr := V.step_to(lp, 8, no_light)
	t.eq([String(fr["p2"]["why"]), int(lp.p2()["stored"]), int(lp.p2()["used"]), lp.held().has("03P2")], [R.P_NONE, 1, 0, true],
		"light off: old store frozen, not cashed, card still in the slots")
	# 超载付费（03S1）：超过容量才有；超硬上限不走
	var heavy := P.open(ALL4, {"carry": kit(R.hard_cap(64))})
	var hb := V.look(heavy, 1, on, {"s1": true})
	t.eq([String(hb["why"]), bool(hb["s1"]["asked"]), int(hb["fee"])], ["", true, 1], "at the hard cap: overload pay 1 gold")
	t.eq(String(V.look(p31, 4, on, {"s1": true})["s1"]["why"]) != "", true, "not overloaded: 03S1 has nothing to cut")
	var over := P.open(ALL4)
	var c0 := over.clock()
	var ro := V.step_to(over, 1, on, {"s1": true})
	t.eq([String(ro["why"]), bool(ro["made"]), over.clock(), over.gold()], [R.W_OVER_HARD, false, c0, P.GOLD], "past the hard cap: no move, nothing paid")


## 从起点第一个疾走有用的邻点
static func _dash_to(p: P07BrutusLoadPractice, cfg: Mod20Config) -> int:
	for id in range(1, 20):
		var b := V.look(p, id, cfg, {"s2": true})
		if String(b["why"]) == "" and b.has("s2") and String((b["s2"] as Dictionary).get("why", "x")) == "":
			return id
	return -1

## MOD-38 游走补层与冷却：键 [Mod38RatKeys]，[Mod38RatRules] 用 L2-17 闪避的 fresh / mine / foe / chance 走 T25 时间线。
## A1：一份、三份、无牌对照；落空实付仍计，多段只计一击，未付、调用、追加、反击不计；关掉只停计数与补层，不删牌、不剥固有一层。
## A2：三份 0、5、10 触发 1 → 4，15 取 0 闪后余 2；39 / 40 冷却分界，45、50、51，末次取 20 分出 10% 未闪与 25% 闪过，
## 两路末态都是 2 层，用触发号、实损与回执判别；关后同输入无计数、无新冷却；八层上限、同一回执重发、同场改配置与下一场。
extends RefCounted

const K := preload("res://core/run/mod_38/mod38_rat_keys.gd")
const R := preload("res://core/run/mod_38/mod38_rat_rules.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const TR := preload("res://core/run/faith/p07_trial_restack.gd")


static func _off() -> Dictionary:
	return K.resolve({K.KEY: false})


static func _events(route: String, v: String = "paid") -> Array:
	var ev := TR.first_wave()
	ev.append_array(TR.wave(route, v))
	ev.append(TR._foe("f51", TR.LAST_T, 20))
	return ev


static func _row(out: Dictionary, name: String) -> Dictionary:
	for r in out["rows"]:
		if String((r as Dictionary)["id"]) == "T25-" + name:
			return r
	return {}


static func run_keys(t: TestCase) -> void:
	t.eq(K.on(K.resolve({})), true, "not set: on")
	t.eq([K.on(K.resolve({K.KEY: "y"})), K.why(K.resolve({K.KEY: "y"}))], [false, K.WHY_BAD], "a bad value: off")
	t.eq(K.why(K.resolve({}, {K.KEY: false})), K.WHY_DEV_OFF, "dev override closes")
	t.eq(K.on(K.resolve({K.KEY: false}, {K.KEY: true})), false, "dev override cannot open")


static func run_copies(t: TestCase) -> void:
	var on := K.resolve({})
	var first := TR.first_wave()
	var three := R.run(on, {"rat": 3}, first)
	var one := R.run(on, {"rat": 1}, first)
	var none := R.run(on, {"rat": 0}, first)
	var w10_three := _row(three, "w10")
	t.eq([w10_three["trigger"], w10_three["layers_before"], w10_three["layers_after"], w10_three["cool"]], [1, 1, 4, 40], "three copies: the third paid attack refills 1 → 4, cooldown to 40")
	t.eq(_row(one, "w10")["layers_after"], 2, "one copy: 1 → 2")
	t.eq([_row(none, "w10")["trigger"], _row(none, "w10")["layers_after"], none["triggers"]], [0, 1, 0], "no card: nothing")
	t.eq([_row(three, "w5")["counted"], _row(three, "w5")["count"]], [true, 2], "a paid miss still counts")
	t.eq(_row(three, "w10")["segments"], 3, "three segments ride on one attack (counted once)")
	var off := R.run(_off(), {"rat": 3}, first)
	t.eq([off["triggers"], int(off["state"]["rat_count"]), int(off["state"]["rat_cool"]), _row(off, "w10")["layers_after"]], [0, 0, -1, 1], "off: no count, no cooldown, the own layer kept")
	t.eq([_row(off, "f15")["src"], _row(off, "f15")["pct"]], [D.SRC_CHANCE, 5], "off: the ordinary dodge still works (5%)")
	t.eq(R.start(_off(), {"rat": 3})["cards"], {"rat": 3}, "off: the cards stay held")
	for v in ["unpaid", D.M_CALL, D.M_EXTRA, D.M_COUNTER]:
		var o := R.run(on, {"rat": 3}, _events(TR.ROUTE_WAIT, v))
		t.eq([_row(o, "w40")["counted"], _row(o, "w50")["trigger"]], [false, 0], "%s at 40: not counted, no refill at 50" % v)
	var m := R.run(on, {"rat": 3}, _events(TR.ROUTE_WAIT, "miss"))
	t.eq([_row(m, "w40")["counted"], _row(m, "w50")["trigger"]], [true, 2], "a paid miss at 40 counts: refill at 50")


static func run_timeline(t: TestCase) -> void:
	var on := K.resolve({})
	var now := R.run(on, {"rat": 3}, _events(TR.ROUTE_NOW))
	var wait := R.run(on, {"rat": 3}, _events(TR.ROUTE_WAIT))
	var f15 := _row(now, "f15")
	t.eq([f15["pct"], f15["roll"], f15["src"], f15["layers_after"]], [20, 0, D.SRC_CHANCE, 2], "15, roll 0 at 20%: dodged, 2 left")
	t.eq([_row(now, "w39")["counted"], _row(wait, "w40")["counted"]], [false, true], "39 is inside the cooldown, 40 is not")
	t.eq([_row(now, "w50")["trigger"], _row(wait, "w50")["trigger"]], [0, 2], "only the wait route refills at 50 (trigger 2)")
	var a := _row(now, "f51")
	var b := _row(wait, "f51")
	t.eq([a["pct"], a["src"], a["loss"], a["layers_after"]], [10, D.SRC_ROLL_MISS, TR.LOSS, 2], "now: 10%, roll 20 hits for 6, 2 layers")
	t.eq([b["pct"], b["src"], b["loss"], b["layers_after"]], [25, D.SRC_CHANCE, 0, 2], "wait: 25%, roll 20 dodged, 5 → 2 layers")
	t.eq([now["layers"], wait["layers"]], [2, 2], "both end on 2 layers")
	t.eq([now["triggers"], wait["triggers"], now["loss"], wait["loss"]], [1, 2, TR.LOSS, 0], "told apart by triggers and loss")
	var off_now := R.run(_off(), {"rat": 3}, _events(TR.ROUTE_NOW))
	var off_wait := R.run(_off(), {"rat": 3}, _events(TR.ROUTE_WAIT))
	t.eq([off_now["triggers"], off_wait["triggers"], int(off_wait["state"]["rat_cool"])], [0, 0, -1], "off: the same input, no count, no new cooldown")


static func run_edges(t: TestCase) -> void:
	var on := K.resolve({})
	var near := R.run(on, {"rat": 3, "light": 6}, TR.first_wave())
	t.eq([_row(near, "w10")["layers_before"], _row(near, "w10")["layers_after"]], [7, 8], "near the cap: 7 → 8, the rest lost")
	var s: Dictionary = R.start(on, {"rat": 3})["state"]
	for ev in TR.first_wave().slice(0, 3):
		s = R.send(s, ev)["state"]
	var again := R.send(s, TR.first_wave()[2])
	t.eq([again["res"]["replay"], again["res"]["trigger"], (again["state"] as Dictionary)["layers"], (again["state"] as Dictionary)["rat_fired"]], [true, 1, 4, 1], "the same receipt again: no second refill")
	# change the config in the same fight: old attacks are not counted back
	var s2: Dictionary = R.start(_off(), {"rat": 3})["state"]
	for ev in TR.first_wave().slice(0, 2):
		s2 = R.send(s2, ev)["state"]
	s2 = R.retune(s2, on, 3)
	var after := R.send(s2, TR.first_wave()[2])
	t.eq([after["res"]["count"], after["res"]["trigger"], (after["state"] as Dictionary)["layers"]], [1, 0, 1], "turned on mid-fight: counting starts at 0, the two before do not count")
	var s3: Dictionary = R.start(on, {"rat": 3})["state"]
	for ev in TR.first_wave().slice(0, 2):
		s3 = R.send(s3, ev)["state"]
	s3 = R.retune(s3, _off(), 3)
	var stop := R.send(s3, TR.first_wave()[2])
	t.eq([stop["res"]["counted"], stop["res"]["trigger"], (stop["state"] as Dictionary)["layers"]], [false, 0, 1], "turned off mid-fight: no count, no refill")
	var next := R.run(on, {"rat": 3}, TR.first_wave())
	t.eq(next["triggers"], 1, "the next fight reads the key again and starts its own count")
	var four := R.run(on, {"rat": 3}, P07TrialRestack.open("four").events)
	t.eq(four["triggers"], 4, "four refills in a row (the fourth fires)")

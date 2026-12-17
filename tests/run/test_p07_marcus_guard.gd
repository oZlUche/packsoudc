## P07-L2-19 A1 Marcus' Guard as a pure calculation ([P07MarcusGuard]): no shield / one / two / three round shields
## give 0 / 5 / 7 / 9 for Marcus and 0 / 5 / 5 / 5 for everyone else; 10 + 5 against an independent 11 or 14 gives 12
## or 14 (others 11 / 14); four 5s give 11 (others 5); the same instance reported twice counts once; two small
## secondaries make a fraction that is kept in fixed point (added up first, multiplied once); equal values keep the
## stable order and swap with it; a shield that stops working hands the main role to the next and comes back when it
## works again; absent, non-positive and non-item entries are left out with their reason; same-name pieces both count;
## innate, temporary and faith layers only compete with the whole group; the input built from a real unit's block
## layers reproduces today's block for everyone but Marcus; nothing touches the global random stream or uid counter.
extends RefCounted

const G := preload("res://core/run/faith/p07_marcus_guard.gd")
const H := preload("res://tests/battle/test_effect_system.gd")

const ONE := 10_000


static func _sh(uid: int, v: float, extra: Dictionary = {}) -> Dictionary:
	var d := {"uid": uid, "id": &"round_shield", "value": roundi(v * ONE)}
	d.merge(extra, true)
	return d


static func _both(shields: Array, others: Array = []) -> Array:
	var m := G.compute({"on": true, "shields": shields, "others": others})
	var o := G.compute({"on": false, "shields": shields, "others": others})
	return [m, o]


static func run_card_samples(t: TestCase) -> void:
	t.begin("P07-L2-19 A1 · 卡面对照：无盾、单盾 5、双盾 5+5、三盾 5+5+5 → 马库斯 0/5/7/9，其他 0/5/5/5；10+5 对独立 11 / 14 → 12 / 14；四盾各 5 → 11 / 5")
	var rows := [
		[[], 0, 0],
		[[_sh(1, 5)], 5, 5],
		[[_sh(1, 5), _sh(2, 5)], 7, 5],
		[[_sh(1, 5), _sh(2, 5), _sh(3, 5)], 9, 5],
		[[_sh(1, 5), _sh(2, 5), _sh(3, 5), _sh(4, 5)], 11, 5],
	]
	for r in rows:
		var b := _both(r[0])
		t.eq([b[0]["win"], b[1]["win"]], [int(r[1]) * ONE, int(r[2]) * ONE], "%d 面盾：马库斯 %d，其他 %d" % [(r[0] as Array).size(), r[1], r[2]])
	var three := G.compute({"on": true, "shields": [_sh(1, 5), _sh(2, 5), _sh(3, 5)]})
	t.eq([three["main"], three["seconds"].map(func(s): return s["part"]), three["group"], three["win_from"], three["win_uid"]],
		[1, [2 * ONE, 2 * ONE], 9 * ONE, G.WIN_GROUP, 1], "三盾：主盾 1 全额，两面副盾各贡献 2，盾组 9，胜出编号是主盾")
	var four := G.compute({"on": true, "shields": [_sh(11, 5), _sh(12, 5), _sh(13, 5), _sh(14, 5)]})
	t.eq(four["seconds"].map(func(s): return s["part"]), [2 * ONE, 2 * ONE, 2 * ONE], "四盾：三面副盾各贡献 2")
	var big := [_sh(1, 10), _sh(2, 5)]
	var vs11 := _both(big, [{"uid": 0, "id": &"innate", "value": 11 * ONE}])
	t.eq([vs11[0]["win"], vs11[0]["win_from"], vs11[1]["win"], vs11[1]["win_from"]], [12 * ONE, G.WIN_GROUP, 11 * ONE, G.WIN_OTHER],
		"10+5 对天生 11：马库斯盾组 12 胜出，其他角色天生 11 胜出")
	t.eq(vs11[0]["other_value"], 11 * ONE, "独立来源最高值照样给出")
	var vs14 := _both(big, [{"uid": 0, "id": &"innate", "value": 14 * ONE}])
	t.eq([vs14[0]["win"], vs14[0]["win_from"], vs14[0]["win_uid"], vs14[1]["win"]], [14 * ONE, G.WIN_OTHER, 0, 14 * ONE],
		"10+5 对天生 14：都是 14，由天生给出（编号 0）")
	t.eq(G.text("other_wins"), "当前由其他来源提供格挡", "其他来源压过盾组时的说明")


static func run_dedupe_and_fraction(t: TestCase) -> void:
	t.begin("P07-L2-19 A1 · 同一实例重复上报只算一次；同名异件都算；两面小副盾合计出小数，先加后乘、定点保留")
	var dup := G.compute({"on": true, "shields": [_sh(1, 5), _sh(2, 5), _sh(2, 5)]})
	t.eq([dup["win"], dup["kept"], dup["dropped"]], [7 * ONE, [1, 2], [{"uid": 2, "id": &"round_shield", "why": G.DROP_DUP}]],
		"2 号报了两次：只算一次，盾组 7")
	var twins := G.compute({"on": true, "shields": [_sh(5, 5), _sh(6, 5)]})
	t.eq([twins["kept"], twins["win"]], [[5, 6], 7 * ONE], "两面同名圆盾、不同实例：都算")
	var small := G.compute({"on": true, "shields": [_sh(1, 5), _sh(2, 4, {"id": &"riposte_buckler"}), _sh(3, 2, {"id": &"brass_plating"})]})
	t.eq([small["seconds"].map(func(s): return s["part"]), small["second_part"], small["group"]], [[16000, 8000], 24000, 74000],
		"圆盾 5 + 反击小盾 4 + 铆接护板 2：副盾 1.6 + 0.8，盾组 7.4（定点 74000，不在这里取整）")
	t.eq(G.shown(small["group"]), "7.4", "显示 7.4")
	var tiny := G.compute({"on": true, "shields": [{"uid": 1, "value": 50000}, {"uid": 2, "value": 10001}, {"uid": 3, "value": 10001}]})
	t.eq([tiny["seconds"].map(func(s): return s["part"]), tiny["second_part"], tiny["group"]], [[4000, 4000], 8001, 58001],
		"两面 1.0001：逐件看各 0.4，先加后乘是 0.8001，盾组按合计算")
	var off := G.compute({"on": false, "shields": [_sh(1, 5), _sh(2, 4), _sh(3, 2)]})
	t.eq([off["group"], off["second_part"], off["seconds"].map(func(s): return s["part"])], [5 * ONE, 0, [0, 0]], "其他角色：只取主盾，副盾不贡献")


static func run_order(t: TestCase) -> void:
	t.begin("P07-L2-19 A1 · 同值按已有稳定次序选主盾，换序随之换；失效后副盾接替，恢复后回来；未参战、非正值、非物品都排除并写原因")
	var a := G.compute({"on": true, "shields": [_sh(7, 5, {"order": 0}), _sh(3, 5, {"order": 1})]})
	var b := G.compute({"on": true, "shields": [_sh(7, 5, {"order": 1}), _sh(3, 5, {"order": 0})]})
	t.eq([a["main"], b["main"], a["win"], b["win"]], [7, 3, 7 * ONE, 7 * ONE], "同值：主盾跟着次序换，值不变")
	var c := G.compute({"on": true, "shields": [{"uid": 7, "value": 5 * ONE}, {"uid": 3, "value": 5 * ONE}]})
	t.eq(c["main"], 7, "没给次序时按上报次序")
	var kit := [_sh(1, 9, {"id": &"kite_shield"}), _sh(2, 5), _sh(3, 5)]
	var full := G.compute({"on": true, "shields": kit})
	t.eq([full["main"], full["win"]], [1, 13 * ONE], "鸢盾 9 + 两面圆盾：9 + 2 + 2 = 13")
	var gone := kit.duplicate(true)
	gone[0]["active"] = false
	var broke := G.compute({"on": true, "shields": gone})
	t.eq([broke["main"], broke["win"], broke["dropped"].map(func(d): return d["why"])], [2, 7 * ONE, [G.DROP_INACTIVE]],
		"鸢盾失效：圆盾 2 号接替主盾，5 + 2 = 7")
	gone[0]["active"] = true
	t.eq(G.compute({"on": true, "shields": gone}), full, "鸢盾恢复：和原来逐项相同")
	var odd := G.compute({"on": true, "shields": [_sh(1, 5), _sh(2, 5, {"present": false}), _sh(3, 0), _sh(4, -2), {"uid": 0, "value": 5 * ONE},
		{"uid": -1, "value": 5 * ONE}]})
	t.eq([odd["win"], odd["dropped"].map(func(d): return d["why"])], [5 * ONE, [G.DROP_ABSENT, G.DROP_NOT_POSITIVE, G.DROP_NOT_POSITIVE, G.DROP_BAD, G.DROP_BAD]],
		"未参战、0、负值、编号 0 和 −1 都不进盾组，只剩一面 5")
	for why in G.DROPS:
		t.check(G.text(why, "zh") != why and G.text(why, "en") != why, "原因「%s」中英都有" % why)


static func run_independent(t: TestCase) -> void:
	t.begin("P07-L2-19 A1 · 天生、临时、信仰层只与整组取高，不当副盾；同值时独立来源胜出（与原规则一致）")
	var shields := [_sh(1, 5), _sh(2, 5)]
	var temp := G.compute({"on": true, "shields": shields, "others": [{"uid": -1, "id": &"tempo_guard", "value": 6 * ONE, "kind": G.SRC_TEMP},
		{"uid": -2, "id": &"faith_layer", "value": 4 * ONE, "kind": G.SRC_FAITH}]})
	t.eq([temp["group"], temp["other_value"], temp["other_kind"], temp["win"], temp["win_from"]], [7 * ONE, 6 * ONE, G.SRC_TEMP, 7 * ONE, G.WIN_GROUP],
		"临时 6、信仰 4 不当副盾：盾组 7 胜出")
	var tie := G.compute({"on": true, "shields": shields, "others": [{"uid": 0, "id": &"innate", "value": 7 * ONE}]})
	t.eq([tie["win"], tie["win_from"], tie["win_uid"]], [7 * ONE, G.WIN_OTHER, 0], "盾组 7 对天生 7：同值记天生")
	var none := G.compute({"on": true, "shields": [], "others": []})
	t.eq([none["win"], none["win_from"], none["win_uid"], none["main"]], [0, G.WIN_NONE, -999, -1], "什么都没有：0")
	var only := G.compute({"on": true, "shields": [], "others": [{"uid": 0, "value": 3 * ONE}]})
	t.eq([only["win"], only["win_from"], only["other_kind"]], [3 * ONE, G.WIN_OTHER, G.SRC_INNATE], "只有天生 3：3")
	t.check(G.on_for(&"marcus") and not G.on_for(&"andreus") and not G.on_for(&"brutus"), "只有马库斯本人开协防")


## The input from a real unit: today's block layers ([CombatantRuntime]) through [method P07MarcusGuard.input_from_layers]
static func run_from_layers(t: TestCase) -> void:
	t.begin("P07-L2-19 A1 · 从真实单位的格挡层构造输入：关闭时等于今天的格挡，开启时按协防；真实盾牌定义的格挡值")
	var db := ItemDatabase.new()
	db.load_dir()
	var real := {}
	for id in [&"round_shield", &"riposte_buckler", &"steel_round_shield", &"kite_shield", &"legion_tower_shield"]:
		var d := db.get_def(id)
		real[id] = float(d.combat.base_stats.get("block", 0)) if d != null and d.combat != null else 0.0
	t.eq(real, {&"round_shield": 5.0, &"riposte_buckler": 4.0, &"steel_round_shield": 7.0, &"kite_shield": 9.0, &"legion_tower_shield": 12.0},
		"真实盾牌格挡：圆盾 5、反击小盾 4、钢圆盾 7、鸢盾 9、军团塔盾 12")
	var cases := [
		[[[&"round_shield", 101], [&"round_shield", 102]], 0.0],
		[[[&"kite_shield", 101], [&"round_shield", 102], [&"riposte_buckler", 103]], 0.0],
		[[[&"legion_tower_shield", 101], [&"steel_round_shield", 102]], 11.0],
		[[[&"round_shield", 101], [&"round_shield", 102], [&"round_shield", 103], [&"round_shield", 104]], 6.0],
	]
	for c in cases:
		var items: Array = []
		for pair in c[0]:
			items.append(H._compiled(int(pair[1]), String(pair[0]), {"block": real[pair[0]]}))
		var spec := H._spec(100.0, items)
		if float(c[1]) > 0.0:
			spec.baseline = StatSet.new()
			spec.baseline.set_base(BattleStats.BLOCK, StatMath.from_float(float(c[1])))
		var rt := CombatantRuntime.from_spec(spec, 1)
		var today := rt.stat(BattleStats.BLOCK, 0)
		var map := _shield_map(rt.block_layers, db)
		var off := G.compute(G.input_from_layers(rt.block_layers, false, map))
		var on := G.compute(G.input_from_layers(rt.block_layers, true, map))
		var sum := 0.0
		var top := 0.0
		for pair in c[0]:
			sum += real[pair[0]]
			top = maxf(top, real[pair[0]])
		var want := maxf(top + (sum - top) * 0.4, float(c[1]))
		t.eq([off["win"], off["win_uid"]], [today, int(rt.block_layers[0]["uid"])], "%s：关闭时与今天的格挡和生效编号相同" % str(c[0]))
		t.eq(on["win"], StatMath.from_float(want), "%s：马库斯 %.1f" % [str(c[0]), want])


## Which layers are shields, by the item definition (Codex A1 ruling 2: the caller passes the whole table)
static func _shield_map(layers: Array, db: ItemDatabase) -> Dictionary:
	var map := {}
	for l in layers:
		var uid := int(l["uid"])
		if uid > 0:
			var d := db.get_def(StringName(l["id"]))
			map[uid] = d != null and d.has_tag(&"shield")
	return map


static func run_not_shield(t: TestCase) -> void:
	t.begin("P07-L2-19 A1 · 裁定 2：按物品定义判盾，缺失或不明的物品层不当盾，保留原编号作独立来源；不凭正编号推断")
	var db := ItemDatabase.new()
	db.load_dir()
	for c in [[6.0, 7, G.WIN_GROUP, 101], [8.0, 8, G.WIN_OTHER, 103]]:
		var items: Array = [H._compiled(101, "round_shield", {"block": 5.0}), H._compiled(102, "round_shield", {"block": 5.0}),
			H._compiled(103, "shortsword", {"block": float(c[0])})]
		var rt := CombatantRuntime.from_spec(H._spec(100.0, items), 1)
		var map := _shield_map(rt.block_layers, db)
		t.eq(map, {101: true, 102: true, 103: false}, "短剑不是盾")
		var on := G.compute(G.input_from_layers(rt.block_layers, true, map))
		t.eq([on["win"], on["win_from"], on["win_uid"], on["group"], on["other_uid"], on["other_kind"]],
			[int(c[1]) * ONE, c[2], c[3], 7 * ONE, 103, G.SRC_ITEM], "短剑带 %s 格挡：盾组 7 只含两面圆盾，短剑作独立来源保留编号 103" % str(c[0]))
		var off := G.compute(G.input_from_layers(rt.block_layers, false, map))
		t.eq([off["win"], off["win_uid"]], [rt.stat(BattleStats.BLOCK, 0), int(rt.block_layers[0]["uid"])], "关闭时与今天相同")
	var layers := [{"uid": 101, "id": &"round_shield", "value": 5 * ONE}, {"uid": 102, "id": &"round_shield", "value": 5 * ONE}]
	var bare := G.compute(G.input_from_layers(layers, true))
	t.eq([bare["group"], bare["other_value"], bare["other_kind"], (bare["kept"] as Array).size()],
		[0, 5 * ONE, G.SRC_ITEM, 0], "没给身份表：两层都不当盾，只按独立来源取最高 5（不从正编号推断是盾）")
	var known := G.compute(G.input_from_layers(layers, true, {101: true, 102: true}))
	t.eq(known["win"], 7 * ONE, "给了身份表：两面圆盾 7")


static func run_clean(t: TestCase) -> void:
	t.begin("P07-L2-19 A1 · 纯计算：不取全局随机、不动物品编号、输入原样不变")
	var uid0 := ItemInstance._next_uid
	seed(20261219)
	var want := randi()
	seed(20261219)
	var input := {"on": true, "shields": [_sh(1, 5), _sh(2, 5), _sh(2, 5), _sh(3, 0)], "others": [{"uid": 0, "value": 6 * ONE}]}
	var keep := input.duplicate(true)
	for _i in 5:
		G.compute(input)
	t.eq([randi() == want, ItemInstance._next_uid == uid0, input == keep], [true, true, true], "随机流、编号、输入都没动")

extends RefCounted
## MOD-345：同档对战样本配对与胜率分母。实池小样本逐场回查木桩序号、造敌档、敌人内容、种子与结果，汇总与原 cell 同；
## 同档不同构筑面对同一串敌人；场数不整除、无可用敌人、平局、零胜、难度盖章、兵刃变体；跳过项、有效场次、胜场分母、
## 极差表范围；同种子换构筑顺序复跑，列首个不匹配场次。

const K := preload("res://core/run/mod_345/mod345_keys.gd")
const M := preload("res://core/run/mod_345/mod345_matched.gd")


static func _ctx() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var marcus := ContentPaths.load_asset("characters", String(ArchetypeBuilder.CHARACTER)) as CharacterDef
	var node := MapNode.new()
	node.id = 0
	node.type = &"battle"
	return {"items": items, "enemies": enemies, "pool": pool, "marcus": marcus, "node": node}


static func _specs(c: Dictionary, arch: StringName, seeds: int) -> Array[CombatantSpec]:
	var two: Array[StringName] = [arch]
	var d := ArchetypeBuilder.build(c["pool"], c["items"], [0, 5] as Array[int], c["marcus"], seeds, two)
	var out: Array[CombatantSpec] = []
	var keys: Array = d.keys()
	keys.sort()
	for k in keys:
		if int(d[k]["bracket"]) == 0:
			out.append(DummyBuilder.compile(d[k], c["items"]))
	return out


static func _cell(c: Dictionary, specs: Array[CombatantSpec], tier: int, n: int, sd: int, limit: float = BattleSim.DEFAULT_TIME_LIMIT, stamp: Dictionary = {}) -> Dictionary:
	return BalanceMatrix.cell(specs, c["pool"], c["enemies"], c["items"], c["node"], tier, n, sd, limit, null, [], {}, stamp)


static func _tr(c: Dictionary, specs: Array[CombatantSpec], tier: int, n: int, sd: int, limit: float = BattleSim.DEFAULT_TIME_LIMIT, stamp: Dictionary = {}) -> Dictionary:
	return M.trace(specs, c["pool"], c["enemies"], c["items"], c["node"], tier, n, sd, limit, null, stamp)


static func _same_cell(t: TestCase, a: Dictionary, b: Dictionary, tag: String) -> void:
	var ok := int(a["fights"]) == int(b["fights"]) and int(a["wins"]) == int(b["wins"]) and int(a["draws"]) == int(b["draws"])
	for k in ["rate", "duration", "hp_left"]:
		ok = ok and absf(float(a[k]) - float(b[k])) < 1e-9
	t.check(ok, "%s：有效场次、胜、平、胜率、时长、余血与原 cell 同（%s）" % [tag, str(b)])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-345 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var c := _ctx()
	var specs := _specs(c, &"burst", 1)
	t.eq(M.trace(specs, c["pool"], c["enemies"], c["items"], c["node"], 0, 2, 1, BattleSim.DEFAULT_TIME_LIMIT, null, {}, false, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-345 · 实池：逐场回查与原 cell 同；同档不同构筑面对同一串敌人；场数不整除时每份木桩场数不等")
	var c := _ctx()
	var burst := _specs(c, &"burst", 2)
	var shield := _specs(c, &"shield", 2)
	t.eq([burst.size(), shield.size()], [2, 2], "两路各两份木桩（两个种子）")
	for tier in [0, 2]:
		var a := _tr(c, burst, tier, 5, 3)
		var b := _tr(c, shield, tier, 5, 3)
		_same_cell(t, a["cell_view"], _cell(c, burst, tier, 5, 3), "burst 档 %d" % tier)
		_same_cell(t, b["cell_view"], _cell(c, shield, tier, 5, 3), "shield 档 %d" % tier)
		t.eq(M.pair(a, b), {"same": true}, "档 %d：两路五场的种子、敌人、内容、跳过逐场相同" % tier)
		t.eq(a["per_spec"], {0: 3, 1: 2}, "档 %d：5 场不整除 2 份木桩，第 0 份 3 场、第 1 份 2 场" % tier)
		var outcomes := 0
		for r in a["rows"]:
			outcomes += 1 if r["outcome"] != "" else 0
		t.eq(outcomes, int(a["built"]), "档 %d：每个有效场次都有结果" % tier)
		t.eq(int(a["wins"]) + int(a["draws"]) + int(a["losses"]), int(a["built"]), "档 %d：胜 + 平 + 负 = 有效场次" % tier)
	var x := _tr(c, burst, 1, 4, 9)
	var y := _tr(c, burst, 2, 4, 9)
	t.check(not M.pair(x, y)["same"] and M.pair(x, y)["i"] == 0, "不同档：第 0 场就不同（种子带档）")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-345 · 同种子换构筑顺序复跑：敌人串不变，首个不匹配场次落在木桩轮换上")
	var c := _ctx()
	var specs := _specs(c, &"burst", 2)
	var rev: Array[CombatantSpec] = [specs[1], specs[0]]
	var a := _tr(c, specs, 1, 4, 5)
	var b := _tr(c, rev, 1, 4, 5)
	t.eq(M.pair(a, b), {"same": true}, "换顺序：四场的敌人与内容逐场相同")
	var again := _tr(c, specs, 1, 4, 5)
	t.eq(M.pair(a, again, ["seed", "enemy", "key", "spec", "outcome", "duration"]), {"same": true}, "原顺序复跑：逐场结果相同")
	var d := M.pair(a, b, ["spec", "outcome", "duration"])
	t.check(d["same"] or int(d["i"]) >= 0, "换顺序后首个结果不同的场次：%s" % str(d))
	t.eq(a["per_spec"], b["per_spec"], "两种顺序每个位置上的场数相同（按位置轮换，不跟着构筑走）")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-345 · 无可用敌人、平局、零胜、难度盖章：跳过项、有效场次、胜场分母")
	var c := _ctx()
	var specs := _specs(c, &"burst", 1)
	var empty := (c["pool"] as EnemyPool).duplicate(true) as EnemyPool
	empty.entries.clear()
	var e := M.trace(specs, empty, c["enemies"], c["items"], c["node"], 0, 3, 1)
	t.eq([e["why"], e["built"], e["skipped"], e["rate"], e["hp_left"]], ["no_fights", 0, 3, null, null], "无可用敌人：三场都跳过，不报胜率")
	t.eq(e["rows"].map(func(r: Dictionary) -> String: return r["skip"]), ["no_entry", "no_entry", "no_entry"], "跳过原因：挑不到敌人")
	var oc := BalanceMatrix.cell(specs, empty, c["enemies"], c["items"], c["node"], 0, 3, 1)
	t.eq([oc["fights"], oc["rate"]], [0, 0.0], "原 cell 没有分母时报胜率 0（看不出是没打还是全输）")
	var dr := _tr(c, specs, 3, 3, 2, 0.5)
	t.eq([dr["draws"], dr["wins"], dr["hp_left"]], [3, 0, null], "时限 0.5 秒：三场都平，零胜不报余血")
	_same_cell(t, dr["cell_view"], _cell(c, specs, 3, 3, 2, 0.5), "平局")
	var plain := _tr(c, specs, 0, 4, 4)
	var hard := _tr(c, specs, 0, 4, 4, BattleSim.DEFAULT_TIME_LIMIT, {EnemyKit.HP_MULT: 20.0})
	t.eq(M.pair(plain, hard, ["seed", "enemy"]), {"same": true}, "盖章不改挑到的敌人")
	var pk := M.pair(plain, hard)
	t.eq([pk["same"], pk["i"], pk["field"]], [false, 0, "key"], "盖章写进内容：第 0 场内容就不同")
	t.check(String(hard["rows"][0]["key"]).contains(EnemyKit.HP_MULT), "内容里有生命倍率")
	t.check(int(hard["wins"]) < int(plain["wins"]), "生命 ×20：胜场 %d → %d" % [plain["wins"], hard["wins"]])
	_same_cell(t, hard["cell_view"], _cell(c, specs, 0, 4, 4, BattleSim.DEFAULT_TIME_LIMIT, {EnemyKit.HP_MULT: 20.0}), "盖章")


static func run_variants(t: TestCase) -> void:
	t.begin("MOD-345 · 兵刃变体与极差表范围：变体不进同段极差")
	var c := _ctx()
	var brackets: Array[int] = [0, 5]
	var two: Array[StringName] = [&"burst", &"shield"]
	var dummies := ArchetypeBuilder.build(c["pool"], c["items"], brackets, c["marcus"], 1, two)
	var sun := ContentPaths.load_asset("faiths", String(ArchetypeBuilder.SUN)) as FaithDef
	dummies.merge(ArchetypeBuilder.build_variants(c["pool"], c["items"], brackets, c["marcus"], sun, 1))
	var result := BalanceMatrix.run(dummies, c["pool"], c["enemies"], c["items"], 2, 3)
	var sp := M.spread(result)
	var cell: Dictionary = sp["0/%d" % int(result["tiers"][0])]
	t.eq(cell["members"], ["burst", "shield"], "同段同档极差只比两路流派")
	t.eq((cell["excluded"] as Array).size(), (result["groups"] as Dictionary).size(), "兵刃变体 %d 路都排除在外" % cell["excluded"].size())
	var md := BalanceMatrix.markdown(result, "x", [] as Array[String])
	var line := md.get_slice("## 四", 1).get_slice("## 五", 0)
	var r: Variant = cell["range"]
	t.check(r != null and (line.contains("%.0f（" % (float(r) * 100.0)) or line.contains("0（都是")), "极差 %s 与原表四对得上" % str(r))

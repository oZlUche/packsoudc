## MOD-280 高危区内部连通与出入口计数（[Mod280Config] [Mod280Gates] [Mod280Run]）：真实生成图（free_mode 开局）与手搭图，原 ZoneRules.validate；
## 同点多边、两点共用外邻、跨环相连、绕区外才连通、零出口、中危区、规模分档相邻值、老图无规则；逐区比原失败项；不改边、危险级别或随机流。
extends RefCounted


## 点 0..n-1；dangers[i]；edges 成对；zones {id: [ids]}
static func _g(dangers: Array, edges: Array, zones: Dictionary, rules: Variant = null) -> MapGraph:
	var g := MapGraph.new()
	for i in dangers.size():
		var n := MapNode.new()
		n.id = i
		n.type = &"battle"
		n.danger = int(dangers[i])
		n.layout = {"ring": i % 3}
		g.add_node(n)
	for p in edges:
		g.connect_nodes(p[0], p[1])
	for z in zones:
		g.zones[z] = {"node_ids": zones[z]}
	if rules is Dictionary:
		g.layout_meta["zone_rules"] = rules
	return g


static func _row(rep: Dictionary, zid: String) -> Dictionary:
	for r in rep["rows"]:
		if String(r["zone"]) == zid:
			return r
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-280 · 开关：缺省开，关 / 非布尔只停明细（仍给原结论），未知键留着，存读")
	t.eq(Mod280Config.from({}).why(), "", "缺省开")
	t.eq(Mod280Config.from({"zone.gate_detail": false}).why(), "off", "关")
	t.eq(Mod280Config.from({"zone.gate_detail": 1}).why(), "invalid", "非布尔")
	t.eq(Mod280Config.from({"zone.gate_detail": true, "u": 1}).unknown, {"u": 1}, "未知键留着")
	t.eq(Mod280Run.restore(Mod280Run.save(Mod280Config.from({"zone.gate_detail": false}))).why(), "off", "存读")
	var g := _g([0, 2, 2, 2], [[0, 1], [1, 2], [2, 3]], {"h": [1, 2, 3]})
	var rep := Mod280Gates.report(g, Mod280Config.from({"zone.gate_detail": false}))
	t.eq([String(rep["why"]), (rep["rows"] as Array).size(), rep["orig"]], ["plain:off", 0, {}], "关：只给原结论")


static func run_same_node_edges(t: TestCase) -> void:
	t.begin("MOD-280 · 同点多边：一个区内点有三条路通区外 —— 只算一个口（按点去重），跨界边 3 条，口上记 3；原 validate 不挂")
	# 1 2 3 高危；1 连 0、4、5 三个区外点
	var g := _g([0, 2, 2, 2, 0, 0], [[0, 1], [1, 4], [1, 5], [1, 2], [2, 3]], {"h": [1, 2, 3]})
	var rep := Mod280Gates.report(g)
	var r := _row(rep, "h")
	t.eq([r["gates"], (r["crossing"] as Array).size(), int(r["gate_edges"][1]), r["outside"], r["fails"]], [[1], 3, 3, [0, 4, 5], []], "一个口、三条边")
	t.eq([bool(rep["ok"]), rep["orig"]], [true, {}], "与原一致：不挂")


static func run_shared_outside(t: TestCase) -> void:
	t.begin("MOD-280 · 两点共用外邻：区内 1、3 都连区外 0 —— 两个口、一个外邻；3 个点上限 2 → 不挂；再多一个口（3 个）→ zone_gate，与原一致")
	var g := _g([0, 2, 2, 2, 0], [[0, 1], [0, 3], [1, 2], [2, 3]], {"h": [1, 2, 3]})
	var r := _row(Mod280Gates.report(g), "h")
	t.eq([r["gates"], r["outside"], int(r["cap"]), r["fails"]], [[1, 3], [0], 2, []], "两个口、共用外邻 0")
	g.connect_nodes(2, 4)
	var rep := Mod280Gates.report(g)
	t.eq([_row(rep, "h")["gates"], _row(rep, "h")["fails"], rep["orig"], bool(rep["ok"])], [[1, 2, 3], ["zone_gate"], {"h": ["zone_gate"]}, true], "三个口：挂 zone_gate，同原")


static func run_rings(t: TestCase) -> void:
	t.begin("MOD-280 · 跨环相连：区内点分在不同环（layout.ring）上，靠区内边连着 —— 连通、不挂（环只是摆放，不影响判定）")
	var g := _g([0, 2, 2, 2, 2], [[0, 1], [1, 2], [2, 3], [3, 4]], {"h": [1, 2, 3, 4]})
	var rings := {}
	for id in [1, 2, 3, 4]:
		rings[int(g.get_node(id).layout["ring"])] = true
	var r := _row(Mod280Gates.report(g), "h")
	t.check(rings.size() > 1, "区内跨 %d 个环" % rings.size())
	t.eq([bool(r["connected"]), r["fails"]], [true, []], "连通、不挂")


static func run_via_outside(t: TestCase) -> void:
	t.begin("MOD-280 · 绕区外才连通：区内两段只经区外的点相连 —— 区内不连通（zone_connected），记 via_outside；完全断开时 via_outside 为假；与原一致")
	var g := _g([0, 2, 2, 0, 2, 2], [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]], {"h": [1, 2, 4, 5]})
	var rep := Mod280Gates.report(g)
	var r := _row(rep, "h")
	t.eq([bool(r["connected"]), bool(r["via_outside"]), r["fails"].has("zone_connected"), bool(rep["ok"])], [false, true, true, true], "绕区外：不连通、via_outside")
	var cut := _g([0, 2, 2, 0, 2, 2], [[0, 1], [1, 2], [3, 4], [4, 5]], {"h": [1, 2, 4, 5]})
	var r2 := _row(Mod280Gates.report(cut), "h")
	t.eq([bool(r2["connected"]), bool(r2["via_outside"])], [false, false], "完全断开：via_outside 假")


static func run_zero_gate(t: TestCase) -> void:
	t.begin("MOD-280 · 零出口：区和外面一条路都没有 —— 口 0，zone_gate（下限 1）；与原一致")
	var g := _g([0, 2, 2, 2], [[1, 2], [2, 3]], {"h": [1, 2, 3]})
	var rep := Mod280Gates.report(g)
	t.eq([_row(rep, "h")["gates"], _row(rep, "h")["fails"], rep["orig"], bool(rep["ok"])], [[], ["zone_gate"], {"h": ["zone_gate"]}, true], "零出口挂 zone_gate")


static func run_mid(t: TestCase) -> void:
	t.begin("MOD-280 · 中危区：规模、口数、连通都不合也不判（标 mid），原 validate 也不挂")
	var g := _g([0, 1, 1, 0, 1], [[0, 1], [1, 3], [3, 4], [0, 4], [2, 0], [2, 3]], {"m": [1, 2, 4]})
	var rep := Mod280Gates.report(g)
	var r := _row(rep, "m")
	t.eq([String(r["kind"]), r["fails"], rep["orig"], bool(rep["ok"])], ["mid", [], {}, true], "中危不判")
	t.check((r["gates"] as Array).size() > 0, "明细照列：口 %s" % str(r["gates"]))


static func run_size_steps(t: TestCase) -> void:
	t.begin("MOD-280 · 规模分档相邻值：4 点上限 2 / 5 点上限 3 / 6 点上限 3 / 7 点上限 4；规模 2、10 越界挂 zone_size；全部与原一致")
	var rules := ZoneRules.new()
	t.eq([rules.max_gates_for(3), rules.max_gates_for(4), rules.max_gates_for(5), rules.max_gates_for(6), rules.max_gates_for(7), rules.max_gates_for(9), rules.max_gates_for(12)], [2, 2, 3, 3, 4, 4, 4], "分档")
	for size in [2, 3, 4, 5, 6, 7, 9, 10]:
		# 一条链 1..size，每个区内点都连一个区外点 0 → 口数 = size
		var dangers := [0]
		var edges := []
		var ids := []
		for i in size:
			dangers.append(2)
			ids.append(i + 1)
			edges.append([0, i + 1])
			if i > 0:
				edges.append([i, i + 1])
		var rep := Mod280Gates.report(_g(dangers, edges, {"h": ids}))
		var r := _row(rep, "h")
		var want := []
		if size < 3 or size > 9:
			want.append("zone_size")
		if size > ZoneRules.new().max_gates_for(size):
			want.append("zone_gate")
		t.eq([r["fails"], bool(rep["ok"])], [want, true], "规模 %d（口 %d / 上限 %d）" % [size, size, int(r["cap"])])


static func run_rules_from_graph(t: TestCase) -> void:
	t.begin("MOD-280 · 老图无规则用默认；图上写了规则（最多 4 点、4 点上限 1）照图上的；与原一致")
	var plain := _g([0, 2, 2, 2, 2], [[0, 1], [0, 2], [1, 2], [2, 3], [3, 4]], {"h": [1, 2, 3, 4]})
	var rep := Mod280Gates.report(plain)
	t.eq([String(rep["rules_from"]), int(rep["rules"]["max_size"]), _row(rep, "h")["fails"]], ["default", 9, []], "老图：默认、不挂")
	var strict := _g([0, 2, 2, 2, 2], [[0, 1], [0, 2], [1, 2], [2, 3], [3, 4]], {"h": [1, 2, 3, 4]}, {"min_size": 2, "max_size": 3, "max_gates_by_size": {"4": 1}})
	var rep2 := Mod280Gates.report(strict)
	t.eq([String(rep2["rules_from"]), _row(rep2, "h")["fails"], bool(rep2["ok"])], ["graph", ["zone_size", "zone_gate"], true], "图上的规则：挂规模与口数，同原")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-280 · 真实生成图（free_mode 开局 10 个种子）：逐区与原 validate 一致；图一字不动、本局随机数不动")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var zones := 0
	var high := 0
	var bad := 0
	for s in range(1, 11):
		var run := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
		var rng_before := JSON.stringify(run.rng.to_dict())
		var before := JSON.stringify(run.map.to_dict())
		var rep := Mod280Gates.report(run.map)
		zones += (rep["rows"] as Array).size()
		for r in rep["rows"]:
			if String(r["kind"]) == "high":
				high += 1
		if not bool(rep["ok"]) or JSON.stringify(run.map.to_dict()) != before or JSON.stringify(run.rng.to_dict()) != rng_before:
			bad += 1
	t.check(zones > 0, "10 张图共 %d 片区（高危 %d）" % [zones, high])
	t.eq(bad, 0, "逐区一致、图与随机数不动")

## MOD-504：格阵形状预检与双端目标落位；独立列全部问题、推算入口 / 终点 / 额外点，与原预检、铺点和最终校验对照
extends RefCounted

const X := preload("res://core/run/mod_504/mod504_shape.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod504Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod504Config.from({"map.shape_check_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod504Config.from({"map.shape_check_detail": "yes"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod504Config.from({"map.shape_check_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod504Run.restore(JSON.parse_string(JSON.stringify(Mod504Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod504Run.restore({"mod504": 3}).why(), "", "坏存档回缺省")


static func _by() -> Dictionary:
	var by := {}
	for s: Dictionary in X.scenes():
		by[s["name"]] = X.run_scene(s)
	return by


static func run_precheck(t: TestCase) -> void:
	t.begin("预检：原第一条与独立第一条一致；多处问题只报第一条")
	var by := _by()
	for k: String in by:
		t.eq(by[k]["bad"], [], k)
	var multi: Dictionary = by["多处问题只报第一条"]
	t.eq((multi["mine"] as Array).map(func(p: Array) -> String: return p[0]), ["goal_col", "goal_type", "entry", "orientation"], "独立列出四处")
	t.eq(String(multi["pre"]), "终点的列 7 不在最后一层的格子里", "原只回第一条")
	t.eq(String(by["首行目标占满"]["mine"][0][0]), "first_full", "首行余位")
	t.eq(String(by["额外点越层"]["mine"][0][0]), "extra", "额外点越层")
	t.eq(String(by["空行"]["mine"][0][0]), "empty_row", "空行")
	t.eq(String(by["只有一层"]["pre"]), "至少两层", "只有一层")
	t.eq(by["额外点类型未知"]["late"].map(func(p: Array) -> String: return p[0]), ["extra_col"], "类型未知的额外点列越界也不查")


static func run_places(t: TestCase) -> void:
	t.begin("落位：单端匀放、双端离正中最近、终点顺序、额外点放下 / 跳过；同种子复跑一致")
	var by := _by()
	t.eq(by["单端两个出生点"]["entries"], [[0, 0], [0, 4]], "单端两个：两头")
	t.eq(by["单端一个出生点"]["entries"], [[0, 2]], "单端一个：正中")
	t.eq(by["双端"]["entries"], [[0, 1], [4, 1]], "双端：正中是终点，并列取小列")
	t.eq(by["双端"]["goals"], [[4, 2], [0, 2]], "终点：末行在前、首行在后")
	t.eq(by["首行目标只剩一位"]["entries"], [[0, 1], [4, 1]], "首行只剩一位")
	t.eq(by["额外点在网格外一列"]["extras"], [[2, 5, "rest", "放下"]], "网格外一列照放")
	t.eq(by["额外点格子已占"]["extras"], [[2, 2, "rest", "跳过（格子已占）"]], "已占格跳过")
	for k: String in by:
		var r: Dictionary = by[k]
		if r.has("entries"):
			t.check(bool(r["rerun_same"]), "%s 复跑一致" % k)
			t.eq(r["fails"], [], "%s 最终校验通过" % k)


static func run_late(t: TestCase) -> void:
	t.begin("预检没查的：末行全目标到铺点才失败；首行类型未知照铺；同列不同类型按末行")
	var by := _by()
	var full: Dictionary = by["末行全是目标的双端"]
	t.eq(String(full["pre"]), "", "预检放过")
	t.eq(String(full["build_note"]), "第 4 层除了终点没地方放出生点", "铺点失败")
	t.check(not full.has("entries"), "没出图")
	t.eq(by["首行目标类型未知"]["goal_types"], ["core", "dragon"], "认不得的类型照铺")
	t.eq(by["首末行同列不同类型"]["goal_types"], ["core", "core"], "首行按列取末行类型")
	t.eq(by["首末行同列不同类型"]["late"].map(func(p: Array) -> String: return p[0]), ["same_col"], "记下同列")


static func run_real(t: TestCase) -> void:
	t.begin("正式沙漏图：预检一致，入口 / 终点（含中轴核心）与独立推算一致")
	for r: Dictionary in X.look()["real"]:
		t.eq(r["bad"], [], "种子 %d" % r["seed"])
		t.check(bool(r["two_sided"]), "双端")
		t.eq((r["entries"] as Array).size(), 2, "两个入口")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")

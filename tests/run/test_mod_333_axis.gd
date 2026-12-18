extends RefCounted
## MOD-333：沙漏中轴附加点。用真实沙漏章节配置的副本轮换规模；对照显式与自动线段列、单侧有线、下方无空位、
## 中轴被占、收窄后越界；核每侧最近线、钟房单边、关闭核心或改回末层的图、失败说明、覆盖规则副本与原配置隔离。

const K := preload("res://core/run/mod_333/mod333_keys.gd")
const A := preload("res://core/run/mod_333/mod333_axis.gd")
const CH := "res://data/chapters/clockwork_hourglass.tres"


static func _cfg() -> HourglassMapConfig:
	return (load(CH) as ChapterDef).map_source.generator_config as HourglassMapConfig


static func _row(g: MapGraph, kind: String) -> Variant:
	for r in A.placed(g)["rows"]:
		if kind == "core" and r["type"] == "core":
			return r
		if kind == "clock" and r["event"] == String(HourglassMapConfig.CLOCK_ROOM_EVENT):
			return r
	return null


static func _variant(neck: Array, taper: int = 0, width: int = 5) -> HourglassMapConfig:
	var c := A.copy_of(_cfg())
	c.width = width
	c.taper = taper
	var cols: Array[int] = []
	cols.assign(neck)
	c.neck_cols = cols
	return c


## 生成一张真图，核附加点与 plan 一致；返回 [plan, graph]
static func _check(t: TestCase, c: HourglassMapConfig, sd: int, tag: String) -> Array:
	var p := A.plan(c)
	var g: MapGraph = HourglassMapGenerator.new().generate(c, sd)
	t.not_null(g, "%s：生成" % tag)
	if g == null:
		return [p, null]
	var core: Variant = _row(g, "core")
	if p["core"] == null:
		t.check(core == null, "%s：图上没有中轴核心" % tag)
	else:
		t.not_null(core, "%s：图上有中轴核心" % tag)
		if core != null:
			t.eq([core["row"], core["col"]], [p["core"]["row"], p["core"]["col"]], "%s：核心落在中轴行列" % tag)
			t.eq(core["link_cols"], p["core"]["links"], "%s：核心只挂每侧最近线 %s" % [tag, p["core"]["links"]])
			t.check(bool(core["goal"]), "%s：核心算终点" % tag)
	var clock: Variant = _row(g, "clock")
	if p["clock"] == null:
		t.check(clock == null, "%s：图上没有钟房（%s）" % [tag, p["clock_why"]])
	else:
		t.not_null(clock, "%s：图上有钟房" % tag)
		if clock != null:
			t.eq([clock["row"], clock["col"]], [p["clock"]["row"], p["clock"]["col"]], "%s：钟房在下方线段外一格" % tag)
			t.eq(clock["link_cols"], [int((p["down"] as Array).max())], "%s：钟房单边，只挂最下一条线" % tag)
			t.check(not bool(clock["goal"]), "%s：钟房不是终点" % tag)
			var to_core := false
			for l in clock["links"]:
				to_core = to_core or l["type"] == "core"
			t.check(not to_core, "%s：钟房不连核心" % tag)
	return [p, g]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-333 · 明细开关：缺省开、布尔照用、非布尔只停这一项；没有配置、没有这一档")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(A.scale(_cfg(), &"", {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(A.scale(null, &"")["why"], "no_config", "没有配置")
	var r := A.scale(_cfg(), &"huge")
	t.eq([r["why"], r["half_rows"], r["width"]], ["no_scale", 4, 5], "没有这一档：形状照原配置")


static func run_scales(t: TestCase) -> void:
	t.begin("MOD-333 · 真实沙漏轮换规模：中轴核心挂两侧最近线、钟房只挂下方；原配置不动")
	var base := _cfg()
	var before := [base.half_rows, base.width, JSON.stringify(base.rules.coverage), base.neck_cols.duplicate()]
	var want := {"": [4, 5, [1, 3], 2, 4], "small": [2, 5, [1, 3], 2, 4], "medium": [4, 5, [1, 3], 2, 4], "large": [6, 7, [1, 5], 3, 6]}
	for id in want:
		var s := A.scale(base, StringName(id))
		var w: Array = want[id]
		t.eq([s["half_rows"], s["width"], s["lanes"], s["axis_col"], s["lane_source"]], [w[0], w[1], w[2], w[3], "auto"], "规模 %s：层数、宽度、自动线段、中轴列" % id)
		t.eq(s["axis_row"], int(s["half_rows"]) + 1, "规模 %s：中轴行 = 半层数 + 颈部 3 层的正中" % id)
		t.check((s["neck_side"] as Array).has(int(w[2][0])) and (s["neck_side"] as Array).has(int(w[2][1])), "规模 %s：线段都在收窄后的紧挨颈部层 %s 里" % [id, s["neck_side"]])
		var p := A.plan(s["cfg"])
		t.eq([p["ok"], p["core"]["links"], p["clock"]["col"], p["clock"]["links"]], [true, w[2], w[4], [w[2][1]]], "规模 %s：推得核心挂 %s、钟房在列 %d" % [id, w[2], w[4]])
		for sd in [3, 7]:
			_check(t, s["cfg"], sd, "规模 %s 种子 %d" % [id, sd])
	t.eq([base.half_rows, base.width, JSON.stringify(base.rules.coverage), base.neck_cols], before, "轮换后原配置层数、宽度、覆盖、线段列不变")


static func run_coverage(t: TestCase) -> void:
	t.begin("MOD-333 · 覆盖规则：大型只改副本的覆盖，原配置的规则不动")
	var base := _cfg()
	var cov := JSON.stringify(base.rules.coverage)
	var s := A.scale(base, &"large")
	t.check(bool(s["rules_copied"]), "副本的规则是另一份")
	t.check(bool(s["original_kept"]), "原配置的覆盖没被改")
	t.eq([int(s["coverage"].get("rest", -1)), int(s["coverage"].get("shop", -1))], [5, 7], "副本覆盖按大型：休息 5、商店 7")
	t.eq(JSON.stringify(base.rules.coverage), cov, "原配置覆盖文本不变")
	var m := A.scale(base, &"medium")
	t.eq(JSON.stringify(m["coverage"]), cov, "中型没有覆盖：副本照原规则")


static func run_explicit(t: TestCase) -> void:
	t.begin("MOD-333 · 显式与自动线段列：同列同图；显式换列后最近线跟着换")
	var auto := A.copy_of(_cfg())
	var expl := _variant([1, 3], 1)
	t.eq(A.scale(expl, &"")["lane_source"], "explicit", "给了线段列 = 显式")
	t.eq(A.scale(auto, &"")["lane_source"], "auto", "没给 = 自动")
	var ga: MapGraph = HourglassMapGenerator.new().generate(auto, 5)
	var ge: MapGraph = HourglassMapGenerator.new().generate(expl, 5)
	t.eq(JSON.stringify(ge.to_dict()), JSON.stringify(ga.to_dict()), "显式 [1, 3] 与自动同列：同种子同图")
	var four := _check(t, _variant([0, 1, 3, 4], 1), 5, "显式四条 [0, 1, 3, 4]")
	t.eq(four[0]["core"]["links"], [1, 3], "四条线：每侧只挂最近那条（上 1、下 3）")
	var wide := _check(t, _variant([0, 3], 1), 5, "显式 [0, 3]")
	t.eq([wide[0]["core"]["links"], wide[0]["clock"]["col"]], [[0, 3], 4], "跨度变宽：核心挂 0 与 3，钟房在列 4")


static func run_sides(t: TestCase) -> void:
	t.begin("MOD-333 · 单侧有线与下方无空位：核心只挂有线那侧；不放钟房的理由")
	var up := _check(t, _variant([0, 1]), 7, "只上方 [0, 1]")
	t.eq([up[0]["core"]["links"], up[0]["clock_why"]], [[1], "no_lane_below"], "只上方：核心挂 1，下方无线不放钟房")
	var down := _check(t, _variant([3, 4]), 7, "只下方 [3, 4]")
	t.eq([down[0]["core"]["links"], down[0]["clock_why"]], [[3], "no_room_below"], "只下方贴边：核心挂 3，下方无空位不放钟房")
	var room := _check(t, _variant([4, 5], 0, 7), 7, "宽 7 只下方 [4, 5]")
	t.eq([room[0]["core"]["links"], room[0]["clock"]["col"], room[0]["clock"]["links"]], [[4], 6, [5]], "宽 7 只下方：核心挂 4，钟房在列 6 只挂 5")
	var full := _check(t, _variant([0, 1, 3, 4], 1), 7, "四条贴边")
	t.eq(full[0]["clock_why"], "no_room_below", "四条下方到边：不放钟房")
	var off := A.copy_of(_cfg())
	off.clock_room = false
	var o := _check(t, off, 7, "钟房关")
	t.eq([o[0]["core"]["links"], o[0]["clock_why"]], [[1, 3], "off"], "钟房关：核心照挂，钟房理由 off")


static func run_fail(t: TestCase) -> void:
	t.begin("MOD-333 · 失败说明：中轴被线段占、收窄后越界、超出宽度；都不给图")
	var cases := [[_variant([1, 2], 1), "中轴的核心要一格空位"], [_variant([0, 1], 1), "颈部线段落在收窄的层外"], [_variant([1, 6], 0), "超出宽度"]]
	for x in cases:
		var p := A.plan(x[0])
		t.check(not p["ok"] and String(p["note"]).contains(x[1]), "推不出：%s" % p["note"])
		t.eq([p["core"], p["clock"]], [null, null], "失败时不推附加点")
		var gen := HourglassMapGenerator.new()
		t.check(gen.generate(x[0], 3) == null, "生成器同样不出图（%s）" % x[1])
	var shifted := _variant([0, 1], 0)
	t.check(A.plan(shifted)["ok"], "同一组线段不收窄（taper 0）就能放：越界是收窄造成的")


static func run_core_off(t: TestCase) -> void:
	t.begin("MOD-333 · 关闭核心或改回末层：没有中轴附加点；末层时核心是对侧正中的终点")
	var none := A.copy_of(_cfg())
	none.with_core = false
	var a := _check(t, none, 3, "关闭核心")
	t.eq([a[0]["core_where"], a[0]["clock_why"], a[0]["goals"].values().has("core")], ["none", "no_axis_core", false], "关闭核心：无核心无钟房")
	if a[1] != null:
		t.eq(A.placed(a[1])["rows"], [], "关闭核心：图上没有中轴点")
	var last := A.copy_of(_cfg())
	last.axis_core = false
	var b := _check(t, last, 3, "改回末层")
	t.eq([b[0]["core_where"], b[0]["goals"].get(2, "")], ["last_row", "core"], "末层：核心在对侧正中列 2")
	if b[1] != null:
		t.eq(A.placed(b[1])["rows"], [], "末层：图上没有中轴点")
		var cores := 0
		for id in b[1].goal_ids:
			if b[1].get_node(id).type == &"core":
				cores += 1
		t.eq(cores, 1, "末层：只有一个核心终点")

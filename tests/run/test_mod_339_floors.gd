extends RefCounted
## MOD-339：塔形层宽推导与核心定位。默认塔、奇偶底宽、限定层数提前收窄至单列、固定宽度有限层、无收窄又不限层数、底宽不足；
## 分开核形状拒绝和建图失败；逐层比默认撤离层、顶层多列取中、核心位置、单向起始层、读回与配置副本。

const K := preload("res://core/run/mod_339/mod339_keys.gd")
const F := preload("res://core/run/mod_339/mod339_floors.gd")


static func _cfg(base: int = 7, shrink: int = 1, floors: int = 0, sync_rows: bool = true) -> TowerMapConfig:
	var c := TowerMapConfig.sample()
	c.base_width = base
	c.shrink_per_row = shrink
	c.floors = floors
	if sync_rows:
		c.rules.extract_rows = c.default_extract_rows()
	return c


static func _gen_check(t: TestCase, sh: Dictionary, sd: int, tag: String) -> Dictionary:
	var g: MapGraph = TowerMapGenerator.new().generate(sh["cfg"], sd)
	t.not_null(g, "%s 种子 %d：生成" % [tag, sd])
	if g == null:
		return {}
	var pl := F.placed(g)
	var cmp := F.compare(sh, pl)
	t.check(cmp["cols_ok"], "%s 种子 %d：每层实占列都在居中可选列里 %s" % [tag, sd, str(cmp["rows"].map(func(x: Dictionary) -> Array: return x["used"]))])
	t.check(cmp["core_ok"], "%s 种子 %d：唯一核心在塔顶列 %d" % [tag, sd, sh["core_col"]])
	if (sh["widths"] as Array).back() == 1:
		t.eq(cmp["top_others"], [], "%s 种子 %d：单列塔顶只有核心" % [tag, sd])
	else:
		t.check(not (cmp["top_others"] as Array).has(int(sh["core_col"])), "%s 种子 %d：顶层多列，其余格 %s 照常铺点" % [tag, sd, cmp["top_others"]])
	t.check(bool(pl["core"][0]["goal"]) if not (pl["core"] as Array).is_empty() else false, "%s 种子 %d：核心是终点" % [tag, sd])
	t.check(cmp["extract_ok"], "%s 种子 %d：撤离点都在规则层 %s（实落 %s）" % [tag, sd, sh["rule_extract_rows"], pl["extracts"]])
	t.check(cmp["one_way_ok"], "%s 种子 %d：有向的层间路不低于起始层 %d" % [tag, sd, sh["one_way_from_row"]])
	t.eq((pl["rows"] as Array).size(), (sh["widths"] as Array).size(), "%s 种子 %d：层数与推算同" % [tag, sd])
	var back := F.placed(MapGraph.from_dict(g.to_dict()))
	t.eq(JSON.stringify(back), JSON.stringify(pl), "%s 种子 %d：存档读回后逐层明细不变" % [tag, sd])
	t.eq(pl["meta_cells"], sh["rows"].map(func(x: Dictionary) -> Array: return x["cols"]), "%s 种子 %d：图上记的每层格与推算可选列同" % [tag, sd])
	return pl


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-339 · 明细开关：缺省开、布尔照用、非布尔只停这一项；没有配置")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(F.shape(_cfg(), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(F.shape(null)["why"], "no_config", "没有配置")


static func run_default(t: TestCase) -> void:
	t.begin("MOD-339 · 默认塔：7 / 5 / 3 / 1 居中，塔顶核心列 3，默认撤离层 2，单向从第 0 层起；原配置不动")
	var c := TowerMapConfig.sample()
	var before := [c.base_width, c.shrink_per_row, c.floors, Array(c.rules.extract_rows), c.one_way_from_floor]
	var sh := F.shape(c)
	t.eq([sh["why"], sh["widths"], sh["rows"].map(func(x: Dictionary) -> int: return x["offset"]), sh["core_col"]], ["ok", [7, 5, 3, 1], [0, 1, 2, 3], 3], "宽度、偏移、核心列")
	t.eq([sh["default_extract_rows"], sh["rule_extract_rows"], sh["one_way"], sh["one_way_from_row"]], [[2], [2], true, 0], "默认撤离层 = 正中层 2，规则同；单向从 0 层")
	t.eq(sh["shape_rows"], sh["rows"].map(func(x: Dictionary) -> Array: return x["cols"]), "推算的可选列与生成器形状逐层同")
	t.eq(sh["shape_goals"], {3: &"core"}, "形状只在顶层列 3 放核心")
	for sd in [3, 7]:
		var pl := _gen_check(t, sh, sd, "默认")
		if not pl.is_empty():
			t.eq(pl["directed_from"], 0, "默认 种子 %d：有向路从第 0 层起" % sd)
	t.eq([c.base_width, c.shrink_per_row, c.floors, Array(c.rules.extract_rows), c.one_way_from_floor], before, "原配置不变（只在副本上算与生成）")
	t.check(sh["cfg"] != c, "生成用的是副本")


static func run_widths(t: TestCase) -> void:
	t.begin("MOD-339 · 奇偶底宽、限定层数提前收窄至单列、固定宽度有限层：顶层多列取中（偶数偏左）")
	var cases := [
		["偶数底宽 6", _cfg(6, 1, 0), [6, 4, 2], [0, 1, 2], 2, [1]],
		["奇数底宽 9", _cfg(9, 1, 0), [9, 7, 5, 3, 1], [0, 1, 2, 3, 4], 4, [2]],
		["底宽 5 限 5 层", _cfg(5, 1, 5), [5, 3, 1, 1, 1], [0, 1, 2, 2, 2], 2, [2]],
		["固定宽 7 限 3 层", _cfg(7, 0, 3), [7, 7, 7], [0, 0, 0], 3, [1]],
		["固定宽 6 限 2 层", _cfg(6, 0, 2), [6, 6], [0, 0], 2, [1]],
		["限 2 层不到塔尖", _cfg(7, 1, 2), [7, 5], [0, 1], 3, [1]],
	]
	for x in cases:
		var sh := F.shape(x[1])
		t.eq([sh["why"], sh["widths"], sh["rows"].map(func(r: Dictionary) -> int: return r["offset"]), sh["core_col"], sh["default_extract_rows"]],
			["ok", x[2], x[3], x[4], x[5]], "%s：宽度、偏移、核心列、默认撤离层" % x[0])
		t.eq(sh["shape_rows"], sh["rows"].map(func(r: Dictionary) -> Array: return r["cols"]), "%s：与生成器形状逐层同" % x[0])
		for sd in [3, 7]:
			_gen_check(t, sh, sd, x[0])


static func run_refused(t: TestCase) -> void:
	t.begin("MOD-339 · 形状拒绝：无收窄又不限层数、底宽不足；生成器同样不出图")
	var cases := [["无收窄不限层", _cfg(7, 0, 0), [7]], ["底宽 0", _cfg(0, 1, 0), []], ["底宽 1", _cfg(1, 1, 0), [1]], ["底宽 2", _cfg(2, 1, 0), [2]]]
	for x in cases:
		var sh := F.shape(x[1])
		t.eq([sh["why"], sh["widths"]], ["shape_refused", x[2]], "%s：形状拒绝，只算出 %s" % [x[0], x[2]])
		t.check(String(sh["note"]).begins_with("塔至少两层"), "%s：说明 %s" % [x[0], sh["note"]])
		t.check(not sh.has("shape_rows"), "%s：没有形状" % x[0])
		t.check(TowerMapGenerator.new().generate(sh["cfg"], 3, 2) == null, "%s：生成器不出图" % x[0])
	var one := F.shape(_cfg(1, 1, 3))
	t.eq([one["why"], one["widths"], one["core_col"]], ["shape_problem", [1, 1, 1], 0], "底宽 1 但限 3 层：补成三层单列，形状给出，出生点 2 放不下")
	var one1 := _cfg(1, 1, 3)
	one1.entry_count = 1
	var sh1 := F.shape(one1)
	t.eq(sh1["why"], "ok", "同一座单列塔出生点 1：形状过")
	var g1 := TowerMapGenerator.new()
	t.check(g1.generate(sh1["cfg"], 3, 2) == null and g1.failure_tally.has(&"coverage") and not g1.failure_tally.has(&"build"), "单列三层：建得出图，但过不了校验（%s）" % str(g1.failure_tally))


static func run_build_fail(t: TestCase) -> void:
	t.begin("MOD-339 · 形状过了但建图失败：与形状拒绝分开说")
	var c := _cfg(2, 1, 2)
	c.entry_count = 3
	var sh := F.shape(c)
	t.eq([sh["why"], sh["widths"]], ["shape_problem", [2, 1]], "形状给出了，但自查不过")
	t.check(String(sh["note"]).begins_with("出生点数 3"), "说明：%s" % sh["note"])
	t.check(sh.has("shape_rows"), "形状拒绝之外：形状本身有")
	var gen := TowerMapGenerator.new()
	t.check(gen.generate(sh["cfg"], 3, 2) == null and gen.failure_tally.has(&"build"), "生成器两次都在建图一步失败")
	var ok := _cfg(2, 1, 2)
	t.eq(F.shape(ok)["why"], "ok", "同形状出生点 2：过")
	var jump := F.shape(_cfg(9, 2, 0))
	t.eq([jump["why"], jump["widths"], jump["rows"].map(func(r: Dictionary) -> int: return r["offset"]), jump["core_col"]], ["ok", [9, 5, 1], [0, 2, 4], 4], "每层收 2：形状与自查都过")
	var g2 := TowerMapGenerator.new()
	t.check(g2.generate(jump["cfg"], 3, 3) == null and g2.failure_tally.has(&"build"), "每层收 2：一次斜一列够不着上层，建图失败（%s）" % str(g2.failure_tally))


static func run_stale_rows(t: TestCase) -> void:
	t.begin("MOD-339 · 改层数后规则里的撤离层不会跟着默认层走：分开列出")
	var c := _cfg(6, 1, 0, false)
	var sh := F.shape(c)
	t.eq([sh["default_extract_rows"], sh["rule_extract_rows"]], [[1], [2]], "三层塔：默认撤离层 1，规则仍是样板四层时的 2")
	t.check(int(sh["rule_extract_rows"][0]) == (sh["widths"] as Array).size() - 1, "规则层恰是塔顶（只有核心那层）")


static func run_one_way(t: TestCase) -> void:
	t.begin("MOD-339 · 单向起始层：配置照传，负数按 0；关掉单向没有有向路")
	for x in [[2, 2], [-3, 0], [1, 1]]:
		var c := _cfg()
		c.one_way_from_floor = x[0]
		var sh := F.shape(c)
		t.eq(sh["one_way_from_row"], x[1], "起始层配 %d → %d" % x)
		var pl := _gen_check(t, sh, 5, "起始层 %d" % x[0])
		if not pl.is_empty():
			t.eq([pl["one_way_from_row"], pl["directed_from"]], [x[1], x[1]], "起始层 %d：图上记的起始层与最低有向路同" % x[0])
	var off := _cfg()
	off.one_way = false
	var pl0 := _gen_check(t, F.shape(off), 5, "单向关")
	if not pl0.is_empty():
		t.eq([pl0["one_way"], pl0["directed_from"]], [false, -1], "单向关：没有有向路")

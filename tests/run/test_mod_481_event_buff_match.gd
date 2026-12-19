extends RefCounted
## MOD-481：事件分支中的增益标签与地图增益编号。真开一局，经 RunHooks 与 NodeEvents.option_state 对照独立账。

const K := preload("res://core/run/mod_481/mod481_keys.gd")
const B := preload("res://core/run/mod_481/mod481_bench.gd")


static func _def(id: String, meta: bool, tags: Array) -> RunBuffDef:
	var d := RunBuffDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.scope = RunBuffDef.Scope.META if meta else RunBuffDef.Scope.MAP
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(x))
	d.tags = t
	return d


## 通用样本：局外 m1 带 t_a；地图 p1 带 t_a、p2 无标签、p3 带 t_b
static func _defs() -> Dictionary:
	var out := {}
	for d in [_def("m481_m1", true, ["t_a"]), _def("m481_p1", false, ["t_a"]), _def("m481_p2", false, []), _def("m481_p3", false, ["t_b"])]:
		out[(d as RunBuffDef).id] = d
	return out


static func _agree(t: TestCase, label: String, b: Mod481Bench) -> Dictionary:
	var h := b.host()
	var o := b.own()
	t.eq([h.tag, h.map, h.ok_tag, h.ok_map], [o.tag, o.map, o.tag, o.map], label + "：钩子、资格与独立账一致")
	return h


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 同编号无目标标签；异编号同标签
static func run_id_vs_tag(t: TestCase) -> void:
	var b := B.make(_defs(), [], &"t_a", &"m481_p2")
	t.check(BuffModule.of(b.run) != null, "地图 buff 模块已装")
	t.eq(_agree(t, "开局", b).ok_free, true, "无条件项可选")
	t.eq(b.grant("m481_p2"), true, "给 p2")
	var h := _agree(t, "同编号无目标标签", b)
	t.eq([h.map, h.tag], [true, false], "编号中、标签不中")
	b.grant("m481_p1")
	b.remove("m481_p2")
	h = _agree(t, "异编号同标签", b)
	t.eq([h.map, h.tag], [false, true], "编号不中、标签中")
	t.eq(b.own().tag_map, ["m481_p1"], "标签命中来源：地图 p1")
	b.dispose()


## 局外与地图同时命中；移除其一和最后一项
static func run_both_sources(t: TestCase) -> void:
	var b := B.make(_defs(), ["m481_m1"], &"t_a", &"m481_p1")
	var h := _agree(t, "只有局外", b)
	t.eq([h.tag, h.map], [true, false], "局外 m1 带标签：标签中；地图编号不中")
	b.grant("m481_p1")
	h = _agree(t, "两处同时", b)
	t.eq([b.own().tag_meta, b.own().tag_map], [["m481_m1"], ["m481_p1"]], "两个来源都列出")
	b.remove("m481_p1")
	h = _agree(t, "移除地图那一项", b)
	t.eq([h.tag, h.map], [true, false], "局外仍在：标签照中")
	var c := B.make(_defs(), [], &"t_a", &"m481_p1")
	c.grant("m481_p1")
	c.grant("m481_p3")
	c.remove("m481_p1")
	h = _agree(t, "移除最后一个带标签的", c)
	t.eq([h.tag, h.why_tag], [false, "需要特定的状态"], "标签不中，说明回退到「特定的状态」")
	var d := B.make(_defs(), ["m481_m1"], &"t_a", &"m481_m1")
	t.eq(_agree(t, "拿局外编号问地图增益", d).map, false, "局外 buff 不算地图增益编号")
	t.eq(d.grant("m481_m1"), false, "局外 buff 也给不成地图增益")
	b.dispose()
	c.dispose()
	d.dispose()


## 未接服务：裸钩子全不中
static func run_no_service(t: TestCase) -> void:
	var ctx := EventContext.new()
	var tc := HasBuffTag.new()
	tc.tag = &"t_a"
	var mc := HasMapBuff.new()
	mc.buff = &"m481_p1"
	t.eq([ctx.hooks.has(&"has_buff_tag"), ctx.hooks.has(&"has_map_buff")], [false, false], "默认钩子没接")
	t.eq([tc.check(ctx), mc.check(ctx)], [false, false], "没接服务：两条都不过")


## 说明文本：通用资产可取与缺失，中英；名称回退不改变资格
static func run_texts(t: TestCase) -> void:
	var real: RunBuffDef = load(ContentPaths.asset_file("run_buffs", "marked"))
	var defs := _defs()
	defs[real.id] = real
	var old := UiText.lang
	var rows: Array = []
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var tc := HasBuffTag.new()
		tc.tag = &"marked"
		var tm := HasBuffTag.new()
		tm.tag = &"m481_none"
		var mc := HasMapBuff.new()
		mc.buff = &"marked"
		var mm := HasMapBuff.new()
		mm.buff = &"m481_none"
		rows.append([tc.describe(), tm.describe(), mc.describe(), mm.describe()])
	UiText.lang = old
	t.eq(rows[0], ["需要「被盯上了」", "需要特定的状态", "需要「被盯上了」", "需要「数据缺失」"], "中文：有资产取名，缺资产标签回退「特定的状态」、编号回退「数据缺失」")
	t.eq(rows[1], ["Needs \"Marked\"", "Needs a particular state", "Needs \"Marked\"", "Needs \"Missing data\""], "英文同理")
	var b := B.make(defs, [], &"marked", &"marked")
	b.grant("marked")
	var h := _agree(t, "真实 marked", b)
	t.eq([h.map, h.ok_map], [true, true], "有资产名的编号照中")
	var c := B.make(_defs(), [], &"m481_none", &"m481_none")
	c.grant("m481_none")
	h = _agree(t, "缺资产", c)
	t.eq([h.ok_tag, h.ok_map, h.why_map], [false, false, "需要「数据缺失」"], "缺资产：资格只看现态，名称回退不让它变可选")
	b.dispose()
	c.dispose()


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: 1}]:
		var b := B.make(_defs(), ["m481_m1"], &"t_b", &"m481_p3", raw)
		b.grant("m481_p3")
		b.grant("m481_p2")
		outs.append(b.host())
		t.eq(b.own().is_empty(), not raw.is_empty(), "明细 %s" % str(raw))
		b.dispose()
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var b := B.make(_defs(), ["m481_m1"], &"t_a", &"m481_p1")
		b.grant("m481_p1")
		b.remove("m481_p1")
		reps.append(JSON.stringify([b.host(), b.own()]))
		b.dispose()
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")

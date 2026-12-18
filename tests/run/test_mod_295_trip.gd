extends RefCounted
## MOD-295：手绘地图导入导出的连线保真。真实规范图原文往返（跨环的边、危险区、多个出生点、岔路口）；两个出生点的小图；
## 缺段、空格、坏符号、坏的 [links] 行、不认得的段；没有段头与悬空 | 的原报错；先失败后成功不残留；
## 图往返：解析图、随机环形图、排不进行列的塔图、穿过中间点的竖边（点被覆盖）、出生点被改过；原文与原图不动。

const K := preload("res://core/run/mod_295/mod295_keys.gd")
const M := preload("res://core/run/mod_295/mod295_trip.gd")
const REAL := "res://data/authoring/maps/chapter01_v0.1.txt"
const TWO_P := "[map]\nP-A-P\n..|..\n..B..\n\n[danger]\n.....\n.....\n.....\n"
const COL := "[map]\nP-A\n|..\nR..\n|..\nB..\n\n[danger]\n...\n...\n...\n...\n...\n"


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-295 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "yes"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.check_text(TWO_P, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.check_graph(null)["why"], "no_graph", "没有图")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-295 · 真实规范图：原文往返逐字节相同、按坐标核点型 / 区号 / 边集无差；有跨环的边、危险区、多个出生点")
	var text := FileAccess.get_file_as_string(REAL).replace("\r\n", "\n")
	var keep := text
	var r := M.check_text(text)
	t.eq(r["why"], "ok", "往返无差（%s）" % r.get("error", ""))
	t.check(r["text_same"], "逐字节相同")
	t.eq(r["error"], "", "没有报错")
	var d: Dictionary = r["diff"]
	for f in d:
		t.eq(d[f], [], "差异 %s 为空" % f)
	var g := MapGridText.parse(text)
	var spans := 0
	for e in g.edges:
		if int(e.layout.get("span", 1)) > 1:
			spans += 1
	t.check(spans > 0, "有跨两环以上的竖边（%d 条）" % spans)
	t.check(g.zones.size() > 0, "有危险区（%d 片）" % g.zones.size())
	t.check(g.entry_ids.size() > 1, "多个出生点（%d 个）" % g.entry_ids.size())
	t.eq(r["nodes"], g.node_count(), "点数")
	t.eq(r["edges"], g.edges.size(), "边数")
	t.eq(text, keep, "原文不动")
	var gr := M.check_graph(g)
	t.eq([gr["why"], gr["again_same"]], ["ok", true], "图往返也无差、再导一次文本不变")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-295 · 两个 P、缺段、空格、坏符号、坏 [links] 行、不认得的段：各自说清，不当成正常图")
	var r := M.check_text(TWO_P)
	t.eq(r["why"], "ok", "两个出生点的小图往返无差")
	var g := MapGridText.parse(TWO_P)
	t.eq(g.entry_ids.size(), 2, "两个出生点")
	# 缺 [danger] 段：图一样，文本补出了段
	var miss := M.check_text("[map]\nP-A-P\n..|..\n..B..\n")
	t.eq(miss["why"], "text_changed", "缺段：图无差、文本被补出 [danger]")
	t.check((miss["rendered"] as String).contains("[danger]"), "导出补了 [danger]")
	# 空格：原解析当空格子
	var sp := M.check_text(TWO_P.replace("A-P", "A P"))
	t.eq(sp["why"], "unsupported", "空格：报不支持")
	t.eq(sp["unsupported"]["spaces"], [{"row": 0, "col": 3}], "列出空格的位置")
	# 坏符号：原解析静默跳过
	var bad := M.check_text(TWO_P.replace("..B..\n\n", "..B.Z\n\n"))
	t.eq(bad["why"], "unsupported", "坏符号：报不支持")
	t.eq(bad["unsupported"]["symbols"], [{"row": 2, "col": 4, "ch": "Z"}], "列出坏符号")
	t.check(not (bad["rendered"] as String).contains("Z"), "原导出把它写成空格子（静默丢了）")
	# 坏符号正好接着 |：原解析先报 | 悬空
	var under := M.check_text(TWO_P.replace("P-A-P", "P-Z-P"))
	t.eq(under["why"], "format", "坏符号接着 |：照原报错")
	t.check(String(under["error"]).contains("|"), "原报错说的是 |：%s" % under["error"])
	# 坏的 [links] 行与不认得的段
	var bl := M.check_text(TWO_P + "\n[links]\n0,0~2\n")
	t.eq([bl["why"], bl["unsupported"]["links"]], ["unsupported", ["0,0~2"]], "写不成两端的 links 行列出")
	var sec := M.check_text(TWO_P + "\n[notes]\nhello\n")
	t.eq([sec["why"], sec["unsupported"]["sections"]], ["unsupported", ["notes"]], "不认得的段列出")


static func run_errors(t: TestCase) -> void:
	t.begin("MOD-295 · 原报错原样带出；先失败后成功不残留前次错误")
	var v0 := M.check_text("A-V-Q0\n..|...\n..B...\n")
	t.eq(v0["why"], "format", "没有 [map] 段头：格式错误")
	t.check(String(v0["error"]).contains("[map]"), "原报错：%s" % v0["error"])
	var dang := M.check_text("[map]\nA-A\n..|\n...\n")
	t.eq(dang["why"], "format", "悬空的 |：格式错误")
	t.check(String(dang["error"]).contains("|"), "原报错：%s" % dang["error"])
	t.eq(M.check_text("")["why"], "format", "空文本：格式错误")
	var ok := M.check_text(TWO_P)
	t.eq([ok["why"], ok["error"], MapGridText.last_error], ["ok", "", ""], "随后成功：不带前次错误")


static func run_graph(t: TestCase) -> void:
	t.begin("MOD-295 · 图往返：随机环形图无差；塔图排不进行列直接报；穿过中间点的竖边覆盖了点；出生点改过；原图不动")
	for s in 4:
		var rg := RingMapGenerator.new().generate(RingMapConfig.sample(5), s)
		if rg == null:
			continue
		var rr := M.check_graph(rg)
		t.eq([rr["why"], rr["again_same"]], ["ok", true], "环形种子 %d：往返无差" % s)
	var tower := TowerMapGenerator.new().generate(TowerMapConfig.sample(), 1)
	t.eq(M.check_graph(tower)["why"], "unsupported_layout", "塔图排不进行列：直接报，不当正常图")

	var base := MapGridText.parse(COL)
	t.eq(M.check_text(COL)["why"], "ok", "竖列小图原文往返无差")
	var cut := MapGraph.from_dict(base.to_dict())
	var p := -1
	var b := -1
	for id in cut.node_ids():
		if cut.get_node(id).type == &"spawn":
			p = id
		if cut.get_node(id).type == &"core":
			b = id
	cut.connect_nodes(p, b, &"radial")
	var before := cut.to_dict()
	var rc := M.check_graph(cut)
	t.eq(rc["why"], "nodes_lost", "出生点直连核心的竖边穿过休息点：点被覆盖")
	t.eq(rc["diff"]["lost"], ["1,0"], "丢的是第 1 环第 0 列")
	t.check(not (rc["diff"]["edges_lost"] as Array).is_empty(), "连带的边也对不上")
	t.eq(cut.to_dict(), before, "原图不动")

	var two := MapGridText.parse(TWO_P)
	two.entry_ids.remove_at(1)
	var re := M.check_graph(two)
	t.eq(re["why"], "nodes_changed", "少记一个出生点：读回来又是两个")
	t.eq((re["diff"]["changed"] as Array).size(), 1, "只差一处")
	if (re["diff"]["changed"] as Array).size() == 1:
		t.eq(re["diff"]["changed"][0]["field"], "entry", "差在出生点")

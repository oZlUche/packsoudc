## QA-Entrust-Coverage#decision-266-295（MOD-295 P2）：MapGridText.render → parse。竖向长边穿过节点时用已有 [links] 保住三点三边；
## 网格文本表示不了的出生点在输出前报出点位，不静默换出生点、不改类型。正常图、显式 P、JSON 重开照旧
extends RefCounted

const LINE := "[map]\nA\n|\nV\n|\nB\n"


## 按（行，列）比坐标、类型、危险值、边、出生点
static func _shape(g: MapGraph) -> Dictionary:
	var pos := {}
	var nodes := []
	var entries := []
	for id in g.node_ids():
		var n := g.get_node(id)
		var p := Vector2i(int(n.layout["row"]), int(n.layout["col"]))
		pos[id] = p
		nodes.append([p, String(n.type), n.danger])
		if g.entry_ids.has(id):
			entries.append(p)
	var edges := []
	for e in g.edges:
		var a: Vector2i = pos[e.from_id]
		var b: Vector2i = pos[e.to_id]
		edges.append(str([a, b]) if str(a) < str(b) else str([b, a]))
	nodes.sort()
	edges.sort()
	entries.sort()
	return {"nodes": nodes, "edges": edges, "entries": entries}


static func _at(g: MapGraph, row: int, col: int) -> int:
	for id in g.node_ids():
		var lay := g.get_node(id).layout
		if int(lay["row"]) == row and int(lay["col"]) == col:
			return id
	return -1


## 编辑器里那样：解析一条竖线三点，再把首尾连上
static func _three(t: TestCase) -> MapGraph:
	var g := MapGridText.parse(LINE)
	t.not_null(g, "竖线三点解析得出来")
	if g != null:
		t.not_null(g.connect_nodes(_at(g, 0, 0), _at(g, 2, 0), &"radial"), "连上首尾 (0,0)~(2,0)")
	return g


static func run_long_spoke(t: TestCase) -> void:
	t.begin("qa-295 · 竖向长边穿过中点：写进 [links]，读回三点三边、中点仍是搜索；再导文本不变")
	var g := _three(t)
	if g == null:
		return
	var before := _shape(g)
	t.eq((before["edges"] as Array).size(), 3, "源图三边")
	var text := MapGridText.render(g)
	t.eq(MapGridText.render_error, "", "导得出：%s" % MapGridText.render_error)
	t.check(text.contains("[links]\n0,0~2,0"), "长边进了 [links]")
	t.check(text.contains("A\n|\nV\n|\nB"), "中点 V 没被 | 盖掉")
	var back := MapGridText.parse(text)
	t.not_null(back, "读回来：%s" % MapGridText.last_error)
	if back == null:
		return
	t.eq(_shape(back), before, "坐标、类型、危险值、边、出生点都相同")
	t.eq(back.get_node(_at(back, 1, 0)).type, &"search", "中点仍是搜索")
	t.eq(MapGridText.render(back), text, "再导一次文本不变")
	var json := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.eq(MapGridText.render(json), text, "过一遍 JSON 之后照样写得回去")
	t.eq(_shape(g), before, "源图没被改")


static func run_spoke_over_arc(t: TestCase) -> void:
	t.begin("qa-295 · 竖向长边穿过一段弧（中间那格是 -）：也进 [links]，不打断弧")
	var g := MapGridText.parse("[map]\n.A.\n...\nQ-S\n...\n.B.\n")
	t.not_null(g, "解析：%s" % MapGridText.last_error)
	if g == null:
		return
	t.not_null(g.connect_nodes(_at(g, 0, 1), _at(g, 2, 1), &"radial"), "连上 (0,1)~(2,1)，中间 (1,1) 是弧 Q-S 的那格 -")
	var before := _shape(g)
	var text := MapGridText.render(g)
	t.eq(MapGridText.render_error, "", "导得出：%s" % MapGridText.render_error)
	t.check(text.contains("Q-S"), "弧没被 | 打断")
	t.check(text.contains("[links]\n0,1~2,1"), "长边进了 [links]")
	var back := MapGridText.parse(text)
	t.not_null(back, "读回来")
	if back != null:
		t.eq(_shape(back), before, "点、弧、长边都在，没多出岔路口")


static func run_spawn(t: TestCase) -> void:
	t.begin("qa-295 · 出生点：显式 P 照常往返；出生点改成中间的搜索点（语法表示不了）—— 不输出，报出点位，源图不改")
	var g := _three(t)
	if g == null:
		return
	var mid := _at(g, 1, 0)
	g.entry_ids = [mid] as Array[int]
	g.get_node(mid).type = &"spawn"
	var text := MapGridText.render(g)
	t.eq(MapGridText.render_error, "", "显式 P：导得出")
	t.check(text.contains("P"), "写成 P")
	var back := MapGridText.parse(text)
	t.eq(_shape(back), _shape(g), "显式 P：往返相同（出生点在 (1,0)）")
	g.get_node(mid).type = &"search"
	var before := _shape(g)
	var out := MapGridText.render(g)
	t.eq(out, "", "表示不了：不输出文本")
	t.check(MapGridText.render_error.contains("出生点") and MapGridText.render_error.contains("(1,0)"),
		"报出出生点位：%s" % MapGridText.render_error)
	t.eq(_shape(g), before, "源图出生点、类型都没改")
	t.eq(g.get_node(mid).type, &"search", "中点仍是搜索")
	var ok := MapGridText.render(MapGridText.parse(LINE))
	t.eq(MapGridText.render_error, "", "下一次正常导出清掉报错")
	t.eq(ok, LINE.replace("B\n", "B\n\n[danger]\n.\n.\n.\n.\n.\n"), "原样三点照旧往返")


static func run_chapter01(t: TestCase) -> void:
	t.begin("qa-295 · chapter01 正常文本：往返逐字节相同、JSON 重开相同、源文件没改")
	var path := ""
	for f in DirAccess.get_files_at("res://data/authoring/maps"):
		if f.begins_with("chapter01") and f.ends_with(".txt"):
			path = "res://data/authoring/maps/" + f
	t.check(path != "", "找到 chapter01：%s" % path)
	if path == "":
		return
	var hash_before := FileAccess.get_sha256(path)
	var text := FileAccess.get_file_as_string(path).replace("\r\n", "\n")
	var g := MapGridText.parse(text)
	t.not_null(g, "解析")
	if g == null:
		return
	var shape := _shape(g)
	t.eq((shape["nodes"] as Array).size(), 71, "71 点")
	t.eq((shape["edges"] as Array).size(), 74, "74 边")
	t.eq(MapGridText.render(g), text, "往返逐字节相同")
	t.eq(MapGridText.render_error, "", "无报错")
	var json := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.eq(_shape(json), shape, "JSON 重开：图相同")
	t.eq(MapGridText.render(json), text, "JSON 重开：文本相同")
	t.eq(FileAccess.get_sha256(path), hash_before, "源文件没改")

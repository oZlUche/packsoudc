## MOD-598：编辑器按可见道路形状选边与重叠保护 —— 鼠标经视口投递，现有做法与独立选择器对照
extends RefCounted

const S := preload("res://core/run/mod_598/mod598_survey.gd")
const W := preload("res://core/run/mod_598/mod598_walk.gd")
const PICK := preload("res://core/run/mod_598/mod598_pick.gd")
const SCENE := "res://ui/map_editor/map_editor.tscn"


static func _walk(root: Window) -> Object:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 1000)
	root.add_child(vp)
	var ed = load(SCENE).instantiate()
	vp.add_child(ed)
	W.settle(ed)
	W.settle(ed)
	return W.new(ed, vp)


static func _row(rows: Array, case_: String) -> Dictionary:
	for r in rows:
		if String(r.case) == case_:
			return r
	return {}


static func frame_survey(t: TestCase, root: Window) -> void:
	t.begin("MOD-598 · 窗口投递的点击：现有做法与按画出来的线选边")
	var w = _walk(root)
	var r := S.run_all(w)
	var rows: Array = r.rows
	var info: Dictionary = r.info
	t.eq(int(info.edges), 88, "种子 5381 原配置 88 条边")
	t.check(rows.size() >= 30, "走了 %d 次点击" % rows.size())
	t.check(not (info.crossing as Dictionary).is_empty(), "找到一处交叉")
	for row in rows:
		t.check(bool(row.delivered), "%s：鼠标经视口进了视图" % row.case)
	# 独立选择器不看边序：原边序与倒排同一点同一键结果一样
	for row in rows:
		var c := String(row.case)
		if not c.ends_with("，边序倒排"):
			continue
		var o := _row(rows, c.trim_suffix("，边序倒排"))
		t.eq(String(row.pick), String(o.pick), "%s：选择器不看边序" % c)
		t.eq(String(row.pick_id), String(o.pick_id), "%s：选中同一条" % c)
		t.eq(row.shift_plan, o.shift_plan, "%s：Shift 目标相同" % c)
	# 选择器自己的规矩：压着不止一条不模拟删除；唯一道路删的就是它；点优先
	for row in rows:
		if int(row.button) != MOUSE_BUTTON_RIGHT:
			continue
		var sim: Dictionary = row.sim
		match String(row.pick):
			"唯一道路":
				t.check(bool(sim.done) and String(sim.id) == String(row.pick_id), "%s：唯一道路才删、删的就是它" % row.case)
				t.eq((sim.order_before as Array).size() - 1, (sim.order_after as Array).size(), "%s：只少一条" % row.case)
			_:
				t.check(not bool(sim.done), "%s：%s 不删" % [row.case, row.pick])
		if not (row.nodes as Array).is_empty():
			t.eq(String(row.pick), "点", "%s：点优先" % row.case)
	# 现有做法（发现，照原记）
	var rows_1_10 := rows.filter(func(x): return String(x.case).contains("1 — 10 tangential"))
	for row in rows_1_10:
		t.eq(String(row.pick), "唯一道路", "%s：1—10 看得见只有一条" % row.case)
		t.eq(row.removed, [], "%s：现有做法点不中画成弧的 1—10" % row.case)
	var c43 := _row(rows, "右键点 0 — 43 radial 代价 1 画出来的线上")
	t.eq(String(c43.pick), "多条道路", "43—0 画出来的线上同时压着 42—43（路口里两条共用一段）")
	t.eq(c43.removed, ["42 — 43 tangential 代价 1"], "现有做法删了 42—43")
	var z2 := _row(rows, "缩放 2.0 右键点 0 — 43 radial 代价 1 线上")
	t.eq(z2.removed, [], "缩放 2 后直线命中离开，现有做法不删")
	# Shift：选择器只认同种类同方向；现有做法按边序
	for row in rows:
		if not bool(row.shift):
			continue
		var plan: Dictionary = row.shift_plan
		t.eq(String(plan.act), "拆", "%s：同种类同方向恰好一条" % row.case)
		t.eq((plan.ids as Array).size(), 1, "%s：只对上一条" % row.case)
	var pp := _row(rows, "平行传送：传送模式选 %d 再 Shift 点 %d" % [int(info.parallel[0]), int(info.parallel[1])])
	t.check(String(pp.shift_plan.ids[0]).contains("传送"), "传送模式该拆传送")
	t.check(not String((pp.removed as Array)[0]).contains("传送"), "现有做法拆的是普通路")
	# 载入（校验）把传送挪到边表末尾
	var pr := _row(rows, "平行传送：右键点 %d — %d 的中点，边序倒排" % [int(info.parallel[0]), int(info.parallel[1])])
	var lo: Dictionary = pr.load_order
	t.check(String((lo.handed as Array)[0]).contains("传送"), "倒排后交进去传送在最前")
	t.check(String((lo.loaded as Array)[-1]).contains("传送"), "载入后传送在最后")


static func frame_pick_rules(t: TestCase, root: Window) -> void:
	t.begin("MOD-598 · 选择器：身份、Shift 方向与种类、模拟删除不碰原图")
	var g := MapGraph.new()
	for i in 3:
		var n := MapNode.new()
		n.id = i
		g.add_node(n)
	var a := g.connect_nodes(0, 1, &"", 1)
	a.directed = true
	var b := g.connect_nodes(1, 0, &"", 1)
	b.directed = true
	g.connect_nodes(0, 1, MapEdge.PORTAL, 2)
	g.connect_nodes(1, 2, &"", 1)
	g.connect_nodes(1, 2, &"", 1)
	var ids := PICK.ids(g)
	t.eq(String(ids[a]), "0 ⇢ 1 普通 代价 1", "单行写箭头")
	t.eq(String(ids[b]), "1 ⇢ 0 普通 代价 1", "反向单行另一条")
	t.eq(PICK.order(g)[4], "1 — 2 普通 代价 1（第 2 条）", "同名第二条")
	t.eq(PICK.shift_target(g, 0, 1, false).ids, ["0 ⇢ 1 普通 代价 1"], "从 0 出发只认 0 ⇢ 1")
	t.eq(PICK.shift_target(g, 1, 0, false).ids, ["1 ⇢ 0 普通 代价 1"], "从 1 出发只认 1 ⇢ 0")
	t.eq(PICK.shift_target(g, 0, 1, true).ids, ["0 — 1 传送 代价 2"], "传送模式只认传送")
	t.eq(String(PICK.shift_target(g, 1, 2, false).act), "多条不动", "两条一样的普通路不动")
	t.eq(String(PICK.shift_target(g, 0, 2, false).act), "连", "没有就连")
	var sim := PICK.simulate(g, {"what": "唯一道路", "id": "1 — 2 普通 代价 1（第 2 条）"})
	t.check(bool(sim.done), "按身份找到第 2 条")
	t.eq((sim.order_after as Array).size(), 4, "副本少一条")
	t.eq(g.edges.size(), 5, "原图不动")
	t.check(not bool(PICK.simulate(g, {"what": "多条道路"}).done), "多条不删")
	var w = _walk(root)
	w.load_graph(S.build(S.SEED))
	t.eq(String(PICK.select(w.view, w.graph(), (w.view.positions() as Dictionary)[1]).what), "点", "点上就是点")

## MOD-581：编辑器鼠标改边时，屏幕上看到的道路、视图命中的道路与编辑器真正删改的道路（真实图 + 人工重叠图）
extends RefCounted

const S := preload("res://core/run/mod_581/mod581_survey.gd")
const P := preload("res://core/run/mod_581/mod581_edge_pick.gd")
const SCENE := "res://ui/map_editor/map_editor.tscn"


static func _by(rows: Array, prefix: String) -> Array:
	return rows.filter(func(r): return String(r.case).begins_with(prefix))


static func frame_edge_pick(t: TestCase, root: Window) -> void:
	t.begin("MOD-581 · 鼠标改边：命中、信号与实际删改")
	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	var r := S.run_all(ed)
	var rows: Array = r.rows
	t.check(rows.size() >= 25, "走了 %d 次点击" % rows.size())
	# 1. 视图发什么信号：独立按「先点、再按边序第一条直线、都没有就空白」算
	for row in rows:
		if row.entry != "鼠标":
			continue
		if not (row.hit_nodes as Array).is_empty():
			var ids: Array = (row.hit_nodes as Array).map(func(x): return int(x[1]))
			t.check(row.signal == "node_pressed" and ids.has(int(row.signal_arg)), "%s：压着点就发点" % row.case)
		elif not (row.hit_edges as Array).is_empty():
			var first: Array = (row.hit_edges as Array).duplicate()
			first.sort_custom(func(a, b): return int(a[1]) < int(b[1]))
			t.eq(String(row.signal_arg), String(first[0][2]), "%s：发边序第一条压着的直线" % row.case)
		else:
			t.eq(row.signal, "empty_pressed", "%s：什么都没压着就是空白" % row.case)
	# 2. 编辑器改了什么：右键边删的就是信号里那条；右键点 / 空白不改；Shift 连拆只动这一对
	for row in rows:
		if row.button == MOUSE_BUTTON_RIGHT and row.signal == "edge_pressed":
			t.eq(row.removed, [row.signal_arg], "%s：删的是信号里那条" % row.case)
			t.eq(row.added, [], "%s：没加边" % row.case)
		elif row.button == MOUSE_BUTTON_RIGHT:
			t.eq((row.removed as Array).size() + (row.added as Array).size(), 0, "%s：右键没删改" % row.case)
		elif bool(row.shift):
			t.eq((row.removed as Array).size() + (row.added as Array).size(), 1, "%s：Shift 一次只删或加一条" % row.case)
			for x in (row.removed as Array) + (row.added as Array):
				var ends := [str(row.selected), str(row.signal_arg)]
				var parts := String(x).split(" ")
				t.check(ends.has(parts[0]) and ends.has(parts[2]), "%s：动的是选中点和点到的点之间的路" % row.case)
	# 3. 真实图每条边画出来的中点：视图的 node_at / edge_at 与独立算的一致
	var w := P.new(ed)
	w.load_graph(S.copy(S.build(int(r.seed))))
	w.view.zoom = 1.0
	var sw := w.sweep()
	var arcs_missed := 0
	for s in sw:
		var h := w.hits(s.at)
		var want := "空白"
		if not (h.nodes as Array).is_empty():
			want = "点"
		elif not (h.edges as Array).is_empty():
			var first: Array = (h.edges as Array).duplicate()
			first.sort_custom(func(a, b): return int(a[1]) < int(b[1]))
			want = "自己" if int(first[0][1]) == int(s.index) else "别的线"
		t.eq(String(s.result), want, "边 %s 画出来的中点：%s" % [s.row, want])
		if bool(s.arc) and String(s.result) != "自己":
			arcs_missed += 1
	t.check(arcs_missed > 0, "画成弧线或路口折线的边，点画出来的中点多数点不中它自己（%d 条）" % arcs_missed)
	# 4. 对照与发现
	var cross := _by(rows, "交叉点右键")
	t.eq(cross.size(), 2, "交叉点：原序与交换边序各一次")
	t.ne(cross[0].removed, cross[1].removed, "交换边序后交叉点删掉的是另一条")
	var hit: Array = cross[0].hit_edges
	t.check(hit.size() == 2 and float(hit[0][0]) < float(hit[1][0]) and String(cross[0].signal_arg) == String(hit[1][2]), "原序下删的是离得远的那条（边序在前）")
	var po: Array = r.real.portal_order_swapped
	t.check(int(po[0]) < int(po[1]), "交换后传送在前（%d），载入校验后挪到了末尾（%d）" % [int(po[0]), int(po[1])])
	for tag in ["", "，交换边序"]:
		var two := rows.filter(func(x): return String(x.case).begins_with("反向单行：选") and String(x.case).contains("交换") == (tag != ""))
		t.eq(two.size(), 2, "反向单行两头各点一次%s" % tag)
		t.eq(two[0].removed, two[1].removed, "反向单行：从哪头 Shift 都删同一条（边序在前的）%s" % tag)
	var hand := _by(rows, "手发信号")
	t.eq(hand[0].removed, [hand[0].signal_arg], "手发信号：编辑器照删信号里那条")
	ed.queue_free()

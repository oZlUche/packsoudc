## MOD-581：编辑器里用鼠标改边时，屏幕上点到的道路和编辑器真正删改的是不是同一条。
## 鼠标入口：拿真实的鼠标事件喂地图视图的 _gui_input（左键按下 + 松开、右键按下、可带 Shift），
## 经 press / node_at / edge_at 发出信号，再到编辑器的 _on_node_pressed / _on_edge_pressed。
## 每次点击另**独立**算命中范围：画布上离点击点不超过节点半径的点、不超过选边半径的线段（各按距离排好），
## 和视图实际发出的信号、编辑器前后的边表比对。另有「手发信号」（直接发 edge_pressed，绕过命中）和「人工重叠图」
## （在真实图上加平行边、反向单行边、交叉边）单列；只交换边序的对照放在同一处。
## 只动编辑器手上那张图（调用方给的副本）；不改编辑器与视图，不写文件。
class_name Mod581EdgePick
extends RefCounted

var ed: Object
## 编辑器里的地图视图（不写它的类名：逻辑层不认识界面的类）
var view
var rows: Array = []
var _got: Array = []
## 视图的节点半径与选边半径（载入时从视图脚本的常量读）
static var node_r := 21.0
static var edge_pick := 6.0


## ed = 已进场景树的编辑器
func _init(p_ed: Object) -> void:
	ed = p_ed
	view = ed.get("_view")
	var consts: Dictionary = (view.get_script() as Script).get_script_constant_map()
	node_r = float(consts.get("NODE_RADIUS", node_r))
	edge_pick = float(consts.get("EDGE_PICK", edge_pick))
	view.node_pressed.connect(func(id: int, button: int, shift: bool): _got.append({"sig": "node_pressed", "id": id, "button": button, "shift": shift}))
	view.edge_pressed.connect(func(e: MapEdge, button: int): _got.append({"sig": "edge_pressed", "edge": e, "row": edge_row(e), "button": button}))
	view.empty_pressed.connect(func(): _got.append({"sig": "empty_pressed"}))


func load_graph(g: MapGraph) -> void:
	ed.call("_set_graph", g)


func graph() -> MapGraph:
	return ed.call("graph")


## 一条边写成一行：起点→终点（单向 ⇢）、种类、代价
static func edge_row(e: MapEdge) -> String:
	if e == null:
		return "—"
	return "%d%s%d %s 代价 %d" % [e.from_id, " ⇢ " if e.directed else " — ", e.to_id, String(e.kind) if e.kind != &"" else "普通", e.action_cost]


static func table(g: MapGraph) -> Array:
	var out: Array = []
	for e in g.edges:
		out.append(edge_row(e))
	return out


## 前后边表的差：{removed, added}（按行比，同一行出现几次就比几次）
static func diff(before: Array, after: Array) -> Dictionary:
	var left := after.duplicate()
	var removed: Array = []
	for r in before:
		var i := left.find(r)
		if i >= 0:
			left.remove_at(i)
		else:
			removed.append(r)
	return {"removed": removed, "added": left}


## 一条边在屏幕上画成的折线（画布坐标）：传送是直线；画成岔路口的走「a → 路口中心 → b」；其余照布局（同一环上的画成圆弧）
func drawn(e: MapEdge, pos: Dictionary) -> PackedVector2Array:
	var a: Vector2 = pos[e.from_id]
	var b: Vector2 = pos[e.to_id]
	if e.is_portal():
		return PackedVector2Array([a, b])
	if view.merge_junctions:
		var j: Dictionary = view.call("_junctions")
		if (j.edge_keys as Dictionary).has(MapJunctions.edge_key(e.from_id, e.to_id)):
			for clique in (j.quads as Array) + (j.tris as Array):
				if (clique as Array).has(e.from_id) and (clique as Array).has(e.to_id):
					var c := Vector2.ZERO
					for id in clique:
						c += pos[int(id)]
					return PackedVector2Array([a, c / float((clique as Array).size()), b])
	var lay = view.get("_layout")
	return lay.edge_points(graph(), e, a, b, view.canvas_rect())


static func dist_to_line(p: Vector2, pts: PackedVector2Array) -> float:
	var best := INF
	for k in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1]).distance_to(p))
	return best


## 折线按长度的中点
static func half_way(pts: PackedVector2Array) -> Vector2:
	var total := 0.0
	for k in pts.size() - 1:
		total += pts[k].distance_to(pts[k + 1])
	var left := total / 2.0
	for k in pts.size() - 1:
		var seg := pts[k].distance_to(pts[k + 1])
		if seg >= left and seg > 0.0:
			return pts[k].lerp(pts[k + 1], left / seg)
		left -= seg
	return pts[-1]


## 独立算命中：画布点 p、缩放 zoom 下，节点半径内的点；选边半径内的线 —— 分「画出来的线」（看得见的目标）
## 和「两头连成的直线」（视图命中用的），都按距离排、带边序
func hits(p: Vector2) -> Dictionary:
	var g := graph()
	var pos: Dictionary = view.positions()
	var reach := (node_r + 2.0) / float(view.zoom)
	var pick := edge_pick / float(view.zoom)
	var nodes: Array = []
	for id in pos:
		var d := (pos[id] as Vector2).distance_to(p)
		if d <= reach:
			nodes.append([d, int(id)])
	nodes.sort()
	var chord: Array = []
	var seen: Array = []
	for i in g.edges.size():
		var e: MapEdge = g.edges[i]
		if not pos.has(e.from_id) or not pos.has(e.to_id):
			continue
		var dc := Geometry2D.get_closest_point_to_segment(p, pos[e.from_id], pos[e.to_id]).distance_to(p)
		if dc <= pick:
			chord.append([dc, i, edge_row(e)])
		var dv := dist_to_line(p, drawn(e, pos))
		if dv <= pick:
			seen.append([dv, i, edge_row(e)])
	chord.sort()
	seen.sort()
	return {"nodes": nodes, "edges": chord, "seen": seen}


## 用鼠标在画布点 p 上点一下（左键 = 按下 + 松开；右键 = 按下），记一行
func click(case_: String, source: String, p: Vector2, button: int, shift := false, note := "") -> Dictionary:
	var g := graph()
	var before := table(g)
	var h := hits(p)
	_got = []
	var at: Vector2 = view.to_screen(p)
	var ev := InputEventMouseButton.new()
	ev.button_index = button as MouseButton
	ev.pressed = true
	ev.position = at
	ev.shift_pressed = shift
	view._gui_input(ev)
	if button == MOUSE_BUTTON_LEFT:
		var up := ev.duplicate() as InputEventMouseButton
		up.pressed = false
		view._gui_input(up)
	return _row(case_, source, "鼠标", p, button, shift, h, before, note)


## 手发信号：不经命中，直接让视图发 edge_pressed（编辑器照收）
func emit_edge(case_: String, source: String, e: MapEdge, note := "") -> Dictionary:
	var g := graph()
	var before := table(g)
	_got = []
	view.edge_pressed.emit(e, MOUSE_BUTTON_RIGHT)
	return _row(case_, source, "手发信号", Vector2(-1, -1), MOUSE_BUTTON_RIGHT, false, {"nodes": [], "edges": [], "seen": []}, before, note)


## 先左键点起点（选中），再按住 Shift 左键点终点
func shift_link(case_: String, source: String, a: int, b: int, note := "") -> Dictionary:
	var pos: Dictionary = view.positions()
	click(case_ + "（选起点）", source, pos[a], MOUSE_BUTTON_LEFT, false)
	rows.pop_back()
	return click(case_, source, pos[b], MOUSE_BUTTON_LEFT, true, note)


func _row(case_: String, source: String, entry: String, p: Vector2, button: int, shift: bool, h: Dictionary, before: Array, note: String) -> Dictionary:
	var after := table(graph())
	var d := diff(before, after)
	var sig: Dictionary = _got[0] if not _got.is_empty() else {}
	var ne := (h.edges as Array).size()
	var nn := (h.nodes as Array).size()
	var seen: Array = h.seen
	var sig_row := String(sig.get("row", ""))
	var kind := ""
	if entry == "手发信号":
		kind = "手发"
	elif nn > 0:
		kind = "端点优先" if (ne > 0 or not seen.is_empty()) else "点"
	elif seen.size() > 1:
		kind = "看得见的不止一条（歧义）"
	elif seen.size() == 1 and sig_row == String(seen[0][2]):
		kind = "删的就是看见的"
	elif seen.size() == 1 and sig_row == "":
		kind = "看见了却没点中"
	elif seen.size() == 1:
		kind = "删的不是看见的"
	elif sig_row != "":
		kind = "空白处删了一条看不见的直线"
	else:
		kind = "空白"
	# 视图选中的那条线是不是看得见的线里离得最近的
	var picked_nearest := true
	if sig_row != "" and not seen.is_empty():
		picked_nearest = sig_row == String(seen[0][2])
	var row := {"case": case_, "source": source, "entry": entry, "p": p, "zoom": view.zoom, "pan": view.pan, "button": button,
		"shift": shift, "portal_mode": bool(ed.get("portal_mode")), "selected": int(ed.call("selected_id")),
		"hit_nodes": h.nodes, "hit_edges": h.edges, "seen": h.seen, "kind": kind, "signal": sig.get("sig", "无"),
		"signal_arg": sig.get("row", sig.get("id", "")), "picked_nearest": picked_nearest,
		"removed": d.removed, "added": d.added, "before": before, "after": after, "note": note}
	rows.append(row)
	return row


## 在真实图上找几对点 c、d（还没连、不在同一环），连线从一条画成直线的现有边中间横穿过去，交点离所有点都远、
## 附近只有这两条线；返回 [{c, d, edge_index, at}]，最多 limit 个
static func find_crossings(g: MapGraph, pos: Dictionary, limit := 40) -> Array:
	var out: Array = []
	var ids: Array = pos.keys()
	ids.sort()
	var far := node_r * 2.0
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var c: int = ids[i]
			var d: int = ids[j]
			if g.edge_between(c, d) != null or (pos[c] as Vector2).distance_to(pos[d]) > 420.0:
				continue
			if int(g.get_node(c).layout.get("ring", -1)) == int(g.get_node(d).layout.get("ring", -2)):
				continue     # 同一环上的新边会画成圆弧，这里要两条都画成直线

			for k in g.edges.size():
				var e: MapEdge = g.edges[k]
				if [e.from_id, e.to_id].has(c) or [e.from_id, e.to_id].has(d) or e.is_portal():
					continue
				if int(g.get_node(e.from_id).layout.get("ring", -1)) == int(g.get_node(e.to_id).layout.get("ring", -2)):
					continue
				var x: Variant = Geometry2D.segment_intersects_segment(pos[c], pos[d], pos[e.from_id], pos[e.to_id])
				if x == null:
					continue
				var ok := true
				for id in pos:
					if (pos[id] as Vector2).distance_to(x) < far:
						ok = false
						break
				if not ok:
					continue
				var others := 0
				for e2 in g.edges:
					if e2 != e and Geometry2D.get_closest_point_to_segment(x, pos[e2.from_id], pos[e2.to_id]).distance_to(x) <= edge_pick * 2.0:
						others += 1
				if others == 0:
					out.append({"c": c, "d": d, "edge_index": k, "at": x})
					if out.size() >= limit:
						return out
	return out


## 一条普通边的中点（离两头都远），用来点中它；还有它的两头
static func mid_of(pos: Dictionary, e: MapEdge) -> Vector2:
	return ((pos[e.from_id] as Vector2) + (pos[e.to_id] as Vector2)) / 2.0


## 真实图每条非传送的边：在画出来的线的中点右键会怎样（用视图自己的 node_at / edge_at，不发信号、不改图）。
## 返回 [{index, row, arc(画成弧没有), sag(画出来的中点离直线多远), result: 自己 / 别的线 / 空白 / 点, other}]
func sweep() -> Array:
	var g := graph()
	var pos: Dictionary = view.positions()
	var out: Array = []
	for i in g.edges.size():
		var e: MapEdge = g.edges[i]
		if e.is_portal():
			continue
		var pts := drawn(e, pos)
		var m := half_way(pts)
		var sag := Geometry2D.get_closest_point_to_segment(m, pos[e.from_id], pos[e.to_id]).distance_to(m)
		var res := "自己"
		var other := ""
		if view.node_at(m) >= 0:
			res = "点"
		else:
			var hit: MapEdge = view.edge_at(m)
			if hit == null:
				res = "空白"
			elif hit != e:
				res = "别的线"
				other = edge_row(hit)
		out.append({"index": i, "row": edge_row(e), "arc": pts.size() > 2, "sag": sag, "at": m, "result": res, "other": other})
	return out

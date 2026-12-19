## MOD-598：按屏幕上**看得见的道路形状**选边的独立选择器（不改地图视图）。
## 点优先：点击点落在节点命中半径内就是点；否则量点击点到每条边**画出来的折线**的屏幕距离（同一环上的圆弧、
## 岔路口里经路口中心的折线、传送的直线），选边半径内只有一条才算「唯一可辨」，才允许模拟删除；
## 压着不止一条一律不删。Shift 连拆只认与当前模式同种类（普通 / 传送）、同方向（单行只认从选中点出发的那条）的边。
## 道路一律按「两头 + 种类 + 方向 + 代价」加同名第几条来认，不用边表下标。
## 视图不写类名（逻辑层不认识界面的类），用到的常量从视图脚本读。
class_name Mod598Pick
extends RefCounted

static var node_r := 21.0
static var edge_pick := 6.0


static func read_consts(view) -> void:
	var consts: Dictionary = (view.get_script() as Script).get_script_constant_map()
	node_r = float(consts.get("NODE_RADIUS", node_r))
	edge_pick = float(consts.get("EDGE_PICK", edge_pick))


## 一条边的说法：起点、终点（单行写 ⇢，双向写 —，双向的小号在前）、种类、代价
static func label(e: MapEdge) -> String:
	if e == null:
		return "—"
	var a := e.from_id
	var b := e.to_id
	if not e.directed and a > b:
		var t := a
		a = b
		b = t
	return "%d%s%d %s 代价 %d" % [a, " ⇢ " if e.directed else " — ", b, "传送" if e.is_portal() else (String(e.kind) if e.kind != &"" else "普通"), e.action_cost]


## 图里每条边的身份：说法相同的按出现先后加「第 n 条」。返回 {MapEdge: 身份}
static func ids(g: MapGraph) -> Dictionary:
	var seen := {}
	var out := {}
	for e in g.edges:
		var l := label(e)
		seen[l] = int(seen.get(l, 0)) + 1
		out[e] = l if int(seen[l]) == 1 else "%s（第 %d 条）" % [l, int(seen[l])]
	return out


static func id_of(g: MapGraph, e: MapEdge) -> String:
	return String(ids(g).get(e, "—")) if e != null else "—"


## 按身份在（另一份）图里找回那条边
static func find(g: MapGraph, id: String) -> MapEdge:
	var m := ids(g)
	for e in m:
		if String(m[e]) == id:
			return e
	return null


## 边表按身份写成一列（看边序用）
static func order(g: MapGraph) -> Array:
	var m := ids(g)
	var out: Array = []
	for e in g.edges:
		out.append(String(m[e]))
	return out


## 一条边画出来的折线（画布坐标）：传送是直线；画进岔路口的走「a → 路口中心 → b」；其余照布局（同一环上是圆弧）
static func drawn(view, g: MapGraph, e: MapEdge, pos: Dictionary) -> PackedVector2Array:
	var a: Vector2 = pos[e.from_id]
	var b: Vector2 = pos[e.to_id]
	if e.is_portal():
		return PackedVector2Array([a, b])
	if bool(view.get("merge_junctions")):
		var j: Dictionary = view.call("_junctions")
		if (j.edge_keys as Dictionary).has(MapJunctions.edge_key(e.from_id, e.to_id)):
			for clique in (j.quads as Array) + (j.tris as Array):
				if (clique as Array).has(e.from_id) and (clique as Array).has(e.to_id):
					var c := Vector2.ZERO
					for id in clique:
						c += pos[int(id)]
					return PackedVector2Array([a, c / float((clique as Array).size()), b])
	var lay = view.get("_layout")
	return lay.edge_points(g, e, a, b, view.canvas_rect())


static func dist_to_line(p: Vector2, pts: PackedVector2Array) -> float:
	var best := INF
	for k in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1]).distance_to(p))
	return best


## 折线上按长度 [param f]（0～1）处的点
static func along(pts: PackedVector2Array, f: float) -> Vector2:
	var total := 0.0
	for k in pts.size() - 1:
		total += pts[k].distance_to(pts[k + 1])
	var left := total * f
	for k in pts.size() - 1:
		var seg := pts[k].distance_to(pts[k + 1])
		if seg >= left and seg > 0.0:
			return pts[k].lerp(pts[k + 1], left / seg)
		left -= seg
	return pts[-1]


## 独立选择：画布点 [param p]。返回 {what: 点 / 唯一道路 / 多条道路 / 空白, node, id（唯一道路的身份）,
## edge, cands: [[屏幕距离, 身份]]（按距离排）, nodes: [[屏幕距离, 点]]}
static func select(view, g: MapGraph, p: Vector2) -> Dictionary:
	var pos: Dictionary = view.positions()
	var z := float(view.zoom)
	var nodes: Array = []
	for id in pos:
		var d := (pos[id] as Vector2).distance_to(p) * z
		if d <= node_r + 2.0:
			nodes.append([d, int(id)])
	nodes.sort()
	var m := ids(g)
	var cands: Array = []
	var by_id := {}
	for e in g.edges:
		if not pos.has(e.from_id) or not pos.has(e.to_id):
			continue
		var d := dist_to_line(p, drawn(view, g, e, pos)) * z
		if d <= edge_pick:
			cands.append([d, String(m[e])])
			by_id[String(m[e])] = e
	cands.sort()
	var out := {"what": "空白", "node": -1, "id": "", "edge": null, "cands": cands, "nodes": nodes}
	if not nodes.is_empty():
		out.what = "点"
		out.node = int(nodes[0][1])
	elif cands.size() == 1:
		out.what = "唯一道路"
		out.id = String(cands[0][1])
		out.edge = by_id[out.id]
	elif cands.size() > 1:
		out.what = "多条道路"
	return out


## Shift 连拆：选中 [param a] 再 Shift 点 [param b]，当前是不是传送模式。
## 返回 {act: 拆 / 连 / 多条不动, ids: 对得上的身份, kind}
static func shift_target(g: MapGraph, a: int, b: int, portal_mode: bool) -> Dictionary:
	var m := ids(g)
	var hit: Array = []
	for e in g.edges:
		if not ((e.from_id == a and e.to_id == b) or (e.from_id == b and e.to_id == a)):
			continue
		if e.is_portal() != portal_mode:
			continue
		if e.directed and not (e.from_id == a and e.to_id == b):
			continue
		hit.append(String(m[e]))
	var act := "连"
	if hit.size() == 1:
		act = "拆"
	elif hit.size() > 1:
		act = "多条不动"
	return {"act": act, "ids": hit, "kind": "传送" if portal_mode else "普通"}


## 在副本上模拟删除：只有唯一道路才删。返回 {done, id, cost, order_before, order_after}
static func simulate(g: MapGraph, sel: Dictionary) -> Dictionary:
	var c := MapGraph.from_dict(g.to_dict().duplicate(true))
	var before := order(c)
	var out := {"done": false, "id": "", "cost": -1, "order_before": before, "order_after": before}
	if String(sel.get("what", "")) != "唯一道路":
		return out
	var e := find(c, String(sel.id))
	if e == null:
		return out
	c.remove_edge(e)
	out.done = true
	out.id = String(sel.id)
	out.cost = e.action_cost
	out.order_after = order(c)
	return out

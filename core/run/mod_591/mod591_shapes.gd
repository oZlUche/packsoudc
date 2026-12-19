## MOD-591：照危险区绘制的 shapes 一步一步地拼区块，只是分组由调用方给（原分组或按节点等级的分组）。
## 绘制脚本由调用方注入（core 不认识界面），用的全是它自己的零件函数与常量：pieces / union / smooth / wobble / dedupe。
class_name Mod591Shapes
extends RefCounted


## [param zs] = 危险区绘制脚本；[param screen] = 点 id → 屏幕坐标；[param groups] = [{ids, level}]
static func build(zs, graph: MapGraph, screen: Dictionary, node_r: float, groups: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if graph == null:
		return out
	var k: Dictionary = zs.get_script_constant_map()
	var edges: Array = []
	for e in graph.edges:
		edges.append([e.from_id, e.to_id])
	var by_level := {1: [], 2: []}
	var ids_of := {1: [], 2: []}
	for g in groups:
		var sp := {}
		for id in g["ids"]:
			if screen.has(id):
				sp[id] = screen[id]
		if sp.is_empty():
			continue
		var others := PackedVector2Array()
		for id in screen:
			if not sp.has(id):
				others.append(screen[id])
		var lv := int(g["level"])
		(by_level[lv] as Array).append_array(zs.pieces(sp, others, edges, node_r))
		(ids_of[lv] as Array).append_array(sp.keys())
	var n := 0
	for lv in [1, 2]:
		for shp in zs.union(by_level[lv]):
			n += 1
			var poly: PackedVector2Array = zs.dedupe(zs.wobble(zs.smooth(shp), float(k["WOBBLE"]), float(n) * 1.7))
			var inner: Array[PackedVector2Array] = []
			for ip in Geometry2D.offset_polygon(poly, -float(k["INNER_INSET"]), Geometry2D.JOIN_ROUND):
				if not Geometry2D.is_polygon_clockwise(ip):
					inner.append(ip)
			out.append({"level": lv, "poly": poly, "inner": inner, "ids": inside(poly, screen, ids_of[lv])})
	return out


static func inside(poly: PackedVector2Array, screen: Dictionary, ids: Array) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		if Geometry2D.is_point_in_polygon(screen[id], poly):
			out.append(int(id))
	out.sort()
	return out


## 一点被哪些区块盖着（按画的先后）：[[块号, 级, 在（填得出的）内圈里, 外缘填得出]]。
## 填得出 = 剖得开三角（绘制那边剖不开的一块只画虚线边）
static func cover(shapes: Array, p: Vector2) -> Array:
	var out: Array = []
	for i in shapes.size():
		var s: Dictionary = shapes[i]
		if not Geometry2D.is_point_in_polygon(p, s["poly"]):
			continue
		var inn := false
		for ip in s["inner"]:
			if Geometry2D.is_point_in_polygon(p, ip) and not Geometry2D.triangulate_polygon(ip).is_empty():
				inn = true
		out.append([i, int(s["level"]), inn, not Geometry2D.triangulate_polygon(s["poly"]).is_empty()])
	return out


## 点到所有区块外缘与内圈边的最近距离（虚线、抗锯齿与内圈的那道浅边就在这一带）
static func edge_distance(shapes: Array, p: Vector2) -> float:
	var best := INF
	for s in shapes:
		var polys: Array = [s["poly"]]
		polys.append_array(s["inner"])
		for poly in polys:
			for i in poly.size():
				var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
				best = minf(best, p.distance_to(q))
	return best


## 同一组区块：每个点落在哪几块里（屏幕坐标）。→ {id: [[块号, 级, 在内圈里]]}
static func node_cover(shapes: Array, screen: Dictionary) -> Dictionary:
	var out := {}
	for id in screen:
		out[id] = cover(shapes, screen[id])
	return out


## 多边形自己和自己交叉吗（不相邻的两段相交）。外缘抖过、内收过的多边形偶尔会，剖三角时就和点在不在里面的判断对不上
static func self_cross(poly: PackedVector2Array) -> bool:
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			if Geometry2D.segment_intersects_segment(a, b, poly[j], poly[(j + 1) % n]) != null:
				return true
	return false


## 一组区块里自交的外缘与内圈各几个
static func crossings(shapes: Array) -> Dictionary:
	var outer := 0
	var inner := 0
	for sh in shapes:
		if self_cross(sh["poly"]):
			outer += 1
		for ip in sh["inner"]:
			if self_cross(ip):
				inner += 1
	return {"outer": outer, "inner": inner}

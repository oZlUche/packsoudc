## MOD-623：避开普通点的两种做法（独立副本；危险级、区表、节点位置、点击判定一概不动，只改画出来的形状）。
##   原样          = 绘制脚本的 shapes()
##   局部退让      = 从重放的各块出发：外缘自交先退回磨圆那一段（不抖）；再从底色里挖掉每个被压到的普通点的一圈
##                   （节点半径 + CUT）；挖出洞就从洞往外开一道缝，让它仍是一笔画得完的多边形。挖完照样内收一圈
##   退让加逐点提示 = 同上；但挖完仍自交、剖不开、或本块有危险点被挖到底色外的，整块不填，改成围着本块每个危险点一圈虚线提示
## 挖的圈先并起来一次挖掉，洞一次开完缝。缝在 24 个方向里取不碰别的点、穿出外缘最短的那条（MOD-607 取离各点最远的那条，会贴着外缘走、切下碎片）。
class_name Mod623Fix
extends RefCounted

const METHODS := ["原样", "局部退让", "退让加逐点提示"]
const CUT := 8.0     # 挖掉的圈 = 节点半径 + 这么多
const HINT := 6.0     # 逐点提示圈 = 节点半径 + 这么多
const SLIT := 1.0
const SLIVER := 60.0     # 平方像素


## → {method, shapes: [{level, poly, inner, ids, holes, dewobble, cut}], hints: [{id, level, ring}], unsafe: 退成提示的块数}
static func build(zs, graph: MapGraph, screen: Dictionary, node_r: float, method: String) -> Dictionary:
	var k: Dictionary = zs.get_script_constant_map()
	if method == "原样":
		var out: Array = []
		for s in zs.shapes(graph, screen, node_r):
			out.append({"level": s["level"], "poly": s["poly"], "inner": s["inner"], "ids": s["ids"], "holes": [], "dewobble": false, "cut": 0})
		return {"method": method, "shapes": out, "hints": [], "unsafe": 0}
	var rec := Mod623Trace.trace(zs, graph, screen, node_r)
	var neutral := Mod623Trace.neutral_ids(zs, graph, screen)
	var group_ids := _group_ids(zs, graph, screen)
	var shapes: Array = []
	var hints: Array = []
	var unsafe := 0
	for b in rec["blocks"]:
		var lv := int(b["level"])
		var base: PackedVector2Array = b["poly"]
		var dewobble := false
		if Mod623Trace.self_cross(base):
			base = zs.dedupe(b["smooth"])
			dewobble = true
		var mine: Array = _ids_in(base, screen, group_ids[lv])
		var cutters: Array = []
		for id in neutral:
			var p: Vector2 = screen[id]
			if Geometry2D.is_point_in_polygon(p, base) or _to_outline(base, p) < node_r + CUT:
				cutters.append(zs._circle(p, node_r + CUT, 32))
		# 先把挖的圈并起来一次挖掉，洞一次开完缝（一个一个挖、一个一个开缝时，后开的缝会和前一道缝交叉）
		var pieces: Array = [base]
		var holes: Array = []
		for c in zs.union(cutters):
			var next: Array = []
			for pc in pieces:
				for x in Geometry2D.clip_polygons(pc, c):
					if Geometry2D.is_polygon_clockwise(x):
						holes.append(x)
					else:
						next.append(x)
			pieces = next
		if not holes.is_empty():
			var opened: Array = []
			for o in pieces:
				var inside: Array = holes.filter(func(h: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(h[0], o))
				if inside.is_empty():
					opened.append(o)
				else:
					opened.append_array(_open_holes(o, inside, screen, node_r))
			pieces = opened
		var made: Array = []
		var ok := true
		var slivers := 0
		for pc in pieces:
			var poly: PackedVector2Array = zs.dedupe(pc)
			if poly.size() < 3:
				continue
			# 开缝切下来的碎片（没有危险点、面积不到 SLIVER）不画
			if _ids_in(poly, screen, mine).is_empty() and absf(_area(poly)) < SLIVER:
				slivers += 1
				continue
			if Mod623Trace.self_cross(poly) or not zs.fillable(poly):
				ok = false
			var inn: Array = []
			for ip in Geometry2D.offset_polygon(poly, -float(k["INNER_INSET"]), Geometry2D.JOIN_ROUND):
				if not Geometry2D.is_polygon_clockwise(ip):
					inn.append(ip)
			made.append({"level": lv, "poly": poly, "inner": inn, "ids": _ids_in(poly, screen, mine), "holes": holes, "dewobble": dewobble, "cut": cutters.size(), "slivers": slivers})
		var kept := {}
		for m in made:
			for id in m["ids"]:
				kept[id] = true
		for id in mine:
			if not kept.has(id):
				ok = false
		if method == "退让加逐点提示" and not ok:
			unsafe += 1
			for id in mine:
				hints.append({"id": id, "level": lv, "ring": zs._circle(screen[id], node_r + HINT, 32)})
			continue
		shapes.append_array(made)
	return {"method": method, "shapes": shapes, "hints": hints, "unsafe": unsafe}


static func _group_ids(zs, graph: MapGraph, screen: Dictionary) -> Dictionary:
	var out := {1: [], 2: []}
	for g in zs.groups(graph):
		for id in g["ids"]:
			if screen.has(id):
				(out[int(g["level"])] as Array).append(int(id))
	return out


static func _ids_in(poly: PackedVector2Array, screen: Dictionary, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		if Geometry2D.is_point_in_polygon(screen[id], poly):
			out.append(int(id))
	out.sort()
	return out


## 从 c 沿 d 走，最后一次穿出外缘的距离（走不出 → INF）
static func _exit_len(outer: PackedVector2Array, c: Vector2, d: Vector2, span: float) -> float:
	var last := INF
	for i in outer.size():
		var x: Variant = Geometry2D.segment_intersects_segment(c, c + d * span, outer[i], outer[(i + 1) % outer.size()])
		if x != null:
			var t := c.distance_to(x)
			last = t if last == INF else maxf(last, t)
	return last


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5


static func _to_outline(poly: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best


## 从洞往外开一道 SLIT 宽的缝通到外缘之外：外缘减去（洞并缝条）
static func _open_holes(outer: PackedVector2Array, holes: Array, screen: Dictionary, node_r: float) -> Array:
	var acc: Array = [outer]
	for h in holes:
		var hp: PackedVector2Array = h
		var c := Vector2.ZERO
		for p in hp:
			c += p
		c /= float(hp.size())
		var far := c
		for p in outer:
			far = far if far.distance_to(c) >= p.distance_to(c) else p
		var span := far.distance_to(c) + 20.0
		# 缝走最短的路穿出外缘（横着切过那一带，不贴着外缘走、不切下碎片），又不碰别的点（离点至少节点半径 + 2）；
		# 没有这样的方向时退回离各点最远的那条
		var best_dir := Vector2.RIGHT
		var best_len := INF
		var best_clear := -INF
		var clear_dir := Vector2.RIGHT
		for i in 24:
			var d := Vector2.from_angle(TAU * i / 24.0)
			var clear := INF
			for id in screen:
				var q: Vector2 = screen[id]
				if Geometry2D.is_point_in_polygon(q, hp):
					continue
				clear = minf(clear, q.distance_to(Geometry2D.get_closest_point_to_segment(q, c, c + d * span)))
			if clear > best_clear + 0.01:
				best_clear = clear
				clear_dir = d
			var exit := _exit_len(outer, c, d, span)
			if clear >= node_r + 2.0 and exit < best_len - 0.01:
				best_len = exit
				best_dir = d
		if best_len == INF:
			best_dir = clear_dir
		var nrm := best_dir.orthogonal() * SLIT * 0.5
		var tip := c + best_dir * span
		var bar := PackedVector2Array([c - nrm, tip - nrm, tip + nrm, c + nrm])
		if Geometry2D.is_polygon_clockwise(bar):
			bar.reverse()
		var cut: Array = Geometry2D.merge_polygons(hp.duplicate(), bar)
		var cut_outer := PackedVector2Array()
		for x in cut:
			if x.size() > cut_outer.size():
				cut_outer = x
		if Geometry2D.is_polygon_clockwise(cut_outer):
			cut_outer.reverse()
		var next: Array = []
		for a in acc:
			for x in Geometry2D.clip_polygons(a, cut_outer):
				if not Geometry2D.is_polygon_clockwise(x):
					next.append(x)
		acc = next
	return acc

## MOD-607：危险区绘制的独立副本。绘制脚本由调用方注入（core 不认识界面），零件、并块、磨圆、抖动、去重都用它自己的函数与常量。
## 四种做法：
##   原样      = 绘制脚本的 shapes（区表优先、区表外的危险点不画）
##   按等级    = 按节点等级分组（同级相连成组，区外孤点也成组），零件照旧，同级挨着的并成一块，相近的同级块再连起来并成一块
##   收紧点圈  = 按等级分组；点圈、长条只伸到「离异级骨架（异级点与异级路）的一半减留缝」，离异级骨架太近的三角不填
##   异级裁剪  = 按等级分组照旧拼好、磨圆、抖完，再把中危块挖掉「高危块外扩留缝」那一圈；挖出洞时开一道缝让它仍是一笔画得完的多边形
## 每种做法之后逐点核：节点圆（节点半径）在本级块里、碰不到异级块，才算保住；保不住的单列，退回逐点提示（围着那个点的一圈虚线）。
class_name Mod607Build
extends RefCounted

const METHODS := ["原样", "按等级", "收紧点圈", "异级裁剪"]
const SEP := 4.0     # 两级虚线外缘之间至少留的缝（屏幕像素）
const KEEP := 4.0     # 收紧后点圈至少比节点半径大这么多，不够就算保不住
const HINT := 6.0     # 逐点提示圈 = 节点半径 + 这么多
const SLIT := 1.0     # 挖洞开缝的宽度
const MERGE := 16.0     # 同级两块相隔不到两倍这么多就并成一块（先外扩再内收），连出来的那片碰到别的点就不并


static func level_of(graph: MapGraph, id: int) -> int:
	return clampi(graph.get_node(id).danger, 0, 2)


## 按节点等级分组：同级相连的点一组（不看区表），→ [{ids 升序, level}]，按组里最小点号排
static func level_groups(graph: MapGraph) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var ids := graph.node_ids()
	ids.sort()
	for id in ids:
		var lv := level_of(graph, id)
		if seen.has(id) or lv < 1:
			continue
		var comp: Array[int] = []
		var stack: Array[int] = [id]
		seen[id] = true
		while not stack.is_empty():
			var cur: int = stack.pop_back()
			comp.append(cur)
			for o in graph.neighbors(cur):
				if not seen.has(o) and level_of(graph, o) == lv:
					seen[o] = true
					stack.append(o)
		comp.sort()
		out.append({"ids": comp, "level": lv})
	return out


## 留缝余量：每边退「抖动幅度 + 半条虚线宽 + 半道缝」，两边加起来虚线外缘之间正好留 SEP
static func margin(zs) -> float:
	var k: Dictionary = zs.get_script_constant_map()
	return float(k["WOBBLE"]) + float(k["EDGE_WIDTH"]) * 0.5 + SEP * 0.5


## → {method, shapes: [{level, raw, smooth, poly, inner, holes, slit, ids, solid（挖过洞的块才有）}], lost: [{id, level, why}], hints: [{id, level, ring}], plain: 被盖住的普通点}
static func build(zs, graph: MapGraph, screen: Dictionary, node_r: float, method: String) -> Dictionary:
	var shapes: Array = []
	if method == "原样":
		for s in zs.shapes(graph, screen, node_r):
			var d: Dictionary = s
			shapes.append({"level": d["level"], "raw": PackedVector2Array(), "smooth": PackedVector2Array(), "poly": d["poly"],
				"inner": d["inner"], "holes": [], "slit": false, "ids": d["ids"]})
	else:
		shapes = _by_level(zs, graph, screen, node_r, method == "收紧点圈")
		if method == "异级裁剪":
			shapes = _clip(zs, shapes, screen)
	var lost := lost_nodes(graph, screen, shapes, node_r)
	var hints: Array = []
	var k: Dictionary = zs.get_script_constant_map()
	for row in lost:
		var p: Vector2 = screen[row["id"]]
		var r := node_r + HINT
		for id in screen:
			if level_of(graph, id) >= 1 and level_of(graph, id) != int(row["level"]):
				r = minf(r, p.distance_to(screen[id]) * 0.5 - float(k["EDGE_WIDTH"]) * 0.5 - SEP * 0.5)
		hints.append({"id": row["id"], "level": row["level"], "ring": zs._circle(p, maxf(r, node_r + 1.0), 32)})
	var plain: Array = []
	for id in screen:
		if level_of(graph, id) == 0:
			for sh in shapes:
				if in_fill(sh, screen[id]):
					plain.append(id)
					break
	plain.sort()
	return {"method": method, "shapes": shapes, "lost": lost, "hints": hints, "plain": plain}


static func _by_level(zs, graph: MapGraph, screen: Dictionary, node_r: float, tight: bool) -> Array:
	var k: Dictionary = zs.get_script_constant_map()
	var edges: Array = []
	for e in graph.edges:
		edges.append([e.from_id, e.to_id])
	var by_level := {1: [], 2: []}
	var ids_of := {1: [], 2: []}
	var m := margin(zs)
	for g in level_groups(graph):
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
		var parts: Array = zs.pieces(sp, others, edges, node_r)
		if tight:
			parts = _tight_pieces(zs, sp, others, edges, node_r, _skeleton(graph, screen, edges, 3 - lv), m)
		(by_level[lv] as Array).append_array(parts)
		(ids_of[lv] as Array).append_array(sp.keys())
	var out: Array = []
	var n := 0
	for lv in [1, 2]:
		for shp in _merge_near(zs.union(by_level[lv]), graph, screen, lv, node_r + float(k["CLEAR"])):
			n += 1
			var sm: PackedVector2Array = zs.smooth(shp)
			var poly: PackedVector2Array = zs.dedupe(zs.wobble(sm, float(k["WOBBLE"]), float(n) * 1.7))
			out.append({"level": lv, "raw": shp, "smooth": sm, "poly": poly, "inner": _inner(poly, float(k["INNER_INSET"])),
				"holes": [], "slit": false, "ids": _inside(poly, screen, ids_of[lv])})
	return out


## 相近同级连成一块：整级外扩 MERGE、并、再内收 MERGE。块数没变 → 原样；连出来的那片（新盖到的地方）离任何别级或普通点不到 [param clear] → 不并
static func _merge_near(polys: Array, graph: MapGraph, screen: Dictionary, lv: int, clear: float) -> Array:
	if polys.size() < 2:
		return polys
	var grown: Array = []
	for p in polys:
		for g in Geometry2D.offset_polygon(p, MERGE, Geometry2D.JOIN_ROUND):
			if not Geometry2D.is_polygon_clockwise(g):
				grown.append(g)
	var acc: Array = []
	for g in grown:
		var cur: PackedVector2Array = g
		var rest: Array = []
		for q in acc:
			var outer: Array = Geometry2D.merge_polygons(cur, q).filter(func(x: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(x))
			if outer.size() == 1:
				cur = outer[0]
			else:
				rest.append(q)
		rest.append(cur)
		acc = rest
	if acc.size() == polys.size():
		return polys
	var out: Array = []
	for g in acc:
		for b in Geometry2D.offset_polygon(g, -MERGE, Geometry2D.JOIN_ROUND):
			if not Geometry2D.is_polygon_clockwise(b):
				out.append(b)
	for id in screen:
		if level_of(graph, id) == lv:
			continue
		var p: Vector2 = screen[id]
		var was := false
		for q in polys:
			was = was or Geometry2D.is_point_in_polygon(p, q)
		if was:
			continue
		for b in out:
			if Geometry2D.is_point_in_polygon(p, b) or _poly_dist(b, p) < clear:
				var before := INF
				for q in polys:
					before = minf(before, _poly_dist(q, p))
				if _poly_dist(b, p) < before - 0.5:
					return polys
	return out


static func _poly_dist(poly: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best


## 某一级的骨架：这级的点与两头都是这级的路（屏幕坐标）
static func _skeleton(graph: MapGraph, screen: Dictionary, edges: Array, lv: int) -> Dictionary:
	var pts := PackedVector2Array()
	var segs: Array = []
	for id in screen:
		if level_of(graph, id) == lv:
			pts.append(screen[id])
	for e in edges:
		if screen.has(e[0]) and screen.has(e[1]) and level_of(graph, e[0]) == lv and level_of(graph, e[1]) == lv:
			segs.append([screen[e[0]], screen[e[1]]])
	return {"pts": pts, "segs": segs}


static func _to_skeleton(p: Vector2, sk: Dictionary) -> float:
	var best := INF
	for q in sk["pts"]:
		best = minf(best, p.distance_to(q))
	for s in sk["segs"]:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])))
	return best


static func _seg_to_skeleton(a: Vector2, b: Vector2, sk: Dictionary) -> float:
	var best := INF
	for q in sk["pts"]:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	for s in sk["segs"]:
		if Geometry2D.segment_intersects_segment(a, b, s[0], s[1]) != null:
			return 0.0
		var pq := Geometry2D.get_closest_points_between_segments(a, b, s[0], s[1])
		best = minf(best, pq[0].distance_to(pq[1]))
	return best


## 收紧的零件：半径与长条半宽 ≤ 到异级骨架距离的一半 − 留缝；三角离异级骨架不到两倍留缝就不填
static func _tight_pieces(zs, sp: Dictionary, others: PackedVector2Array, edges: Array, node_r: float, foe: Dictionary, m: float) -> Array:
	var k: Dictionary = zs.get_script_constant_map()
	var out: Array = []
	var lens: Array[float] = []
	var inner: Array = []
	for e in edges:
		if sp.has(e[0]) and sp.has(e[1]):
			inner.append(e)
			lens.append((sp[e[0]] as Vector2).distance_to(sp[e[1]]))
	lens.sort()
	var base_r := node_r + float(k["MIN_PAD"])
	var med: float = lens[lens.size() >> 1] if not lens.is_empty() else 4.0 * base_r
	var want := maxf(base_r, med * float(k["RADIUS_OF_MEDIAN"]))
	var rad := {}
	for id in sp:
		var p: Vector2 = sp[id]
		var lim := want
		for o in others:
			lim = minf(lim, o.distance_to(p) - node_r - float(k["CLEAR"]))
		var r := maxf(lim, node_r + float(k["MIN_KEEP"]))
		r = minf(r, _to_skeleton(p, foe) * 0.5 - m)
		rad[id] = r
		if r >= node_r + KEEP:
			out.append(zs._circle(p, r))
	for e in inner:
		var a: Vector2 = sp[e[0]]
		var b: Vector2 = sp[e[1]]
		var w := minf(minf(rad[e[0]], rad[e[1]]) * float(k["CAPSULE"]), _seg_to_skeleton(a, b, foe) * 0.5 - m)
		if w >= KEEP:
			out.append(zs._capsule(a, b, w))
	var pts := PackedVector2Array()
	for id in sp:
		pts.append(sp[id])
	for tri in zs.triangles(pts, others, med * float(k["TRI_MAX_OF_MEDIAN"])):
		var t: PackedVector2Array = tri
		var near := minf(_seg_to_skeleton(t[0], t[1], foe), minf(_seg_to_skeleton(t[1], t[2], foe), _seg_to_skeleton(t[2], t[0], foe)))
		var hit := false
		for q in foe["pts"]:
			hit = hit or Geometry2D.point_is_inside_triangle(q, t[0], t[1], t[2])
		if not hit and near >= 2.0 * m:
			out.append(t)
	return out


## 异级裁剪：中危块挖掉「高危块外扩 虚线宽 + 缝」；挖出洞就从洞往右开一道 SLIT 宽的缝通到外面
static func _clip(zs, shapes: Array, screen: Dictionary) -> Array:
	var k: Dictionary = zs.get_script_constant_map()
	var grow := float(k["EDGE_WIDTH"]) + SEP
	var cutters: Array = []
	for s in shapes:
		if int(s["level"]) == 2:
			for g in Geometry2D.offset_polygon(s["poly"], grow, Geometry2D.JOIN_ROUND):
				if not Geometry2D.is_polygon_clockwise(g):
					cutters.append(g)
	var out: Array = []
	for s in shapes:
		if int(s["level"]) == 2:
			out.append(s)
			continue
		var pieces: Array = [s["poly"]]
		var holes: Array = []
		var slit := false
		for c in cutters:
			var next: Array = []
			for p in pieces:
				var res: Array = Geometry2D.clip_polygons(p, c)
				var outer: Array = res.filter(func(x: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(x))
				var hole: Array = res.filter(func(x: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(x))
				if hole.is_empty():
					next.append_array(outer)
					continue
				holes.append_array(hole)
				slit = true
				for o in outer:
					next.append_array(_open_holes(o, hole, screen))
			pieces = next
		for p in pieces:
			var poly: PackedVector2Array = zs.dedupe(p)
			if poly.size() < 3:
				continue
			var inn: Array = []
			for ip in _inner(poly, float(k["INNER_INSET"])):
				var cur: PackedVector2Array = ip
				for c in cutters:
					cur = _first_outer(Geometry2D.clip_polygons(cur, c), cur)
				if cur.size() >= 3:
					inn.append(cur)
			var mine: Array = []
			for h in holes:
				if Geometry2D.is_point_in_polygon((h as PackedVector2Array)[0], _solid(p, holes)):
					mine.append(h)
			out.append({"level": 1, "raw": s["raw"], "smooth": s["smooth"], "poly": poly, "inner": inn, "holes": mine,
				"solid": _solid(p, holes), "slit": slit, "ids": s["ids"]})
	return out


static func _first_outer(res: Array, fallback: PackedVector2Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	for x in res:
		if not Geometry2D.is_polygon_clockwise(x) and x.size() > best.size():
			best = x
	return best if not res.is_empty() else fallback


## 开缝前的实心外缘：开了缝的一块把缝合上（外扩再内收 SLIT），给量面积用（洞另算）
static func _solid(p: PackedVector2Array, holes: Array) -> PackedVector2Array:
	if holes.is_empty():
		return p
	var g := Geometry2D.offset_polygon(p, SLIT, Geometry2D.JOIN_MITER)
	var best := PackedVector2Array()
	for x in g:
		if not Geometry2D.is_polygon_clockwise(x) and x.size() > best.size():
			best = x
	var back := Geometry2D.offset_polygon(best, -SLIT, Geometry2D.JOIN_MITER)
	for x in back:
		if not Geometry2D.is_polygon_clockwise(x):
			return x
	return p


## 从洞往外开一道 SLIT 宽的缝通到外缘之外：外缘减去（洞并缝条）。缝的方向取 24 个方向里离各点最远的那条
static func _open_holes(outer: PackedVector2Array, holes: Array, screen: Dictionary) -> Array:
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
		var best_dir := Vector2.RIGHT
		var best_clear := -INF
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
				best_dir = d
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


static func _inner(poly: PackedVector2Array, inset: float) -> Array:
	var out: Array = []
	for ip in Geometry2D.offset_polygon(poly, -inset, Geometry2D.JOIN_ROUND):
		if not Geometry2D.is_polygon_clockwise(ip):
			out.append(ip)
	return out


static func _inside(poly: PackedVector2Array, screen: Dictionary, ids: Array) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		if Geometry2D.is_point_in_polygon(screen[id], poly):
			out.append(int(id))
	out.sort()
	return out


## 点在某块的底色里（在外缘里、不在洞里）
static func in_fill(s: Dictionary, p: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(p, s["poly"]):
		return false
	for h in s["holes"]:
		if Geometry2D.is_point_in_polygon(p, h):
			return false
	return true


## 点到一块外缘（含洞边）的最近距离
static func to_outline(s: Dictionary, p: Vector2) -> float:
	var best := INF
	var polys: Array = [s["poly"]]
	polys.append_array(s["holes"])
	for poly in polys:
		var pp: PackedVector2Array = poly
		for i in pp.size():
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pp[i], pp[(i + 1) % pp.size()])))
	return best


## 逐点核：危险点（等级 1、2）的节点圆没整个落在本级底色里、或碰到异级底色 → 保不住。why = 漏画 / 压线 / 碰异级 / 落在异级里
static func lost_nodes(graph: MapGraph, screen: Dictionary, shapes: Array, node_r: float) -> Array:
	var out: Array = []
	var ids := graph.node_ids()
	ids.sort()
	for id in ids:
		var lv := level_of(graph, id)
		if lv < 1 or not screen.has(id):
			continue
		var p: Vector2 = screen[id]
		var own := false
		var own_clear := 0.0
		var why := ""
		for s in shapes:
			var sd: Dictionary = s
			if int(sd["level"]) == lv and in_fill(sd, p):
				own = true
				own_clear = maxf(own_clear, to_outline(sd, p))
		for s in shapes:
			var sd: Dictionary = s
			if int(sd["level"]) == lv:
				continue
			if in_fill(sd, p):
				why = "落在异级里"
			elif why == "" and to_outline(sd, p) < node_r:
				why = "碰异级"
		if not own:
			why = "漏画" if why == "" else why
		elif why == "" and own_clear < node_r:
			why = "压线"
		if why != "":
			out.append({"id": id, "level": lv, "why": why})
	return out

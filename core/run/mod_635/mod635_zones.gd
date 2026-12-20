## MOD-635：危险区的独立绘制副本（只改画出来的形状；危险级、区表、节点位置、点击判定一概不动）。
## 与绘制脚本 shapes() 的差别只有四处，其余（分组、圆、三角、并块、磨圆、内收、去重）照用绘制脚本的函数：
##   1. 长条限宽：长条半径除了两端点的圈，还按每个区外点到这条线段的最短距离收紧（留「节点半径 + CLEAR」），最细留 CAP_MIN。
##   2. 地图坐标固定：整套形状在「去掉平移」的坐标里算（屏幕坐标减 [param origin]，再对齐到 1/GRID 像素），算完再挪回去。
##      抖动从外缘上地图坐标最靠左上的那个顶点起算，相位按块的拓扑身份（层级 + 块内危险点）定，不按块的先后。
##   3. 局部退让：抖动推出交叉的块退回磨圆（不抖）；压到或贴着别的点（普通点与另一层级的点）的，挖掉那一圈（节点半径 + CUT）。
##   4. 逐点提示：挖出洞（被包围）、挖完仍交叉或剖不开、或本块的危险点被挖到底色外的，只这一块不填，改成本块每个危险点一个小圈。
##      判定在去掉平移的坐标里做，所以同一倍率怎么平移结论都一样。
## 绘制脚本由调用方注入（[param zs]），core 不认识界面。
class_name Mod635Zones
extends RefCounted

const CAP_MIN := 3.0
const CUT := 8.0
const HINT := 6.0
const SLIVER := 60.0
const GRID := 1024.0
const TOUCH := 0.01


## 视图用：[param pos] = 画布坐标，[param zoom]、[param pan] 照视图。去掉平移的坐标 = 画布坐标 × 缩放（与平移无关，同一倍率逐位相同）
static func build_canvas(zs, graph: MapGraph, pos: Dictionary, zoom: float, pan: Vector2, node_r: float) -> Array[Dictionary]:
	var local := {}
	for id in pos:
		local[id] = _snap((pos[id] as Vector2) * zoom)
	return _place(build_local(zs, graph, local, node_r), pan)


static func _place(shapes: Array[Dictionary], origin: Vector2) -> Array[Dictionary]:
	for s in shapes:
		s["poly"] = _moved(s["poly"], origin)
		var inn: Array[PackedVector2Array] = []
		for ip in s["inner"]:
			inn.append(_moved(ip, origin))
		s["inner"] = inn
	return shapes


## → [{level, poly, inner, ids, kind: "fill" / "hint", identity, dewobble, cut}]，屏幕坐标（与 shapes() 同形，可直接交给 draw_shape）。
## [param origin] = 平移（缺省取最小点号那一点的屏幕坐标）
static func build(zs, graph: MapGraph, screen: Dictionary, node_r: float, origin := Vector2.INF) -> Array[Dictionary]:
	if graph == null or screen.is_empty():
		return [] as Array[Dictionary]
	if origin == Vector2.INF:
		var keys := screen.keys()
		keys.sort()
		origin = screen[keys[0]]
	var local := {}
	for id in screen:
		local[id] = _snap((screen[id] as Vector2) - origin)
	return _place(build_local(zs, graph, local, node_r), origin)


static func _snap(p: Vector2) -> Vector2:
	return (p * GRID).round() / GRID


static func _moved(poly: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(p + by)
	return out


## 在去掉平移的坐标里算
static func build_local(zs, graph: MapGraph, pos: Dictionary, node_r: float) -> Array[Dictionary]:
	var k: Dictionary = zs.get_script_constant_map()
	var edges: Array = []
	for e in graph.edges:
		edges.append([e.from_id, e.to_id])
	var by_level := {1: [], 2: []}
	var ids_of := {1: [], 2: []}
	for g in zs.groups(graph):
		var sp := {}
		for id in g["ids"]:
			if pos.has(id):
				sp[id] = pos[id]
		if sp.is_empty():
			continue
		var others := PackedVector2Array()
		for id in pos:
			if not sp.has(id):
				others.append(pos[id])
		var lv := int(g["level"])
		(by_level[lv] as Array).append_array(pieces(zs, sp, others, edges, node_r))
		(ids_of[lv] as Array).append_array(sp.keys())
	var out: Array[Dictionary] = []
	for lv in [1, 2]:
		var foreign: Array = []
		for id in pos:
			if not (ids_of[lv] as Array).has(id):
				foreign.append(id)
		for shp in zs.union(by_level[lv]):
			var sm: PackedVector2Array = zs.smooth(shp)
			var mine := _ids_in(sm, pos, ids_of[lv])
			var identity := "%d:%s" % [lv, ",".join(PackedStringArray(mine.map(func(x: int) -> String: return str(x))))]
			var poly: PackedVector2Array = zs.dedupe(wobble(sm, float(k["WOBBLE"]), float(k["WOBBLE_STEP"]), _phase(identity)))
			var dewobble := false
			if cross_kind(poly) == "交叉":
				poly = zs.dedupe(sm)
				dewobble = true
			var made := _retreat(zs, poly, pos, mine, foreign, node_r, float(k["INNER_INSET"]))
			if not made.get("ok", false) and String(made.get("why", "")) == "挖完外缘交叉" and not dewobble:
				# 抖过的外缘挖完交叉：退回磨圆（不抖）再挖一次
				var again := _retreat(zs, zs.dedupe(sm), pos, mine, foreign, node_r, float(k["INNER_INSET"]))
				if again.get("ok", false):
					made = again
					dewobble = true
			if made.is_empty() and mine.is_empty():
				continue
			if made.get("ok", false):
				for m in made["pieces"]:
					out.append({"level": lv, "poly": m["poly"], "inner": m["inner"], "ids": m["ids"], "kind": "fill", "identity": identity,
						"dewobble": dewobble, "cut": made["cut"], "why": ""})
			else:
				for id in mine:
					out.append({"level": lv, "poly": zs._circle(pos[id], node_r + HINT, 32), "inner": [] as Array[PackedVector2Array], "ids": [id],
						"kind": "hint", "identity": identity, "dewobble": dewobble, "cut": made.get("cut", 0), "why": made.get("why", "")})
	return out


## 零件：圆、三角照绘制脚本；长条半径另按区外点到线段的最短距离收紧
static func pieces(zs, sp: Dictionary, others: PackedVector2Array, edges: Array, node_r: float) -> Array[PackedVector2Array]:
	var k: Dictionary = zs.get_script_constant_map()
	var out: Array[PackedVector2Array] = []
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
		rad[id] = maxf(lim, node_r + float(k["MIN_KEEP"]))
		out.append(zs._circle(p, rad[id]))
	for e in inner:
		var a: Vector2 = sp[e[0]]
		var b: Vector2 = sp[e[1]]
		var r := minf(rad[e[0]], rad[e[1]]) * float(k["CAPSULE"])
		for o in others:
			r = minf(r, o.distance_to(Geometry2D.get_closest_point_to_segment(o, a, b)) - node_r - float(k["CLEAR"]))
		out.append(zs._capsule(a, b, maxf(r, CAP_MIN)))
	var pts := PackedVector2Array()
	for id in sp:
		pts.append(sp[id])
	out.append_array(zs.triangles(pts, others, med * float(k["TRI_MAX_OF_MEDIAN"])))
	return out


## 块的相位：按拓扑身份（不按块的先后）
static func _phase(identity: String) -> float:
	return float(identity.hash() % 1000) / 1000.0 * TAU


## 抖动：从地图坐标最靠左上（先比 y 再比 x，对齐到 1/16 像素）的顶点起，每 step 像素取一点、沿法线挪
static func wobble(poly: PackedVector2Array, amp: float, step: float, phase: float) -> PackedVector2Array:
	var n := poly.size()
	if n < 3:
		return poly
	var start := 0
	for i in n:
		var a := (poly[i] * 16.0).round()
		var b := (poly[start] * 16.0).round()
		if a.y < b.y or (a.y == b.y and a.x < b.x):
			start = i
	var out := PackedVector2Array()
	var total := 0.0
	for j in n:
		var a := poly[(start + j) % n]
		var b := poly[(start + j + 1) % n]
		var seg_len := a.distance_to(b)
		var steps := maxi(1, int(seg_len / step))
		var nrm := (b - a).normalized().orthogonal()
		for q in steps:
			var t := float(q) / steps
			var s := total + seg_len * t
			out.append(a.lerp(b, t) + nrm * amp * (0.6 * sin(s * 0.045 + phase) + 0.4 * sin(s * 0.13 + phase * 2.1)))
		total += seg_len
	return out


## 局部退让：挖掉压到或贴着的别的点。→ {ok, pieces: [{poly, inner, ids}], cut, why}；ok = false 时 why 说明退成提示的原因
static func _retreat(zs, poly: PackedVector2Array, pos: Dictionary, mine: Array, foreign: Array, node_r: float, inset: float) -> Dictionary:
	var cutters: Array = []
	for id in foreign:
		var p: Vector2 = pos[id]
		if Geometry2D.is_point_in_polygon(p, poly) or to_outline(poly, p) < node_r + CUT:
			# 挖的圈不能挖到本块自己的点跟前：离最近的本块点留出一个节点半径（再多 1 像素），最小也要盖住这个点
			var r := node_r + CUT
			for m in mine:
				r = minf(r, p.distance_to(pos[m]) - node_r - 1.0)
			cutters.append(zs._circle(p, maxf(r, node_r + 1.0), 32))
	var parts: Array = [poly]
	for c in zs.union(cutters):
		var next: Array = []
		for pc in parts:
			for x in Geometry2D.clip_polygons(pc, c):
				if Geometry2D.is_polygon_clockwise(x):
					return {"ok": false, "cut": cutters.size(), "why": "挖出了洞（被包围）"}
				next.append(x)
		parts = next
	var made: Array = []
	var kept := {}
	for pc in parts:
		var p2: PackedVector2Array = zs.dedupe(pc)
		if p2.size() < 3:
			continue
		var ids := _ids_in(p2, pos, mine)
		if ids.is_empty() and absf(area(p2)) < SLIVER:
			continue
		if cross_kind(p2) == "交叉":
			return {"ok": false, "cut": cutters.size(), "why": "挖完外缘交叉"}
		if not zs.fillable(p2):
			return {"ok": false, "cut": cutters.size(), "why": "剖不开"}
		var inn: Array[PackedVector2Array] = []
		for ip in Geometry2D.offset_polygon(p2, -inset, Geometry2D.JOIN_ROUND):
			if not Geometry2D.is_polygon_clockwise(ip):
				inn.append(ip)
		for id in ids:
			kept[id] = true
		made.append({"poly": p2, "inner": inn, "ids": ids})
	for id in mine:
		if not kept.has(id):
			return {"ok": false, "cut": cutters.size(), "why": "危险点 %d 被挖出底色" % id}
	return {"ok": true, "pieces": made, "cut": cutters.size(), "why": ""}


static func _ids_in(poly: PackedVector2Array, pos: Dictionary, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		if Geometry2D.is_point_in_polygon(pos[id], poly):
			out.append(int(id))
	out.sort()
	return out


static func area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5


static func to_outline(poly: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best


## 外缘自交的种类：交叉（两段真的穿过）/ 相切（只在共同的顶点上碰一下）/ 空
static func cross_kind(poly: PackedVector2Array) -> String:
	var n := poly.size()
	var touch := false
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			var c := poly[j]
			var d := poly[(j + 1) % n]
			var x: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
			if x == null:
				continue
			var q: Vector2 = x
			var at_ab := q.distance_to(a) < TOUCH or q.distance_to(b) < TOUCH
			var at_cd := q.distance_to(c) < TOUCH or q.distance_to(d) < TOUCH
			if at_ab and at_cd:
				touch = true
				continue
			return "交叉"
	return "相切" if touch else ""

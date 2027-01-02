## 同心环这一族布局的公共部分：固定环距、角度求解、切向弧、缓存。
##
## 子类只回答两件事：每个点在第几层（0 = 圆心）、在圈上的什么位置（0～1）。
## 角度由 [RingAngleSolver] 解，按 [member MapGraph.version] 缓存 —— 图没变就不重解，
## 命中测试每次鼠标动一下都要问位置，不能每次都解一遍。
@abstract
class_name RingLayoutBase
extends MapLayout

const MARGIN := 80.0
## 相邻两层之间隔多远（像素）。**固定的**：不管几环，环与环之间就是这么宽 ——
## 六环的图画布就比四环大一圈，而不是六环挤在四环的地方
const RING_STEP := 145.0
## 切向弧每多少弧度采一个点
const ARC_STEP := 0.05

var _cache_graph: MapGraph = null
var _cache_version: int = -1
var _angles: Dictionary = {}
var _warnings: Array[String] = []


## 每个点在第几层：id → int，0 = 圆心
@abstract func levels_of(graph: MapGraph) -> Dictionary
## 每个点在圈上的位置：id → float（0～1）
@abstract func fractions_of(graph: MapGraph) -> Dictionary
## 一共几层（圆心不算）
@abstract func level_count(graph: MapGraph) -> int


## 作者 12-05：同心环的预览框是圆
func preview_shape() -> StringName:
	return &"ring"


## 213：[MapLayout] 的通用层号 = 环号
func level_of(graph: MapGraph) -> Dictionary:
	return levels_of(graph)


func layer_count(graph: MapGraph) -> int:
	return level_count(graph)


## 每个点往自己名义位置拉多少（见 RingAngleSolver.anchor）。随机生成的图默认留三成半：
## 它每个点向内连一两条斜边是本意，只把径向边往竖直方向带一带，不把点挤成一团。
## 手绘图覆盖成 0：作者画的 `|` 就该竖直
func anchor_weight() -> float:
	return 0.35


func canvas_size(graph: MapGraph) -> Vector2:
	var side := canvas_side(level_count(graph))
	return Vector2(side, side)


## 192：[param levels] 环的画布边长（开局第三页的预览没有图，按环数算同一个数，转场不跳）
static func canvas_side(levels: int) -> float:
	return 2.0 * (float(levels) * RING_STEP + MARGIN)


func positions(graph: MapGraph, rect: Rect2) -> Dictionary:
	_ensure_solved(graph)
	var levels := levels_of(graph)
	var out := {}
	for id in graph.node_ids():
		out[id] = polar(rect, int(levels.get(id, 0)), float(_angles.get(id, -PI / 2.0)))
	return out


func warnings(graph: MapGraph) -> Array[String]:
	_ensure_solved(graph)
	return _warnings.duplicate()


## 解出来的角度（画弧、测试用）。
func angles(graph: MapGraph) -> Dictionary:
	_ensure_solved(graph)
	return _angles


func edge_kind(graph: MapGraph, a: int, b: int) -> StringName:
	var levels := levels_of(graph)
	return &"tangential" if int(levels.get(a, -1)) == int(levels.get(b, -2)) else &"radial"


## 同层的边沿圆弧走短的那一边；跨层的直线（求解之后它本来就是径向的）。
##
## 圆心就是画布中心（[param rect] 的中心，所有环都以它为圆心）。第一版从两端与半径反推圆心，
## 两个候选里挑「离原点近的」—— 画布坐标的原点在左上角，不是圆心，下半张图的弧全都反着凸
func draw_edge(
	canvas: CanvasItem, graph: MapGraph, edge: MapEdge, a: Vector2, b: Vector2,
	color: Color, width: float, rect: Rect2 = Rect2()
) -> void:
	var levels := levels_of(graph)
	var la := int(levels.get(edge.from_id, -1))
	if la != int(levels.get(edge.to_id, -2)) or la <= 0:
		canvas.draw_line(a, b, color, width, true)
		return
	var center := rect.get_center() if rect.has_area() else canvas_size(graph) / 2.0
	canvas.draw_polyline(arc_points(a, b, center, span(la)), color, width, true)


## 184：同层的边是那段圆弧上的点，跨层的直线（和 [method draw_edge] 一样）
func edge_points(graph: MapGraph, edge: MapEdge, a: Vector2, b: Vector2, rect: Rect2 = Rect2()) -> PackedVector2Array:
	var levels := levels_of(graph)
	var la := int(levels.get(edge.from_id, -1))
	if la != int(levels.get(edge.to_id, -2)) or la <= 0:
		return PackedVector2Array([a, b])
	var center := rect.get_center() if rect.has_area() else canvas_size(graph) / 2.0
	return arc_points(a, b, center, span(la))


func draw_backdrop(canvas: CanvasItem, graph: MapGraph, rect: Rect2) -> void:
	for lv in range(1, level_count(graph) + 1):
		canvas.draw_arc(rect.get_center(), span(lv), 0.0, TAU, 96, UiPalette.LINE, 1.0, true)


## 仅局内的生成环图启用。将外环间距让出少许给核心，外边界保持不变。
var atlas_rings := 0
var _reserved := false


func span(level: int) -> float:
	return RING_STEP * level + 6.0 * maxi(0, atlas_rings - level)


func polar(rect: Rect2, level: int, angle: float) -> Vector2:
	if level <= 0:
		return rect.get_center()
	return rect.get_center() + Vector2.from_angle(angle) * span(level)


func _ensure_solved(graph: MapGraph) -> void:
	if graph == _cache_graph and graph.version == _cache_version:
		return
	var radial: Array = []
	var levels := levels_of(graph)
	for e in graph.edges:
		if e.is_portal():
			continue     # 传送点不参与角度求解：它本来就跨很远
		if int(levels.get(e.from_id, -1)) != int(levels.get(e.to_id, -1)):
			radial.append([e.from_id, e.to_id])
	var solver := RingAngleSolver.new()
	solver.anchor = anchor_weight()
	_angles = solver.solve(levels, fractions_of(graph), radial)
	if atlas_rings > 0:
		for ring in range(1, atlas_rings + 1):
			var ids: Array = []
			for k in levels:
				if levels[k] == ring:
					ids.append(k)
			if ids.size() < 2:
				continue
			# 相邻印章留白；密集环至多占圆周的 97%。
			var gap := minf(TAU * 0.97 / ids.size(), 2.0 * asin(81.0 / span(ring)))
			for step in 24:
				for i in ids.size():
					for j in range(i + 1, ids.size()):
						var a: int = ids[i]
						var b: int = ids[j]
						var d := angle_difference(_angles[a], _angles[b])
						if absf(d) < gap:
							var push := (1.0 if d >= 0.0 else -1.0) * (gap - absf(d)) * 0.5
							_angles[a] -= push
							_angles[b] += push
	_warnings = solver.warnings
	_cache_graph = graph
	_cache_version = graph.version
	_reserved = false     # 图改过、角度重解了：留位也重来，和读档重开时一样


## 以 [param center] 为圆心、[param radius] 为半径，从 a 沿短的那一边扫到 b 的弧上的采样点。
## 两端按各自的角度取，所以 a、b 稍微不在圆上也画得顺
static func arc_points(a: Vector2, b: Vector2, center: Vector2, radius: float) -> PackedVector2Array:
	var a0 := (a - center).angle()
	var a1 := (b - center).angle()
	var sweep := RingAngleSolver._wrap(a1 - a0)
	var steps := maxi(2, ceili(absf(sweep) / ARC_STEP))
	var pts := PackedVector2Array()
	for k in steps + 1:
		pts.append(center + Vector2.from_angle(a0 + sweep * float(k) / float(steps)) * radius)
	return pts


## 给出生点的棋子底座、箭头和邻点光圈留位，图没变就只做一次。走路或缩放时不再次挪点。
func reserve_space(g: MapGraph, rect: Rect2, here: int, near: Dictionary, z: float, base: float, ring_r: float) -> void:
	_ensure_solved(g)
	if _reserved or z <= 0.0:
		return
	_reserved = true
	var pts := positions(g, rect)
	var lvl := levels_of(g)

	var moving := [here]
	for n in near:
		if lvl.get(n, -1) == atlas_rings:
			moving.append(n)
	for k in moving:
		if not _angles.has(k) or lvl[k] <= 0:
			continue
		var old := float(_angles[k])
		var done := false
		for j in range(0, 81):
			for sign_ in [1.0, -1.0]:
				var theta := old + float(sign_) * 0.005 * j
				var test := polar(rect, lvl[k], theta)
				var good := true
				for other in pts:
					if k == other:
						continue
					var d: Vector2 = (pts[other] - test) * z
					var rr := base if other == here else (ring_r if near.has(other) else 16.0)
					var self_r := base if k == here else ring_r
					if d.length() < rr + self_r + 10.0:
						good = false
					if k == here and d.distance_to(Vector2(0, -38)) < 16 + rr + 8:
						good = false
					if k == here and d.distance_to(Vector2(0, -57)) < 11 + rr + 6:
						good = false
					if not good:
						break
				if good:
					_angles[k] = theta
					pts[k] = test
					done = true
					break
			if done:
				break

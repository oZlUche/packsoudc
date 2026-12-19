## MOD-591：一张图的对照。画布坐标由调用方给（布局属于界面层），本卡只算：
## 原分组与按节点等级分组的区块、每个点的遮盖关系、取样点和该看见的颜色；有渲染图时再逐点判定。
class_name Mod591Survey
extends RefCounted

const SHAPES := preload("res://core/run/mod_591/mod591_shapes.gd")
const COLORS := preload("res://core/run/mod_591/mod591_colors.gd")
const LEVELS := preload("res://core/run/mod_591/mod591_levels.gd")

## 外沿取样点离节点中心的距离 = 节点半径 + 这么多
const OUT := 9.0
## 离路（两头连成的直线）这么近算压在路上
const ROAD := 7.0


## [param zs] 绘制脚本；[param screen] 点 id → 屏幕坐标
static func analyze(zs, graph: MapGraph, screen: Dictionary, node_r: float, bg: Color, light: bool) -> Dictionary:
	var drawn: Array = zs.groups(graph)
	var own := LEVELS.own_groups(graph)
	var orig: Array = zs.shapes(graph, screen, node_r)
	var mine := SHAPES.build(zs, graph, screen, node_r, own)
	var same_entry := _same(SHAPES.build(zs, graph, screen, node_r, drawn), orig)
	var samples: Array = []
	var ids: Array = screen.keys()
	ids.sort()
	for id in ids:
		var c: Vector2 = screen[id]
		for kind in ["外沿", "图标"]:
			var p := c if kind == "图标" else _outer(graph, screen, id, node_r)
			var co := SHAPES.cover(orig, p)
			var cm := SHAPES.cover(mine, p)
			samples.append({"id": id, "kind": kind, "p": p, "level": LEVELS.level_of(graph, id),
				"cover": co, "cover_own": cm,
				"want": COLORS.expect(zs, bg, co, light), "want_rev": COLORS.expect(zs, bg, co, light, true),
				"want_own": COLORS.expect(zs, bg, cm, light),
				"edge": minf(SHAPES.edge_distance(orig, p), SHAPES.edge_distance(mine, p)),
				"icon": _near_node(screen, p, node_r + COLORS.ICON_PAD), "road": _near_road(graph, screen, p)})
	# 交界：两头等级不同、又都是危险点的路，取路中点
	for e in graph.edges:
		if not screen.has(e.from_id) or not screen.has(e.to_id):
			continue
		var la := LEVELS.level_of(graph, e.from_id)
		var lb := LEVELS.level_of(graph, e.to_id)
		if la == lb or la == 0 or lb == 0:
			continue
		var p: Vector2 = (screen[e.from_id] + screen[e.to_id]) / 2.0
		var co := SHAPES.cover(orig, p)
		var cm := SHAPES.cover(mine, p)
		samples.append({"id": e.from_id, "to": e.to_id, "kind": "交界", "p": p, "level": maxi(la, lb),
			"cover": co, "cover_own": cm,
			"want": COLORS.expect(zs, bg, co, light), "want_rev": COLORS.expect(zs, bg, co, light, true),
			"want_own": COLORS.expect(zs, bg, cm, light),
			"edge": minf(SHAPES.edge_distance(orig, p), SHAPES.edge_distance(mine, p)),
			"icon": _near_node(screen, p, node_r + COLORS.ICON_PAD), "road": true})
	return {"audit": LEVELS.audit(graph, drawn), "cross": SHAPES.crossings(orig), "drawn": drawn, "own": own, "orig": orig, "mine": mine,
		"same_entry": same_entry, "samples": samples, "cover_orig": SHAPES.node_cover(orig, screen),
		"cover_own": SHAPES.node_cover(mine, screen)}


## 照原分组重拼的区块与绘制入口给的一样吗（外缘点逐个比）
static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if int(a[i]["level"]) != int(b[i]["level"]) or a[i]["poly"] != b[i]["poly"] or a[i]["ids"] != b[i]["ids"]:
			return false
	return true


## 外沿取样点：节点半径外一点，方向挑离相连的路最远、又不进别的点图标的那个（8 个方向里选）
static func _outer(graph: MapGraph, screen: Dictionary, id: int, node_r: float) -> Vector2:
	var c: Vector2 = screen[id]
	var dirs: Array[float] = []
	for o in graph.neighbors(id):
		if screen.has(o):
			dirs.append((screen[o] - c).angle())
	var best := c + Vector2.RIGHT * (node_r + OUT)
	var best_gap := -1.0
	for k in 8:
		var ang := TAU * k / 8.0
		var p := c + Vector2.from_angle(ang) * (node_r + OUT)
		if _near_node(screen, p, node_r + COLORS.ICON_PAD, id):
			continue
		var gap := PI
		for d in dirs:
			gap = minf(gap, absf(angle_difference(ang, d)))
		if gap > best_gap + 1e-6:
			best_gap = gap
			best = p
	return best


static func _near_node(screen: Dictionary, p: Vector2, r: float, skip := -1) -> bool:
	for id in screen:
		if id != skip and p.distance_to(screen[id]) <= r:
			return true
	return false


static func _near_road(graph: MapGraph, screen: Dictionary, p: Vector2) -> bool:
	for e in graph.edges:
		if not screen.has(e.from_id) or not screen.has(e.to_id):
			continue
		var q := Geometry2D.get_closest_point_to_segment(p, screen[e.from_id], screen[e.to_id])
		if p.distance_to(q) <= ROAD:
			return true
	return false


## 拿渲染图逐点判定。[param key] = 取哪个期望色（want / want_rev / want_own）；[param full] = 完整地图视图（有图标与路）
static func judge(samples: Array, img: Image, key: String, full: bool) -> Array:
	var out: Array = []
	for s in samples:
		var p: Vector2 = s["p"]
		var px := Vector2i(roundi(p.x), roundi(p.y))
		if img == null or px.x < 0 or px.y < 0 or px.x >= img.get_width() or px.y >= img.get_height():
			out.append("未测")
			continue
		var got := img.get_pixelv(px)
		out.append(COLORS.judge(s[key], got, full and bool(s["icon"]), float(s["edge"]), full and bool(s["road"])))
	return out


## 取样点上实得的颜色（#rrggbb；取不到就「—」）
static func pixels(samples: Array, img: Image) -> Array:
	var out: Array = []
	for s in samples:
		var p: Vector2 = s["p"]
		var px := Vector2i(roundi(p.x), roundi(p.y))
		if img == null or px.x < 0 or px.y < 0 or px.x >= img.get_width() or px.y >= img.get_height():
			out.append("—")
		else:
			out.append(COLORS.hex(img.get_pixelv(px)))
	return out

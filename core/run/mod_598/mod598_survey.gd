## MOD-598：一整套点击（都经窗口投递）。自由模式原配置种子 5381（照生成器重试法 build）上：
## 右键点 1—10、43—0、42—43 画出来的线（中点，落在点上就取四分之一处），原边序与边序倒排各一次；缩放 0.5 / 2、平移后再点；
## 人工重叠图（真实图副本上加边）：反向单行、平行传送、交叉，各做原边序与倒排；Shift 连拆分普通 / 传送模式、两个方向。
## 每次点击给编辑器一份新副本；不改编辑器，不写文件。
class_name Mod598Survey
extends RefCounted

const PICK := preload("res://core/run/mod_598/mod598_pick.gd")
const SEED := 5381
## 卡上点名的三条（按两头认，不按下标）
const NAMED := [[1, 10], [43, 0], [42, 43]]


static func cfg() -> RingMapConfig:
	return (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config


## 照生成器的重试法逐次 build（不经 generate）
static func build(s: int) -> MapGraph:
	var rng := RandomNumberGenerator.new()
	for i in MapGenerator.MAX_ATTEMPTS:
		var gen := RingMapGenerator.new()
		rng.seed = MapGenerator.derive_seed(s, i)
		var g := gen.build(cfg(), rng)
		if g == null:
			continue
		var v := MapValidation.new()
		gen.validate(g, v)
		if v.ok():
			return g
	return null


static func copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict().duplicate(true))


## 边序倒排（只经图的增删接口）
static func reverse_order(g: MapGraph) -> void:
	var all: Array = g.edges.duplicate()
	all.reverse()
	for e in g.edges.duplicate():
		g.remove_edge(e)
	for e in all:
		g.add_edge(e)


static func edge_of(g: MapGraph, a: int, b: int) -> MapEdge:
	for e in g.edges:
		if (e.from_id == a and e.to_id == b) or (e.from_id == b and e.to_id == a):
			return e
	return null


## 在视图当前的图上：画成直线、不进路口、两头不在同一环、中点只压着它自己的普通边（按边序找，跳过 [param skip] 里的点）
static func straight_edges(w, skip: Array) -> Array:
	var g: MapGraph = w.graph()
	var pos: Dictionary = w.view.positions()
	var out: Array = []
	for e in g.edges:
		if e.is_portal() or skip.has(e.from_id) or skip.has(e.to_id):
			continue
		if PICK.drawn(w.view, g, e, pos).size() != 2:
			continue
		var m: Vector2 = ((pos[e.from_id] as Vector2) + (pos[e.to_id] as Vector2)) / 2.0
		var s := PICK.select(w.view, g, m)
		if s.what == "唯一道路":
			out.append([e.from_id, e.to_id])
	return out


## 找一对还没连上的点 c、d：c—d 画出来的线（可以是弧）横穿一条画成直线的现有边，交点离所有点都远、交点附近只压着这两条
static func find_crossing(w, base: MapGraph) -> Dictionary:
	var pos: Dictionary = w.view.positions()
	var ids: Array = pos.keys()
	ids.sort()
	var straight := straight_edges(w, [])
	var lay = w.view.get("_layout")
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var c: int = ids[i]
			var d: int = ids[j]
			if base.edge_between(c, d) != null or (pos[c] as Vector2).distance_to(pos[d]) > 700.0:
				continue
			var g := copy(base)
			var e := g.connect_nodes(c, d, lay.edge_kind(g, c, d))
			var pts: PackedVector2Array = lay.edge_points(g, e, pos[c], pos[d], w.view.canvas_rect())
			for ab in straight:
				if (ab as Array).has(c) or (ab as Array).has(d):
					continue
				var x: Variant = null
				for k in pts.size() - 1:
					x = Geometry2D.segment_intersects_segment(pts[k], pts[k + 1], pos[ab[0]], pos[ab[1]])
					if x != null:
						break
				if x == null:
					continue
				var far := true
				for id in pos:
					if (pos[id] as Vector2).distance_to(x) < PICK.node_r * 2.5:
						far = false
						break
				if not far:
					continue
				w.load_graph(copy(g))
				var s := PICK.select(w.view, w.graph(), x)
				if (s.cands as Array).size() == 2:
					return {"c": c, "d": d, "a": int(ab[0]), "b": int(ab[1]), "at": x}
	return {}


## 给编辑器一份新图（可倒排边序），把画布点摆到视图中央，按 [param button] 点
static func _hit(w, g: MapGraph, rev: bool, case_: String, source: String, p: Vector2, zoom: float, button: int, at := Vector2(-1, -1), note := "") -> Dictionary:
	var c := copy(g)
	if rev:
		reverse_order(c)
	w.load_graph(c)
	w.aim(p, zoom, at)
	var row: Dictionary = w.click(case_ + ("，边序倒排" if rev else ""), source, p, button, false, note)
	row["load_order"] = w.load_order
	return row


static func _shift(w, g: MapGraph, rev: bool, portal: bool, case_: String, a: int, b: int) -> Dictionary:
	var c := copy(g)
	if rev:
		reverse_order(c)
	w.load_graph(c)
	w.portal_mode(portal)
	w.view.zoom = 1.0
	var row: Dictionary = w.shift_link(case_ + ("，边序倒排" if rev else ""), "人工重叠图", a, b)
	row["load_order"] = w.load_order
	w.portal_mode(false)
	return row


## 一条边画出来的折线上 f 处（画布坐标）
static func point_on(w, a: int, b: int, f := 0.5) -> Vector2:
	var g: MapGraph = w.graph()
	var e := edge_of(g, a, b)
	return PICK.along(PICK.drawn(w.view, g, e, w.view.positions()), f)


static func run_all(w) -> Dictionary:
	var base := build(SEED)
	var info := {"edges": base.edges.size(), "seed": SEED}
	# —— 真实图：卡上点名的三条，原边序与倒排 ——
	w.load_graph(copy(base))
	var mids := {}
	for ab in NAMED:
		mids[ab] = point_on(w, ab[0], ab[1])
		if PICK.select(w.view, w.graph(), mids[ab]).what == "点":
			mids[ab] = point_on(w, ab[0], ab[1], 0.25)     # 中点落在点上（画进路口的折线中点就是路口中心）就改点四分之一处
	for rev in [false, true]:
		for ab in NAMED:
			var lbl := PICK.label(edge_of(base, ab[0], ab[1]))
			_hit(w, base, rev, "右键点 %s 画出来的线上" % lbl, "真实图", mids[ab], 1.0, MOUSE_BUTTON_RIGHT)
	# —— 缩放与平移 ——
	for z in [0.5, 2.0]:
		for ab in NAMED:
			var lbl := PICK.label(edge_of(base, ab[0], ab[1]))
			_hit(w, base, false, "缩放 %.1f 右键点 %s 线上" % [z, lbl], "真实图", mids[ab], z, MOUSE_BUTTON_RIGHT)
	_hit(w, base, false, "平移后右键点 %s 线上（摆在视图 (120, 150)）" % PICK.label(edge_of(base, 1, 10)), "真实图", mids[[1, 10]], 1.0, MOUSE_BUTTON_RIGHT, Vector2(120, 150))
	_hit(w, base, true, "平移后右键点 %s 线上（摆在视图 (120, 150)）" % PICK.label(edge_of(base, 1, 10)), "真实图", mids[[1, 10]], 1.0, MOUSE_BUTTON_RIGHT, Vector2(120, 150))
	# —— 人工重叠图 ——
	w.load_graph(copy(base))
	var straight := straight_edges(w, [])
	info["straight"] = straight.size()
	if straight.size() >= 2:
		# 反向单行：a ⇢ b 与 b ⇢ a
		var a: int = straight[0][0]
		var b: int = straight[0][1]
		var one := copy(base)
		var e1 := edge_of(one, a, b)
		e1.from_id = a
		e1.to_id = b
		e1.directed = true
		var e2 := one.connect_nodes(b, a, e1.kind, e1.action_cost)
		e2.directed = true
		info["oneway"] = [a, b]
		w.load_graph(copy(one))
		var m := point_on(w, a, b)
		for rev in [false, true]:
			_hit(w, one, rev, "反向单行：右键点 %d ⇢ %d / %d ⇢ %d 的中点" % [a, b, b, a], "人工重叠图", m, 1.0, MOUSE_BUTTON_RIGHT)
			_shift(w, one, rev, false, "反向单行：选 %d 再 Shift 点 %d" % [b, a], b, a)
			_shift(w, one, rev, false, "反向单行：选 %d 再 Shift 点 %d" % [a, b], a, b)
		# 平行传送：c — d 普通 + c — d 传送（代价 3）
		var c: int = straight[1][0]
		var d: int = straight[1][1]
		var par := copy(base)
		par.connect_nodes(c, d, MapEdge.PORTAL, 3)
		info["parallel"] = [c, d]
		w.load_graph(copy(par))
		var mp := point_on(w, c, d)
		for rev in [false, true]:
			_hit(w, par, rev, "平行传送：右键点 %d — %d 的中点" % [c, d], "人工重叠图", mp, 1.0, MOUSE_BUTTON_RIGHT)
			_shift(w, par, rev, false, "平行传送：普通模式选 %d 再 Shift 点 %d" % [c, d], c, d)
			_shift(w, par, rev, true, "平行传送：传送模式选 %d 再 Shift 点 %d" % [c, d], c, d)
	# 交叉
	var x := find_crossing(w, base)
	info["crossing"] = x
	if not x.is_empty():
		var cr := copy(base)
		var lay = w.view.get("_layout")
		cr.connect_nodes(int(x.c), int(x.d), lay.edge_kind(cr, int(x.c), int(x.d)))
		w.load_graph(copy(cr))
		var q1 := point_on(w, int(x.c), int(x.d), 0.2)
		var q2 := point_on(w, int(x.a), int(x.b), 0.2)
		for rev in [false, true]:
			_hit(w, cr, rev, "交叉：右键点交点", "人工重叠图", x.at, 1.0, MOUSE_BUTTON_RIGHT)
			_hit(w, cr, rev, "交叉：右键点新边 %d — %d 离交点远的一处" % [int(x.c), int(x.d)], "人工重叠图", q1, 1.0, MOUSE_BUTTON_RIGHT)
			_hit(w, cr, rev, "交叉：右键点原边 %d — %d 离交点远的一处" % [int(x.a), int(x.b)], "人工重叠图", q2, 1.0, MOUSE_BUTTON_RIGHT)
		_hit(w, cr, false, "交叉：缩放 2.0 右键点交点", "人工重叠图", x.at, 2.0, MOUSE_BUTTON_RIGHT)
	return {"rows": w.rows, "info": info}

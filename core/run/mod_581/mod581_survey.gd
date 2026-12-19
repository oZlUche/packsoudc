## MOD-581：一整套点击。真实图（自由模式原配置照生成器重试法 build）上：右键点边中点、右键压着端点、
## 普通模式与传送模式下 Shift 连 / 拆、缩放与平移后点同一处、真实图里挨得近的两条线；
## 人工重叠图（在真实图副本上加边）：平行重边、反向单行边、交叉边，各做一份只交换边序的对照；再手发一次信号。
## 每个情形拿一份新副本交给编辑器；不改编辑器，不写文件。
class_name Mod581Survey
extends RefCounted

const P := preload("res://core/run/mod_581/mod581_edge_pick.gd")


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


## 把第 i、j 条边换个先后（只经图的增删接口）
static func swap_order(g: MapGraph, i: int, j: int) -> void:
	var lo := mini(i, j)
	var hi := maxi(i, j)
	var all: Array = g.edges.duplicate()
	var tmp = all[lo]
	all[lo] = all[hi]
	all[hi] = tmp
	for e in g.edges.duplicate():
		g.remove_edge(e)
	for e in all:
		g.add_edge(e)


## 两个还没连上、离得不远的点
static func free_pair(g: MapGraph, pos: Dictionary) -> Array:
	var ids: Array = pos.keys()
	ids.sort()
	for a in ids:
		for b in ids:
			if int(a) >= int(b) or g.edge_between(a, b) != null:
				continue
			if (pos[a] as Vector2).distance_to(pos[b]) > 200.0:
				continue
			return [int(a), int(b)]
	return []


static func _first(sw: Array, arc: bool, result: String) -> Dictionary:
	for r in sw:
		if bool(r.arc) == arc and String(r.result) == result:
			return r
	return {}


static func run_all(ed: Object, s := 5381) -> Dictionary:
	var base := build(s)
	var w := P.new(ed)
	var real := {}
	# —— 真实图：每条边画出来的中点 ——
	w.load_graph(copy(base))
	w.view.zoom = 1.0
	var sw := w.sweep()
	var tally := {}
	for r in sw:
		var k := "%s·%s" % ["弧线或路口折线" if bool(r.arc) else "直线", r.result]
		tally[k] = int(tally.get(k, 0)) + 1
	real["sweep"] = tally
	real["edges"] = sw.size()
	var pos : Dictionary = w.view.positions()
	var st := _first(sw, false, "自己")
	var ei := int(st.index)
	var e: MapEdge = base.edges[ei]
	var mid: Vector2 = st.at
	w.click("右键点画成直线的边的中点", "真实图", mid, MOUSE_BUTTON_RIGHT)
	for want in ["空白", "别的线", "自己"]:
		var ar := _first(sw, true, want)
		if ar.is_empty():
			continue
		w.load_graph(copy(base))
		w.view.zoom = 1.0
		w.click("右键点画成弧线或路口折线的边的中点（离直线 %.1f）" % float(ar.sag), "真实图", ar.at, MOUSE_BUTTON_RIGHT)
	w.load_graph(copy(base))
	var g := w.graph()
	w.view.zoom = 1.0
	var a_pos: Vector2 = pos[e.from_id]
	var toward: Vector2 = ((pos[e.to_id] as Vector2) - a_pos).normalized()
	w.click("右键压着端点（点和线都在范围里）", "真实图", a_pos + toward * (P.node_r - 2.0), MOUSE_BUTTON_RIGHT)
	var pair := free_pair(g, pos)
	w.shift_link("普通模式 Shift 连两个没连的点", "真实图", pair[0], pair[1])
	w.shift_link("普通模式 Shift 再点同一对（拆）", "真实图", pair[0], pair[1])
	ed.set("portal_mode", true)
	w.shift_link("传送模式 Shift 连同一对", "真实图", pair[0], pair[1])
	w.shift_link("传送模式 Shift 再点同一对（拆）", "真实图", pair[0], pair[1])
	w.shift_link("传送模式 Shift 连回来", "真实图", pair[0], pair[1])
	ed.set("portal_mode", false)
	w.shift_link("普通模式 Shift 点这对传送（对照：MOD-557 已复现）", "真实图", pair[0], pair[1])
	# 缩放与平移：直线边中点往垂直方向挪 9 个画布单位
	var normal := Vector2(-toward.y, toward.x)
	var off := mid + normal * 9.0
	for z in [1.0, 0.5]:
		w.load_graph(copy(base))
		w.view.zoom = z
		w.click("缩放 %.1f：离边 9 个画布单位右键" % z, "真实图", off, MOUSE_BUTTON_RIGHT)
	w.load_graph(copy(base))
	w.view.zoom = 0.5
	w.view.pan += Vector2(137, -59)
	w.click("缩放 0.5 再平移：同一画布点右键", "真实图", off, MOUSE_BUTTON_RIGHT)
	# —— 人工重叠图 ——
	for swapped in [false, true]:
		var gg := copy(base)
		var pe: MapEdge = gg.edges[ei]
		gg.connect_nodes(pe.from_id, pe.to_id, MapEdge.PORTAL, 1)
		if swapped:
			swap_order(gg, ei, gg.edges.size() - 1)
		var portal_at := -1
		for k in gg.edges.size():
			if gg.edges[k].is_portal():
				portal_at = k
		w.load_graph(gg)
		var portal_after := -1
		for k in gg.edges.size():
			if gg.edges[k].is_portal():
				portal_after = k
		real["portal_order" + ("_swapped" if swapped else "")] = [portal_at, portal_after]
		w.view.zoom = 1.0
		w.click("平行重边（普通 + 传送）中点右键" + ("，交换边序" if swapped else ""), "人工重叠图", P.half_way(w.drawn(pe, w.view.positions())), MOUSE_BUTTON_RIGHT)
	for swapped in [false, true]:
		var gg := copy(base)
		var pe: MapEdge = gg.edges[ei]
		pe.directed = true
		var back := gg.connect_nodes(pe.to_id, pe.from_id, pe.kind, 1)
		back.directed = true
		if swapped:
			swap_order(gg, ei, gg.edges.size() - 1)
		var d0 := gg.to_dict()
		w.load_graph(gg)
		w.view.zoom = 1.0
		var tag := "，交换边序" if swapped else ""
		w.click("反向单行边中点右键" + tag, "人工重叠图", P.half_way(w.drawn(pe, w.view.positions())), MOUSE_BUTTON_RIGHT)
		w.load_graph(copy_with(d0))
		w.shift_link("反向单行：选 %d 再 Shift 点 %d%s" % [pe.from_id, pe.to_id, tag], "人工重叠图", pe.from_id, pe.to_id)
		w.load_graph(copy_with(d0))
		w.shift_link("反向单行：选 %d 再 Shift 点 %d%s" % [pe.to_id, pe.from_id, tag], "人工重叠图", pe.to_id, pe.from_id)
	# 交叉边：加一条横穿现有边的新边；加上以后在画出来的交点上命中用的直线至少压着两条（边序要紧）的第一组
	var cross := {}
	var tried := 0
	for cand in P.find_crossings(base, pos):
		tried += 1
		var gg := copy(base)
		var ne := gg.connect_nodes(int(cand.c), int(cand.d), &"", 1)
		w.load_graph(gg)
		var p2 : Dictionary = w.view.positions()
		var a2 := w.drawn(ne, p2)
		var b2 := w.drawn(gg.edges[int(cand.edge_index)], p2)
		var x0: Variant = cross_point(a2, b2)
		if x0 == null:
			continue
		w.view.zoom = 1.0
		var hh := w.hits(x0)
		if (hh.edges as Array).size() >= 2 and (hh.nodes as Array).is_empty():
			cross = cand
			break
	real["crossing_tried"] = tried
	real["crossing_found"] = not cross.is_empty()
	if not cross.is_empty():
		for swapped in [false, true]:
			var gg := copy(base)
			var ne := gg.connect_nodes(int(cross.c), int(cross.d), &"", 1)
			var oe: MapEdge = gg.edges[int(cross.edge_index)]
			if swapped:
				swap_order(gg, int(cross.edge_index), gg.edges.size() - 1)
			var d1 := gg.to_dict()
			w.load_graph(gg)
			w.view.zoom = 1.0
			var p2 : Dictionary = w.view.positions()
			var x: Variant = cross_point(w.drawn(ne, p2), w.drawn(oe, p2))
			var tag := "，交换边序" if swapped else ""
			w.click("交叉点右键" + tag, "人工重叠图", x, MOUSE_BUTTON_RIGHT)
			w.load_graph(copy_with(d1))
			w.view.zoom = 1.0
			var cn := ((p2[oe.to_id] as Vector2) - (p2[oe.from_id] as Vector2)).normalized()
			w.click("交叉点旁 4 个单位（离新边更近）右键" + tag, "人工重叠图", _toward_new(p2, {"at": x, "c": cross.c, "d": cross.d}, Vector2(-cn.y, cn.x)), MOUSE_BUTTON_RIGHT)
		var gh := copy(base)
		var added := gh.connect_nodes(int(cross.c), int(cross.d), &"", 1)
		w.load_graph(gh)
		w.emit_edge("手发信号：直接发新边", "人工重叠图", added)
	# 岔路口：真实图里画成岔路口的边都穿过路口中心，在中心右键
	w.load_graph(copy(base))
	w.view.zoom = 1.0
	var j: Dictionary = w.view.call("_junctions")
	real["junctions"] = (j.quads as Array).size() + (j.tris as Array).size()
	for clique in (j.quads as Array) + (j.tris as Array):
		var c := Vector2.ZERO
		var p3 : Dictionary = w.view.positions()
		for id in clique:
			c += p3[int(id)]
		w.click("真实图岔路口中心右键（%d 个点互连）" % (clique as Array).size(), "真实图", c / float((clique as Array).size()), MOUSE_BUTTON_RIGHT)
		break
	return {"rows": w.rows, "real": real, "seed": s, "edge": P.edge_row(e), "pair": pair, "cross": cross, "sweep": sw}


## 交叉点沿旧边法向挪 4 个单位，取离新边更近的那一侧（仍在旧边的选边半径里）
static func _toward_new(pos: Dictionary, cross: Dictionary, nrm: Vector2) -> Vector2:
	var x: Vector2 = cross.at
	var best := x
	var best_d := INF
	for sgn in [1.0, -1.0]:
		var p: Vector2 = x + nrm * 4.0 * sgn
		var dn := Geometry2D.get_closest_point_to_segment(p, pos[int(cross.c)], pos[int(cross.d)]).distance_to(p)
		if dn < best_d:
			best_d = dn
			best = p
	return best


## 两条画出来的折线第一个交点；没有返回 null
static func cross_point(a: PackedVector2Array, b: PackedVector2Array) -> Variant:
	for i in a.size() - 1:
		for j in b.size() - 1:
			var x: Variant = Geometry2D.segment_intersects_segment(a[i], a[i + 1], b[j], b[j + 1])
			if x != null:
				return x
	return null


## 编辑器改的是交给它的那个对象：从改之前记下的字典再起一份
static func copy_with(d: Dictionary) -> MapGraph:
	return MapGraph.from_dict(d.duplicate(true))

## MOD-623：危险区绘制的逐段重放。绘制脚本由调用方注入（core 不认识界面）；零件、并块、磨圆、抖动、去重全用它自己的函数与常量，
## 次序照 shapes() 一步不改，每段留下中间形状。重放的最终外缘与 shapes() 的逐点比对（must_match），对不上就说明重放走样了。
## 普通点 = 危险等级 0、又不在任何一组里的点。逐点给出：哪一段起它的圆心落进了底色，首因是哪一种（零件里的圆、长条、三角；
## 并块丢了洞；磨圆把凹口填平；抖动；去重）。外缘自交逐块给出哪一段起交叉。
class_name Mod623Trace
extends RefCounted

const STAGES := ["零件", "并块", "磨圆", "抖动", "最终"]
const TOUCH := 0.01


static func neutral_ids(zs, graph: MapGraph, screen: Dictionary) -> Array:
	var in_group := {}
	for g in zs.groups(graph):
		for id in g["ids"]:
			in_group[int(id)] = true
	var out: Array = []
	for id in screen:
		if not in_group.has(int(id)) and graph.get_node(int(id)).danger <= 0:
			out.append(int(id))
	out.sort()
	return out


## → {blocks: [{level, union, smooth, wobble, poly, ids}], pieces: [{level, kind, owner, poly}], nodes: {id: {stage, cause}},
##    cross: [{block, stage}], must_match（与 shapes() 一致）}
static func trace(zs, graph: MapGraph, screen: Dictionary, node_r: float) -> Dictionary:
	var k: Dictionary = zs.get_script_constant_map()
	var edges: Array = []
	for e in graph.edges:
		edges.append([e.from_id, e.to_id])
	var by_level := {1: [], 2: []}
	var tagged: Array = []
	for g in zs.groups(graph):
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
		var ps: Array = zs.pieces(sp, others, edges, node_r)
		(by_level[lv] as Array).append_array(ps)
		# pieces() 的次序：区内每点一个圆、区内每条路一根长条、其余是三角
		var ids: Array = sp.keys()
		var inner: Array = []
		for e in edges:
			if sp.has(e[0]) and sp.has(e[1]):
				inner.append(e)
		for i in ps.size():
			var kind := "三角"
			var owner := ""
			if i < ids.size():
				kind = "圆"
				owner = str(ids[i])
			elif i < ids.size() + inner.size():
				kind = "长条"
				var ed: Array = inner[i - ids.size()]
				owner = "%d—%d" % [ed[0], ed[1]]
			tagged.append({"level": lv, "kind": kind, "owner": owner, "poly": ps[i]})
	var blocks: Array = []
	var n := 0
	for lv in [1, 2]:
		for shp in zs.union(by_level[lv]):
			n += 1
			var sm: PackedVector2Array = zs.smooth(shp)
			var wb: PackedVector2Array = zs.wobble(sm, float(k["WOBBLE"]), float(n) * 1.7)
			blocks.append({"level": lv, "union": shp, "smooth": sm, "wobble": wb, "poly": zs.dedupe(wb), "phase": float(n) * 1.7})
	var real: Array = zs.shapes(graph, screen, node_r)
	var same := real.size() == blocks.size()
	if same:
		for i in real.size():
			if (real[i]["poly"] as PackedVector2Array) != (blocks[i]["poly"] as PackedVector2Array):
				same = false
				break
			blocks[i]["ids"] = real[i]["ids"]
	var nodes := {}
	for id in neutral_ids(zs, graph, screen):
		nodes[id] = _first(screen[id], tagged, blocks)
	var cross: Array = []
	for bi in blocks.size():
		for st in ["union", "smooth", "wobble", "poly"]:
			if self_cross(blocks[bi][st]):
				cross.append({"block": bi, "stage": {"union": "并块", "smooth": "磨圆", "wobble": "抖动", "poly": "最终"}[st]})
				break
	return {"blocks": blocks, "pieces": tagged, "nodes": nodes, "cross": cross, "must_match": same}


## 一个普通点从哪一段起被染、首因
static func _first(p: Vector2, tagged: Array, blocks: Array) -> Dictionary:
	var hits: PackedStringArray = []
	for t in tagged:
		if Geometry2D.is_point_in_polygon(p, t["poly"]):
			hits.append(String(t["kind"]) + ("（%s）" % t["owner"] if String(t["owner"]) != "" else ""))
	if not hits.is_empty():
		return {"stage": "零件", "cause": "零件里的" + "、".join(hits)}
	for st in [["union", "并块", "并块只留外缘，丢了围住它的洞"], ["smooth", "磨圆", "磨圆把它所在的凹口填平"],
			["wobble", "抖动", "抖动把外缘推过它"], ["poly", "最终", "去重后外缘越过它"]]:
		for b in blocks:
			if Geometry2D.is_point_in_polygon(p, b[st[0]]):
				return {"stage": st[1], "cause": st[2]}
	return {"stage": "", "cause": ""}


static func self_cross(poly: PackedVector2Array) -> bool:
	return cross_kind(poly) == "交叉"


## 外缘自交的种类：交叉（两段真的穿过）/ 相切（只在共同的顶点上碰一下，形如两块在一点相接，剖得开）/ 空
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

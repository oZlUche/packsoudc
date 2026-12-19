## MOD-545：构造样图。环 3 = 外环入口、环 2 = 撤离带、环 0 = 核心；A 路线入口 10，B 路线入口 20。
## 边 [a, b] 双向，[a, b, true] 只能 a → b。只给对照用，不进任何生成流程。
class_name Mod545Hand
extends RefCounted

const NAMES: Array[String] = ["shared", "own_each", "no_common", "oneway", "cross_band", "no_band_point", "no_extract"]


static func build(name: String) -> Dictionary:
	var p := _spec(name)
	if p.is_empty():
		return {}
	var g := MapGraph.new()
	for row in p.nodes:
		var n := MapNode.new()
		n.id = int(row[0])
		n.layout = {"ring": int(row[1])}
		n.type = StringName(row[2])
		g.add_node(n)
	for e in p.edges:
		var me := g.connect_nodes(int(e[0]), int(e[1]))
		if e.size() > 2 and bool(e[2]):
			me.directed = true
	for r in p.routes:
		g.routes.append({"node_ids": (r[0] as Array).duplicate(), "exit_ids": (r[1] as Array).duplicate(), "style": "", "ends_at": "extract"})
	return {"graph": g, "band": [2]}


static func _spec(name: String) -> Dictionary:
	var base := [[0, 0, "core"], [10, 3, "start"], [20, 3, "start"], [11, 2, "battle"], [21, 2, "battle"]]
	var down := [[10, 11], [20, 21], [11, 0, true], [21, 0, true]]
	match name:
		"shared", "no_extract":
			return {"nodes": base + [[12, 2, "extract" if name == "shared" else "battle"]], "edges": down + [[11, 12], [12, 21]],
				"routes": [[[10, 11, 0], [12]], [[20, 21, 0], [12]]]}
		"own_each":
			return {"nodes": base + [[13, 2, "extract"], [14, 2, "event"], [23, 2, "extract"]],
				"edges": down + [[11, 13], [13, 14], [14, 23], [23, 21]], "routes": [[[10, 11, 13], []], [[20, 21, 23], []]]}
		"no_common":
			return {"nodes": base + [[13, 2, "extract"], [23, 2, "extract"]], "edges": down + [[11, 13], [21, 23]],
				"routes": [[[10, 11, 13], []], [[20, 21, 23], []]]}
		"oneway":
			return {"nodes": base + [[13, 2, "extract"], [22, 2, "event"], [23, 2, "extract"]],
				"edges": down + [[11, 13], [21, 22], [22, 13, true], [21, 23]], "routes": [[[10, 11, 13], []], [[20, 21, 23], []]]}
		"cross_band":
			return {"nodes": base + [[13, 2, "extract"], [14, 2, "event"], [15, 2, "event"], [16, 2, "event"], [23, 2, "extract"], [30, 3, "battle"]],
				"edges": down + [[11, 13], [21, 23], [13, 14], [14, 15], [15, 16], [16, 23], [13, 30], [30, 23]],
				"routes": [[[10, 11, 13], []], [[20, 21, 23], []]]}
		"no_band_point":
			return {"nodes": base + [[13, 2, "extract"]], "edges": [[10, 11], [11, 13], [20, 0]],
				"routes": [[[10, 11, 13], []], [[20, 0], []]]}
	return {}

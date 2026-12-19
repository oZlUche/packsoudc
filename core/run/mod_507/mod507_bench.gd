## MOD-507：临时摘除传送边后的图恢复。台架手搭小图（点 1..n，路按给的次序加入），在同一张图上调 MapGenerator.run_without_portals，
## 回调只读：记下它看见的图对象、边表（对象序号）、邻接与从起点可达的点。旁路对照另造一张只含普通路的独立图，独立账按自己的路表行算邻接与可达。
## 前后比边对象身份与次序、序列化、版本号，以及同一对点的下一步实际移动类型与费用；记下「内容等价但走法变了」的首处。
class_name Mod507Bench
extends RefCounted

var cfg: Dictionary
var graph: MapGraph = null
var rows: Array = []
var n_nodes := 0
## 加入时的边对象，按加入次序（身份基准）
var objs: Array = []


static func make(p_nodes: int, p_rows: Array, raw: Variant = {}) -> Mod507Bench:
	var b := Mod507Bench.new()
	b.cfg = Mod507Keys.resolve(raw)
	b.n_nodes = p_nodes
	b.graph = _build(p_nodes, p_rows, false)
	b.rows = p_rows.duplicate(true)
	b.objs = Array(b.graph.edges).duplicate()     # Array(typed) 共用底层，要复制一份
	return b


static func _build(p_nodes: int, p_rows: Array, roads_only: bool) -> MapGraph:
	var g := MapGraph.new()
	for i in range(1, p_nodes + 1):
		var n := MapNode.new()
		n.id = i
		g.add_node(n)
	for r in p_rows:
		if roads_only and String(r[3]) == "portal":
			continue
		var e := MapEdge.new()
		e.from_id = int(r[0])
		e.to_id = int(r[1])
		e.directed = bool(r[2])
		e.kind = StringName(String(r[3]))
		e.action_cost = int(r[4])
		g.add_edge(e)
	return g


## 宿主当下的样子：边对象序号表、版本、序列化、每点邻接、从 1 出发可达（宿主 spread）
func look(g: MapGraph = null) -> Dictionary:
	if g == null:
		g = graph
	var nb := {}
	for id in g.node_ids():
		nb[id] = Array(g.neighbors(id))
	var reach: Array = MapNavigator.distance_map(g, 1).keys()
	reach.sort()
	return {"order": Array(g.edges).map(func(e: MapEdge) -> int: return objs.find(e)), "version": g.version,
		"json": JSON.stringify(g.to_dict()), "nb": nb, "reach": reach, "count": g.edges.size()}


## 在同一张图上摘传送边跑一次只读回调；返回回调里看见的样子与前后
func validate() -> Dictionary:
	var before := look()
	var seen := {}
	var same := [false]
	MapGenerator.run_without_portals(graph, func() -> void:
		seen.merge(look())
		same[0] = true)
	var after := look()
	return {"before": before, "inside": seen, "after": after, "called": same[0]}


## 旁路：只含普通路的独立图
func side() -> Dictionary:
	return look(_build(n_nodes, rows, true))


## 下一步：从 a 到 b 的实际意图种类与费用
func next_move(a: int, b: int, g: MapGraph = null) -> Array:
	var it := MapNavigator.resolve_step(g if g != null else graph, a, b)
	return [String(it.kind), it.action_cost] if it != null else ["", -1]


## 独立账：路表行里普通路的邻接、从 1 可达；恢复后的预期次序 = 普通路原序 + 传送边原序
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	var nb := {}
	for i in range(1, n_nodes + 1):
		nb[i] = []
	var roads: Array = []
	var portals: Array = []
	for i in rows.size():
		var r: Array = rows[i]
		if String(r[3]) == "portal":
			portals.append(i)
			continue
		roads.append(i)
		var a := int(r[0])
		var z := int(r[1])
		if not nb[a].has(z):
			nb[a].append(z)
		if not bool(r[2]) and not nb[z].has(a):
			nb[z].append(a)
	for k in nb:
		nb[k].sort()
	var reach := {1: true}
	var queue := [1]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for z in nb[at]:
			if not reach.has(z):
				reach[z] = true
				queue.append(z)
	var rl: Array = reach.keys()
	rl.sort()
	return {"nb": nb, "reach": rl, "roads": roads, "restored": roads + portals, "portals": portals.size()}


## 第一处「内容等价却走法变了」：按点对逐个比较摘之前与之后的下一步（需先在副本上记下之前）
static func first_change(before: Dictionary, after: Dictionary) -> String:
	var keys: Array = before.keys()
	keys.sort()
	for k in keys:
		if before[k] != after.get(k):
			return "%s %s→%s" % [k, str(before[k]), str(after.get(k))]
	return ""


## 所有有路的点对的下一步走法
func moves() -> Dictionary:
	var out := {}
	for r in rows:
		for pair in [[int(r[0]), int(r[1])], [int(r[1]), int(r[0])]]:
			out["%d-%d" % pair] = next_move(pair[0], pair[1])
	return out

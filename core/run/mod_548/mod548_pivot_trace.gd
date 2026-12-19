## MOD-548：换乘窗口在成图中是否还能走通。
##
## 继承环图生成器，不改任何决定：
## - 记下每一对相邻路线、每一次安排的换乘是怎么落的（相邻直连 / 合流同点 / 出口弧代办 / 兜底弧 / 没落：缺槽位、同槽、两头都断），
##   以及两侧路线上的实际落点（直连两端、弧两头；没落的取两条路线在安排环上的点，没有就取路线尽头，记作「无标注」）；
## - 换道全部完成（[method _lay_pivots] 之后）拍一张边表，之后每一道工序（铺高危区、连候选边、隔离、补救、断边、去交叉、传送）
##   各拍一张，最终成图再拍一张。
## 判定由 [method reach] 做：同一对路线、按方向（i→j、j→i）分别在某一张边表上 BFS，只顺着能从这头走的路
## （[method MapEdge.passable_from]），分成：窗口内可达（只用两端都在安排环 ± 窗口里的路）/ 只能绕出窗口 / 只能借传送 / 不可达。
## 不改道路、不改元数据。
class_name Mod548PivotTrace
extends RingMapGenerator

## 每一对每一次：{pair: [i, j], k, ring, kind, a, b, arc: [id], edge_before}
var pivots: Array = []
## [{stage, edges: [{a, b, kind, directed}]}]，按工序顺序；第一张是 "pivot"
var stages: Array = []
## 窗口（本卡读配置，不重排）
var window := 1


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	pivots = []
	stages = []
	window = (cfg as RingMapConfig).pivot_window if cfg is RingMapConfig else 1
	return super.build(cfg, rng)


func _try_adjacent_pivots(r: int, active: Array[int], paths: Array) -> void:
	var before := _pivot_done.duplicate()
	var heads := {}
	var had := {}
	for i in paths.size():
		heads[i] = int((paths[i] as Array)[-1])
	for pair in RingSpec.route_pairs(paths.size()):
		var a := int(heads[int(pair[0])])
		var b := int(heads[int(pair[1])])
		had["%d:%d" % [a, b]] = _graph.edge_between(a, b) != null
	var links_before := (_graph.layout_meta["pivot_links"] as Array).size()
	super._try_adjacent_pivots(r, active, paths)
	var links := (_graph.layout_meta["pivot_links"] as Array).slice(links_before)
	for key in _pivot_done:
		if before.has(key):
			continue
		var parts := str(key).split(":")
		var i := int(parts[0])
		var j := int(parts[1])
		var k := int(parts[2])
		var row := {"pair": [i, j], "k": k, "ring": _pivot_rings[k], "at": r, "kind": "merge", "a": int(heads[i]),
			"b": int(heads[j]), "arc": [], "edge_before": false}
		for l in links:
			if int(l[2]) == i and int(l[3]) == j:
				row.kind = "link"
				row.edge_before = bool(had.get("%d:%d" % [int(heads[i]), int(heads[j])], false))
		pivots.append(row)


func _lay_exit_arc(i: int, r: int, paths: Array) -> void:
	var before := _pivot_done.duplicate()
	var arcs_before := (_graph.layout_meta["pivot_arcs"] as Array).size()
	super._lay_exit_arc(i, r, paths)
	var arcs := (_graph.layout_meta["pivot_arcs"] as Array).slice(arcs_before)
	if arcs.is_empty():
		return
	var ids: Array = arcs[0]["node_ids"]
	for pair in RingSpec.route_pairs(paths.size()):
		for k in _pivot_rings.size():
			var key := "%d:%d:%d" % [pair[0], pair[1], k]
			if before.has(key) or not _pivot_done.has(key):
				continue
			# 弧从路线 i 的尽头走到碰上的那条路线：按这一对的方向摆两头
			var a := int(ids[0]) if int(pair[0]) == i else int(ids[-1])
			var b := int(ids[-1]) if int(pair[0]) == i else int(ids[0])
			pivots.append({"pair": [int(pair[0]), int(pair[1])], "k": k, "ring": _pivot_rings[k], "at": r, "kind": "exit",
				"a": a, "b": b, "arc": ids.duplicate(), "edge_before": false})


func _lay_pivots() -> void:
	var todo: Array = []
	for pair in RingSpec.route_pairs(_graph.routes.size()):
		for k in _pivot_rings.size():
			if not _pivot_done.has("%d:%d:%d" % [pair[0], pair[1], k]):
				todo.append([int(pair[0]), int(pair[1]), k])
	var arcs_before := (_graph.layout_meta["pivot_arcs"] as Array).size()
	super._lay_pivots()
	var arcs := (_graph.layout_meta["pivot_arcs"] as Array).slice(arcs_before)
	var at := 0
	for t in todo:
		var r := _pivot_rings[int(t[2])]
		var sa := _route_slot_on_ring(_graph.routes[int(t[0])], r)
		var sb := _route_slot_on_ring(_graph.routes[int(t[1])], r)
		var row := {"pair": [t[0], t[1]], "k": t[2], "ring": r, "at": r, "kind": "", "a": -1, "b": -1, "arc": [], "edge_before": false}
		if sa < 0 or sb < 0:
			row.kind = "no_slot"
		elif sa == sb:
			row.kind = "same_cell"
		elif at < arcs.size() and int(arcs[at]["routes"][0]) == int(t[0]) and int(arcs[at]["routes"][1]) == int(t[1]):
			row.kind = "arc"
			row.arc = (arcs[at]["node_ids"] as Array).duplicate()
			row.a = int(row.arc[0])
			row.b = int(row.arc[-1])
			at += 1
		else:
			row.kind = "fell_through"
		if row.a < 0:
			row.a = _route_point(int(t[0]), r)
			row.b = _route_point(int(t[1]), r)
		pivots.append(row)
	_snap("pivot")


## 路线 i 在第 r 环上的第一个点；不到这一环就取路线尽头
func _route_point(i: int, r: int) -> int:
	var ids: Array = _graph.routes[i]["node_ids"]
	for id in ids:
		if int(_graph.get_node(int(id)).layout.get("ring", -1)) == r:
			return int(id)
	return int(ids[-1])


func _snap(name: String) -> void:
	var edges: Array = []
	for e in _graph.edges:
		edges.append({"a": e.from_id, "b": e.to_id, "kind": String(e.kind), "directed": e.directed})
	stages.append({"stage": name, "edges": edges})


func _lay_zones() -> void:
	super._lay_zones()
	_snap("zones")


func _link_zone_trees() -> void:
	super._link_zone_trees()
	_snap("zone_trees")


func _link_candidates() -> void:
	super._link_candidates()
	_snap("candidates")


func _isolate_zones() -> void:
	super._isolate_zones()
	_snap("isolate")


func _repair_inward() -> void:
	super._repair_inward()
	_snap("repair")


func _rescue_stranded() -> void:
	super._rescue_stranded()
	_snap("rescue")


func _reconnect_islands() -> void:
	super._reconnect_islands()
	_snap("islands")


func _break_tangentials() -> void:
	super._break_tangentials()
	_snap("break")


func _fix_crossings() -> void:
	super._fix_crossings()
	_snap("crossings")


func _add_portals() -> void:
	super._add_portals()
	_snap("final")


## 每个点在第几环（生成后读图）
static func rings_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = int(g.get_node(id).layout.get("ring", 0))
	return out


## 本卡自己的按方向 BFS：edges 是边表；use 决定哪些边可用（"window" / "roads" / "all"）。返回 {dist, path}，到不了 dist = -1
static func bfs(edges: Array, ring_of: Dictionary, a: int, b: int, use: String, lo: int, hi: int) -> Dictionary:
	var adj := {}
	for e in edges:
		var portal: bool = e.kind == "portal"
		if portal and use != "all":
			continue
		if use == "window":
			var ra := int(ring_of.get(int(e.a), -1))
			var rb := int(ring_of.get(int(e.b), -1))
			if ra < lo or ra > hi or rb < lo or rb > hi:
				continue
		(adj.get_or_add(int(e.a), []) as Array).append(int(e.b))
		if not e.directed:
			(adj.get_or_add(int(e.b), []) as Array).append(int(e.a))
	var prev := {a: a}
	var queue: Array = [a]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		if cur == b:
			break
		var next: Array = adj.get(cur, [])
		next.sort()
		for n in next:
			if not prev.has(n):
				prev[n] = cur
				queue.append(n)
	if not prev.has(b):
		return {"dist": -1, "path": []}
	var path: Array = [b]
	while path[0] != a:
		path.push_front(prev[path[0]])
	return {"dist": path.size() - 1, "path": path}


## 一个方向的判定：window / outside / portal / none，附步数与路径（窗口内的、全图不借传送的、借传送的）
static func reach(edges: Array, ring_of: Dictionary, a: int, b: int, ring: int, w: int) -> Dictionary:
	var lo := ring - w
	var hi := ring + w
	var inw := bfs(edges, ring_of, a, b, "window", lo, hi)
	var roads := bfs(edges, ring_of, a, b, "roads", lo, hi)
	var all := bfs(edges, ring_of, a, b, "all", lo, hi)
	var verdict := "none"
	if int(inw.dist) >= 0:
		verdict = "window"
	elif int(roads.dist) >= 0:
		verdict = "outside"
	elif int(all.dist) >= 0:
		verdict = "portal"
	return {"verdict": verdict, "window": inw, "roads": roads, "all": all}


## 弧上的边是不是都还在、窗口内最短路有没有用到弧上的边
static func arc_use(edges: Array, arc: Array, path: Array) -> Dictionary:
	if arc.size() < 2:
		return {"intact": false, "used": false}
	var have := {}
	for e in edges:
		have["%d:%d" % [mini(int(e.a), int(e.b)), maxi(int(e.a), int(e.b))]] = true
	var keys := {}
	var intact := true
	for n in range(1, arc.size()):
		var key := "%d:%d" % [mini(int(arc[n - 1]), int(arc[n])), maxi(int(arc[n - 1]), int(arc[n]))]
		keys[key] = true
		intact = intact and have.has(key)
	var used := false
	for n in range(1, path.size()):
		used = used or keys.has("%d:%d" % [mini(int(path[n - 1]), int(path[n])), maxi(int(path[n - 1]), int(path[n]))])
	return {"intact": intact, "used": used}


## 拿最终图核：沿判定出的路径一步步问 MapNavigator，每一步都得是一次合法移动
static func navigator_ok(g: MapGraph, path: Array) -> bool:
	for n in range(1, path.size()):
		if MapNavigator.resolve_step(g, int(path[n - 1]), int(path[n])) == null:
			return false
	return true

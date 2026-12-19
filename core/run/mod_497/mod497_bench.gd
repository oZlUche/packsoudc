## MOD-497：同一对节点间多条路。台架手搭一张小图（点 1..n，路按给的次序加入），沿 MapGraph.edge_between、MapNavigator.available_moves、
## edge_for_step、resolve_step 到 MapTravel.step_to 读宿主；每次走都用图与旅程的新副本（to_dict / from_dict），负重倍率固定为一、免费步关闭。
## 独立账只读自己写下的路表行 [from, to, directed, kind, cost]，按表次序筛出「从当前端可通行的第一条」，列目标表、边序号、意图种类、行动点与首次探索；
## 不调 passable_from / other / edge_for_step。
class_name Mod497Bench
extends RefCounted

var cfg: Dictionary
var graph: MapGraph = null
## 独立账：路表行（按加入次序）
var rows: Array = []
var n_nodes := 0


## p_rows：[[from, to, directed, kind, cost], ...]
static func make(p_nodes: int, p_rows: Array, raw: Variant = {}) -> Mod497Bench:
	var b := Mod497Bench.new()
	b.cfg = Mod497Keys.resolve(raw)
	b.n_nodes = p_nodes
	b.graph = MapGraph.new()
	for i in range(1, p_nodes + 1):
		var n := MapNode.new()
		n.id = i
		n.type = &"resource"
		b.graph.add_node(n)
	for r in p_rows:
		var e := MapEdge.new()
		e.from_id = int(r[0])
		e.to_id = int(r[1])
		e.directed = bool(r[2])
		e.kind = StringName(String(r[3]))
		e.action_cost = int(r[4])
		if b.graph.add_edge(e):
			b.rows.append(r.duplicate())
	return b


## 宿主只读：目标表、两点之间第一条（不论方向）与第一条能走的、解析出的意图
func host_view(at: int, to: int) -> Dictionary:
	var eb := graph.edge_between(at, to)
	var ef := MapNavigator.edge_for_step(graph, at, to)
	var it := MapNavigator.resolve_step(graph, at, to)
	return {"moves": Array(MapNavigator.available_moves(graph, at)),
		"between": graph.edges.find(eb) if eb != null else -1,
		"step_edge": graph.edges.find(ef) if ef != null else -1,
		"kind": String(it.kind) if it != null else "", "cost": it.action_cost if it != null else -1}


## 宿主实走：新副本，站在 at（之前到过 seen 里那些点），走到 to。返回位置、时钟、探索与首次到达
static func walk_copy(g: MapGraph, at: int, to: int, seen: Array = []) -> Dictionary:
	var gc := MapGraph.from_dict(g.to_dict())
	var t := MapTravel.new(gc)
	t.start_at(at)
	t.action_cost_mult = 1
	t.free_step_every = 0
	for s in seen:
		t.arrivals[int(s)] = true
		gc.get_node(int(s)).state = MapNode.State.VISITED
	var got := {"first": null, "refused": ""}
	t.moved.connect(func(_i: MoveIntent, f: bool) -> void: got["first"] = f)
	t.refused.connect(func(_i: MoveIntent, _w: String, c: StringName) -> void: got["refused"] = String(c))
	var ok := t.step_to(to)
	return {"ok": ok, "at": t.current_id, "clock": t.clock.total, "explore": t.exploration,
		"distance": t.distance, "first": got["first"], "refused": got["refused"], "kind": t.clock.last_reason()}


func walk(at: int, to: int, seen: Array = []) -> Dictionary:
	return walk_copy(graph, at, to, seen)


## 存读：图与旅程都过一遍 to_dict / from_dict，再从读回的那份走
func walk_reloaded(at: int, to: int) -> Dictionary:
	var t := MapTravel.new(graph)
	t.start_at(at)
	var g2 := MapGraph.from_dict(JSON.parse_string(JSON.stringify(graph.to_dict())))
	var t2 := MapTravel.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())), g2)
	var before := t2.clock.total
	var ok := t2.step_to(to)
	return {"ok": ok, "at": t2.current_id, "spent": t2.clock.total - before, "explore": t2.exploration,
		"same_edges": g2.edges.size() == graph.edges.size()}


## 独立账：只看路表行
func own(at: int, to: int, seen: Array = []) -> Dictionary:
	if not bool(cfg.on):
		return {}
	var moves: Array = []
	var linked := -1
	var first := -1
	for i in rows.size():
		var r: Array = rows[i]
		var a := int(r[0])
		var z := int(r[1])
		var far := z if a == at else (a if z == at else -1)
		if far < 0:
			continue
		var can := a == at or not bool(r[2])
		if can and not moves.has(far):
			moves.append(far)
		if far == to:
			if linked < 0:
				linked = i
			if can and first < 0:
				first = i
	moves.sort()
	var kind := ""
	var cost := -1
	if first >= 0:
		kind = "teleport" if String(rows[first][3]) == "portal" else "step"
		cost = int(rows[first][4])
	var fresh := first >= 0 and kind == "step" and not seen.has(to) and to != at
	return {"moves": moves, "between": linked, "step_edge": first, "kind": kind, "cost": cost,
		"ok": first >= 0 and cost >= 0, "explore": 1 if fresh else 0}

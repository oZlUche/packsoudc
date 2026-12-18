## MOD-314：地图最近目标与单向路距离，只读明细。
##
## 两种距离分开列：从脚下出发（原 distance_map / nearest_of_type / within_steps，沿 passable_from 能走的方向数边）与多源扩散
## （原 distances_to_type，从目标点往外沿 neighbors 扩——方向是「目标走到这个点」，单向路上不是玩家能走的方向）。
## 本服务另按玩家能走的方向算「从这个点走到最近目标」（反着顺 passable 的前驱扩），逐点标出两者不同、或原值有数但玩家走不到的点；
## 另给行动点（action_cost 累加的最小值，传送 / 多费边就和步数不同）。目标可按节点原始类型，或按已改型（content.resolved_type）。
## 只读：不改图，不新增寻路入口；界面说「还有几步」应取从脚下出发的步数。
class_name Mod314Dist
extends RefCounted

const K := preload("res://core/run/mod_314/mod314_keys.gd")
const FAR := 1 << 30


## 节点的类型：原始（type）或已改型（content.resolved_type，没有就原始）
static func type_of(graph: MapGraph, id: int, resolved: bool) -> String:
	var n := graph.get_node(id)
	if resolved and String(n.content.get("resolved_type", "")) != "":
		return String(n.content["resolved_type"])
	return String(n.type)


## 一个点的每条路：[{other, edge_kind, directed, portal, cost, out, in}]
static func edges_at(graph: MapGraph, id: int) -> Array:
	var out: Array = []
	for e in graph.edges_of(id):
		var o := e.other(id)
		out.append({"other": o, "kind": String(e.kind), "directed": e.directed, "portal": e.is_portal(), "cost": e.action_cost,
			"out": e.passable_from(id), "in": e.passable_from(o)})
	return out


## 从 from 出发的行动点（最小 action_cost 和；到不了不在结果里）
static func cost_map(graph: MapGraph, from: int) -> Dictionary:
	var best := {from: 0}
	var open: Array[int] = [from]
	while not open.is_empty():
		var at := 0
		for i in open.size():
			if int(best[open[i]]) < int(best[open[at]]):
				at = i
		var cur: int = open[at]
		open.remove_at(at)
		for e in graph.edges_of(cur):
			if not e.passable_from(cur):
				continue
			var o := e.other(cur)
			var c := int(best[cur]) + maxi(0, e.action_cost)
			if not best.has(o) or c < int(best[o]):
				best[o] = c
				if not open.has(o):
					open.append(o)
	return best


## 从脚下出发：{on, why, rows: [{id, type, resolved, steps, cost, within}], same}
static func forward(graph: MapGraph, from: int, limit: int = -1, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if graph == null or not graph.has_node(from):
		return {"on": true, "why": "no_node"}
	var dist := MapNavigator.distance_map(graph, from)
	var cost := cost_map(graph, from)
	var within := MapNavigator.within_steps(graph, from, limit) if limit >= 0 else {}
	var rows: Array = []
	for id in graph.node_ids():
		var w: Variant = null
		if limit >= 0:
			w = within.has(id)
		rows.append({"id": id, "type": type_of(graph, id, false), "resolved": type_of(graph, id, true),
			"steps": int(dist.get(id, -1)), "cost": int(cost.get(id, -1)), "within": w})
	return {"on": true, "why": "ok", "from": from, "rows": rows, "moves": Array(MapNavigator.available_moves(graph, from)), "edges": edges_at(graph, from)}


## 最近的某类目标（从脚下出发）：{id, steps, ties, real}；resolved 真时按已改型，原入口只认原始类型
static func nearest(graph: MapGraph, from: int, type: String, resolved: bool = false, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var dist := MapNavigator.distance_map(graph, from)
	var best := -1
	var steps := -1
	var ties: Array = []
	for id in graph.node_ids():
		if type_of(graph, id, resolved) != type or not dist.has(id):
			continue
		var d := int(dist[id])
		if best < 0 or d < steps:
			best = id
			steps = d
			ties = [id]
		elif d == steps:
			ties.append(id)
	var real := MapNavigator.nearest_of_type(graph, from, StringName(type))
	return {"on": true, "why": "ok" if best >= 0 else "none", "id": best, "steps": steps, "ties": ties, "resolved": resolved,
		"real": real, "same": not resolved and real == {"id": best, "steps": steps}}


## 每个点离最近目标：原多源扩散值（目标 → 点）与玩家能走的值（点 → 目标）。
## {on, why, rows: [{id, original, player, differs, false_reach}], targets}
static func to_type(graph: MapGraph, type: String, resolved: bool = false, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var targets: Array[int] = []
	for id in graph.node_ids():
		if type_of(graph, id, resolved) == type:
			targets.append(id)
	var original := MapNavigator.distances_to_type(graph, StringName(type))
	# 玩家方向：从目标沿「谁能一步走到我」往回扩
	var pred := {}
	for e in graph.edges:
		for end in [e.from_id, e.to_id]:
			var o := e.other(end)
			if e.passable_from(end):
				(pred.get_or_add(o, []) as Array).append(end)
	var player := {}
	var queue: Array[int] = []
	for t in targets:
		player[t] = 0
		queue.append(t)
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for p in pred.get(cur, []):
			if not player.has(p):
				player[p] = int(player[cur]) + 1
				queue.append(p)
	var rows: Array = []
	for id in graph.node_ids():
		var a := int(original.get(id, -1))
		var b := int(player.get(id, -1))
		rows.append({"id": id, "original": a, "player": b, "differs": a != b, "false_reach": a >= 0 and b < 0})
	return {"on": true, "why": "ok" if not targets.is_empty() else "none", "targets": Array(targets), "resolved": resolved, "rows": rows,
		"original_matches_type": not resolved}

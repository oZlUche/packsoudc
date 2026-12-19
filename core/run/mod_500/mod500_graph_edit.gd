## MOD-500：删点重连后 MapGraph 的邻接索引、区域、出入口与路线引用对照。只在一张独立的小图上改，不碰正式地图。
##
## 独立做法：自己记一份边表（键、两端、单向）、区域表、出生点与终点，按每一步操作自己改；每步之后读
## edges_of / neighbors / entry_ids / goal_ids / zones，与自己的表逐点比，跟踪 version，核没碰到的点前后不变，
## 并单列路线里指向已删点或被复用编号的引用（只列，不修路）。
class_name Mod500GraphEdit
extends RefCounted


class Own:
	extends RefCounted
	## 键 → {from, to, directed}
	var edges: Dictionary = {}
	## 键的加入次序（与 MapGraph.edges 同序）
	var order: Array = []
	var nodes: Dictionary = {}
	var entries: Array = []
	var goals: Array = []
	## zid → {members, gates}
	var zones: Dictionary = {}
	var next_key := 0
	## MapEdge → 键
	var key_of: Dictionary = {}
	## 删过的点（路线引用用）
	var removed: Array = []
	## 删过又加回来的编号
	var reused: Array = []

	func incident(id: int) -> Array:
		var out: Array = []
		for k in order:
			var e: Dictionary = edges[k]
			if e.from == id or e.to == id:
				out.append(k)
		out.sort()
		return out

	func neighbors(id: int) -> Array:
		var out: Array = []
		for k in order:
			var e: Dictionary = edges[k]
			var o := -1
			if e.from == id:
				o = e.to
			elif e.to == id and not e.directed:
				o = e.from
			if o >= 0 and not out.has(o):
				out.append(o)
		out.sort()
		return out


static func _node(id: int, type: StringName) -> MapNode:
	var n := MapNode.new()
	n.id = id
	n.type = type
	n.content_seed = 5000 + id
	return n


## 1 出生 — 2 — 3（出生点兼区 1 的门）— 4 — 6（终点，区 2 唯一成员兼门）；2→5 单向且另有一条 2—5 双向（平行边）；5 — 6
static func build() -> Array:
	var g := MapGraph.new()
	var own := Own.new()
	for pair in [[1, &"spawn"], [2, &"battle"], [3, &"spawn"], [4, &"elite"], [5, &"search"], [6, &"core"]]:
		g.add_node(_node(pair[0], pair[1]))
		own.nodes[pair[0]] = String(pair[1])
	for e in [[1, 2, false], [2, 3, false], [3, 4, false], [2, 5, true], [2, 5, false], [4, 6, false], [5, 6, false]]:
		add_edge(g, own, e[0], e[1], e[2])
	g.entry_ids = [1, 3] as Array[int]
	g.goal_ids = [6] as Array[int]
	g.zones = {1: {"node_ids": [3, 4], "gate_ids": [3]}, 2: {"node_ids": [6], "gate_ids": [6]}}
	g.routes = [{"entry_id": 1, "node_ids": [1, 2, 3, 4, 6], "ends_at": 6}, {"entry_id": 3, "node_ids": [3, 4, 6], "ends_at": 6}] as Array[Dictionary]
	own.entries = [1, 3]
	own.goals = [6]
	own.zones = {1: {"members": [3, 4], "gates": [3]}, 2: {"members": [6], "gates": [6]}}
	return [g, own]


static func add_edge(g: MapGraph, own: Own, a: int, b: int, directed: bool) -> bool:
	var e := MapEdge.new()
	e.from_id = a
	e.to_id = b
	e.directed = directed
	var ok := g.add_edge(e)
	if a != b and own.nodes.has(a) and own.nodes.has(b):
		var k := own.next_key
		own.next_key += 1
		own.edges[k] = {"from": a, "to": b, "directed": directed}
		own.order.append(k)
		own.key_of[e] = k
	return ok


static func own_remove_edge(own: Own, e: MapEdge) -> bool:
	if not own.key_of.has(e):
		return false
	var k: int = own.key_of[e]
	if not own.edges.has(k):
		return false
	own.edges.erase(k)
	own.order.erase(k)
	return true


static func own_remove_node(own: Own, id: int) -> bool:
	if not own.nodes.has(id):
		return false
	for k in own.incident(id):
		own.edges.erase(k)
		own.order.erase(k)
	own.nodes.erase(id)
	own.entries.erase(id)
	own.goals.erase(id)
	for zid in own.zones.keys():
		var z: Dictionary = own.zones[zid]
		z.members = (z.members as Array).filter(func(m: int) -> bool: return m != id)
		z.gates = (z.gates as Array).filter(func(m: int) -> bool: return m != id)
		if (z.members as Array).is_empty():
			own.zones.erase(zid)
	own.removed.append(id)
	return true


## 每个点：关联边（换成自己的键）、可走邻居
static func view(g: MapGraph, own: Own) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		var keys: Array = g.edges_of(id).map(func(e: MapEdge) -> int: return int(own.key_of.get(e, -1)))
		keys.sort()
		out[id] = {"incident": keys, "neighbors": Array(g.neighbors(id)), "node": g.get_node(id).to_dict()}
	return out


static func zones_of(g: MapGraph) -> Dictionary:
	var out := {}
	for zid in g.zones:
		var z: Dictionary = g.zones[zid]
		out[int(zid)] = {"members": Array(z.get("node_ids", [])).map(func(v) -> int: return int(v)),
			"gates": Array(z.get("gate_ids", [])).map(func(v) -> int: return int(v))}
	return out


## 路线引用：指向已不存在的点 / 指向被删后又复用的编号
static func route_refs(g: MapGraph, own: Own) -> Dictionary:
	var missing: Array = []
	var repointed: Array = []
	for i in g.routes.size():
		var r: Dictionary = g.routes[i]
		var ids: Array = [r.get("entry_id", -1), r.get("ends_at", -1)]
		ids.append_array(r.get("node_ids", []))
		for raw in ids:
			var id := int(raw)
			var at := "%d:%d" % [i, id]
			if not g.has_node(id) and not missing.has(at):
				missing.append(at)
			elif own.reused.has(id) and not repointed.has(at):
				repointed.append(at)
	return {"missing": missing, "repointed": repointed}


## 一步之后的核对
static func check(g: MapGraph, own: Own, before: Dictionary, touched: Array) -> Dictionary:
	var now := view(g, own)
	var bad: Array = []
	if Array(g.node_ids()) != _sorted(own.nodes.keys()):
		bad.append("nodes")
	for id in now:
		if now[id].incident != own.incident(id):
			bad.append("incident:%d" % id)
		if now[id].neighbors != own.neighbors(id):
			bad.append("neighbors:%d" % id)
	if Array(g.entry_ids) != own.entries:
		bad.append("entries")
	if Array(g.goal_ids) != own.goals:
		bad.append("goals")
	if zones_of(g) != _own_zones(own):
		bad.append("zones")
	var untouched_same := true
	for id in now:
		if touched.has(id) or not before.has(id):
			continue
		if JSON.stringify(now[id]) != JSON.stringify(before[id]):
			untouched_same = false
	return {"bad": bad, "untouched_same": untouched_same, "view": now}


static func _own_zones(own: Own) -> Dictionary:
	var out := {}
	for zid in own.zones:
		out[int(zid)] = {"members": own.zones[zid].members.duplicate(), "gates": own.zones[zid].gates.duplicate()}
	return out


static func _sorted(a: Array) -> Array:
	var out: Array = a.map(func(v) -> int: return int(v))
	out.sort()
	return out


## 卡要的步骤，按次序在同一张图上做；每步一行
static func steps() -> Array:
	var made := build()
	var g: MapGraph = made[0]
	var own: Own = made[1]
	var rows: Array = []
	var before := view(g, own)
	rows.append(_row("读索引", true, true, g.version, g.version, check(g, own, before, []), g, own))
	var plan := [
		["拒绝自环 2—2", "edge", [2, 2]],
		["拒绝缺端点 2—99", "edge", [2, 99]],
		["删平行边里双向那条 2—5", "drop_edge", [2, 5, false]],
		["再删同一条边", "drop_again", []],
		["删出生点兼门点 3", "drop_node", [3]],
		["删区 2 唯一成员兼终点 6", "drop_node", [6]],
		["重复删除 6", "drop_node", [6]],
		["删区 1 剩下的 4（删空最后一区）", "drop_node", [4]],
		["复用编号加点并接回 2", "reuse", []],
	]
	var last_edge: MapEdge = null
	for p in plan:
		before = view(g, own)
		var v0 := g.version
		var ok := false
		var want := false
		var touched: Array = []
		match p[1]:
			"edge":
				ok = add_edge(g, own, p[2][0], p[2][1], false)
				want = false
			"drop_edge":
				for e in g.edges_of(p[2][0]):
					if e.other(p[2][0]) == p[2][1] and e.directed == p[2][2]:
						last_edge = e
						break
				want = own_remove_edge(own, last_edge)
				g.remove_edge(last_edge)
				ok = want
				touched = [p[2][0], p[2][1]]
			"drop_again":
				want = own_remove_edge(own, last_edge)
				g.remove_edge(last_edge)
				ok = want
			"drop_node":
				var id: int = p[2][0]
				touched = [id] + own.neighbors(id) + _sources(own, id)
				want = own_remove_node(own, id)
				ok = g.remove_node(id)
			"reuse":
				var id := g.next_free_id()
				var lowest := 1
				while own.nodes.has(lowest):
					lowest += 1
				want = id == lowest
				g.add_node(_node(id, &"rest"))
				own.nodes[id] = "rest"
				if own.removed.has(id):
					own.reused.append(id)
				add_edge(g, own, 2, id, false)
				ok = want
				touched = [2, id]
		rows.append(_row(p[0], ok, want, v0, g.version, check(g, own, before, touched), g, own))
	before = view(g, own)
	var saved_v := g.version
	var back := MapGraph.from_dict(_json(g.to_dict()))
	_rekey(back, g, own)
	var r := _row("存读重建", true, true, saved_v, back.version, check(back, own, before, []), back, own)
	r["same_bytes"] = JSON.stringify(back.to_dict()) == JSON.stringify(g.to_dict())
	rows.append(r)
	return rows


static func _sources(own: Own, id: int) -> Array:
	var out: Array = []
	for k in own.order:
		var e: Dictionary = own.edges[k]
		if e.to == id and e.directed:
			out.append(e.from)
	return out


static func _json(d: Dictionary) -> Dictionary:
	var j := JSON.new()
	j.parse(JSON.stringify(d))
	return j.data


## 读回来的边是新对象：按加入次序把自己的键接上
static func _rekey(back: MapGraph, _g: MapGraph, own: Own) -> void:
	for i in back.edges.size():
		if i < own.order.size():
			own.key_of[back.edges[i]] = own.order[i]


static func _row(label: String, ok: bool, want: bool, v0: int, v1: int, c: Dictionary, g: MapGraph, own: Own) -> Dictionary:
	var refs := route_refs(g, own)
	return {"label": label, "ok": ok, "want": want, "v0": v0, "v1": v1, "bad": c.bad, "untouched_same": c.untouched_same,
		"entries": Array(g.entry_ids).duplicate(), "goals": Array(g.goal_ids).duplicate(), "zones": zones_of(g), "missing": refs.missing, "repointed": refs.repointed,
		"edges": g.edges.size(), "match": ok == want and c.bad.is_empty() and c.untouched_same}


## 区域成员里重复写了同一个点：删点只删掉一次，区里留下指向已删点的成员
static func dup_member() -> Dictionary:
	var g := MapGraph.new()
	for id in [1, 2]:
		g.add_node(_node(id, &"battle"))
	g.connect_nodes(1, 2)
	g.zones = {7: {"node_ids": [2, 2], "gate_ids": [2, 2]}}
	g.remove_node(2)
	var z: Dictionary = g.zones.get(7, {})
	return {"zone_kept": g.zones.has(7), "members": z.get("node_ids", []), "gates": z.get("gate_ids", [])}

## MOD-327：格阵断边与逐点到终点的可达性（只读明细）。edges 列每条路的种类（跨层 / 横向）、方向、层与列差；
## thin 在连边之后那张图的副本上用同一随机流位置照 LatticeMapGenerator._thin 逐边复演：保边原因（首末层横边、挨着直行层的横边、
## 掷骰留下、守住上下各一条）或断掉；reach 把原 _reaches_goal 的集合与逐点独立正向遍历比，另给不看方向的连通；
## cut 在副本上故意断路后跑原校验，列走不到终点的点与失败项，原图哈希不变。止于道路，不改类型配额与生成。
class_name Mod327Roads
extends RefCounted

const K := preload("res://core/run/mod_327/mod327_keys.gd")


static func _row(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("row", -1))


static func _col(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("col", 0))


static func pair(a: int, b: int) -> String:
	return "%d-%d" % [mini(a, b), maxi(a, b)]


static func edges(g: MapGraph) -> Array:
	var out: Array = []
	for e in g.edges:
		var me := e as MapEdge
		var ra := _row(g, me.from_id)
		var rb := _row(g, me.to_id)
		out.append({"pair": pair(me.from_id, me.to_id), "a": me.from_id, "b": me.to_id, "kind": String(me.kind), "directed": me.directed,
			"rows": [ra, rb], "dc": absi(_col(g, me.from_id) - _col(g, me.to_id)), "lateral": ra == rb, "portal": me.is_portal()})
	return out


static func _count_dir(g: MapGraph, id: int, dir: int) -> int:
	var r := _row(g, id)
	var n := 0
	for e in g.edges_of(id):
		if _row(g, e.other(id)) == r + dir:
			n += 1
	return n


## {on, why, rows: [{pair, lateral, rows, roll, why}], broken, kept, tally, graph, rng_after}
static func thin(linked: Dictionary, rng_state: int, shape: LatticeShape, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if shape == null:
		return {"on": true, "why": "no_shape"}
	var g := MapGraph.from_dict(linked)
	var rng := RandomNumberGenerator.new()
	rng.state = rng_state
	var last := shape.row_count() - 1
	var rows: Array = []
	var broken: Array = []
	for raw_e in MapRng.shuffled(g.edges, rng):
		var e := raw_e as MapEdge
		var ra := _row(g, e.from_id)
		var rb := _row(g, e.to_id)
		var row := {"pair": pair(e.from_id, e.to_id), "lateral": ra == rb, "rows": [ra, rb], "roll": null, "why": ""}
		if ra == rb:
			if ra == 0 or ra == last:
				row["why"] = "first_last_row"
			elif shape.is_straight(ra - 1) or shape.is_straight(ra + 1):
				row["why"] = "next_to_straight"
			else:
				var x := rng.randf()
				row["roll"] = x
				if x >= shape.lateral_break_chance:
					row["why"] = "roll_kept"
				else:
					row["why"] = "broken"
					g.remove_edge(e)
					broken.append(row["pair"])
			rows.append(row)
			continue
		var y := rng.randf()
		row["roll"] = y
		if y >= shape.forward_break_chance:
			row["why"] = "roll_kept"
		else:
			var lower := e.from_id if ra < rb else e.to_id
			var upper := e.to_id if ra < rb else e.from_id
			var up := _count_dir(g, lower, 1)
			var down := _count_dir(g, upper, -1)
			row["up_of_lower"] = up
			row["down_of_upper"] = down
			if up > 1 and down > 1:
				row["why"] = "broken"
				g.remove_edge(e)
				broken.append(row["pair"])
			else:
				row["why"] = "guard_lower" if up <= 1 else "guard_upper"
		rows.append(row)
	var tally := {}
	for r in rows:
		var key := ("lateral:" if r["lateral"] else "forward:") + String(r["why"])
		tally[key] = int(tally.get(key, 0)) + 1
	broken.sort()
	return {"on": true, "why": "ok", "rows": rows, "broken": broken, "tally": tally, "graph": g, "rng_after": rng.state,
		"forward_chance": shape.forward_break_chance, "lateral_chance": shape.lateral_break_chance}


## 从 [param from] 顺着可走方向独立往前找，碰到终点就算到得了
static func _forward(g: MapGraph, from: int, goals: Dictionary, directed: bool) -> bool:
	var seen := {from: true}
	var queue: Array[int] = [from]
	var head := 0
	while head < queue.size():
		var id := queue[head]
		head += 1
		if goals.has(id):
			return true
		for e in g.edges_of(id):
			if directed and not e.passable_from(id):
				continue
			var o := e.other(id)
			if not seen.has(o):
				seen[o] = true
				queue.append(o)
	return false


## {rows: [{id, row, original, forward, undirected, same}], stuck, one_way_only, same}
static func reach(g: MapGraph) -> Dictionary:
	var orig := LatticeMapGenerator._reaches_goal(g)
	var goals := {}
	for id in g.goal_ids:
		goals[int(id)] = true
	var rows: Array = []
	var stuck: Array = []
	var one_way_only: Array = []
	var same := true
	for id in g.node_ids():
		var f := _forward(g, id, goals, true)
		var u := _forward(g, id, goals, false)
		var o := orig.has(id)
		same = same and o == f
		if not f:
			stuck.append(id)
			if u:
				one_way_only.append(id)
		rows.append({"id": id, "row": _row(g, id), "original": o, "forward": f, "undirected": u, "same": o == f})
	return {"rows": rows, "stuck": stuck, "one_way_only": one_way_only, "same": same}


static func digest(g: MapGraph) -> int:
	return hash(JSON.stringify(g.to_dict()))


## 副本上断掉 [param pairs] 这几条路，跑 [param gen] 的原校验；原图不动
static func cut(g: MapGraph, gen: MapGenerator, pairs: Array) -> Dictionary:
	var before := digest(g)
	var copy := MapGraph.from_dict(g.to_dict())
	var gone: Array = []
	for e in copy.edges.duplicate():
		var p := pair((e as MapEdge).from_id, (e as MapEdge).to_id)
		if pairs.has(p):
			copy.remove_edge(e)
			gone.append(p)
	var v := MapValidation.new()
	gen.validate(copy, v)
	var rc := reach(copy)
	return {"gone": gone, "ok": v.ok(), "tally": v.tally(), "stuck": rc["stuck"], "one_way_only": rc["one_way_only"], "same": rc["same"],
		"original_kept": digest(g) == before, "copy": copy}

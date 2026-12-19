## MOD-506：生成图公共校验（MapGenerator.validate_common / reachable_from / MapValidation）对照。
## 只核公共图约束，不做逐入口过关判定与生成重试；样本图只在内存里造。
##
## 独立做法：直接读原始点表、边表（graph.edges，含直接注入的）、出生点与终点，自己按方向从有效出生点取可达并集，
## 自己列出应失败的规则、条数与漏点样例，与 validate_common 的诊断逐条比；另比 reachable_from 的可达集合。
class_name Mod506CommonCheck
extends RefCounted


static func node(id: int, type: StringName) -> MapNode:
	var n := MapNode.new()
	n.id = id
	n.type = type
	return n


## 按构造接口建图：add_node / add_edge 会拦的就拦下，记下被拦的
static func built(types: Dictionary, edges: Array, entries: Array, goals: Array) -> Dictionary:
	var g := MapGraph.new()
	var keys: Array = types.keys()
	keys.sort()
	for id in keys:
		g.add_node(node(id, types[id]))
	var refused: Array = []
	for e in edges:
		var me := MapEdge.new()
		me.from_id = e[0]
		me.to_id = e[1]
		me.directed = e.size() > 2 and bool(e[2])
		if not g.add_edge(me):
			refused.append("%d-%d" % [e[0], e[1]])
	g.entry_ids.assign(entries)
	g.goal_ids.assign(goals)
	return {"graph": g, "refused": refused}


## 绕过构造接口直接往 edges 里塞（构造时会被拦的那几种）
static func inject(g: MapGraph, a: int, b: int, directed: bool = false) -> void:
	var e := MapEdge.new()
	e.from_id = a
	e.to_id = b
	e.directed = directed
	g.edges.append(e)
	g._index_valid = false


## 自己从原始表算可达：只从存在的出生点出发，单向边只顺着走；端点不存在的边不走
static func own_reach(g: MapGraph) -> Array:
	var ids := {}
	for id in g.nodes:
		ids[int(id)] = true
	var seen := {}
	var queue: Array = []
	for id in g.entry_ids:
		if ids.has(id) and not seen.has(id):
			seen[id] = true
			queue.append(id)
	var head := 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		for e in g.edges:
			var to := -1
			if e.from_id == at:
				to = e.to_id
			elif e.to_id == at and not e.directed:
				to = e.from_id
			if to >= 0 and ids.has(to) and not seen.has(to):
				seen[to] = true
				queue.append(to)
	var out: Array = seen.keys()
	out.sort()
	return out


## 自己列应失败的规则：[[规则, 细节], …]，按 validate_common 的检查次序
static func own_failures(g: MapGraph) -> Array:
	if g == null:
		return [["build", ""]]
	var ids: Array = g.nodes.keys().map(func(v) -> int: return int(v))
	ids.sort()
	if ids.is_empty():
		return [["nodes", ""]]
	var out: Array = []
	for e in g.edges:
		if not ids.has(e.from_id) or not ids.has(e.to_id):
			out.append(["edge_ends", "%d-%d" % [e.from_id, e.to_id]])
	for id in ids:
		if (g.nodes[id] as MapNode).type == &"":
			out.append(["typed", str(id)])
	if g.entry_ids.is_empty():
		out.append(["entries", "none"])
	for id in g.entry_ids:
		if not ids.has(id):
			out.append(["entries", str(id)])
	if g.goal_ids.is_empty():
		out.append(["goals", "none"])
	for id in g.goal_ids:
		if not ids.has(id):
			out.append(["goals", str(id)])
	for id in ids:
		var touches := false
		for e in g.edges:
			if e.from_id == id or e.to_id == id:
				touches = true
				break
		if not touches:
			out.append(["isolated", str(id)])
	if g.entry_ids.is_empty():
		return out
	var seen := own_reach(g)
	var missed: Array = ids.filter(func(id: int) -> bool: return not seen.has(id))
	if not missed.is_empty():
		out.append(["reachable", "%d:%s" % [missed.size(), str(missed.slice(0, mini(5, missed.size())))]])
	for id in g.goal_ids:
		if ids.has(id) and not seen.has(id):
			out.append(["goal_reachable", str(id)])
	return out


static func _tally(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		out[r[0]] = int(out.get(r[0], 0)) + 1
	return out


static func _rules(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		if not out.has(r[0]):
			out.append(r[0])
	return out


## 一行：真实诊断与独立结果
static func row(label: String, g: MapGraph, refused: Array = []) -> Dictionary:
	var v := MapValidation.new()
	MapGenerator.validate_common(g, v)
	var own := own_failures(g)
	var got_rules: Array = Array(v.rules()).map(func(r: StringName) -> String: return String(r))
	var got_tally := {}
	var tally := v.tally()
	for k in tally:
		got_tally[String(k)] = tally[k]
	var reach_same := true
	var reach: Array = []
	var ghosts: Array = []
	if g != null and not g.nodes.is_empty():
		var entries: Array[int] = []
		entries.assign(g.entry_ids)
		var raw: Array = MapGenerator.reachable_from(g, entries).keys().map(func(v2) -> int: return int(v2))
		ghosts = raw.filter(func(id: int) -> bool: return not g.has_node(id))
		reach = raw.filter(func(id: int) -> bool: return g.has_node(id))
		reach.sort()
		reach_same = reach == own_reach(g)
	var sample := ""
	for f in v.failures:
		if String(f.rule) == "reachable":
			sample = String(f.message)
	var own_sample := ""
	for r in own:
		if r[0] == "reachable":
			own_sample = r[1]
	var sample_ok := own_sample == "" or sample.contains(own_sample.get_slice(":", 1)) and sample.begins_with(own_sample.get_slice(":", 0) + " ")
	var out := {"label": label, "ok": v.ok(), "rules": got_rules, "tally": got_tally, "own_rules": _rules(own), "own_tally": _tally(own),
		"own": own, "reach": reach, "ghosts": ghosts, "reach_same": reach_same, "refused": refused, "messages": v.failures.map(func(f: Dictionary) -> String: return String(f.message)),
		"sample": sample}
	out["match"] = got_rules == out.own_rules and got_tally == out.own_tally and reach_same and sample_ok
	return out


## 卡要的样本
static func samples() -> Array:
	var B := &"battle"
	var out: Array = []
	out.append(row("null 图", null))
	out.append(row("空图", MapGraph.new()))
	var line := {1: &"spawn", 2: B, 3: B, 4: &"core"}
	var ok := built(line, [[1, 2], [2, 3], [3, 4]], [1], [4])
	out.append(row("合法直线", ok.graph))
	var dead := built({1: &"spawn", 2: B, 3: B, 4: &"core", 5: B}, [[1, 2], [2, 3], [3, 4], [2, 5]], [1], [4])
	out.append(row("合法死路（5 只连 2）", dead.graph))
	var dang := built(line, [[1, 2], [2, 3], [3, 4], [3, 9], [2, 2]], [1], [4])
	out.append(row("构造时被拦：悬空边 3-9 与自环 2-2", dang.graph, dang.refused))
	var inj := built(line, [[1, 2], [2, 3], [3, 4]], [1], [4])
	inject(inj.graph, 3, 9)
	inject(inj.graph, 2, 2)
	out.append(row("直接注入：悬空边 3-9 与自环 2-2", inj.graph))
	var untyped := built({1: &"spawn", 2: &"", 3: &"", 4: &"core"}, [[1, 2], [2, 3], [3, 4]], [1], [4])
	out.append(row("无类型 2、3", untyped.graph))
	var dup := built(line, [[1, 2], [2, 3], [3, 4]], [1, 1, 7], [4])
	out.append(row("重复入口 1、失效入口 7", dup.graph))
	var bad_only := built(line, [[1, 2], [2, 3], [3, 4]], [7], [4])
	out.append(row("只有失效入口 7", bad_only.graph))
	var no_entry := built(line, [[1, 2], [2, 3], [3, 4]], [], [4])
	out.append(row("没有出生点（提前返回）", no_entry.graph))
	var no_goal := built(line, [[1, 2], [2, 3], [3, 4]], [1], [])
	out.append(row("漏终点", no_goal.graph))
	var bad_goal := built(line, [[1, 2], [2, 3], [3, 4]], [1], [8])
	out.append(row("终点 8 不在图上", bad_goal.graph))
	var lonely := built({1: &"spawn", 2: B, 3: &"core", 4: B}, [[1, 2], [2, 3]], [1], [3])
	out.append(row("孤点 4", lonely.graph))
	var halves := built({1: &"spawn", 2: B, 3: B, 4: &"spawn", 5: B, 6: &"core"}, [[1, 2], [2, 3], [4, 5], [5, 6]], [1, 4], [6])
	out.append(row("两个入口各达半图", halves.graph))
	var one_half := built({1: &"spawn", 2: B, 3: B, 4: &"spawn", 5: B, 6: &"core"}, [[1, 2], [2, 3], [4, 5], [5, 6]], [1], [6])
	out.append(row("只留一个入口：另半图到不了", one_half.graph))
	var reverse := built({1: &"spawn", 2: B, 3: B, 4: &"core"}, [[1, 2], [3, 2, true], [3, 4]], [1], [4])
	out.append(row("反向单行 3→2", reverse.graph))
	var many: Dictionary = {1: &"spawn"}
	for id in range(2, 10):
		many[id] = B
	many[10] = &"core"
	var big := built(many, [[1, 2]], [1], [10])
	out.append(row("漏 8 个点（样例只列前 5）", big.graph))
	return out

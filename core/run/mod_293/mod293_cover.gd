## MOD-293：格阵各层配额和补给点覆盖，只读明细。
##
## 规则只从图上读（layout_meta.type_rules，即 LatticeTypeRules.to_meta 写进去的那份），不按当前生成参数重判旧图。
## 在图的副本上摘掉传送边（同 LatticeMapGenerator.validate 的 run_without_portals），按原 LatticeTypeRules.validate
## 的次序逐条列出：每层配额（超配 / 缺配与实际节点）、步数覆盖（超出的节点、到不了的节点、恰在上限的节点、高危层免查的节点）、
## 高危层禁放、出生点 / 终点类型、禁止相邻的边、中途撤离点的层与间距。
## 另在同一副本上跑原 validate，给出它的失败序列，和本服务的序列逐条对照。不补点、不改边、不重抽；原图不动。
class_name Mod293Cover
extends RefCounted

const K := preload("res://core/run/mod_293/mod293_keys.gd")
const FAR := 1 << 20


## 副本：存一份读回，再摘掉传送边
static func copy_of(graph: MapGraph) -> MapGraph:
	var c := MapGraph.from_dict(graph.to_dict())
	for e in c.edges.duplicate():
		if (e as MapEdge).is_portal():
			c.remove_edge(e)
	return c


static func _rows(g: MapGraph) -> Dictionary:
	var by_row := {}
	for id in g.node_ids():
		var r := int(g.get_node(id).layout.get("row", -1))
		(by_row.get_or_add(r, [] as Array[int]) as Array[int]).append(id)
	return by_row


## 明细：{on, why, rules, items: [{rule, ...}], order: [rule...], real: [rule...], same, tally}
static func report(graph: MapGraph, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if graph == null:
		return {"on": true, "why": "no_graph"}
	var g := copy_of(graph)
	var rules: Dictionary = g.layout_meta.get("type_rules", {})
	var real := MapValidation.new()
	LatticeTypeRules.validate(g, real)
	var real_order: Array = []
	for f in real.failures:
		real_order.append(String(f["rule"]))
	if rules.is_empty():
		return {"on": true, "why": "no_rules", "items": [], "order": [], "real": real_order, "same": real_order.is_empty(), "coverage": []}
	var items: Array = []
	var by_row := _rows(g)

	# 每层配额
	var quota: Dictionary = rules.get("quota", {})
	for r in by_row:
		for t in quota:
			var lim: Array = quota[t]
			var ids: Array = []
			for id in by_row[r]:
				if g.get_node(id).type == StringName(String(t)):
					ids.append(id)
			if ids.size() < int(lim[0]) or ids.size() > int(lim[1]):
				items.append({"rule": "quota", "row": r, "type": String(t), "n": ids.size(), "min": int(lim[0]), "max": int(lim[1]),
					"ids": ids, "why": "over" if ids.size() > int(lim[1]) else "under"})

	# 步数覆盖（高危层不查）
	var threshold := int(rules.get("no_haven_in_danger_above", 1))
	var cov: Dictionary = rules.get("coverage", {})
	var cover_rows: Array = []
	for t in cov:
		var limit := int(cov[t])
		var dist := MapNavigator.distances_to_type(g, StringName(String(t)))
		var row := {"type": String(t), "limit": limit, "sources": [], "over": [], "unreachable": [], "edge": [], "exempt": []}
		for id in g.node_ids():
			var d := int(dist.get(id, FAR))
			if g.get_node(id).type == StringName(String(t)):
				(row["sources"] as Array).append(id)
			if g.get_node(id).danger > threshold:
				(row["exempt"] as Array).append(id)
				continue
			if not dist.has(id):
				(row["unreachable"] as Array).append(id)
			elif d > limit:
				(row["over"] as Array).append({"id": id, "dist": d, "excess": d - limit})
			elif d == limit:
				(row["edge"] as Array).append(id)
		cover_rows.append(row)
		var bad := (row["over"] as Array).size() + (row["unreachable"] as Array).size()
		if bad > 0:
			items.append({"rule": "coverage", "type": String(t), "limit": limit, "count": bad, "no_source": (row["sources"] as Array).is_empty()})

	# 高危层禁放喘气处
	for id in g.node_ids():
		var n := g.get_node(id)
		if n.danger > threshold and cov.has(String(n.type)):
			items.append({"rule": "haven", "id": id, "danger": n.danger, "type": String(n.type)})

	# 出生点 / 终点类型
	if bool(rules.get("spawn_typed_entries", false)):
		for id in g.entry_ids:
			if g.has_node(id) and g.get_node(id).type != &"spawn":
				items.append({"rule": "spawn", "id": id, "type": String(g.get_node(id).type), "why": "entry_not_spawn"})
		for id in g.node_ids():
			if g.get_node(id).type == &"spawn" and not g.entry_ids.has(id):
				items.append({"rule": "spawn", "id": id, "type": "spawn", "why": "spawn_not_entry"})
		var goal_types := {}
		for pair in g.layout_meta.get("goals", []):
			goal_types[int(pair[0])] = String(pair[1])
		for id in g.goal_ids:
			if not g.has_node(id):
				continue
			var want := String(goal_types.get(int(g.get_node(id).layout.get("col", -1)), "core"))
			if String(g.get_node(id).type) != want:
				items.append({"rule": "goal", "id": id, "type": String(g.get_node(id).type), "want": want})

	# 禁止相邻
	var pairs: Array = rules.get("no_adjacent", [])
	for e in g.edges:
		var ta := g.get_node(e.from_id).type
		var tb := g.get_node(e.to_id).type
		if MapNodeTypes.pair_forbidden(pairs, ta, tb):
			items.append({"rule": "adjacent", "from": e.from_id, "to": e.to_id, "types": [String(ta), String(tb)]})

	# 中途撤离点
	var allowed: Array = rules.get("extract_rows", [])
	var gap := int(rules.get("extract_min_distance", 0))
	var extracts: Array[int] = []
	for id in g.node_ids():
		if g.get_node(id).type == &"extract" and not g.goal_ids.has(id):
			extracts.append(id)
			var r := int(g.get_node(id).layout.get("row", -1))
			if not allowed.has(r):
				items.append({"rule": "extract_row", "id": id, "row": r, "allowed": allowed.duplicate()})
	if gap > 1:
		for i in extracts.size():
			var dm := MapNavigator.distance_map(g, extracts[i])
			for j in range(i + 1, extracts.size()):
				if dm.has(extracts[j]) and int(dm[extracts[j]]) < gap:
					items.append({"rule": "extract_gap", "a": extracts[i], "b": extracts[j], "steps": int(dm[extracts[j]]), "min": gap})

	var order: Array = []
	var tally := {}
	for it in items:
		order.append(String(it["rule"]))
		tally[it["rule"]] = int(tally.get(it["rule"], 0)) + 1
	return {"on": true, "why": "ok" if items.is_empty() else "failed", "items": items, "order": order, "real": real_order,
		"same": order == real_order, "tally": tally, "coverage": cover_rows}


## 某一层的类型计数：{type: [ids]}（只读）
static func row_types(graph: MapGraph, row: int) -> Dictionary:
	var out := {}
	for id in graph.node_ids():
		if int(graph.get_node(id).layout.get("row", -1)) == row:
			(out.get_or_add(String(graph.get_node(id).type), []) as Array).append(id)
	return out

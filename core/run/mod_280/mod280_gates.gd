## MOD-280 高危区逐区明细：每片区通往区外的口（区内那一头的点，按点去重）、跨界的边、区外邻点、适用的出入口上限、规模、区内连通、
## 只绕区外才连得上，以及按原 [method ZoneRules.validate] 的三条（zone_size / zone_gate / zone_connected）会不会挂；
## 再跑一次原 validate 逐区比对失败项。规则从图上读（[method ZoneRules.from_graph]），老图没写就用默认值。
## 中危区（danger 1）列出来但标 mid、不判。只读：不改边、危险级别，不用随机数。
class_name Mod280Gates
extends RefCounted


## 一片区：{zone, size, danger, kind（high / mid / low / empty）, gates, gate_edges（每个口身上几条跨界边）, crossing, outside, cap, min, max,
## connected, via_outside, fails}
static func zone_row(graph: MapGraph, zone_id: Variant, rules: ZoneRules) -> Dictionary:
	var ids: Array = (graph.zones[zone_id] as Dictionary).get("node_ids", [])
	var row := {"zone": str(zone_id), "size": ids.size(), "danger": -1, "kind": "empty", "gates": [], "gate_edges": {}, "crossing": [], "outside": [],
		"cap": rules.max_gates_for(ids.size()), "min": rules.min_size, "max": rules.max_size, "connected": true, "via_outside": false, "fails": []}
	if ids.is_empty() or graph.get_node(int(ids[0])) == null:
		return row
	var danger := graph.get_node(int(ids[0])).danger
	row["danger"] = danger
	row["kind"] = "high" if danger >= 2 else ("mid" if danger == 1 else "low")
	var inside := {}
	for id in ids:
		inside[int(id)] = true
	var gates := ZoneRules.gate_ids(graph, ids)
	row["gates"] = Array(gates)
	var outside: Array = []
	for e in ZoneRules.crossing_edges(graph, ids):
		(row["crossing"] as Array).append([e.from_id, e.to_id])
		var g := e.from_id if inside.has(e.from_id) else e.to_id
		var o := e.to_id if inside.has(e.from_id) else e.from_id
		row["gate_edges"][g] = int((row["gate_edges"] as Dictionary).get(g, 0)) + 1
		if not outside.has(o):
			outside.append(o)
	outside.sort()
	row["outside"] = outside
	row["connected"] = MapNavigator.connected_within(graph, ids)
	if not bool(row["connected"]):
		var all := graph.spread({int(ids[0]): 0}, [int(ids[0])] as Array[int])
		var reach := 0
		for id in ids:
			if all.has(int(id)):
				reach += 1
		row["via_outside"] = reach == ids.size()
	if String(row["kind"]) != "high":
		return row
	if ids.size() < rules.min_size or ids.size() > rules.max_size:
		(row["fails"] as Array).append("zone_size")
	if gates.size() < 1 or gates.size() > int(row["cap"]):
		(row["fails"] as Array).append("zone_gate")
	if not bool(row["connected"]):
		(row["fails"] as Array).append("zone_connected")
	return row


## {ok（逐区与原一致）, why, rules（读到的规则）, rules_from（graph / default）, rows, orig（原 validate 每区挂了哪几条）, diff}
static func report(graph: MapGraph, cfg: Mod280Config = null) -> Dictionary:
	var out := {"ok": true, "why": "", "rules": {}, "rules_from": "default", "rows": [], "orig": {}, "diff": []}
	if graph == null:
		out["ok"] = false
		out["why"] = "no_graph"
		return out
	var before := JSON.stringify(graph.to_dict())
	var rules := ZoneRules.from_graph(graph)
	out["rules"] = rules.to_dict()
	out["rules_from"] = "graph" if graph.layout_meta.get("zone_rules", null) is Dictionary else "default"
	var v := MapValidation.new()
	ZoneRules.validate(graph, v)
	var orig := {}
	for f in v.failures:
		var msg := String(f.get("message", ""))
		var zid := _zone_of(msg, graph)
		if not orig.has(zid):
			orig[zid] = []
		(orig[zid] as Array).append(String(f.get("rule", "")))
	out["orig"] = orig
	if cfg != null and cfg.why() != "":
		out["why"] = "plain:" + cfg.why()
		return out
	var keys := graph.zones.keys()
	keys.sort_custom(func(a, b): return str(a) < str(b))
	for zid in keys:
		var row := zone_row(graph, zid, rules)
		(out["rows"] as Array).append(row)
		var want: Array = (orig.get(str(zid), []) as Array).duplicate()
		var mine: Array = (row["fails"] as Array).duplicate()
		want.sort()
		mine.sort()
		if want != mine:
			(out["diff"] as Array).append("%s:%s!=%s" % [str(zid), str(mine), str(want)])
	if JSON.stringify(graph.to_dict()) != before:
		(out["diff"] as Array).append("graph_changed")
	out["ok"] = (out["diff"] as Array).is_empty()
	if not bool(out["ok"]):
		out["why"] = "diverged"
	return out


## 原失败信息里认出是哪片区（「高危区 <id> …」）
static func _zone_of(msg: String, graph: MapGraph) -> String:
	for zid in graph.zones:
		if msg.begins_with("高危区 %s " % str(zid)) or msg.begins_with("高危区 %s（" % str(zid)):
			return str(zid)
	return "?"

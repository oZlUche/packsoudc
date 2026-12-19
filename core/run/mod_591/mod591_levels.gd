## MOD-591：危险区按节点等级分组（本卡自己数，不看区表），对照原来实际画的分组。只读。
## 节点等级 = danger（2 及以上都算 2）；同级、相连的点算一组；区表外的危险点照样成组。
class_name Mod591Levels
extends RefCounted


## → [{ids: Array[int]（升序）, level: 1 或 2}]，按组里最小的点号排
static func own_groups(graph: MapGraph) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if graph == null:
		return out
	var seen := {}
	var ids := graph.node_ids()
	ids.sort()
	for id in ids:
		var lv := level_of(graph, id)
		if seen.has(id) or lv < 1:
			continue
		var comp: Array[int] = []
		var stack: Array[int] = [id]
		seen[id] = true
		while not stack.is_empty():
			var cur: int = stack.pop_back()
			comp.append(cur)
			for o in graph.neighbors(cur):
				if not seen.has(o) and level_of(graph, o) == lv:
					seen[o] = true
					stack.append(o)
		comp.sort()
		out.append({"ids": comp, "level": lv})
	return out


static func level_of(graph: MapGraph, id: int) -> int:
	return clampi(graph.get_node(id).danger, 0, 2)


## 每个点：节点等级、所在区表、原来画在哪一级（0 = 没画）、本卡分组的级。
## → {rows: [{id, danger, zone, drawn, own}], dropped: [区外漏画的危险点], wrong: [画错级的点], extra: [等级 0 却画了的点]}
static func audit(graph: MapGraph, drawn: Array) -> Dictionary:
	var drawn_lv := {}
	for g in drawn:
		for id in g["ids"]:
			drawn_lv[int(id)] = int(g["level"])
	var own_lv := {}
	for g in own_groups(graph):
		for id in g["ids"]:
			own_lv[int(id)] = int(g["level"])
	var zone_of := {}
	for zid in graph.zones:
		for id in graph.zones[zid].get("node_ids", []):
			zone_of[int(id)] = int(zid)
	var rows: Array = []
	var dropped: Array[int] = []
	var wrong: Array[int] = []
	var extra: Array[int] = []
	var ids := graph.node_ids()
	ids.sort()
	for id in ids:
		var d := int(drawn_lv.get(id, 0))
		var o := int(own_lv.get(id, 0))
		if d == 0 and o == 0 and not zone_of.has(id):
			continue
		rows.append({"id": id, "danger": graph.get_node(id).danger, "zone": int(zone_of.get(id, -1)), "drawn": d, "own": o})
		if o > 0 and d == 0:
			dropped.append(id)
		elif o > 0 and d != o:
			wrong.append(id)
		elif o == 0 and d > 0:
			extra.append(id)
	return {"rows": rows, "dropped": dropped, "wrong": wrong, "extra": extra}

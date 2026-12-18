## MOD-340：章节事件的每图出现率与实际布点（只读明细）。照 EventDistribution.survey 用固定种子独立开局，逐图列出每个点：
## 事件类型且已有事件 ID、事件类型但没有 ID（空事件点）、别的类型却带事件 ID、走到才揭晓的随机点；固定点（生成器另加、
## 带 fixed 标记）单列。汇总成功图分母、失败种子、每种事件的图数 / 总数 / 单图最大 / 出现率，重复种子单列；
## diff 给两份结果第一张对不上的图。只数开局时定进节点的事件，随机点揭开时现配的不算，也不算已触发。
class_name Mod340Census
extends RefCounted

const K := preload("res://core/run/mod_340/mod340_keys.gd")


## 一张图的逐点清单：{nodes: [{id, type, event, kind, fixed}], counts: {事件 id: 几处}, event_nodes, blank_event_nodes, random_nodes, off_type_events, fixed_events}
static func map_rows(g: MapGraph) -> Dictionary:
	var nodes: Array = []
	var counts := {}
	var off_counts := {}
	var out := {"nodes": nodes, "counts": counts, "off_counts": off_counts, "event_nodes": 0, "blank_event_nodes": 0, "random_nodes": 0, "off_type_events": 0, "fixed_events": 0}
	for id in g.node_ids():
		var n := g.get_node(id)
		var eid := String(n.content.get("event", ""))
		var fixed := String(n.layout.get("fixed", ""))
		var kind := "other"
		if n.type == &"event":
			out["event_nodes"] = int(out["event_nodes"]) + 1
			kind = "event_id" if eid != "" else "event_blank"
			if eid == "":
				out["blank_event_nodes"] = int(out["blank_event_nodes"]) + 1
		elif n.type == &"random":
			out["random_nodes"] = int(out["random_nodes"]) + 1
			kind = "random"
		if eid != "":
			if n.type != &"event":
				kind = "off_type"
				out["off_type_events"] = int(out["off_type_events"]) + 1
				off_counts[eid] = int(off_counts.get(eid, 0)) + 1
			counts[eid] = int(counts.get(eid, 0)) + 1
			if fixed != "":
				out["fixed_events"] = int(out["fixed_events"]) + 1
		if kind != "other":
			nodes.append({"id": id, "type": String(n.type), "event": eid, "kind": kind, "fixed": fixed})
	return out


## 汇总一批图：[param maps] 是 [{seed, graph | null}]（null = 开不出）
static func tally(maps: Array) -> Dictionary:
	var out := {"maps": 0, "failed": 0, "failed_seeds": [], "events": {}, "event_nodes": 0, "blank_event_nodes": 0, "random_nodes": 0,
		"off_type_events": 0, "fixed_events": 0, "per_map": [], "duplicate_seeds": []}
	var seen := {}
	for m in maps:
		var sd := int(m["seed"])
		if seen.has(sd) and not (out["duplicate_seeds"] as Array).has(sd):
			(out["duplicate_seeds"] as Array).append(sd)
		seen[sd] = true
		var g: MapGraph = m.get("graph", null)
		if g == null:
			out["failed"] = int(out["failed"]) + 1
			(out["failed_seeds"] as Array).append(sd)
			continue
		out["maps"] = int(out["maps"]) + 1
		var r := map_rows(g)
		for k in ["event_nodes", "blank_event_nodes", "random_nodes", "off_type_events", "fixed_events"]:
			out[k] = int(out[k]) + int(r[k])
		(out["per_map"] as Array).append({"seed": sd, "counts": r["counts"], "nodes": r["nodes"], "random_nodes": r["random_nodes"], "blank_event_nodes": r["blank_event_nodes"]})
		for eid in r["counts"]:
			var row: Dictionary = (out["events"] as Dictionary).get_or_add(eid, {"maps": 0, "total": 0, "max": 0, "first_seed": sd, "off_type": 0})
			row["maps"] = int(row["maps"]) + 1
			row["total"] = int(row["total"]) + int(r["counts"][eid])
			row["max"] = maxi(int(row["max"]), int(r["counts"][eid]))
			row["off_type"] = int(row["off_type"]) + int(r["off_counts"].get(eid, 0))
	for eid in out["events"]:
		var row: Dictionary = out["events"][eid]
		row["rate"] = float(row["maps"]) / float(out["maps"]) if int(out["maps"]) > 0 else 0.0
	return out


## 用真实章节开局：每个种子独立开一局、读完即弃
static func census(chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, seeds: Array, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var maps: Array = []
	for sd in seeds:
		var s := RunState.start(chapter, int(sd), items, enemies)
		if s == null:
			maps.append({"seed": int(sd), "graph": null})
			continue
		maps.append({"seed": int(sd), "graph": MapGraph.from_dict(s.map.to_dict())})
		s.dispose()
	var out := tally(maps)
	out["on"] = true
	out["why"] = "ok" if not seeds.is_empty() else "empty"
	return out


## 与原 survey 同口径的那几项（maps / failed / event_nodes / events 的 maps、total、max）
static func survey_view(r: Dictionary) -> Dictionary:
	var ev := {}
	for eid in r.get("events", {}):
		var row: Dictionary = r["events"][eid]
		ev[eid] = {"maps": row["maps"], "total": row["total"], "max": row["max"]}
	return {"maps": r.get("maps", 0), "events": ev, "event_nodes": r.get("event_nodes", 0), "failed": r.get("failed", 0)}


## 两份逐图结果第一张对不上的图：{same, seed, index, a, b}
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var pa: Array = a.get("per_map", [])
	var pb: Array = b.get("per_map", [])
	for i in maxi(pa.size(), pb.size()):
		var x: Variant = pa[i] if i < pa.size() else null
		var y: Variant = pb[i] if i < pb.size() else null
		if x == null or y == null or int(x["seed"]) != int(y["seed"]) or JSON.stringify(x["counts"]) != JSON.stringify(y["counts"]):
			var sd: int = int(x["seed"]) if x != null else int(y["seed"])
			return {"same": false, "index": i, "seed": sd, "a": x, "b": y}
	return {"same": true}


static func markdown(chapter_id: String, r: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("## %s：成功 %d 张（开不出 %d：%s）" % [chapter_id, r["maps"], r["failed"], str(r["failed_seeds"])])
	lines.append("")
	lines.append("事件点 %d（空 %d）；随机点 %d（走到才揭晓，不计入）；别的类型带事件 %d；固定事件 %d。" % [r["event_nodes"], r["blank_event_nodes"], r["random_nodes"], r["off_type_events"], r["fixed_events"]])
	lines.append("")
	lines.append("| 事件 | 有它的图 | 出现率 | 一共几处 | 其中不在事件点 | 一张图最多 | 首张图种子 |")
	lines.append("|---|---|---|---|---|---|---|")
	var ids: Array = (r["events"] as Dictionary).keys()
	ids.sort()
	for eid in ids:
		var row: Dictionary = r["events"][eid]
		lines.append("| %s | %d | %.2f | %d | %d | %d | %d |" % [eid, row["maps"], row["rate"], row["total"], row["off_type"], row["max"], row["first_seed"]])
	return "\n".join(lines) + "\n"

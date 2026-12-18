## MOD-288 成组事件布点与全图限额：在独立副本上照原 [EventPlacer] 列出组内布点、普通布点与已有事件对剩余名额的影响。
## 只读：原图、规则与随机数一字不动。组内明细按原 fill_groups 的次序（组名排序、「组名 + 第一个点的 content_seed」派生随机数）复算，
## 再与原 fill_groups 在另一份副本上的结果逐点对账；对不上给 diff。普通布点直接取原 fill 在副本上的结果，逐点说为什么配了 / 没配。
## 预设（布点前图上已有的）与后填分开记；二次调用只记真实差异；旧档补查只看原 pick_for 会给什么，不写、不当重新生成。
class_name Mod288Quota
extends RefCounted


static func _copy(graph: MapGraph) -> MapGraph:
	return MapGraph.from_dict(graph.to_dict())


static func _events(graph: MapGraph) -> Dictionary:
	var out := {}
	for id in graph.node_ids():
		var eid := String(graph.get_node(id).content.get("event", ""))
		if eid != "":
			out[id] = eid
	return out


static func _groups_of(graph: MapGraph) -> Dictionary:
	var out := {}
	for id in graph.node_ids():
		var g := String(graph.get_node(id).content.get("event_group", ""))
		if g != "":
			out[id] = g
	return out


static func _plain(why: String) -> Dictionary:
	return {"ok": true, "why": why, "count": 0, "preset": [], "groups": [], "normal": [], "caps": [], "events": {}, "diff": []}


## 全图明细。[param cfg] 关 / 非布尔：只给原 fill 在副本上的返回数与事件键
static func report(graph: MapGraph, rules: NodeRules, cfg: Mod288Config = null) -> Dictionary:
	if graph == null:
		return _plain("no_graph")
	if rules == null:
		return _plain("no_rules")
	var before := graph.to_dict()
	var orig := _copy(graph)
	var count := EventPlacer.fill(orig, rules)
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		var p := _plain("plain:" + cw)
		p["count"] = count
		p["events"] = _events(orig)
		return p
	var preset_events := _events(graph)
	var preset_groups := _groups_of(graph)
	var preset: Array = []
	for id in preset_events:
		preset.append({"node": id, "event": preset_events[id], "group": String(preset_groups.get(id, ""))})
	# 组：复算一遍（照原次序），再和原 fill_groups 对账
	var sim := _copy(graph)
	var groups := _groups(sim, rules, preset_groups)
	var gref := _copy(graph)
	var gcount := EventPlacer.fill_groups(gref, rules)
	var diff: Array = []
	var placed_sum := 0
	for g in groups:
		placed_sum += (g["placed"] as Array).size()
	if placed_sum != gcount:
		diff.append({"what": "group_count", "orig": gcount, "mine": placed_sum})
	var e_sim := _events(sim)
	var e_ref := _events(gref)
	if e_sim != e_ref:
		diff.append({"what": "group_events", "orig": e_ref, "mine": e_sim})
	# 普通：取原 fill 的结果，按原次序逐点说明
	var after := _events(orig)
	var after_groups := _groups_of(orig)
	var used := EventPlacer.used_counts(gref)
	var normal: Array = []
	var normal_add := {}
	for id in orig.node_ids():
		var node := orig.get_node(id)
		var row := {"node": id, "type": String(node.type), "event": String(after.get(id, ""))}
		if preset_events.has(id):
			row["why"] = "preset"
		elif after_groups.has(id) and not preset_groups.has(id):
			row["why"] = "group"
		elif node.type == &"random":
			row["why"] = "random"
		elif after.has(id):
			row["why"] = "filled"
			var eid := String(after[id])
			used[eid] = int(used.get(eid, 0)) + 1
			normal_add[eid] = int(normal_add.get(eid, 0)) + 1
		else:
			var table = rules.events_by_type.get(String(node.type), null)
			if not (table is Dictionary) or (table as Dictionary).is_empty():
				row["why"] = "no_table"
			else:
				row["why"] = "capped_all" if _all_capped(table, rules, used) else "empty_pick"
				row["table"] = (table as Dictionary).keys()
		normal.append(row)
	if after.size() - preset_events.size() != count:
		diff.append({"what": "fill_count", "orig": count, "mine": after.size() - preset_events.size()})
	for id in after:
		if preset_events.has(id) and String(preset_events[id]) != String(after[id]):
			diff.append({"what": "overwrote", "node": id, "before": preset_events[id], "after": after[id]})
	var group_add := {}
	for g in groups:
		for p in g["placed"]:
			group_add[String(p["event"])] = int(group_add.get(String(p["event"]), 0)) + 1
	var caps: Array = []
	var pre_used := EventPlacer.used_counts(graph)
	var cap_ids: Array = rules.event_max_per_map.keys()
	Ids.sort(cap_ids)
	var after_used := EventPlacer.used_counts(orig)
	for k in cap_ids:
		var eid := String(k)
		var cap := int(rules.event_max_per_map[k])
		var tot := int(after_used.get(eid, 0))
		caps.append({"event": eid, "cap": cap, "preset": int(pre_used.get(eid, 0)), "group": int(group_add.get(eid, 0)),
			"normal": int(normal_add.get(eid, 0)), "after": tot, "left": maxi(cap - tot, 0), "over": tot > cap})
	var untouched := graph.to_dict() == before
	if not untouched:
		diff.append({"what": "touched_original"})
	return {"ok": diff.is_empty(), "why": "", "count": count, "group_count": gcount, "preset": preset, "groups": groups,
		"normal": normal, "caps": caps, "events": after, "event_groups": after_groups, "diff": diff}


static func _all_capped(table: Dictionary, rules: NodeRules, used: Dictionary) -> bool:
	if rules.event_max_per_map.is_empty():
		return false
	for k in table:
		var cap := int(rules.event_max_per_map.get(String(k), -1))
		if cap < 0 or int(used.get(String(k), 0)) < cap:
			return false
	return true


## 照原 fill_groups 的次序复算，逐组记：掷没掷中、要几个、候选几个、放了哪些点（深度、权重）、差几个、为什么停
static func _groups(graph: MapGraph, rules: NodeRules, preset_groups: Dictionary) -> Array:
	var out: Array = []
	if rules.event_groups.is_empty():
		return out
	var ids := graph.node_ids()
	if ids.is_empty():
		return out
	var depths := EnemyPlacer.depths_of(graph)
	var names: Array = rules.event_groups.keys()
	Ids.sort(names)
	for gname in names:
		var g = rules.event_groups[gname]
		if not (g is Dictionary):
			out.append({"group": String(gname), "stop": "bad_group", "want": 0, "pool": 0, "placed": [], "short": 0, "existing": 0})
			continue
		var cfg := g as Dictionary
		var existing := 0
		for id in preset_groups:
			if String(preset_groups[id]) == String(gname):
				existing += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("group:%s:%d" % [gname, graph.get_node(ids[0]).content_seed])
		var roll := rng.randf()
		var chance := float(cfg.get("chance", 1.0))
		var want := int(cfg.get("max_per_map", 1))
		var row := {"group": String(gname), "chance": chance, "roll": roll, "want": want, "existing": existing,
			"placed": [], "short": 0, "stop": ""}
		if roll >= chance:
			row["stop"] = "chance"
			row["pool"] = 0
			out.append(row)
			continue
		var early := bool(cfg.get("early", false))
		var pool: Array[int] = []
		for id in ids:
			var node := graph.get_node(id)
			if node.type == &"event" and String(node.content.get("event", "")) == "":
				pool.append(id)
		row["pool"] = pool.size()
		var placed: Array = []
		for k in want:
			if pool.is_empty():
				row["stop"] = "pool_empty"
				break
			var weights: Array[float] = []
			for id in pool:
				var w := 1.0
				if early:
					var d := float(depths.get(id, 0.5))
					w = (1.0 - d) * (1.0 - d) + 0.05
				weights.append(w)
			var at := MapRng.pick_index(weights, rng)
			var chosen := pool[at]
			var weight := weights[at]
			pool.erase(chosen)
			var eid := rules.group_pick(String(gname), rng)
			if eid == &"":
				row["stop"] = "no_event"
				break
			graph.get_node(chosen).content["event"] = String(eid)
			graph.get_node(chosen).content["event_group"] = String(gname)
			placed.append({"node": chosen, "event": String(eid), "depth": float(depths.get(chosen, 0.5)), "weight": weight})
		row["placed"] = placed
		row["short"] = want - placed.size()
		row["total"] = existing + placed.size()
		row["over"] = existing + placed.size() > want
		out.append(row)
	return out


## 随机点揭开（或踩上去现配）：原 pick_for 带图会给什么；到了上限的、还开着的分开列。只读
static func reveal(graph: MapGraph, node_id: int, type: StringName, rules: NodeRules) -> Dictionary:
	if graph == null or rules == null or not graph.has_node(node_id):
		return {"ok": false, "why": "no_node"}
	var node := graph.get_node(node_id)
	var before := graph.to_dict()
	var have := String(node.content.get("event", ""))
	var used := EventPlacer.used_counts(graph)
	var table = rules.events_by_type.get(String(type), {})
	var capped: Array = []
	var open: Array = []
	if table is Dictionary:
		for k in table:
			var cap := int(rules.event_max_per_map.get(String(k), -1))
			if cap >= 0 and int(used.get(String(k), 0)) >= cap:
				capped.append(String(k))
			else:
				open.append(String(k))
	capped.sort()
	open.sort()
	var pick := String(EventPlacer.pick_for(node, type, rules, graph))
	var res := {"ok": graph.to_dict() == before, "why": "kept" if have != "" else "", "node": node_id, "type": String(type),
		"have": have, "would": pick if have == "" else have, "pick": pick, "capped": capped, "open": open}
	return res


## 旧档补查：读进来的图里没配事件的点，原 pick_for 会给什么（踩上去才写）。不铺组、不重排、不写原图
static func recheck(graph: MapGraph, rules: NodeRules) -> Dictionary:
	if graph == null or rules == null:
		return {"ok": false, "why": "no_graph", "rows": []}
	var before := graph.to_dict()
	var rows: Array = []
	for id in graph.node_ids():
		var node := graph.get_node(id)
		if node.type == &"random" or String(node.content.get("event", "")) != "":
			continue
		var pick := String(EventPlacer.pick_for(node, node.type, rules, graph))
		rows.append({"node": id, "type": String(node.type), "would": pick})
	return {"ok": graph.to_dict() == before, "why": "", "rows": rows, "groups_placed": 0}


## 二次调用：对已铺过的图再跑一次原 fill（在副本上），只记真实差异：新增了哪些点、组名、有没有覆盖已有事件、组有没有超出每图上限
static func again(graph: MapGraph, rules: NodeRules) -> Dictionary:
	if graph == null or rules == null:
		return {"ok": false, "why": "no_graph", "added": [], "overwrote": [], "group_over": []}
	var before := graph.to_dict()
	var e0 := _events(graph)
	var copy := _copy(graph)
	var count := EventPlacer.fill(copy, rules)
	var e1 := _events(copy)
	var g1 := _groups_of(copy)
	var added: Array = []
	var overwrote: Array = []
	for id in e1:
		if not e0.has(id):
			added.append({"node": id, "event": e1[id], "group": String(g1.get(id, "")) if not _groups_of(graph).has(id) else ""})
		elif String(e0[id]) != String(e1[id]):
			overwrote.append({"node": id, "before": e0[id], "after": e1[id]})
	var per := {}
	for id in g1:
		per[String(g1[id])] = int(per.get(String(g1[id]), 0)) + 1
	var group_over: Array = []
	for gname in per:
		var g = rules.event_groups.get(gname, null)
		var want := int((g as Dictionary).get("max_per_map", 1)) if g is Dictionary else 0
		if int(per[gname]) > want:
			group_over.append({"group": gname, "have": per[gname], "want": want})
	group_over.sort_custom(func(a, b): return String(a["group"]) < String(b["group"]))
	return {"ok": graph.to_dict() == before, "why": "", "count": count, "added": added, "overwrote": overwrote, "group_over": group_over}

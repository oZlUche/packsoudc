## MOD-320：环图传送边配对与道路校验（只读明细）。replay 在连传送边之前那张图的副本上，用同一随机流位置照
## RingMapGenerator._add_portals 的顺序逐次复演：两端抽到谁、为什么不连（同点、端点已用、走不到、步数不够、连不上），
## 每次判距离用的都是此刻的实时图（含前面已连的传送边）；停在名额满、尝试上限或可选点不足。read 列最终图的每条传送边，
## roads 核 without_portals / run_without_portals 给道路校验用的副本与原图、存读。不改生成、不碰事件传送。
class_name Mod320Portals
extends RefCounted

const K := preload("res://core/run/mod_320/mod320_keys.gd")
const TRIES := 400


static func _pair(a: int, b: int) -> String:
	return "%d-%d" % [mini(a, b), maxi(a, b)]


## {on, why, candidates, skipped, rows, made, tries, stop, portals: [{a, b, pair, cost, dist}], graph, rng_after}
static func replay(pre: Dictionary, cfg: RingMapConfig, rng_state: int, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if cfg == null:
		return {"on": true, "why": "no_config"}
	var g := MapGraph.from_dict(pre)
	var ids: Array[int] = []
	var skipped: Array = []
	for id in g.node_ids():
		if MapNodeTypes.STRUCTURAL.has(g.get_node(id).type):
			skipped.append(id)
		else:
			ids.append(id)
	var out := {"on": true, "why": "ok", "candidates": ids.size(), "skipped": skipped, "rows": [], "made": 0, "tries": 0,
		"stop": "", "portals": [], "cost_set": cfg.portal_cost, "cost_used": maxi(0, cfg.portal_cost), "count": cfg.portal_count,
		"min_steps": cfg.portal_min_steps}
	if cfg.portal_count <= 0:
		out["stop"] = "zero"
		out["graph"] = g
		return out
	var rng := RandomNumberGenerator.new()
	rng.state = rng_state
	var used := {}
	var made := 0
	var tries := 0
	var rows: Array = out["rows"]
	while made < cfg.portal_count and tries < TRIES and ids.size() >= 2:
		tries += 1
		var a: int = ids[rng.randi_range(0, ids.size() - 1)]
		var b: int = ids[rng.randi_range(0, ids.size() - 1)]
		var row := {"try": tries, "a": a, "b": b, "dist": -1, "why": ""}
		if a == b:
			row["why"] = "same"
		elif used.has(a) or used.has(b):
			row["why"] = "used"
		else:
			var dist := MapNavigator.distance_map(g, a)
			row["dist"] = int(dist.get(b, -1))
			if not dist.has(b):
				row["why"] = "no_path"
			elif int(dist[b]) < cfg.portal_min_steps:
				row["why"] = "short"
			elif g.connect_nodes(a, b, MapEdge.PORTAL, maxi(0, cfg.portal_cost)) == null:
				row["why"] = "connect_failed"
			else:
				row["why"] = "made"
				used[a] = true
				used[b] = true
				made += 1
				(out["portals"] as Array).append({"a": a, "b": b, "pair": _pair(a, b), "cost": maxi(0, cfg.portal_cost), "dist": row["dist"]})
		rows.append(row)
	out["made"] = made
	out["tries"] = tries
	out["stop"] = "filled" if made >= cfg.portal_count else ("few_ids" if ids.size() < 2 else "tries")
	var tally := {}
	for r in rows:
		tally[r["why"]] = int(tally.get(r["why"], 0)) + 1
	out["tally"] = tally
	out["graph"] = g
	out["rng_after"] = rng.state
	return out


## 最终图上的每条传送边：两端、代价、两端类型、去掉传送边后两端的道路步数；端点重复记一笔
static func read(g: MapGraph) -> Dictionary:
	var road_g := RingMapGenerator.without_portals(g)
	var rows: Array = []
	var seen := {}
	var dup: Array = []
	for e in g.edges:
		var me := e as MapEdge
		if not me.is_portal():
			continue
		for end in [me.from_id, me.to_id]:
			if seen.has(end):
				dup.append(end)
			seen[end] = true
		var d := MapNavigator.distance_map(road_g, me.from_id)
		rows.append({"a": me.from_id, "b": me.to_id, "pair": _pair(me.from_id, me.to_id), "cost": me.action_cost,
			"types": [String(g.get_node(me.from_id).type), String(g.get_node(me.to_id).type)],
			"structural": MapNodeTypes.STRUCTURAL.has(g.get_node(me.from_id).type) or MapNodeTypes.STRUCTURAL.has(g.get_node(me.to_id).type),
			"road_steps": int(d.get(me.to_id, -1))})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x["pair"]) < String(y["pair"]))
	return {"rows": rows, "pairs": rows.map(func(r: Dictionary) -> String: return String(r["pair"])), "dup_ends": dup}


## 道路校验副本：without_portals 的副本少的正好是传送边、其余路一条不少；原图不动；run_without_portals 跑完原样装回；存读保留传送边
static func roads(g: MapGraph) -> Dictionary:
	var before := JSON.stringify(g.to_dict())
	var ver := g.version
	var copy := RingMapGenerator.without_portals(g)
	var portals := 0
	var plain: Array = []
	for e in g.edges:
		if (e as MapEdge).is_portal():
			portals += 1
		else:
			plain.append(_pair((e as MapEdge).from_id, (e as MapEdge).to_id))
	var left: Array = []
	var copy_portals := 0
	for e in copy.edges:
		if (e as MapEdge).is_portal():
			copy_portals += 1
		else:
			left.append(_pair((e as MapEdge).from_id, (e as MapEdge).to_id))
	plain.sort()
	left.sort()
	var seen_inside: Array = []     # lambda 按值捕获局部变量：用数组带出来
	MapGenerator.run_without_portals(g, func() -> void:
		var n := 0
		for e in g.edges:
			if (e as MapEdge).is_portal():
				n += 1
		seen_inside.append(n))
	var after_run := 0
	for e in g.edges:
		if (e as MapEdge).is_portal():
			after_run += 1
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	return {"portals": portals, "copy_portals": copy_portals, "roads_same": plain == left, "copy_edges": copy.edges.size(),
		"edges": g.edges.size(), "inside_run": seen_inside[0] if not seen_inside.is_empty() else -1, "after_run": after_run,
		"original_same": JSON.stringify(g.to_dict()) == before, "version_moved": g.version - ver,
		"load_pairs": read(back)["pairs"], "pairs": read(g)["pairs"]}

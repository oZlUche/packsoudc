## MOD-540 记录用环形生成器：每次生成尝试开一份记录。_spawn_zone 调用前记整图、路线、可岔标记、各路线已岔片数、尽头、
## 受保护点、配置与随机状态，调用中记每次 _link 的两端与结果；_grow_zone_once 与 _spawn_zone 里 _link 新加的保护标记记到当时那片区；
## _finalize_zones 前后记各片成员、锚点与登记结果；_link_zone_trees 之后算作废区遗留的保护标记，strip 为真时只在这份生成里摘掉这些标记（边不动）；
## 再记隔离、拆弧之后的边集与出入口。均原样调父类；只给对照用，不登记进生成器表。
class_name Mod540Gen
extends RingMapGenerator

var strip := false
var tries: Array = []
var cur: Dictionary = {}
var stage := ""
var cur_head := 0


func open_try() -> void:
	cur = {"attempt": tries.size() + 1, "spawns": [], "marks": {}, "before_lay": {}, "finalize": {}, "leftover": [], "trees_graph": {},
		"marks_after_trees": [], "edges_after_trees": {}, "after_iso": {}, "after_break": {}, "pair_head": {}}
	tries.append(cur)


func edge_set() -> Dictionary:
	var out := {}
	for e: MapEdge in _graph.edges:
		out[MapJunctions.edge_key(e.from_id, e.to_id)] = String(e.kind)
	return out


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	open_try()
	return super(cfg, rng)


func _lay_zones() -> void:
	cur["before_lay"] = _protected_edges.duplicate()
	super()


func snap_spawn(r: int) -> Dictionary:
	var paths: Array = []
	var spawns: Array = []
	for i in _paths.size():
		paths.append(Array(_paths[i] as Array[int]).duplicate())
		spawns.append(_styles[i].spawns_zones)
	var on_route := {}
	for i in _zones_on_route:
		on_route[int(i)] = (_zones_on_route[i] as Array).size()
	var profile := _cfg.scale()
	return {"r": r, "graph": _graph.to_dict(), "paths": paths, "spawns": spawns, "on_route": on_route,
		"per_route": profile.zones_per_route if profile != null else 1, "ends": _route_ends.keys(), "prot_nodes": _protected_nodes.keys(),
		"rng": {"seed": _rng.seed, "state": _rng.state},
		"cfg": {"count": _cfg.ring_count(), "ring_off": _cfg.edge_max_ring_offset, "slot_off": _cfg.edge_max_slot_offset, "span": _cfg.tangential_span_max}}


func _spawn_zone(r: int) -> bool:
	var rec := {"before": snap_spawn(r), "links": [], "made": false, "head": {}}
	(cur["spawns"] as Array).append(rec)
	var n0 := _zone_heads.size()
	stage = "spawn"
	cur_head = n0 + 1
	var res := super(r)
	stage = ""
	cur_head = 0
	rec["made"] = res
	if _zone_heads.size() > n0:
		var h: Dictionary = _zone_heads[-1]
		rec["head"] = {"id": int(h["id"]), "anchor": int(h["anchor"]), "first": int(h["first"])}
	return res


func _grow_zone_once(head: Dictionary) -> bool:
	var ps := stage
	var ph := cur_head
	stage = "grow"
	cur_head = int(head["id"])
	var res := super(head)
	stage = ps
	cur_head = ph
	return res


func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
	if stage != "spawn" and stage != "grow":
		return super(p, t, protect, may_reroute)
	var before := _protected_edges.duplicate()
	var res := super(p, t, protect, may_reroute)
	for k in _protected_edges:
		if not before.has(k) and not (cur["marks"] as Dictionary).has(k):
			cur["marks"][k] = cur_head
	if stage == "spawn":
		(cur["spawns"][-1]["links"] as Array).append({"p": p, "t": t, "res": Array(res).duplicate(), "head": cur_head})
	return res


func heads_copy() -> Array:
	var out: Array = []
	for h in _zone_heads:
		out.append({"id": int(h["id"]), "anchor": int(h["anchor"]), "first": int(h["first"]), "cap": int(h["cap"]),
			"members": Array(h["members"] as Array[int]).duplicate()})
	return out


func _finalize_zones() -> void:
	var zone := {}
	for id in _graph.node_ids():
		zone[id] = _graph.get_node(id).zone
	var before := {"heads": heads_copy(), "zone": zone, "entries": Array(_graph.entry_ids).duplicate(), "ends": _route_ends.keys(),
		"min": _rules().min_size, "range": [_zone_range.x, _zone_range.y], "target": _zone_target, "links": _zone_links.size(),
		"gate_links": _zone_gate_links.size()}
	super()
	var zones := {}
	for z in _graph.zones:
		zones[int(z)] = Array(_graph.zones[z]["node_ids"]).duplicate()
	cur["finalize"] = {"before": before, "zones": zones, "missing": _zones_missing, "skipped": _zones_skipped,
		"new_links": _zone_links.slice(int(before["links"])).duplicate(true), "gate_links": _zone_gate_links.slice(int(before["gate_links"])).duplicate(true),
		"heads": heads_copy()}


## 作废区遗留的保护标记：岔出、生长时新加的、以及生长树（含吸收锚点那条）里归它的边，
## 减去铺区之前就有的与归存活区的
func leftover() -> Array:
	var alive := {}
	for z in _graph.zones:
		alive[int(z)] = true
	var owner := {}           # key -> {head: true}
	for k in cur["marks"]:
		(owner.get_or_add(k, {}) as Dictionary)[int(cur["marks"][k])] = true
	for h in _zone_heads:
		var mem: Array = h["members"]
		for link in _zone_links:
			if mem.has(int(link[0])) and mem.has(int(link[1])):
				(owner.get_or_add(MapJunctions.edge_key(int(link[0]), int(link[1])), {}) as Dictionary)[int(h["id"])] = true
	for link in _zone_gate_links:
		for h in _zone_heads:
			if int(h["anchor"]) == int(link[0]) and int(h["first"]) == int(link[1]):
				(owner.get_or_add(MapJunctions.edge_key(int(link[0]), int(link[1])), {}) as Dictionary)[int(h["id"])] = true
	cur["pair_head"] = owner.duplicate(true)
	var out: Array = []
	for k in owner:
		if (cur["before_lay"] as Dictionary).has(k) or not _protected_edges.has(k):
			continue
		var dead := false
		var live := false
		for h in owner[k]:
			if alive.has(int(h)):
				live = true
			else:
				dead = true
		if dead and not live:
			out.append(String(k))
	out.sort()
	return out


func _link_zone_trees() -> void:
	super()
	var left := leftover()
	cur["leftover"] = left
	cur["trees_graph"] = _graph.to_dict()
	if strip:
		for k in left:
			_protected_edges.erase(k)
	var marks: Array = _protected_edges.keys()
	marks.sort()
	cur["marks_after_trees"] = marks
	cur["edges_after_trees"] = edge_set()


func _isolate_zones() -> void:
	super()
	var gates := {}
	for z in _graph.zones:
		gates[int(z)] = Array(_graph.zones[z].get("gate_ids", [])).duplicate()
	cur["after_iso"] = {"edges": edge_set(), "gates": gates}


func _break_tangentials() -> void:
	super()
	cur["after_break"] = edge_set()

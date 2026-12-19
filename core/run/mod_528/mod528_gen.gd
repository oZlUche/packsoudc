## MOD-528：真实环图生成器的记录版。区块每长一次（_grow_zone_once）记下：哪一片、长之前的成员、规模上限、当时的随机数状态、
## 受保护点；这次长里每一次连边尝试（来路点、候选、成没成）；最后占到哪个点。收尾（_finalize_zones）前后各拍一张区块表。
## 其余步骤原样，不改生成规则。
class_name Mod528Gen
extends RingMapGenerator

## 每次生长：{head, from, members, cap, state, protected, tries: [[来路, 候选, 成没成]], claimed, why}
var grows: Array = []
## 「一轮」的边界：区块整轮长一次时 +1；岔出时立刻推算的那一次记 spawn
var pass_no := 0
var in_spawn := false
var cur: Dictionary = {}
var heads_before: Array = []
var heads_after: Array = []
var zones_after: Dictionary = {}
## 收尾之后每个点的区号
var zone_final: Dictionary = {}
var nbrs: Dictionary = {}
var entries: Array = []
var min_size := 0


func _grow_zones_once() -> bool:
	pass_no += 1
	return super._grow_zones_once()


func _spawn_zone(r: int) -> bool:
	in_spawn = true
	var ok := super._spawn_zone(r)
	in_spawn = false
	return ok


func _grow_zone_once(head: Dictionary) -> bool:
	if nbrs.is_empty():
		for id in _graph.node_ids():
			nbrs[id] = Array(_spatial_neighbors(id)).duplicate()
		entries = Array(_graph.entry_ids).duplicate()
	var zone := {}
	for id in _graph.node_ids():
		zone[id] = _graph.get_node(id).zone
	cur = {"head": int(head.id), "from": "spawn" if in_spawn else "pass %d" % pass_no,
		"members": Array(head.members).duplicate(), "cap": int(head.cap), "state": _rng.state,
		"protected": _protected_nodes.keys(), "zone": zone, "tries": [], "claimed": -1}
	var grew := super._grow_zone_once(head)
	cur.grew = grew
	grows.append(cur)
	cur = {}
	return grew


func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
	var path := super._link(p, t, protect, may_reroute)
	if not cur.is_empty():
		(cur.tries as Array).append([p, t, not path.is_empty()])
	return path


func _claim(head: Dictionary, id: int) -> void:
	super._claim(head, id)
	if not cur.is_empty():
		cur.claimed = id


func _finalize_zones() -> void:
	min_size = _rules().min_size
	heads_before = _heads()
	super._finalize_zones()
	heads_after = _heads()
	for z in _graph.zones:
		zones_after[int(z)] = (_graph.zones[z]["node_ids"] as Array).duplicate()
	for id in _graph.node_ids():
		zone_final[id] = _graph.get_node(id).zone


func _heads() -> Array:
	var out: Array = []
	for h in _zone_heads:
		out.append({"id": int(h.id), "cap": int(h.cap), "anchor": int(h.anchor), "first": int(h.first), "members": Array(h.members).duplicate(),
			"anchor_zone": _graph.get_node(int(h.anchor)).zone, "anchor_entry": _graph.entry_ids.has(int(h.anchor)), "anchor_end": _route_ends.has(int(h.anchor))})
	return out

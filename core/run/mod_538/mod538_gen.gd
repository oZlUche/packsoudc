## MOD-538 记录用环形生成器：覆盖 build（记第几次）与 _lay_exit_arc（调用前记路线、槽表、保护点、高危区、配置，原样调父类后记新增路线点、尽头、尾段、相遇路线与保护边）。
## 只给对照用，不登记进生成器表。也给合成情形直接摆私有状态后调原 _lay_exit_arc。
class_name Mod538Gen
extends RingMapGenerator

var calls: Array = []
var attempt := 0


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	attempt += 1
	return super(cfg, rng)


func _lay_exit_arc(i: int, r: int, paths: Array) -> void:
	var before := snap(i, r, paths)
	var arcs_n := (_graph.layout_meta["pivot_arcs"] as Array).size()
	var edges_before := _protected_edges.duplicate()
	super(i, r, paths)
	var after := {"path": Array(paths[i] as Array[int]), "end": int((paths[i] as Array[int])[-1]),
		"tail": Array(_exit_tails.get(i, [] as Array[int])), "has_tail": _exit_tails.has(i), "ended": _route_ends.has(int((paths[i] as Array[int])[-1])),
		"arcs": (_graph.layout_meta["pivot_arcs"] as Array).slice(arcs_n).duplicate(true), "new_edges": []}
	for k in _protected_edges:
		if not edges_before.has(k):
			(after["new_edges"] as Array).append(k)
	(after["new_edges"] as Array).sort()
	after["prot_edges"] = _protected_edges.duplicate()
	after["prot_nodes"] = _protected_nodes.duplicate()
	calls.append({"attempt": attempt, "before": before, "after": after})


## 调用前：本路线、各路线、该环槽表（槽 → 点）、该环受保护的点、该环高危区的点、槽数、跨空槽上限、弧长系数
func snap(i: int, r: int, paths: Array) -> Dictionary:
	var map: Dictionary = _ring_slots[r]
	var prot: Array = []
	var zone: Array = []
	for s in map:
		var id := int(map[s])
		if _protected_nodes.has(id):
			prot.append(id)
		if _graph.get_node(id).zone != 0:
			zone.append(id)
	prot.sort()
	zone.sort()
	var all: Array = []
	for p in paths:
		all.append(Array(p as Array[int]).duplicate())
	var slots := {}
	for s in map:
		slots[int(s)] = int(map[s])
	return {"i": i, "r": r, "paths": all, "map": slots, "slots": maxi(1, _cfg.slots_for_ring(r)), "span": _cfg.tangential_span_max,
		"factor": _cfg.route_length_factor, "protected": prot, "zone": zone,
		"head_slot": int(_graph.get_node(int((paths[i] as Array[int])[-1])).layout["order"])}

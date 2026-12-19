## MOD-539 记录用环形生成器：覆盖 build（每次生成尝试开一份记录）、_link_candidates（调用前记整图与随机状态）、
## _isolate_zones（前后边集）、_repair_inward（调用前记整图）与 _link（这两步里每次调用记两端、返回值与新增的边），均原样调父类。
## 只给对照用，不登记进生成器表；合成情形也直接摆私有状态后调原 _repair_inward。
class_name Mod539Gen
extends RingMapGenerator

var tries: Array = []
var stage := ""
var cur: Dictionary = {}


func open_try() -> void:
	cur = {"attempt": tries.size() + 1, "links": [], "cand_graph": {}, "cand_rng": {}, "after_cand": {}, "iso_before": {}, "iso_after": {}, "repair_graph": {}}
	tries.append(cur)


func edge_set() -> Dictionary:
	var out := {}
	for e: MapEdge in _graph.edges:
		out[MapJunctions.edge_key(e.from_id, e.to_id)] = String(e.kind)
	return out


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	open_try()
	return super(cfg, rng)


func _link_candidates() -> void:
	cur["cand_graph"] = _graph.to_dict()
	cur["cand_rng"] = {"seed": _rng.seed, "state": _rng.state}
	cur["cfg"] = {"count": _cfg.ring_count(), "links": [_cfg.radial_links.x, _cfg.radial_links.y],
		"ring_off": _cfg.edge_max_ring_offset, "slot_off": _cfg.edge_max_slot_offset, "span": _cfg.tangential_span_max}
	stage = "候选"
	super()
	stage = ""
	cur["after_cand"] = edge_set()


func _isolate_zones() -> void:
	cur["iso_before"] = edge_set()
	super()
	cur["iso_after"] = edge_set()


func _repair_inward() -> void:
	cur["count"] = _cfg.ring_count()
	cur["repair_graph"] = _graph.to_dict()
	stage = "补连"
	super()
	stage = ""


func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
	if stage == "":
		return super(p, t, protect, may_reroute)
	var before := edge_set()
	var res := super(p, t, protect, may_reroute)
	var added: Array = []
	for k in edge_set():
		if not before.has(k):
			added.append(k)
	added.sort()
	(cur["links"] as Array).append({"stage": stage, "p": p, "t": t, "res": Array(res).duplicate(), "added": added})
	return res

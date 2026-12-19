## MOD-597 环图生成器子类：原生成一步不改、全程跑完。拓扑齐了（_fix_crossings 之后、原类型分配之前）把图与随机状态各存一份（冻结拓扑），
## 留给 Mod597Loss 在独立副本上重放、逐次记配额改型与替换；每次尝试另记原图最终类型、校验拒因、耗时与结束时的随机状态。
class_name Mod597Gen
extends RingMapGenerator

## 每次尝试：{seed, built, reached_typing, topo, topo_state, final_types, fails, build_us, state}
var tries: Array = []


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	tries.append({"seed": rng.seed, "built": false, "reached_typing": false, "topo": null, "topo_state": 0, "final_types": {}, "fails": [], "build_us": 0})
	var t0 := Time.get_ticks_usec()
	var g := super(cfg, rng)
	var r: Dictionary = tries[-1]
	r["build_us"] = Time.get_ticks_usec() - t0 - int(r.get("copy_us", 0))
	r["built"] = g != null
	r["state"] = rng.state
	if g != null:
		var ft := {}
		for id in g.node_ids():
			ft[id] = String(g.get_node(id).type)
		r["final_types"] = ft
	return g


func validate(graph: MapGraph, v: MapValidation) -> void:
	super(graph, v)
	if not tries.is_empty():
		tries[-1]["fails"] = v.failures.duplicate(true)


func _fix_crossings() -> void:
	super()
	var tc := Time.get_ticks_usec()
	var r: Dictionary = tries[-1]
	r["reached_typing"] = true
	r["topo"] = MapGraph.from_dict(_graph.to_dict())
	r["topo_state"] = _rng.state
	r["zones_missing"] = _zones_missing     # 原校验的 zone_missing 只看生成器这个字段
	r["copy_us"] = Time.get_ticks_usec() - tc

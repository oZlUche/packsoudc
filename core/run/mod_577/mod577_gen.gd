## MOD-577 环图生成器子类：原生成一步不改、全程跑完。只在拓扑齐了（_fix_crossings 之后、原类型分配之前）把图与随机状态各复制一份，
## 交给 Mod577Typer 离线重跑一遍类型分配并逐步留快照；原生成拿原图、原随机数接着走。每次尝试另记原图最终类型、校验拒因与耗时。
class_name Mod577Gen
extends RingMapGenerator

## 每次尝试：{seed, built, reached_typing, snaps, copy_types, final_types, fails, typing_rest_us, validate_us, graph}
var tries: Array = []
var _t_after := 0


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	tries.append({"seed": rng.seed, "built": false, "reached_typing": false, "snaps": [], "fails": [], "typing_rest_us": 0, "validate_us": 0,
		"final_types": {}, "copy_types": {}, "graph": null})
	_t_after = 0
	var t0 := Time.get_ticks_usec()
	var g := super(cfg, rng)
	var r: Dictionary = tries[-1]
	r["build_us"] = Time.get_ticks_usec() - t0
	if _t_after > 0:
		r["typing_rest_us"] = Time.get_ticks_usec() - _t_after       # 原类型分配 + 传送点
	r["built"] = g != null
	r["state"] = rng.state
	if g != null:
		var ft := {}
		for id in g.node_ids():
			ft[id] = String(g.get_node(id).type)
		r["final_types"] = ft
	return g


func validate(graph: MapGraph, v: MapValidation) -> void:
	var t0 := Time.get_ticks_usec()
	super(graph, v)
	if not tries.is_empty():
		tries[-1]["validate_us"] = Time.get_ticks_usec() - t0
		tries[-1]["fails"] = v.failures.duplicate(true)


func _fix_crossings() -> void:
	super()
	var r: Dictionary = tries[-1]
	r["reached_typing"] = true
	var tc := Time.get_ticks_usec()
	var copy := MapGraph.from_dict(_graph.to_dict())
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = _rng.seed
	rng2.state = _rng.state
	var typer := Mod577Typer.new()
	typer.assign(copy, _cfg, rng2)
	r["snaps"] = typer.snaps
	r["graph"] = copy
	r["copy_state"] = rng2.state
	var ct := {}
	for id in copy.node_ids():
		ct[id] = String(copy.get_node(id).type)
	r["copy_types"] = ct
	_t_after = Time.get_ticks_usec()
	r["copy_us"] = _t_after - tc       # 离线副本（复制 + 重跑 + 快照）本身，从 build 耗时里扣掉

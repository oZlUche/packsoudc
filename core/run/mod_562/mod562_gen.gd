## MOD-562 计时用环形生成器：每次 build 与 validate 各自计时（微秒，Time.get_ticks_usec），原样调父类；
## 另记种子、是否走到类型分配、build_note、是否出图与失败的规则。只给对照用，不登记进生成器表。
class_name Mod562Gen
extends RingMapGenerator

var tries: Array = []


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	tries.append({"seed": rng.seed, "typed": false, "note": "", "built": false, "fails": [], "build_us": 0, "validate_us": 0})
	var t0 := Time.get_ticks_usec()
	var g := super(cfg, rng)
	var t := Time.get_ticks_usec() - t0
	var r: Dictionary = tries[-1]
	r["build_us"] = t
	r["note"] = build_note
	r["built"] = g != null
	return g


func _fix_crossings() -> void:
	super()
	tries[-1]["typed"] = true


func validate(graph: MapGraph, v: MapValidation) -> void:
	var t0 := Time.get_ticks_usec()
	super(graph, v)
	var t := Time.get_ticks_usec() - t0
	if not tries.is_empty():
		tries[-1]["validate_us"] = t
		tries[-1]["fails"] = v.failures.duplicate(true)

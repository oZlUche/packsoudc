## MOD-546 记录用环形生成器：每次 build 记随机种子、是否走到类型分配（_fix_crossings 之后）、build_note 与是否出图；
## validate 原样调父类后记失败的规则与说明。只给对照用，不登记进生成器表。
class_name Mod546Gen
extends RingMapGenerator

var tries: Array = []


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	tries.append({"seed": rng.seed, "typed": false, "note": "", "built": false, "fails": []})
	var g := super(cfg, rng)
	var t: Dictionary = tries[-1]
	t["note"] = build_note
	t["built"] = g != null
	return g


func _fix_crossings() -> void:
	super()
	tries[-1]["typed"] = true


func validate(graph: MapGraph, v: MapValidation) -> void:
	super(graph, v)
	if not tries.is_empty():
		tries[-1]["fails"] = v.failures.duplicate(true)

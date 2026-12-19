## MOD-532 记录用环形生成器：覆盖 _fix_crossings（原样调父类后记一份未分配类型的整图与随机状态）、
## build（记原分配后的类型或失败说明）、validate（原样调父类后记校验失败）。只给对照用，不登记进生成器表。
class_name Mod532Gen
extends RingMapGenerator

var tries: Array = []


func _fix_crossings() -> void:
	super()
	tries.append({"graph": _graph.to_dict(), "rng": {"seed": _rng.seed, "state": _rng.state}, "typed": {}, "note": "", "fails": []})


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	var n := tries.size()
	var g := super(cfg, rng)
	if tries.size() > n:
		var t: Dictionary = tries[-1]
		t["typed"] = Mod532Typer.types_of(g) if g != null else {}
		t["note"] = build_note
	return g


func validate(graph: MapGraph, v: MapValidation) -> void:
	super(graph, v)
	if not tries.is_empty():
		var t: Dictionary = tries[-1]
		t["fails"] = v.failures.duplicate(true)

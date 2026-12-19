## MOD-522 记录用环形生成器：覆盖 _choose_filled_slots（调用前后记参数、随机状态与结果，原样调父类）
## 与 _link_candidates（原样调父类后记一份候选路网）。只给对照用，不登记进生成器表。
class_name Mod522Gen
extends RingMapGenerator

var calls: Array = []
var linked: Dictionary = {}


func _choose_filled_slots(slots: int, want: int, inner: Array[int], inner_slots: int) -> Array[int]:
	var st := {"seed": _rng.seed, "state": _rng.state}
	var out := super(slots, want, inner, inner_slots)
	calls.append({"slots": slots, "want": want, "inner": Array(inner), "inner_slots": inner_slots, "rng": st,
		"rng_after": _rng.state, "out": Array(out), "max_slot": _cfg.edge_max_slot_offset, "fill_cap": _cfg.fill_cap,
		"min_slots": _cfg.min_slots})
	return out


func _link_candidates() -> void:
	super()
	linked = _graph.to_dict()

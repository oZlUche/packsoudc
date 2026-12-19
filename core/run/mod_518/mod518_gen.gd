## MOD-518 记录用环形生成器：只覆盖 _choose_entries，调用前记下最外环槽表、配置数、有效数、间距和随机状态，原样调父类，再记结果与 build_note。
## 只给对照用，不登记进生成器表。
class_name Mod518Gen
extends RingMapGenerator

var calls: Array = []


func _choose_entries() -> Array[int]:
	var outer := _cfg.ring_count()
	var map: Dictionary = (_ring_slots[outer] as Dictionary).duplicate()
	var st := {"seed": _rng.seed, "state": _rng.state}
	var note_before := build_note
	var out := super()
	calls.append({"outer": outer, "slots": maxi(1, _cfg.slots_for_ring(outer)), "map": map,
		"count": _cfg.entry_count, "effective": _cfg.effective_entry_count(), "min_gap": _cfg.entry_min_gap,
		"rng": st, "rng_after": _rng.state, "ids": Array(out), "note": build_note if build_note != note_before else ""})
	return out

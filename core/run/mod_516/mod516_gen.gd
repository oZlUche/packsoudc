## MOD-516 记录用环形生成器：只覆盖 _isolate_zones，隔离前记下路网、保护边、随机状态，原样调父类，隔离后再记一次。
## 只给对照用，不登记进生成器表。
class_name Mod516Gen
extends RingMapGenerator

var calls: Array = []


func _isolate_zones() -> void:
	var pre := _graph.to_dict()
	var guard: Array = _protected_edges.keys()
	guard.sort()
	var st := {"seed": _rng.seed, "state": _rng.state}
	super()
	var after: Array = _protected_edges.keys()
	after.sort()
	var gates := {}
	for z in _graph.zones:
		gates[int(z)] = Array(_graph.zones[z]["gate_ids"])
	calls.append({"pre": pre, "guard": guard, "rng": st, "rng_after": _rng.state, "post": _graph.to_dict(), "guard_after": after,
		"gates": gates, "rules": _rules().to_dict()})

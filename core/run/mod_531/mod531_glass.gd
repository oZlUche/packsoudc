## MOD-531 记录用生成器：只覆盖 _place_extras（类型分配前的最后一步），原样调父类后记下整张图、类型规则和随机状态。
## 只给对照用，不登记进生成器表。
class_name Mod531Glass
extends HourglassMapGenerator

var snaps: Array = []


func _place_extras(cells_meta: Array) -> void:
	super(cells_meta)
	snaps.append({"graph": _graph.to_dict(), "rng": {"seed": _rng.seed, "state": _rng.state}, "rules": _shape.rules})

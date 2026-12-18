## MOD-332：沙漏生成器的旁听版 —— 照原样生成，只在分段材料（_assign_materials）之前记下图（存档字典）与主随机流位置，
## 之后再记一次主随机流位置；多次尝试时只留最后一次。生成本身一行不改
class_name Mod332Gen
extends HourglassMapGenerator

var pre: Dictionary = {}
var rng_before: int = 0
var rng_after: int = 0


func _assign_materials() -> void:
	pre = _graph.to_dict()
	rng_before = _rng.state
	super._assign_materials()
	rng_after = _rng.state

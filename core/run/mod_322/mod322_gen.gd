## MOD-322：环形生成器的旁听版 —— 照原样生成，只在类型分配之前（_fix_crossings 之后）记下当时的图（存档字典）与主随机流位置。
## 多次尝试时只留最后一次。生成本身一行不改
class_name Mod322Gen
extends RingMapGenerator

var snap: Dictionary = {}
var rng_state: int = 0


func _fix_crossings() -> void:
	super._fix_crossings()
	snap = _graph.to_dict()
	rng_state = _rng.state

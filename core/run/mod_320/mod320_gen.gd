## MOD-320：环形生成器的旁听版 —— 照原样生成，只在连传送边那一步之前记下当时的图（存档字典）、随机流位置与配置。
## 多次尝试时只留最后一次（交出来的那张图就是它造的）。生成本身一行不改
class_name Mod320Gen
extends RingMapGenerator

var snap: Dictionary = {}
var rng_state: int = 0
var calls: int = 0


func _add_portals() -> void:
	calls += 1
	snap = _graph.to_dict()
	rng_state = _rng.state
	super._add_portals()

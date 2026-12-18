## MOD-327：HourglassMapGenerator 的旁听版 —— 照原样生成，只在断边（_thin）前后记下图（存档字典）与随机流位置；
## 多次尝试时只留最后一次。生成本身一行不改
class_name Mod327Hourglass
extends HourglassMapGenerator

var linked: Dictionary = {}
var thinned: Dictionary = {}
var rng_state: int = 0
var calls: int = 0


func _thin() -> void:
	calls += 1
	linked = _graph.to_dict()
	rng_state = _rng.state
	super._thin()
	thinned = _graph.to_dict()

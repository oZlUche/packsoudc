## MOD-578：环图生成器的旁路，只在填类型之前（断交叉之后）记下占位图与随机流状态，
## 好让后面拿同一张图、同一个随机流位置重放类型分配。不改任何决定。
class_name Mod578CaptureGen
extends RingMapGenerator

## [{pre: 填类型之前那张图的 to_dict(), seed, state}]，按尝试顺序
var tries: Array = []


func _fix_crossings() -> void:
	super._fix_crossings()
	tries.append({"pre": _graph.to_dict(), "seed": _rng.seed, "state": _rng.state})

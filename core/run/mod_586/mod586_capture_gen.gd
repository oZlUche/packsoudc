## MOD-586：环图生成器的旁路。断交叉之后、填类型之前记下占位图与随机流位置；
## 给了 safe_cfg 时，记完就把后面要用的配置换成它，免得原来的类型分配在构造配置上原地打转。
## 只记、不改任何已发生的决定；换配置之后那张图本卡不用。
class_name Mod586CaptureGen
extends RingMapGenerator

## [{pre: 填类型之前那张图的 to_dict(), seed, state}]，按尝试顺序
var tries: Array = []
## 记完之后接着用的配置（null = 不换）
var safe_cfg: RingMapConfig = null


func _fix_crossings() -> void:
	super._fix_crossings()
	tries.append({"pre": _graph.to_dict(), "seed": _rng.seed, "state": _rng.state})
	if safe_cfg != null:
		_cfg = safe_cfg

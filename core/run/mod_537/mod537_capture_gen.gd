## MOD-537：环图生成器的旁路，只在填类型之前（断交叉之后）记下占位图与随机流状态，
## 好让 [Mod537TypeSteps] 拿同一张图、同一个随机流位置重放一遍类型分配。不改任何决定。
## 每次尝试记一份（生成器换种子重来时，被拒的那几次也在）。
class_name Mod537CaptureGen
extends RingMapGenerator

## [{pre: 填类型之前那张图的 to_dict(), seed, state}]，按尝试顺序
var tries: Array = []
## 可选：每捕到一次就当场调它（参数是那一份 {pre, seed, state}）。子进程用它在真正的类型分配之前先重放一遍
var on_capture: Callable


func generate(cfg: Resource, base_seed: int, attempts: int = MAX_ATTEMPTS) -> MapGraph:
	tries = []
	return super.generate(cfg, base_seed, attempts)


func _fix_crossings() -> void:
	super._fix_crossings()
	tries.append({"pre": _graph.to_dict(), "seed": _rng.seed, "state": _rng.state})
	if on_capture.is_valid():
		on_capture.call(tries[-1])

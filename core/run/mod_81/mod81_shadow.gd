## MOD-81：改星隔离件。原演练的子类，只在三处加观察点（不改原规则）：建点后（_build 返回前）、扣次后（_spend 之后）、
## 结清前（_apply 之前）。观察点调 [member hook]（阶段名）；本层用它在这三处注入失败、让回调读真实对象。
class_name Mod81Shadow
extends P07StarRerollPractice

const STAGE_BUILD := "build"
const STAGE_SPEND := "spend"
const STAGE_SETTLE := "settle"

var hook: Callable = Callable()


func _build(id: int, type: StringName) -> Dictionary:
	var c := super._build(id, type)
	_at(STAGE_BUILD)
	return c


func _spend(n: int) -> void:
	super._spend(n)
	_at(STAGE_SPEND)


func _apply(w: Dictionary, to: String, kept: bool) -> void:
	_at(STAGE_SETTLE)
	super._apply(w, to, kept)


func _at(stage: String) -> void:
	if hook.is_valid():
		hook.call(stage)

## 整场只来一次，开战后 [member seconds] 秒。折着上战场的长枪，开战那一刺用它（[WeaponFold]）
class_name OnceLater
extends Cadence

const ASKED := &"once_later"

@export var seconds: float = 1.0


## 只排一次：排过就不再给时刻
func next_time(ctx: RuleContext, now: int) -> int:
	if ctx.state().has(ASKED):
		return NEVER
	ctx.state()[ASKED] = true
	return now + StatMath.from_float(seconds)


func can_fire(_ctx: RuleContext, _now: int) -> bool:
	return true


func commit(_ctx: RuleContext, _now: int) -> void:
	pass

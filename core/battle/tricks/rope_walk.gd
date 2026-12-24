## 走索的（ELITE-05）：每 [constant LAP] 从绳子左头走到右头，走到中间的那 [constant MIDDLE] 才挨得实，其余时间受到的伤害只有 [constant EDGE]%（真实伤害不减）。
## 在中间时头上有「走到中间」，带着倒数
class_name RopeWalk
extends FoeTrick

const LAP := 6 * StatMath.ONE
const MIDDLE := 2 * StatMath.ONE
const EDGE := 50
const MARK := &"foe_rope"
@warning_ignore("integer_division")
const FROM := (LAP - MIDDLE) / 2

static var _mark: BuffDef = null
var _next := FROM


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += LAP
	show_mark(ctx, owner, mark_def())


static func in_middle(now: int) -> bool:
	var at := now % LAP
	return at >= FROM and at < FROM + MIDDLE


func suffer(ctx: BattleContext, amount: int) -> int:
	return amount if in_middle(ctx.now) else StatMath.mul(amount, StatMath.from_percent(EDGE))


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.rope_mark", "trick.rope_mark_note")
		_mark.duration_sec = StatMath.to_float(MIDDLE)
		_mark.stackable = false
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.rope_walk") % [StatMath.to_int(LAP), StatMath.to_int(FROM), StatMath.to_int(FROM + MIDDLE), EDGE]

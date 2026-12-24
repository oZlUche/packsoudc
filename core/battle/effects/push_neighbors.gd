## SHIELD-01（弹簧圆盾）：增益格上点亮的那几件，下一次出手提前 [member seconds] 秒。
## 谁算挨着由 [member AdjacencyProfile.grant_link] 在编译时定好；推动不算出手，不会引出别的跟随
class_name PushNeighbors
extends CombatEffect

@export var seconds: float = 0.4


func apply(ctx: RuleContext) -> void:
	if ctx.owner != null:
		WeaponHabits.push(ctx, StatMath.from_float(seconds))


func describe() -> String:
	return UiText.t("fx.push_neighbors") % TextTemplate.num(seconds)


func estimated_value(_ctx: PowerContext) -> float:
	return 0.0

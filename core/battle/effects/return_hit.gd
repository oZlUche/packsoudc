## WEAPON-01（回旋骨镖）：这一下打中后，过 [member seconds] 秒飞回来再打一下，伤害是原来的 [member percent]%
class_name ReturnHit
extends CombatEffect

@export var seconds: float = 0.8
@export var percent: int = 50


func apply(ctx: RuleContext) -> void:
	if ctx.landed:
		WeaponHabits.send_back(ctx, StatMath.from_float(seconds), percent)


func describe() -> String:
	return UiText.t("fx.return_hit") % [TextTemplate.num(seconds), percent]


## 151：估值 —— 按自己伤害的百分之几
func estimated_value(ctx: PowerContext) -> float:
	if ctx.stats == null:
		return 0.0
	return StatMath.to_float(ctx.stats.total_of(BattleStats.DAMAGE, 0)) * percent / 100.0

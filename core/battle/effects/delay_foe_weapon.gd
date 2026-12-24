## WEAPON-01（抛网）：这一下打中后，对手最快就绪的那把武器推迟 [member seconds] 秒
class_name DelayFoeWeapon
extends CombatEffect

@export var seconds: float = 0.6


func apply(ctx: RuleContext) -> void:
	if ctx.landed:
		WeaponHabits.delay_fastest(ctx, StatMath.from_float(seconds))


func describe() -> String:
	return UiText.t("fx.delay_foe_weapon") % TextTemplate.num(seconds)


## 151：估值 —— 只挪时刻，不单独估
func estimated_value(_ctx: PowerContext) -> float:
	return 0.0

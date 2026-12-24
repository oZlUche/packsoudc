## FLASK-01（蚀甲瓶）：打掉对手现有【护甲】的 [member percent]%，至少 [member least] 点，不伤生命
class_name StripArmor
extends CombatEffect

@export var percent: int = 40
@export var least: float = 40.0


func apply(ctx: RuleContext) -> void:
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		return
	var cur := foe.resources.current(BattleStats.RES_ARMOR) if foe.resources.has(BattleStats.RES_ARMOR) else 0
	if cur <= 0:
		FlaskToss.note(ctx, FlaskToss.VOID_ARMOR)
		return
	var take := mini(cur, maxi(DealDamage.floor_points(StatMath.mul(cur, StatMath.from_percent(percent))), StatMath.from_float(least)))
	foe.resources.change(BattleStats.RES_ARMOR, -take, BattleEvent.REASON_ABSORBED)
	FlaskToss.note(ctx, FlaskToss.STRIP, {"amount": take})


func describe() -> String:
	return UiText.t("fx.strip_armor") % [percent, TextTemplate.num(least)]


## 151：估值 —— 一点护甲抵一点生命，按至少那几点算
func estimated_value(_ctx: PowerContext) -> float:
	return least

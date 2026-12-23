## TAMER-02（幼蟹）：角色在这一场里获得 [member amount] 点【护甲】—— 没穿防具也有（上限加多少，当前值同量加；属性重算也留着）
class_name GainArmor
extends CombatEffect

@export var amount: float = 2.0


func apply(ctx: RuleContext) -> void:
	if ctx.owner == null or ctx.owner.dead or amount <= 0.0:
		return
	var gain := StatMath.from_float(amount)
	ctx.owner.add_max(BattleStats.RES_ARMOR, gain)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {
		"effect": "change_resource", "uid": ctx.source_uid(), "target_side": ctx.owner.side,
		"key": String(BattleStats.RES_ARMOR), "amount": gain,
	})


func describe() -> String:
	return UiText.t("fx.gain_res") % [amount, Glossary.resource_name(BattleStats.RES_ARMOR)]


## 151：估值 —— 按一点护甲抵一点生命算
func estimated_value(_ctx: PowerContext) -> float:
	return amount

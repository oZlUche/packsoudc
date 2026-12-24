## SHIELD-01（蜡封盾）：这面盾自己的【格挡】减 [member amount] 点，最低减到 [member least]，到战斗结束。
## 只减这一面 —— 减到比别的盾低，照旧取最高就换成别的盾生效（同 [RaiseOwnBlock]）
class_name WearOwnBlock
extends CombatEffect

const EFFECT := "wear_block"

@export var amount: float = 1.0
@export var least: float = 0.0


func apply(ctx: RuleContext) -> void:
	if ctx.owner == null:
		return
	var uid := ctx.source_uid()
	for layer in ctx.owner.block_layers:
		if int(layer["uid"]) == uid and uid > 0:
			var cut := mini(StatMath.from_float(amount), int(layer["value"]) - StatMath.from_float(least))
			if cut > 0 and ctx.owner.raise_item_block(uid, -cut):
				ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": EFFECT, "uid": uid, "amount": cut})
			return


func describe() -> String:
	return UiText.t("fx.wear_block") % [TextTemplate.num(amount), TextTemplate.num(least)]


func estimated_value(_ctx: PowerContext) -> float:
	return 0.0

## GEAR-01：这件盾自己的【格挡】加 [member amount] 点，到战斗结束（蟹壳盾）。只加在这一面上 —— 几面盾照旧只取最高的那面（153），
## 不像 [ShiftAxis] 的格挡轴那样加在取完最高之后
class_name RaiseOwnBlock
extends CombatEffect

const EFFECT := "raise_block"

@export var amount: float = 1.0


func apply(ctx: RuleContext) -> void:
	var gain := ctx.dull(StatMath.from_float(amount)) if ctx.owner != null else 0
	if gain <= 0 or not ctx.owner.raise_item_block(ctx.source_uid(), gain):
		return
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": EFFECT, "uid": ctx.source_uid(), "amount": gain})


func describe() -> String:
	return UiText.t("fx.raise_block") % TextTemplate.num(amount)


func estimated_value(_ctx: PowerContext) -> float:
	return 0.0

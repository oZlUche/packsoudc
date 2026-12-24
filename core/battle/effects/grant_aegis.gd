## 411（作者 11-28，确认台 133. A）：给自己【庇护】—— 固定值、不叠层。同一件道具再触发只是刷新成这个值，
## 不同来源只取最高（[method CombatantRuntime.aegis_value]）。锻造词条用它（护身符的庇护写在属性上）
class_name GrantAegis
extends CombatEffect

## 庇护值（点）
@export var amount: float = 1.0


func apply(ctx: RuleContext) -> void:
	if ctx.owner == null or amount <= 0.0:
		return
	ctx.owner.set_aegis_layer(StringName("fx_%d" % ctx.source_uid()), ctx.dull(StatMath.from_float(amount)))


func describe() -> String:
	return EffectSays.gain(Target.SELF, EffectSays.amount(UiText.t("fx.aegis"), amount))

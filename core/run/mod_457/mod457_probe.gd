## MOD-457：只读探针扳机。订阅受伤前事件（排在受击方规则最后），记当前包此刻的类型、取消标记与是否出手方改型那一遍；从不命中。
class_name Mod457Probe
extends Trigger

var book: Array = []


func subscribed_events() -> Array[StringName]:
	return [BattleEvent.BEFORE_DAMAGE] as Array[StringName]


func matches(ctx: RuleContext, _event: BattleEvent) -> bool:
	var p := ctx.battle.current_damage()
	if p != null:
		book.append({"type": String(p.type), "cancelled": p.cancelled, "converting": p.converting, "origin": p.origin})
	return false

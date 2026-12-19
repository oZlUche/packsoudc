## MOD-446：只读探针扳机。订阅开战事件，被求值时记一笔双方资源（标签区分位置），从不命中。
class_name Mod446Mark
extends Trigger

## 共享账本
var book: Array = []
@export var tag: String = ""


func subscribed_events() -> Array[StringName]:
	return [BattleEvent.BATTLE_START] as Array[StringName]


func matches(ctx: RuleContext, _event: BattleEvent) -> bool:
	var b := ctx.battle
	book.append({"tag": tag, "t": b.now, "res": [Mod446Opening.raw(b.sides[0]), Mod446Opening.raw(b.sides[1])]})
	return false

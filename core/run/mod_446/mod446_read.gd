## MOD-446：探针效果。出手时先记一笔双方资源（首个定时动作读到的值），不改任何东西。
class_name Mod446Read
extends CombatEffect

var book: Array = []
@export var tag: String = "first"


func apply(ctx: RuleContext) -> void:
	var b := ctx.battle
	book.append({"tag": tag, "t": b.now, "res": [Mod446Opening.raw(b.sides[0]), Mod446Opening.raw(b.sides[1])]})


func describe() -> String:
	return ""

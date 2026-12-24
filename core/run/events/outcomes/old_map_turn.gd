## 后果（EVENT-MORE-03）：只有某张老图上才有的那几件事，[member what] 是哪一件，做法在 [OldMapEvents]
class_name OldMapTurn
extends EventOutcome

## clock 行动钟多几点 / show_deepest 最深一层看得见 / down 下一层 / glade 下一块空地 / bridge 多一座冰桥 / chill 寒意升一级 /
## trim 收根须 / sprout 长根须 / warm 下次一定还在 / write 等回话 / read 看过回话了
@export var what: StringName = &""


func apply(ctx: EventContext) -> void:
	ctx.hooks.old_map_turn(what, ctx)


func blocked_reason(ctx: EventContext) -> String:
	return ctx.hooks.old_map_refusal(what)


func describe() -> String:
	return "老图上的事：%s" % what

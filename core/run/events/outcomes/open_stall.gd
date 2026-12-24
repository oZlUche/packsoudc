## 后果：逛夜市的第 [member stall] 个摊子（NIGHT-01，从 0 数）；看完回到同一个事件
class_name OpenStall
extends EventOutcome

@export var stall: int = 0


func apply(ctx: EventContext) -> void:
	ctx.open_stall = stall


func describe() -> String:
	return "逛第 %d 个摊子" % (stall + 1)

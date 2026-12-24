## 后果（HANDS-01）：摆开这则事件的小板子（[HandsTable]）。没摆成、收起来都不算用掉这个点，站着、回来都能再摆
class_name OpenHands
extends EventOutcome


func apply(ctx: EventContext) -> void:
	ctx.open_hands = true


func describe() -> String:
	return "摆开小板子（四则动手的事件）"

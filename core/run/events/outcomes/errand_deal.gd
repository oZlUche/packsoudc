## 后果：和赶羊的、收拾的人说好一件事（HUNTER-04，[method ErrandHunter.deal]）
class_name ErrandDeal
extends EventOutcome

@export var act: StringName = &""


func apply(ctx: EventContext) -> void:
	var line := ctx.hooks.errand_deal(act)
	if line != "":
		ctx.log.append(line)


func describe() -> String:
	return "和不追人的猎手说好：%s" % act

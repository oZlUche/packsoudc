## TECH-TREE-02 定搜的一步：看两份（[member event] = 看完回到哪个事件），或挑第 [member pick] 份。只由 [LookTwo] 现合成
class_name LookTwoStep
extends EventOutcome

var event: StringName = &""
var pick: int = -1


func apply(ctx: EventContext) -> void:
	if pick >= 0:
		LookTwo.choose(ctx.node, pick)
	else:
		ctx.look_two = event


func describe() -> String:
	return "先看两样再搜" if pick < 0 else "挑第 %d 份" % (pick + 1)

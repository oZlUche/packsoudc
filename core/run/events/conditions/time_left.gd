## 条件（MAP06-F）：花掉这几点倒计时之后还有剩的 —— 免得点一下就当场时间耗尽。没有倒计时的局总是过
class_name TimeLeft
extends EventCondition

@export var actions: int = 1


func check(ctx: EventContext) -> bool:
	return ctx.hooks.time_enough(actions)


func describe() -> String:
	return UiText.t("cond.time_left")

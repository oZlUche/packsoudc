## 条件（FACTION-01 随行救护）：这处休息点还没帮过，而且找得到 [member kind] 那种点。平时藏起来（配 hide_when_locked）
class_name RescueReady
extends EventCondition

## rest = 下一处休息点；extract = 撤离点
@export var kind: StringName = &"rest"


func check(ctx: EventContext) -> bool:
	return ctx != null and ctx.node != null and ctx.hooks.rescue_ready(ctx.node, kind)


func describe() -> String:
	return UiText.t("cond.rescue")

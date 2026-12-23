## 条件（FACTION-04 公灶）：第 [member slot] 份留着的饭现在能吃（在休息点、这一局还没吃过）。平时藏起来（配 hide_when_locked）
class_name ShelfReady
extends EventCondition

## 第几份（从 1 数；0 = 没填）
@export var slot: int = 0


func check(ctx: EventContext) -> bool:
	return ctx != null and ctx.node != null and ctx.hooks.shelf_ready(ctx.node, slot - 1)


func describe() -> String:
	return UiText.t("cond.shelf")

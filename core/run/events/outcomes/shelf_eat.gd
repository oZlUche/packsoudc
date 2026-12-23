## 后果（FACTION-04 公灶）：当场吃掉第 [member slot] 份留着的饭
class_name ShelfEat
extends EventOutcome

## 第几份（从 1 数；0 = 没填）
@export var slot: int = 0


func apply(ctx: EventContext) -> void:
	if ctx.node != null and ctx.hooks.shelf_eat(ctx.node, slot - 1):
		ctx.log.append(UiText.t("shelf.ate"))


func describe() -> String:
	return UiText.t("event.shelf")

## 后果（FACTION-01 随行救护）：帮伤员，问出 [member kind] 那种点的方位（写在地图左上的「状态」里），再得 1 份口粮（掉在地上）
class_name RescueGive
extends EventOutcome

@export var kind: StringName = &"rest"


func apply(ctx: EventContext) -> void:
	if ctx.node != null and ctx.hooks.rescue_give(ctx.node, kind):
		ctx.log.append(UiText.t("spec.gave"))
		ctx.items_given.append(&"ration")


func describe() -> String:
	return UiText.t("event.rescue")

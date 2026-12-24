## 后果（FACTION-01 随行救护）：把封存的口粮交给伤员，换 [member kind] 那种点的方位（写在地图左上的「状态」里）
class_name RescueGive
extends EventOutcome

@export var kind: StringName = &"rest"


func apply(ctx: EventContext) -> void:
	if ctx.node != null and ctx.hooks.rescue_give(ctx.node, kind):
		ctx.log.append(UiText.t("spec.gave"))


func describe() -> String:
	return UiText.t("event.rescue")

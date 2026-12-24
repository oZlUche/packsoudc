## 后果（CHAIN-01 连环事件）：把后一段事件 [member event] 标在地图上，走上去才发生。只标 [member within] 步之内走得到的点，
## 附近没有合适的点时这个选项选不了。标在哪、什么时候撤见 [EventChain]
class_name MarkNextEvent
extends EventOutcome

@export var event: StringName = &""
@export var within: int = 3
## 地图上那个点旁边写的字
@export var label: String = ""
@export var labels: Dictionary = {}


func apply(ctx: EventContext) -> void:
	ctx.hooks.chain_mark(event, within, label, labels)


func blocked_reason(ctx: EventContext) -> String:
	return "" if ctx.hooks.chain_can(event, within) else UiText.t("event.chain_no_way")


func describe() -> String:
	return "在 %d 步内标出「%s」" % [within, event]

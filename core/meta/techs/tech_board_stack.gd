## STACK-01 叠放工艺：几级全盘能共用几格（[BoardStack]），记在 [member MetaState.stack_level]
class_name TechBoardStack
extends TechEffect


func derive(meta: MetaState, level: int) -> void:
	if meta != null:
		meta.stack_level = clampi(level, 0, BoardStack.MAX_LEVEL)


func describe() -> String:
	return describe_level(1)


func describe_level(level: int, _buff_defs: Dictionary = {}) -> String:
	return UiText.t("stack.level_%d" % clampi(level, 1, BoardStack.MAX_LEVEL))

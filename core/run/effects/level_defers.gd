## TECH-TREE-03【暂缓】：升级选牌的【禁用】换成【暂缓】，一局 [member times] 次（[LevelDefer]）
class_name LevelDefers
extends RunEffect

@export var times: int = 3


func modify(ctx: RunContext) -> void:
	ctx.level_removals += maxi(0, times)
	ctx.level_defers = true


func describe() -> String:
	return UiText.t("bonus.level_defers") % [times, LevelDefer.ROUNDS]

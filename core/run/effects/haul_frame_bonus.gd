## TECH-TREE-03【驮架】：负重上限 +[member percent]%，一只包里的普通材料减重一半，最多减基础负重的 [member cap]%（[HaulFrame]）
class_name HaulFrameBonus
extends RunEffect

@export var percent: int = 15
@export var cap: int = 20


func modify(ctx: RunContext) -> void:
	ctx.carry_capacity_mult += percent
	ctx.haul_frame_cap = maxi(ctx.haul_frame_cap, cap)


func describe() -> String:
	return UiText.t("bonus.haul_frame") % [percent, cap]

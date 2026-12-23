## TECH-FOLD-01 折角背架：几级就能怎么折（[BagFold]），记在 [member MetaState.fold_level]
class_name TechBagFold
extends TechEffect


func derive(meta: MetaState, level: int) -> void:
	if meta != null:
		meta.fold_level = clampi(level, 0, BagFold.MAX_MOVES.size() - 1)


func describe() -> String:
	return describe_level(1)


func describe_level(level: int, _buff_defs: Dictionary = {}) -> String:
	return UiText.t("fold.level_%d" % clampi(level, 1, BagFold.MAX_MOVES.size() - 1))

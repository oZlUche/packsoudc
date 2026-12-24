## TECH-TUNE-01 配重扣、转向衬板：几级就能怎么用（[BagTune]），记在 [member MetaState.ballast_level]、[member MetaState.lining_level]
class_name TechBagTune
extends TechEffect

## `ballast` 配重扣 / `lining` 转向衬板 / `strap` 穿带（STRAP-01，记在 [member MetaState.strap_level]）
@export var kind: String = BagTune.BALLAST


func derive(meta: MetaState, level: int) -> void:
	if meta == null:
		return
	level = clampi(level, 0, BagTune.MAX_LEVEL)
	if kind == BagTune.LINING:
		meta.lining_level = level
		return
	if kind == BagTune.STRAP:
		meta.strap_level = level
		return
	meta.ballast_level = level
	for bag: ItemInstance in meta.rack.items():
		BagTune.refresh_level(bag, level)


func describe() -> String:
	return describe_level(1)


func describe_level(level: int, _buff_defs: Dictionary = {}) -> String:
	return UiText.t("tune.%s_%d" % [kind, clampi(level, 1, BagTune.MAX_LEVEL)])

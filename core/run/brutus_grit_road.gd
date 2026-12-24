extends RefCounted

const FIELD: String = "brutus_grit"
const BURN_REASON: StringName = &"brutus_burn"


static func lost(meta: Dictionary, delta: int, reason: StringName, rank: int) -> void:
	if delta >= 0:
		return
	if reason == BURN_REASON:
		return
	var rate := _rate(rank)
	if rate <= 0:
		return
	var layout := meta
	var before := int(layout.get(FIELD, 0))
	layout[FIELD] = before + (-delta) * rate


static func pending(meta: Dictionary) -> int:
	var layout := meta
	if layout.is_empty():
		return 0
	return int(layout.get(FIELD, 0))


static func consume(meta: Dictionary) -> void:
	var layout := meta
	if layout.is_empty():
		return
	layout[FIELD] = 0


static func _rate(rank: int) -> int:
	if rank <= 0:
		return 0
	return mini(rank, 3) * 4

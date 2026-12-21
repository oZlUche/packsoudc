extends RefCounted

const ELEMENTS := {
	&"round_shield": "A",
	&"whetstone": "A",
	&"bandage": "B",
	&"salve": "B",
	&"steam_vent": "C",
	&"knife": "D",
	&"shortsword": "D"
}

static func place(board: RefCounted, uid: int, origin: Vector2i, def: ItemDef, turns: int = 0, sealed: bool = false) -> bool:
	if board == null or not board.has_method("place"):
		return false
	if def == null or def.is_bag or not ELEMENTS.has(def.id):
		return false
	var shape: Array[Vector2i] = def.cells_rotated(0)
	if shape.is_empty():
		return false
	var active: bool = not sealed
	var result: bool = board.call("place", uid, origin, shape, ELEMENTS[def.id], turns, active)
	return result

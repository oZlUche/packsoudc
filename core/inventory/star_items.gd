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
## KIT-02：普通魔晶石在星轨上的属性（火晶算火、冰晶算水、雷晶算风）
const CRYSTALS := {
	&"fire_crystal_low": "C", &"fire_crystal": "C", &"fire_crystal_high": "C",
	&"ice_crystal_low": "B", &"ice_crystal": "B", &"ice_crystal_high": "B",
	&"lightning_crystal_low": "D", &"lightning_crystal": "D", &"lightning_crystal_high": "D"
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

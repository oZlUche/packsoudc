extends RefCounted

const GearExpand = preload("res://core/inventory/gear_expand.gd")

const GEAR_ID := &"gear_case"
const BLUE_RARITY := 2
const PURPLE_RARITY := 3
const MIN_LEVEL := 5

static func available(bag: ItemInstance, level: int) -> bool:
	if bag == null or bag.def == null:
		return false
	if bag.def.id != GEAR_ID:
		return false
	if bag.def.rarity != BLUE_RARITY:
		return false
	if level < MIN_LEVEL:
		return false
	return bag.state.get("gear_buckle", false) != true

static func commit(board: GridInventory, ground: ItemStash, bag: ItemInstance, level: int, choice: int) -> bool:
	if not available(bag, level):
		return false
	if choice < -1 or choice > 3:
		return false
	if choice >= 0:
		var left := choice == 2 or choice == 3
		var vertical := choice == 1 or choice == 3
		if not GearExpand.commit(board, ground, bag, left, vertical):
			return false
	_set_purple_private(bag)
	bag.state["gear_buckle"] = true
	return true

static func restore(bag: ItemInstance) -> void:
	if bag == null or bag.def == null:
		return
	if bag.def.id != GEAR_ID:
		return
	if bag.state.get("gear_buckle", false) != true:
		return
	_set_purple_private(bag)

static func _set_purple_private(bag: ItemInstance) -> void:
	var private_def := bag.def.duplicate(true) as ItemDef
	private_def.rarity = PURPLE_RARITY
	bag.def = private_def

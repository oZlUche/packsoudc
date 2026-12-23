extends RefCounted

const GearExpand = preload("res://core/inventory/gear_expand.gd")
const BagGeometry = preload("res://core/inventory/bag_geometry.gd")

const GEAR_ID := &"gear_case"
const PURPLE_RARITY := 3
const GOLD_RARITY := 4
const RED_RARITY := 5
const STAGE_KEY := "gear_evolution"
const ENERGY_KEY := "gear_energy"
const LOSS_KEY := "gear_loss"


static func taken(bag: ItemInstance) -> int:
	if not _valid_gear(bag):
		return 0
	if bag.state.get("gear_buckle", false) != true:
		return 0
	return 1 + _extra_taken(bag)


static func plan(board: GridInventory, bag: ItemInstance, level: int, choice: int) -> Dictionary:
	if not _eligible(board, bag, level, choice):
		return {}
	var count: int = taken(bag)
	if _no_layout(count, choice):
		var dims: Vector4i = BagGeometry.dims(bag)
		if dims == Vector4i.ZERO:
			return {}
		var empty_drops: Array[int] = []
		return {"drops": empty_drops, "origin": bag.origin, "dims": dims}

	var target_dims: Vector4i = _target_dims(bag, count, choice)
	if target_dims == Vector4i.ZERO:
		return {}
	return GearExpand.plan_shape(board, bag, target_dims)


static func commit(board: GridInventory, ground: ItemStash, bag: ItemInstance, level: int, choice: int) -> bool:
	var p: Dictionary = plan(board, bag, level, choice)
	if p.is_empty():
		return false
	var count: int = taken(bag)
	if not _no_layout(count, choice):
		var target_dims: Vector4i = p["dims"]
		if not GearExpand.commit_shape(board, ground, bag, target_dims):
			return false

	_increment_progress(bag)
	if count == 1:
		_set_rarity(bag, GOLD_RARITY)
	elif count == 2:
		_set_rarity(bag, RED_RARITY)

	if choice == 12:
		_set_counter(bag, ENERGY_KEY, _counter(bag, ENERGY_KEY) + 1)
	elif choice == 13:
		_set_counter(bag, LOSS_KEY, _counter(bag, LOSS_KEY) + 1)
	return true


static func restore(bag: ItemInstance) -> void:
	if not _valid_gear(bag):
		return
	_set_counter(bag, ENERGY_KEY, _counter(bag, ENERGY_KEY))
	_set_counter(bag, LOSS_KEY, _counter(bag, LOSS_KEY))
	if bag.state.get("gear_buckle", false) != true:
		return
	var count: int = taken(bag)
	if count <= 1:
		_set_rarity(bag, PURPLE_RARITY)
	elif count == 2:
		_set_rarity(bag, GOLD_RARITY)
	else:
		_set_rarity(bag, RED_RARITY)


static func _eligible(board: GridInventory, bag: ItemInstance, level: int, choice: int) -> bool:
	if board == null or not _valid_gear(bag):
		return false
	if board.get_item(bag.uid) != bag:
		return false
	var count: int = taken(bag)
	if count < 1:
		return false
	if level < (count + 1) * 5:
		return false
	if count == 1:
		return choice == -1 or (choice >= 0 and choice <= 7)
	if count == 2:
		return choice == -1 or (choice >= 0 and choice <= 3) or (choice >= 8 and choice <= 11)
	return (choice >= 0 and choice <= 3) or choice == 12 or choice == 13


static func _no_layout(count: int, choice: int) -> bool:
	if choice == -1 and (count == 1 or count == 2):
		return true
	if count >= 3 and (choice == 12 or choice == 13):
		return true
	return false


static func _target_dims(bag: ItemInstance, count: int, choice: int) -> Vector4i:
	var dims: Vector4i = BagGeometry.dims(bag)
	if dims == Vector4i.ZERO:
		return Vector4i.ZERO
	if count == 1:
		if choice >= 0 and choice <= 3:
			return _increased(dims, choice, 1)
		if choice >= 4 and choice <= 7:
			return _increased(dims, choice - 4, 2)
		return Vector4i.ZERO
	if count == 2:
		if choice >= 0 and choice <= 3:
			return _increased(dims, choice, 1)
		if choice >= 8 and choice <= 11:
			var active_dir: int = (choice - 8) >> 1
			var passive_dir: int = 2 + choice % 2
			var first: Vector4i = _increased(dims, active_dir, 1)
			return _increased(first, passive_dir, 1)
		return Vector4i.ZERO
	if count >= 3 and choice >= 0 and choice <= 3:
		return _increased(dims, choice, 1)
	return Vector4i.ZERO


static func _increased(dims: Vector4i, direction: int, amount: int) -> Vector4i:
	var out: Vector4i = dims
	if direction == 0:
		out.z += amount
	elif direction == 1:
		out.w += amount
	elif direction == 2:
		out.x += amount
	elif direction == 3:
		out.y += amount
	else:
		return Vector4i.ZERO
	return out


static func _valid_gear(bag: ItemInstance) -> bool:
	return bag != null and bag.def != null and bag.def.id == GEAR_ID


static func _extra_taken(bag: ItemInstance) -> int:
	return _state_int(bag.state.get(STAGE_KEY, 0))


static func _counter(bag: ItemInstance, key: String) -> int:
	return _state_int(bag.state.get(key, 0))


static func _state_int(value: Variant) -> int:
	var value_type: int = typeof(value)
	if value_type == TYPE_INT:
		return maxi(0, int(value))
	if value_type == TYPE_FLOAT:
		var f: float = float(value)
		if is_nan(f) or is_inf(f):
			return 0
		return maxi(0, int(floor(f)))
	return 0


static func _increment_progress(bag: ItemInstance) -> void:
	bag.state[STAGE_KEY] = _extra_taken(bag) + 1


static func _set_counter(bag: ItemInstance, key: String, value: int) -> void:
	bag.state[key] = maxi(0, value)


static func _set_rarity(bag: ItemInstance, rarity: int) -> void:
	var private_def: ItemDef = bag.def.duplicate(true) as ItemDef
	if private_def == null:
		return
	private_def.rarity = rarity
	bag.def = private_def

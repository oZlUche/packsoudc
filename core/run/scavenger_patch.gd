extends RefCounted

const PATCH_KEY := 'scav_patch_cells'
const MATERIAL_IDS: Array[StringName] = [StringName('linen_bolt'), StringName('wool_cloth'), StringName('tanned_leather')]
const ScavengerBundle = preload('res://core/run/scavenger_bundle.gd')


static func edges(board: GridInventory, bag: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if board == null or bag == null or bag.def == null or not bag.def.is_bag:
		return out
	var global_cells: Dictionary = {}
	var rotated_cells: Array[Vector2i] = bag.def.cells_rotated(bag.rotation)
	for c_var in rotated_cells:
		var c: Vector2i = c_var as Vector2i
		global_cells[bag.origin + c] = true
	var key_list: Array = global_cells.keys()
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for g_var in key_list:
		var g: Vector2i = g_var as Vector2i
		for off_var in dirs:
			var off: Vector2i = off_var as Vector2i
			var nb: Vector2i = g + off
			if global_cells.has(nb):
				continue
			if not board.in_bounds(nb) or board.is_blocked(nb):
				continue
			if board.bag_at(nb) != GridInventory.EMPTY_UID:
				continue
			if board.cell_uid(nb) != GridInventory.EMPTY_UID:
				continue
			if not out.has(nb):
				out.append(nb)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	return out


static func materials(board: GridInventory) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	var all_items: Array = board.items()
	for inst_var in all_items:
		var inst: ItemInstance = inst_var as ItemInstance
		if inst == null or inst.def == null:
			continue
		if not _is_material_def(inst.def):
			continue
		if board.is_locked(inst.uid) or inst.is_locked_by_player() or inst.is_stone() or inst.is_pinned() or inst.is_benched():
			continue
		out.append(inst)
	return out


static func commit(board: GridInventory, bag: ItemInstance, cell: Vector2i, material: ItemInstance) -> bool:
	if board == null or bag == null or material == null:
		return false
	var shadow: GridInventory = board.layout_copy()
	var shadow_bag: ItemInstance = shadow.get_item(bag.uid) as ItemInstance
	var shadow_material: ItemInstance = shadow.get_item(material.uid) as ItemInstance
	if shadow_bag == null or shadow_material == null:
		return false
	if not _commit_impl(shadow, shadow_bag, cell, shadow_material):
		return false
	return _commit_impl(board, bag, cell, material)


static func restore(bag: ItemInstance) -> void:
	if bag == null or bag.def == null or bag.def.shape == null:
		return
	if not bag.state.has(PATCH_KEY):
		return
	var patch_variant: Variant = bag.state.get(PATCH_KEY, [])
	if not (patch_variant is Array):
		return
	var patch: Array = patch_variant as Array
	var cells: Array[Vector2i] = bag.def.shape.cells.duplicate()
	for raw_variant in patch:
		if not (raw_variant is Array):
			continue
		var raw: Array = raw_variant as Array
		if raw.size() < 2:
			continue
		var v: Vector2i = Vector2i(int(raw[0]), int(raw[1]))
		if not cells.has(v):
			cells.append(v)
	var new_shape: ItemShape = ItemShape.new()
	new_shape.cells = cells
	var new_def: ItemDef = bag.def.duplicate(true) as ItemDef
	new_def.shape = new_shape
	bag.def = new_def


static func clear_bag(bag: ItemInstance) -> void:
	if bag == null or bag.def == null or bag.def.shape == null:
		return
	if not bag.state.has(PATCH_KEY):
		return
	var patch_variant: Variant = bag.state.get(PATCH_KEY, [])
	if not (patch_variant is Array):
		return
	var patch: Array = patch_variant as Array
	var remove_cells: Array[Vector2i] = []
	for raw_variant in patch:
		if not (raw_variant is Array):
			continue
		var raw: Array = raw_variant as Array
		if raw.size() < 2:
			continue
		remove_cells.append(Vector2i(int(raw[0]), int(raw[1])))
	var cells: Array[Vector2i] = []
	for c_var in bag.def.shape.cells:
		var c: Vector2i = c_var as Vector2i
		if not remove_cells.has(c):
			cells.append(c)
	var new_shape: ItemShape = ItemShape.new()
	new_shape.cells = cells
	var new_def: ItemDef = bag.def.duplicate(true) as ItemDef
	new_def.shape = new_shape
	bag.def = new_def
	bag.state.erase(PATCH_KEY)


static func covered(board: GridInventory, it: ItemInstance) -> bool:
	if board == null or it == null or it.def == null:
		return false
	var item_global: Dictionary = {}
	var item_cells: Array[Vector2i] = it.def.cells_rotated(it.rotation)
	for c_var in item_cells:
		var c: Vector2i = c_var as Vector2i
		item_global[it.origin + c] = true
	var bags: Array = board.bags()
	for bag_var in bags:
		var bag_inst: ItemInstance = bag_var as ItemInstance
		var patch_cells: Array[Vector2i] = _patch_global_cells(bag_inst)
		for pc_var in patch_cells:
			var pc: Vector2i = pc_var as Vector2i
			if item_global.has(pc):
				return true
	return false


static func trim(run: RunState, it: ItemInstance, cap: int) -> bool:
	if run == null or it == null or it.def == null:
		return false
	if cap <= 0:
		return false
	var current := it.stack_count()
	if current <= cap:
		return true
	var members_variant: Variant = it.state.get(ScavengerBundle.KEY, [])
	if not (members_variant is Array):
		return false
	var members: Array = (members_variant as Array).duplicate()
	if members.size() != current - 1:
		return false
	var excess := current - cap
	if excess <= 0:
		return true
	if excess > members.size():
		return false
	if run.storage == null:
		return false
	if not _can_store(run.storage, excess):
		return false
	var admitted: Array[ItemInstance] = []
	for i in range(excess):
		if members.is_empty():
			_remove_admitted(run.storage, admitted)
			return false
		var uid := int(members.pop_back())
		var part := ScavengerBundle.single(it, uid)
		if part == null:
			_remove_admitted(run.storage, admitted)
			return false
		if not run.storage.admit(part):
			_remove_admitted(run.storage, admitted)
			return false
		admitted.append(part)
	ScavengerBundle.set_members(it, members)
	if run.board != null and run.board.get_item(it.uid) == it:
		run.board.touch()
	elif run.storage != null and run.storage.get_item(it.uid) == it:
		run.storage.touch()
	return true


static func _commit_impl(board: GridInventory, bag: ItemInstance, cell: Vector2i, material: ItemInstance) -> bool:
	if board == null or bag == null or material == null:
		return false
	if board.get_item(bag.uid) != bag or board.get_item(material.uid) != material:
		return false
	if not board.requires_bag:
		return false
	if bag.def == null or not bag.def.is_bag:
		return false
	if not _is_material_def(material.def):
		return false
	if board.is_locked(material.uid) or material.is_locked_by_player() or material.is_stone() or material.is_pinned() or material.is_benched():
		return false
	if material.stack_count() <= 0:
		return false

	var old_def: ItemDef = bag.def
	var old_shape: ItemShape = old_def.shape
	if old_shape == null:
		return false
	var old_origin: Vector2i = bag.origin
	var old_rot: int = bag.rotation
	var old_cells: Array[Vector2i] = old_shape.cells_rotated(old_rot).duplicate()
	if old_cells.is_empty():
		return false

	if not board.in_bounds(cell) or board.is_blocked(cell):
		return false
	if board.bag_at(cell) != GridInventory.EMPTY_UID:
		return false
	if board.cell_uid(cell) != GridInventory.EMPTY_UID:
		return false
	var old_global: Dictionary = {}
	for c_var in old_cells:
		var c: Vector2i = c_var as Vector2i
		old_global[old_origin + c] = true
	if old_global.has(cell):
		return false
	var adjacent := false
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for off_var in dirs:
		var off: Vector2i = off_var as Vector2i
		if old_global.has(cell + off):
			adjacent = true
			break
	if not adjacent:
		return false

	var candidate_rot: Vector2i = cell - old_origin
	var candidate_raw: Vector2i = old_shape.untransform_point(candidate_rot, old_rot)
	var raw_rotated: Array[Vector2i] = old_cells.duplicate()
	raw_rotated.append(candidate_rot)
	var shift: Vector2i = ItemShape.min_of(raw_rotated)
	var new_origin: Vector2i = old_origin + shift
	var new_rot: int = old_rot
	var new_cells: Array[Vector2i] = old_shape.cells.duplicate()
	if not new_cells.has(candidate_raw):
		new_cells.append(candidate_raw)
	var new_shape: ItemShape = ItemShape.new()
	new_shape.cells = new_cells
	var new_def: ItemDef = old_def.duplicate(true) as ItemDef
	new_def.shape = new_shape

	if not board.can_place_bag(new_shape.cells_rotated(new_rot), new_origin, bag.uid):
		return false

	var old_patch_variant: Variant = bag.state.get(PATCH_KEY, [])
	var old_patch: Array = []
	if old_patch_variant is Array:
		old_patch = (old_patch_variant as Array).duplicate()

	board.begin_batch()
	var payload: Dictionary = board.detach_bag(bag.uid)
	if payload.is_empty():
		board.end_batch()
		return false
	var old_payload_locals: Array = payload['locals'] as Array
	var old_payload_rotation: int = int(payload['rotation'])

	bag.def = new_def
	bag.origin = new_origin
	bag.rotation = new_rot

	var contents: Array = payload['contents'] as Array
	var locals: Array[Dictionary] = []
	for i in range(contents.size()):
		var inst: ItemInstance = contents[i] as ItemInstance
		locals.append(GridInventory.to_local(bag, inst))
	payload['locals'] = locals
	payload['rotation'] = new_rot

	var report: Dictionary = board.attach_bag_shedding(payload, new_origin, new_rot)
	if not bool(report['ok']):
		_rollback_bag(board, payload, old_origin, old_rot, old_def, old_payload_locals, old_payload_rotation)
		board.end_batch()
		return false
	var fallen: Array = report['fallen'] as Array
	if not fallen.is_empty():
		_rollback_bag(board, payload, old_origin, old_rot, old_def, old_payload_locals, old_payload_rotation)
		board.end_batch()
		return false

	var patch_offsets: Array = old_patch.duplicate()
	patch_offsets.append([candidate_raw.x, candidate_raw.y])
	bag.state[PATCH_KEY] = patch_offsets

	if not _consume_one(board, material):
		bag.state[PATCH_KEY] = old_patch
		_rollback_bag(board, payload, old_origin, old_rot, old_def, old_payload_locals, old_payload_rotation)
		board.end_batch()
		return false

	board.end_batch()
	return true


static func _consume_one(board: GridInventory, material: ItemInstance) -> bool:
	if board == null or material == null or material.def == null:
		return false
	if board.get_item(material.uid) != material:
		return false
	var count := material.stack_count()
	if count <= 0:
		return false
	if count == 1:
		return board.remove(material.uid) != null
	if material.state.has(ScavengerBundle.KEY):
		var members: Array = (material.state[ScavengerBundle.KEY] as Array).duplicate()
		if members.size() != count - 1:
			return false
		members.pop_back()
		ScavengerBundle.set_members(material, members)
	else:
		material.set_stack(count - 1)
	board.touch()
	return true


static func _patch_global_cells(bag: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if bag == null or bag.def == null or bag.def.shape == null or not bag.state.has(PATCH_KEY):
		return out
	var patch_variant: Variant = bag.state.get(PATCH_KEY, [])
	if not (patch_variant is Array):
		return out
	var patch: Array = patch_variant as Array
	var shape: ItemShape = bag.def.shape
	for raw_variant in patch:
		if not (raw_variant is Array):
			continue
		var raw: Array = raw_variant as Array
		if raw.size() < 2:
			continue
		var r: Vector2i = Vector2i(int(raw[0]), int(raw[1]))
		var rotated: Vector2i = shape.transform_point(r, bag.rotation)
		out.append(bag.origin + rotated)
	return out


static func _is_material_def(def: ItemDef) -> bool:
	if def == null:
		return false
	return MATERIAL_IDS.has(def.id)


static func _can_store(storage: ItemContainer, count: int) -> bool:
	if storage == null or count <= 0:
		return true
	if storage.has_method('room_for'):
		return bool(storage.call('room_for', count))
	var cap_var: Variant = storage.get('capacity')
	if cap_var is int:
		var cap := int(cap_var)
		if cap > 0:
			return int(storage.item_count()) + count <= cap
	return true


static func _remove_admitted(storage: ItemContainer, admitted: Array[ItemInstance]) -> void:
	for part_var in admitted:
		var part: ItemInstance = part_var as ItemInstance
		storage.remove(part.uid)


static func _rollback_bag(board: GridInventory, payload: Dictionary, old_origin: Vector2i, old_rot: int, old_def: ItemDef, old_locals: Array, old_rotation: int) -> void:
	var bag: ItemInstance = payload['bag'] as ItemInstance
	if board.has_item(bag.uid):
		board.detach_bag(bag.uid)
	bag.def = old_def
	bag.origin = old_origin
	bag.rotation = old_rot
	payload['locals'] = old_locals
	payload['rotation'] = old_rotation
	if not board.attach_bag(payload, old_origin, old_rot):
		push_error('ScavengerPatch: rollback failed')

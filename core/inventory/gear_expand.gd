extends RefCounted

const BagGeometry = preload("res://core/inventory/bag_geometry.gd")

static func _prepare(board: GridInventory, bag: ItemInstance, left: bool, vertical: bool) -> Dictionary:
	if board == null or bag == null or bag.def == null:
		return {}
	if board.get_item(bag.uid) != bag:
		return {}

	var new_dims: Vector4i = BagGeometry.expanded(bag, left, vertical)
	if new_dims.x <= 0 or new_dims.y <= 0 or new_dims.z <= 0 or new_dims.w <= 0:
		return {}

	var final_cells: Array[Vector2i] = _shape_cells(bag, new_dims)
	if final_cells.is_empty():
		return {}

	var exp_dir := _rot_vec(_expansion_dir(left, vertical), bag.rotation)
	var shift := _board_shift(exp_dir)
	var candidate := bag.origin - shift
	var reverse := -exp_dir

	var limit := board.size.x + board.size.y + 2
	var origin := candidate
	var found := false
	for k in range(limit + 1):
		origin = candidate + reverse * k
		if _cells_in_board(board, final_cells, origin):
			found = true
			break
	if not found:
		return {}

	if _has_blocking_pin(board, bag.uid, final_cells, origin):
		return {}

	var drops := _collect_drops(board, bag.uid, final_cells, origin)
	for uid in drops:
		if board.is_locked(uid) or board.get_item(uid).is_pinned():
			return {}
	var local_shift: Vector2i = Vector2i.RIGHT if left and not vertical else Vector2i.ZERO
	return _build_draft(board, bag, new_dims, origin, drops, local_shift)


static func plan(board: GridInventory, bag: ItemInstance, left: bool, vertical: bool) -> Dictionary:
	var p: Dictionary = _prepare(board, bag, left, vertical)
	p.erase("draft")
	return p


static func commit(board: GridInventory, ground: ItemStash, bag: ItemInstance, left: bool, vertical: bool) -> bool:
	var p: Dictionary = _prepare(board, bag, left, vertical)
	return _commit_prepared(board, ground, bag, p)


static func plan_shape(board: GridInventory, bag: ItemInstance, new_dims: Vector4i) -> Dictionary:
	var p: Dictionary = _prepare_dims(board, bag, new_dims)
	if p.is_empty():
		return {}
	var drops: Array = p["drops"]
	var origin: Vector2i = p["origin"]
	return {"drops": drops, "origin": origin, "dims": new_dims}


static func commit_shape(board: GridInventory, ground: ItemStash, bag: ItemInstance, new_dims: Vector4i) -> bool:
	var p: Dictionary = _prepare_dims(board, bag, new_dims)
	return _commit_prepared(board, ground, bag, p)


static func _commit_prepared(board: GridInventory, ground: ItemStash, bag: ItemInstance, p: Dictionary) -> bool:
	if p.is_empty() or ground == null:
		return false
	var drops: Array = p["drops"]
	if not ground.room_for(drops.size()):
		return false
	var draft: GridInventory = p["draft"]
	for uid_value in drops:
		var uid: int = int(uid_value)
		var drop_inst: ItemInstance = board.get_item(uid)
		if drop_inst == null or ground.has_item(uid) or not ground.accepts(drop_inst.def):
			return false

	# 地面全部接收后才发布新布局。保持原实例和 placed_seq，不重发 placed。
	var moved: Array[ItemInstance] = []
	ground.begin_batch()
	for uid_value in drops:
		var uid: int = int(uid_value)
		var inst: ItemInstance = board.get_item(uid)
		moved.append(inst.layout_copy())
		if not ground.insert(inst):
			for old: ItemInstance in moved:
				if ground.has_item(old.uid):
					ground.remove(old.uid)
				var original: ItemInstance = board.get_item(old.uid)
				original.origin = old.origin
				original.container_id = old.container_id
			ground.end_batch()
			return false
	for uid_value in drops:
		var uid: int = int(uid_value)
		board._items.erase(uid)
	for it: ItemInstance in draft.items():
		board.get_item(it.uid).origin = it.origin
	var box: ItemInstance = draft.get_item(bag.uid)
	bag.def = box.def
	bag.rotation = box.rotation
	for key in ["gear_dims", "case_dims"]:     # case_dims：COLLECTOR-07 展示柜走同一条发布路
		if box.state.has(key):
			bag.state[key] = box.state[key]
	board._occ = draft._occ
	board._under = draft._under
	board._bag_owner = draft._bag_owner
	board._roots = draft._roots
	board.touch()
	ground.end_batch()
	return true

static func _shape_cells(bag: ItemInstance, dims: Vector4i) -> Array[Vector2i]:
	var preview := _preview_bag(bag)
	if not BagGeometry.apply(preview, dims):
		return []
	return preview.def.shape.cells_rotated(bag.rotation)

static func _preview_bag(bag: ItemInstance) -> ItemInstance:
	var preview := ItemInstance.create_preview(bag.def, bag.rotation, 1)
	preview.state = bag.state.duplicate(true)
	return preview

static func _expansion_dir(left: bool, vertical: bool) -> Vector2i:
	if vertical:
		return Vector2i(0, 1)
	return Vector2i(-1, 0) if left else Vector2i(1, 0)

static func _rot_vec(v: Vector2i, rot: int) -> Vector2i:
	var q := v
	for i in range(posmod(rot, 4)):
		q = Vector2i(-q.y, q.x)
	return q

static func _unrot_vec(v: Vector2i, rot: int) -> Vector2i:
	var q := v
	for i in range(posmod(rot, 4)):
		q = Vector2i(q.y, -q.x)
	return q

static func _board_shift(exp_dir: Vector2i) -> Vector2i:
	var s := Vector2i.ZERO
	if exp_dir.x < 0:
		s.x = 1
	elif exp_dir.x > 0:
		s.x = 0
	if exp_dir.y < 0:
		s.y = 1
	elif exp_dir.y > 0:
		s.y = 0
	return s

static func _cells_in_board(board: GridInventory, cells: Array, origin: Vector2i) -> bool:
	for c in cells:
		var p: Vector2i = origin + c
		if not board.in_bounds(p) or board.is_blocked(p):
			return false
	return true

static func _has_blocking_pin(board: GridInventory, bag_uid: int, cells: Array, origin: Vector2i) -> bool:
	var inside := board.contents_of(bag_uid)
	for inst in board.items():
		if inst.uid == bag_uid:
			continue
		if inside.has(inst.uid):
			continue
		if not inst.is_pinned():
			continue
		if _cells_overlap(cells, origin, inst.def.cells_rotated(inst.rotation), inst.origin):
			return true
	return false

static func _cells_overlap(a: Array, oa: Vector2i, b: Array, ob: Vector2i) -> bool:
	var set_b := {}
	for c in b:
		set_b[ob + c] = true
	for c in a:
		if set_b.has(oa + c):
			return true
	return false

static func _collect_drops(board: GridInventory, bag_uid: int, cells: Array, origin: Vector2i) -> Array:
	var drops := {}
	var conflict_bags := {}
	for inst in board.items():
		if inst.uid == bag_uid or not board.acts_as_bag(inst.def):
			continue
		if _cells_overlap(cells, origin, inst.def.cells_rotated(inst.rotation), inst.origin):
			conflict_bags[inst.uid] = true
	for uid in conflict_bags:
		drops[uid] = true
		for content_uid in board.contents_of(uid):
			drops[content_uid] = true
		for strad_uid in board.straddlers_of(uid):
			drops[strad_uid] = true
	var out: Array = []
	for uid in drops:
		out.append(int(uid))
	out.sort()
	return out


static func _prepare_dims(board: GridInventory, bag: ItemInstance, new_dims: Vector4i) -> Dictionary:
	if board == null or bag == null or bag.def == null:
		return {}
	if board.get_item(bag.uid) != bag:
		return {}
	var old_dims: Vector4i = BagGeometry.dims(bag)
	if old_dims == Vector4i.ZERO:
		return {}
	if new_dims.x < old_dims.x or new_dims.y < old_dims.y or new_dims.z < old_dims.z or new_dims.w < old_dims.w:
		return {}
	if new_dims.x <= 0 or new_dims.y <= 0 or new_dims.z <= 0 or new_dims.w <= 0:
		return {}

	var final_cells: Array[Vector2i] = _shape_cells(bag, new_dims)
	if final_cells.is_empty():
		return {}

	var left_delta: int = new_dims.x - old_dims.x
	var preview: ItemInstance = _preview_bag(bag)
	if not BagGeometry.apply(preview, new_dims):
		return {}
	var old_shape: ItemShape = bag.def.shape
	var new_shape: ItemShape = preview.def.shape
	var old_anchor_offset: Vector2i = old_shape.transform_point(Vector2i.ZERO, bag.rotation)
	var new_anchor_offset: Vector2i = new_shape.transform_point(Vector2i(left_delta, 0), bag.rotation)
	var anchor: Vector2i = bag.origin + old_anchor_offset - new_anchor_offset
	var candidate: Vector2i = anchor

	var min_cell: Vector2i = final_cells[0]
	var max_cell: Vector2i = final_cells[0]
	for i in range(1, final_cells.size()):
		var cell: Vector2i = final_cells[i]
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)

	var min_x: int = -min_cell.x
	var max_x: int = board.size.x - 1 - max_cell.x
	var min_y: int = -min_cell.y
	var max_y: int = board.size.y - 1 - max_cell.y
	if min_x > max_x or min_y > max_y:
		return {}

	var found: bool = false
	var best_score: int = 0
	var origin: Vector2i = Vector2i.ZERO
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var candidate_origin: Vector2i = Vector2i(x, y)
			if not _cells_in_board(board, final_cells, candidate_origin):
				continue
			var score: int = absi(candidate_origin.x - candidate.x) + absi(candidate_origin.y - candidate.y)
			if not found or score < best_score:
				found = true
				best_score = score
				origin = candidate_origin
	if not found:
		return {}

	if _has_blocking_pin(board, bag.uid, final_cells, origin):
		return {}

	var drops: Array = _collect_drops_all(board, bag.uid, final_cells, origin)
	for uid_value in drops:
		var uid: int = int(uid_value)
		var drop_inst: ItemInstance = board.get_item(uid)
		if drop_inst == null or board.is_locked(uid) or drop_inst.is_pinned():
			return {}

	var local_shift: Vector2i = Vector2i(left_delta, 0)
	var straddler_shift: Vector2i = origin - anchor
	return _build_draft(board, bag, new_dims, origin, drops, local_shift, straddler_shift)


static func _collect_drops_all(board: GridInventory, bag_uid: int, cells: Array, origin: Vector2i) -> Array:
	var excluded: Dictionary = {}
	for uid_value in board.contents_of(bag_uid):
		excluded[int(uid_value)] = true
	for uid_value in board.straddlers_of(bag_uid):
		excluded[int(uid_value)] = true

	var drops: Dictionary = {}
	for inst: ItemInstance in board.items():
		if inst.uid == bag_uid or excluded.has(inst.uid):
			continue
		var inst_cells: Array = inst.def.cells_rotated(inst.rotation)
		if not _cells_overlap(cells, origin, inst_cells, inst.origin):
			continue
		drops[inst.uid] = true
		if board.acts_as_bag(inst.def):
			for content_uid in board.contents_of(inst.uid):
				drops[int(content_uid)] = true
			for strad_uid in board.straddlers_of(inst.uid):
				drops[int(strad_uid)] = true

	var out: Array = []
	for uid_value in drops:
		out.append(int(uid_value))
	out.sort()
	return out


static func _build_draft(board: GridInventory, bag: ItemInstance, new_dims: Vector4i, origin: Vector2i, drops: Array, local_shift: Vector2i, straddler_shift: Vector2i = Vector2i.ZERO) -> Dictionary:
	var draft: GridInventory = board.layout_copy()
	# 先摘单件再摘外包，跨包物只摘一次。
	for flag_value in [false, true]:
		var flag: bool = bool(flag_value)
		for uid_value in drops:
			var uid: int = int(uid_value)
			var inst: ItemInstance = board.get_item(uid)
			if inst == null:
				return {}
			if board.acts_as_bag(inst.def) == flag:
				if draft.remove(uid) == null:
					return {}

	var payload: Dictionary = draft.detach_bag(bag.uid)
	if payload.is_empty():
		return {}
	var box: ItemInstance = payload["bag"]
	if not BagGeometry.apply(box, new_dims) or not draft.place(box, origin, bag.rotation):
		return {}

	var contents: Array = payload["contents"]
	var locals: Array = payload["locals"]
	for i in range(contents.size()):
		var local: Dictionary = locals[i]
		local["origin"] = Vector2i(local["origin"]) + local_shift
		var item: ItemInstance = contents[i]
		var pos: Dictionary = GridInventory.to_global(box, local, item, origin, bag.rotation)
		var item_origin: Vector2i = pos["origin"]
		var item_rot: int = int(pos["rot"])
		if not draft.place(item, item_origin, item_rot):
			return {}

	var straddlers: Array = payload["straddlers"]
	for entry in straddlers:
		var entry_origin: Vector2i = entry.origin
		var entry_rot: int = int(entry.rot)
		var strad_inst: ItemInstance = entry.inst
		if not draft.place(strad_inst, entry_origin + straddler_shift, entry_rot):
			return {}

	return {"drops": drops, "origin": origin, "draft": draft}

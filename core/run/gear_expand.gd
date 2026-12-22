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
	var draft := board.layout_copy()
	# 先摘单件再摘外包，跨包物只摘一次。
	for bags in [false, true]:
		for uid in drops:
			if board.acts_as_bag(board.get_item(uid).def) == bags:
				if draft.remove(uid) == null:
					return {}
	var payload := draft.detach_bag(bag.uid)
	if payload.is_empty():
		return {}
	var box: ItemInstance = payload.bag
	if not BagGeometry.apply(box, new_dims) or not draft.place(box, origin, bag.rotation):
		return {}
	for i in payload.contents.size():
		var local: Dictionary = payload.locals[i]
		# 只在本地左侧加列时移动旧坐标，旋转由 to_global 统一处理。
		if left and not vertical:
			local.origin += Vector2i.RIGHT
		var item: ItemInstance = payload.contents[i]
		var pos := GridInventory.to_global(box, local, item, origin, bag.rotation)
		if not draft.place(item, pos.origin, pos.rot):
			return {}
	for entry in payload.straddlers:
		if not draft.place(entry.inst, entry.origin, entry.rot):
			return {}
	return {"drops": drops, "origin": origin, "draft": draft}


static func plan(board: GridInventory, bag: ItemInstance, left: bool, vertical: bool) -> Dictionary:
	var p := _prepare(board, bag, left, vertical)
	p.erase("draft")
	return p


static func commit(board: GridInventory, ground: ItemStash, bag: ItemInstance, left: bool, vertical: bool) -> bool:
	var p := _prepare(board, bag, left, vertical)
	if p.is_empty() or ground == null or not ground.room_for(p.drops.size()):
		return false
	var draft: GridInventory = p.draft
	for uid in p.drops:
		if ground.has_item(uid) or not ground.accepts(board.get_item(uid).def):
			return false

	# 地面全部接收后才发布新布局。保持原实例和 placed_seq，不重发 placed。
	var moved: Array[ItemInstance] = []
	ground.begin_batch()
	for uid in p.drops:
		var inst := board.get_item(uid)
		moved.append(inst.layout_copy())
		if not ground.insert(inst):
			for old in moved:
				if ground.has_item(old.uid):
					ground.remove(old.uid)
				var original := board.get_item(old.uid)
				original.origin = old.origin
				original.container_id = old.container_id
			ground.end_batch()
			return false
	for uid in p.drops:
		board._items.erase(uid)
	for it: ItemInstance in draft.items():
		board.get_item(it.uid).origin = it.origin
	var box := draft.get_item(bag.uid)
	bag.def = box.def
	bag.state["gear_dims"] = box.state.gear_dims
	board._occ = draft._occ
	board._bag_owner = draft._bag_owner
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

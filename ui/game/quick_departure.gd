extends RefCounted


## 旧清单没有实物编号，只接受仓库中唯一且状态为空的同款。
static func match_cargo(meta: MetaState, board: GridInventory, ch: CharacterDef) -> Dictionary:
	var result := {"rows": [], "error": ""}
	var last_carry = meta.last_carry
	if last_carry == null or not (last_carry is Array):
		result.error = UiText.pick({"zh":"货物历史记录格式错误","en":"Malformed cargo history"})
		return result
	if last_carry.is_empty():
		return result

	var warehouse_items: Array = meta.warehouse.items()
	var id_to_instances := {}
	for inst in warehouse_items:
		var id_str: String = String(inst.def.id)
		if not id_to_instances.has(id_str):
			id_to_instances[id_str] = []
		id_to_instances[id_str].append(inst)

	var carry_records := []
	var selected_instances := []
	var candidate_defs: Array = []
	var seen_ids := {}

	for entry in last_carry:
		if not (entry is Dictionary):
			result.error = UiText.pick({"zh":"货物历史记录包含无效条目","en":"Invalid entry in cargo history"})
			return result
		if not entry.has("id") or not entry.has("origin") or not entry.has("rot"):
			result.error = UiText.pick({"zh":"货物历史记录字段缺失","en":"Missing fields in cargo history"})
			return result
		var id = entry.id
		var origin = entry.origin
		var rot = entry.rot
		if not (id is String) or id.is_empty():
			result.error = UiText.pick({"zh":"货物历史记录ID无效","en":"Invalid ID in cargo history"})
			return result
		if seen_ids.has(id):
			result.error = UiText.pick({"zh":"货物历史记录中物品重复","en":"Duplicate item in cargo history"})
			return result
		seen_ids[id] = true

		if not (origin is Array) or origin.size() != 2:
			result.error = UiText.pick({"zh":"货物历史记录坐标格式错误","en":"Invalid coordinate format in cargo history"})
			return result
		var x_val = origin[0]
		var y_val = origin[1]
		if not _is_integer(x_val) or not _is_integer(y_val):
			result.error = UiText.pick({"zh":"货物历史记录坐标必须是整数","en":"Coordinates must be integers"})
			return result
		var x := int(x_val)
		var y := int(y_val)
		if not _is_integer(rot) or rot < 0 or rot > 3 or abs(x_val) > 2147483647 or abs(y_val) > 2147483647:
			result.error = UiText.pick({"zh":"上回位置或朝向无效","en":"Invalid previous position or rotation"})
			return result
		var rot_int := int(rot)

		if not id_to_instances.has(id):
			result.error = UiText.pick({"zh":"仓库缺少上回物品 · ","en":"Missing storage item · "}) + id
			return result
		var instances: Array = id_to_instances[id]
		if instances.size() != 1:
			result.error = UiText.pick({"zh":"仓库中有多件同款，请手动选择","en":"Item count in warehouse is not exactly 1"})
			return result
		var inst: ItemInstance = instances[0]
		if inst.def.is_bag:
			result.error = UiText.pick({"zh":"物品 %s 是袋子，请手动核对" % Names.of(inst.def), "en":"Item %s is a bag and requires manual review" % Names.of(inst.def)})
			return result
		if inst.def.is_token() or inst.def.is_ticket() or inst.def.is_unique() or not MetaState.keeps(inst.def):
			result.error = UiText.pick({"zh":"物品 %s 不允许携带" % Names.of(inst.def), "en":"Item %s is not allowed" % Names.of(inst.def)})
			return result
		if meta.is_favorite(inst.def.id):
			result.error = UiText.pick({"zh":"物品 %s 是收藏品，请手动核对" % Names.of(inst.def), "en":"Item %s is favorite and requires manual review" % Names.of(inst.def)})
			return result
		if inst.is_locked_by_player():
			result.error = UiText.pick({"zh":"物品 %s 被锁定" % Names.of(inst.def), "en":"Item %s is locked" % Names.of(inst.def)})
			return result
		if not ItemStory.is_plain(inst.state):
			result.error = UiText.pick({"zh":"请手动核对词条和状态 · ", "en":"Review modifiers and state · "}) + Names.of(inst.def)
			return result
		if inst.uid <= 0 or ItemInstance.is_preview_uid(inst.uid):
			result.error = UiText.pick({"zh":"物品 %s 编号无效" % Names.of(inst.def), "en":"Item %s has invalid UID" % Names.of(inst.def)})
			return result

		carry_records.append({"pos": Vector2i(x, y), "rot": rot_int})
		selected_instances.append(inst)
		candidate_defs.append(inst.def)

	var carry_problem: String = ch.carry_problem(candidate_defs)
	if carry_problem != "":
		result.error = UiText.pick({"zh":"角色无法携带这些物品：%s" % carry_problem, "en":"Character cannot carry these items: %s" % carry_problem})
		return result

	var board_layout = board.layout_copy()
	var rows: Array = []
	for i in range(carry_records.size()):
		var rec = carry_records[i]
		var inst = selected_instances[i]
		var inst_layout = inst.layout_copy()
		if not board_layout.place(inst_layout, rec.pos, rec.rot):
			result.error = UiText.pick({"zh":"无法在指定位置放置物品 %s" % Names.of(inst.def), "en":"Cannot place item %s at specified location" % Names.of(inst.def)})
			return result
		rows.append({"item": inst, "at": rec.pos, "rot": rec.rot})

	result.rows = rows
	return result

static func _is_integer(value) -> bool:
	if value is int:
		return true
	if value is float:
		return value == floor(value) and is_finite(value)
	return false


## 仅提交紧接着预检得到的摆法。逐件保存原页、位置与顺序，失败则逆序撤回。
static func stage(meta: MetaState, board: GridInventory, rows: Array) -> bool:
	if rows.is_empty():
		return true
	if meta == null or meta.warehouse == null or board == null:
		return false
	var plans: Array[Dictionary] = []
	var seen: Dictionary = {}
	for row_v: Variant in rows:
		if typeof(row_v) != TYPE_DICTIONARY:
			return false
		var row: Dictionary = row_v
		var plan: Dictionary = _make_plan(meta, board, row, seen)
		if plan.is_empty():
			return false
		plans.append(plan)
	return _commit(meta, board, plans)


static func _make_plan(meta: MetaState, board: GridInventory, row: Dictionary, seen: Dictionary) -> Dictionary:
	if not row.has("item") or not row.has("at") or not row.has("rot"):
		return {}
	var item_v: Variant = row["item"]
	if not (item_v is ItemInstance):
		return {}
	var inst: ItemInstance = item_v as ItemInstance
	if inst == null:
		return {}
	var at_v: Variant = row["at"]
	var rot_v: Variant = row["rot"]
	if typeof(at_v) != TYPE_VECTOR2I or typeof(rot_v) != TYPE_INT:
		return {}
	var at: Vector2i = at_v
	var rot: int = rot_v
	var uid: int = inst.uid
	if seen.has(uid):
		return {}
	if board.has_item(uid):
		return {}
	var current: ItemInstance = meta.warehouse.get_item(uid)
	if current == null or current != inst:
		return {}
	var page: int = meta.warehouse.page_of(uid)
	seen[uid] = true
	return {
		"inst": inst,
		"uid": uid,
		"page": page,
		"origin": inst.origin,
		"rot0": inst.rotation,
		"seq": inst.placed_seq,
		"at": at,
		"rot": rot,
	}


static func _commit(meta: MetaState, board: GridInventory, plans: Array[Dictionary]) -> bool:
	var placed: Array[Dictionary] = []
	for plan: Dictionary in plans:
		var inst: ItemInstance = plan["inst"] as ItemInstance
		var uid: int = plan["uid"]
		var at: Vector2i = plan["at"]
		var rot: int = plan["rot"]
		var taken: ItemInstance = meta.warehouse.remove(uid)
		if taken == null:
			_rollback(meta, board, placed)
			return false
		if taken != inst:
			var page: int = plan["page"]
			var origin: Vector2i = plan["origin"]
			var rot0: int = plan["rot0"]
			if not meta.warehouse.place(taken, origin, rot0, page):
				push_error("stage: failed to return unexpected item uid=%d" % uid)
			_rollback(meta, board, placed)
			return false
		if not board.place(inst, at, rot):
			if not _restore(meta, inst, plan):
				push_error("stage: failed to restore pending item uid=%d" % uid)
			_rollback(meta, board, placed)
			return false
		placed.append(plan)
	return true


static func _rollback(meta: MetaState, board: GridInventory, placed: Array[Dictionary]) -> void:
	for i: int in range(placed.size() - 1, -1, -1):
		var plan: Dictionary = placed[i]
		var uid: int = plan["uid"]
		var at: Vector2i = plan["at"]
		var rot: int = plan["rot"]
		var removed: ItemInstance = board.remove(uid)
		if removed == null:
			push_error("stage: rollback could not remove uid=%d from board" % uid)
			continue
		if not _restore(meta, removed, plan):
			if not board.place(removed, at, rot):
				push_error("stage: rollback lost track of uid=%d" % uid)
			else:
				push_error("stage: rollback kept uid=%d on board" % uid)


static func _restore(meta: MetaState, inst: ItemInstance, plan: Dictionary) -> bool:
	var page: int = plan["page"]
	var origin: Vector2i = plan["origin"]
	var rot0: int = plan["rot0"]
	var seq: int = plan["seq"]
	if not meta.warehouse.place(inst, origin, rot0, page):
		return false
	inst.placed_seq = seq
	return true

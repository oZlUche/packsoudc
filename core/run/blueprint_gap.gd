extends RefCounted

static func inspect_slots(slots: Array, stock: Dictionary, board: GridInventory, same: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var used_uids: Dictionary = {}
	var pending_indices: Array[int] = []
	for i: int in range(slots.size()):
		var slot: Dictionary = slots[i]
		var uid: int = int(slot["uid"])
		var kind: StringName = slot["kind"] as StringName
		var at: Vector2i = slot["at"] as Vector2i
		var rot: int = int(slot["rot"])
		var slot_result: Dictionary = slot.duplicate()
		slot_result["actual"] = 0
		slot_result["status"] = "missing"
		if stock.has(uid):
			var inst: ItemInstance = stock[uid] as ItemInstance
			if inst != null and inst.def.id == kind:
				used_uids[uid] = true
				var board_item: ItemInstance = board.get_item(uid) as ItemInstance
				if board_item != null and board_item.origin == at and board_item.rotation == rot:
					slot_result["status"] = "placed"
					slot_result["actual"] = uid
				else:
					slot_result["status"] = "ready"
					slot_result["actual"] = uid
			else:
				pending_indices.append(i)
		else:
			pending_indices.append(i)
		result.append(slot_result)
	if not same:
		return result
	# 先保留所有已经放对的替代件，避免前面的缺位抢走后面已就位的实物。
	var ids := stock.keys()
	ids.sort()
	for exact in [true, false]:
		for i in pending_indices:
			var row := result[i]
			if row.actual != 0:
				continue
			for uid: int in ids:
				var inst: ItemInstance = stock[uid]
				if used_uids.has(uid) or inst == null or inst.def.id != row.kind:
					continue
				var placed := board.get_item(uid)
				if exact and (placed == null or placed.origin != row.at or placed.rotation != row.rot):
					continue
				used_uids[uid] = true
				row.actual = uid
				row.status = "placed" if exact else "ready"
				break
	return result

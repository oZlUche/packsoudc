extends RefCounted


static func rebuild(board: GridInventory, stock: Dictionary, slots: Array, matched: Array[int], capacity: int) -> GridInventory:
	if board == null or slots.is_empty() or slots.size() != matched.size():
		return null
	var bench: int = stock.size() - matched.size()
	if bench < 0:
		return null
	if capacity > 0 and bench > capacity:
		return null

	var seen: Dictionary = {}
	var ats: Array[Vector2i] = []
	var rots: Array[int] = []
	var bags: Array[int] = []
	var others: Array[int] = []

	for i: int in range(matched.size()):
		var uid: int = matched[i]
		if seen.has(uid) or not stock.has(uid):
			return null
		seen[uid] = i
		var inst: ItemInstance = stock[uid] as ItemInstance
		if inst == null or inst.def == null or inst.uid != uid:
			return null
		var raw: Variant = slots[i]
		if typeof(raw) != TYPE_DICTIONARY:
			return null
		var slot: Dictionary = raw
		var kind_v: Variant = slot.get("kind", null)
		var at_v: Variant = slot.get("at", null)
		var rot_v: Variant = slot.get("rot", null)
		if typeof(kind_v) != TYPE_STRING_NAME and typeof(kind_v) != TYPE_STRING:
			return null
		if typeof(at_v) != TYPE_VECTOR2I or typeof(rot_v) != TYPE_INT:
			return null
		var kind: StringName = StringName(str(kind_v))
		if kind != inst.def.id:
			return null
		var at: Vector2i = at_v
		var rot: int = rot_v
		ats.append(at)
		rots.append(rot)
		if board.acts_as_bag(inst.def):
			bags.append(i)
		else:
			others.append(i)

	for v: Variant in board.items():
		var cur: ItemInstance = v as ItemInstance
		if cur == null:
			continue
		var cuid: int = cur.uid
		var locked: bool = board.is_locked(cuid)
		if not seen.has(cuid):
			if locked or board.keeps(cuid):
				return null
			continue
		if locked:
			var idx: int = seen[cuid]
			if ats[idx] != cur.origin:
				return null
			if posmod(rots[idx], 4) != posmod(cur.rotation, 4):
				return null

	var layout: GridInventory = board.layout_copy()
	if layout == null:
		return null
	layout.clear()

	var order: Array[int] = []
	order.append_array(bags)
	order.append_array(others)

	for idx: int in order:
		var uid: int = matched[idx]
		var on_board: bool = board.has_item(uid)
		var src: ItemInstance = null
		if on_board:
			src = board.get_item(uid) as ItemInstance
		else:
			src = stock[uid] as ItemInstance
		if src == null:
			return null
		var copy: ItemInstance = src.layout_copy()
		if copy == null:
			return null
		if on_board:
			copy.container_id = board.id
		if not layout.place(copy, ats[idx], rots[idx]):
			return null

	return layout

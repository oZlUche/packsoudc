extends RefCounted

const Items := preload("res://core/inventory/star_items.gd")
const ENTRY_IDS: Array[StringName] = [&"knife", &"shortsword", &"whetstone"]
const SIZES: Array[Vector2i] = [Vector2i(4, 2), Vector2i(3, 3), Vector2i(4, 4)]

static func capture(board: RefCounted, identities: Dictionary, db: ItemDatabase) -> Dictionary:
	if board == null or db == null:
		return {}
	var size_v: Variant = board.get("size")
	var items_v: Variant = board.get("_items")
	if not (size_v is Vector2i) or not (items_v is Dictionary):
		return {}
	var bsize: Vector2i = size_v
	if not SIZES.has(bsize):
		return {}
	var items: Dictionary = items_v
	var uids: Array[int] = []
	for key: Variant in identities.keys():
		if not (key is int) or int(key) <= 0 or not (identities[key] is StringName):
			return {}
		uids.append(int(key))
	uids.sort()
	var weight: int = 0
	var entries: Array = []
	for uid: int in uids:
		var id: StringName = identities[uid]
		if not items.has(uid) or not (items[uid] is Dictionary):
			return {}
		var rec: Dictionary = items[uid]
		if not (rec.get("origin") is Vector2i and rec.get("turns") is int and rec.get("cells") is Array \
				and rec.get("elements") is String and rec.get("active") is bool):
			return {}
		var def: ItemDef = db.get_def(id)
		if def == null or def.id != id or not Items.ELEMENTS.has(def.id):
			return {}
		var origin: Vector2i = rec["origin"]
		var turns: int = rec["turns"]
		if turns < 0 or turns > 3:
			return {}
		var elements: String = rec["elements"]
		var expected_el: Variant = Items.ELEMENTS[def.id]
		if not (expected_el is String or expected_el is StringName) or str(expected_el) != elements:
			return {}
		var shape: Array = def.cells_rotated(turns)
		if shape.is_empty():
			return {}
		var lo: Vector2i = Vector2i(2147483647, 2147483647)
		for c: Variant in shape:
			if not (c is Vector2i):
				return {}
			var sc: Vector2i = c
			lo = Vector2i(mini(lo.x, sc.x), mini(lo.y, sc.y))
		var expected: Dictionary = {}
		for c: Variant in shape:
			var sc: Vector2i = c
			expected[sc - lo + origin] = true
		var cells: Array = rec["cells"]
		if expected.size() != shape.size() or cells.size() != expected.size():
			return {}
		var seen: Dictionary = {}
		for c: Variant in cells:
			if not (c is Vector2i):
				return {}
			var cell: Vector2i = c
			if not expected.has(cell) or seen.has(cell):
				return {}
			if cell.x < 0 or cell.y < 0 or cell.x >= bsize.x or cell.y >= bsize.y:
				return {}
			var at: Variant = board.call("uid_at", cell)
			if not (at is int) or int(at) != uid:
				return {}
			seen[cell] = true
		var active: bool = rec["active"]
		if not active:
			continue
		weight += int(ItemWeight.of(def))
		if ENTRY_IDS.has(id):
			entries.append({"uid": uid, "id": id, "origin": origin, "turns": turns})
	return {"weight": weight, "entries": entries}

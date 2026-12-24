extends RefCounted

const TYPE_GEAR := "gear"
const TYPE_METAL := "metal"
const TYPE_POISON := "poison"
const TYPE_FIRE := "fire"
const TYPE_HERB := "herb"


static func classify(it: ItemInstance) -> String:
	if it == null or it.def == null:
		return ""
	var d := it.def
	if d.id == &"brass_gear":
		return TYPE_GEAR
	if not d.tags.has(&"material"):
		return ""
	if d.tags.has(&"poison"):
		return TYPE_POISON
	if d.tags.has(&"fire"):
		return TYPE_FIRE
	if d.material == "herb":
		return TYPE_HERB
	if d.material == "metal":
		return TYPE_METAL
	return ""


static func compile(board: GridInventory, box: ItemInstance, enabled: bool, train: bool) -> Dictionary:
	var result: Dictionary = {}
	if not enabled or board == null or box == null:
		return result
	for uid in board.contents_of(box.uid):
		var it := board.get_item(uid)
		if it == null or not _left_column_only(box, it):
			continue
		var kind := classify(it)
		if not kind.is_empty():
			result[uid] = kind
	if not train:
		return result
	var crossed := _crossed_items(board)
	for raw in board.items():
		var it := raw as ItemInstance
		if it == null:
			continue
		var uid: int = it.uid
		if uid == box.uid or result.has(uid):
			continue
		if it.def == null or board.acts_as_bag(it.def):
			continue
		if crossed.has(uid):
			continue
		if _is_inside(board, it, box.uid):
			continue
		var touching := board.bags_touching(uid)
		if touching.size() != 1:
			continue
		var owner: int = board.bag_of(uid)
		if owner == box.uid or not touching.has(owner):
			continue
		var kind := classify(it)
		if not kind.is_empty():
			result[uid] = kind
	return result


static func _left_column_only(box: ItemInstance, it: ItemInstance) -> bool:
	if box.def == null or it.def == null:
		return false
	var local := GridInventory.to_local(box, it)
	var cells := it.def.cells_rotated(int(local.rot))
	if cells.is_empty():
		return false
	var width := maxi(1, preload("res://core/inventory/bag_geometry.gd").dims(box).x)
	var ox: int = int(local.origin.x)
	for c in cells:
		if c.x + ox < 0 or c.x + ox >= width:
			return false
	return true


static func _is_inside(board: GridInventory, it: ItemInstance, container_uid: int) -> bool:
	if board == null or it == null:
		return false
	return board.bag_of(it.uid) == container_uid


static func _crossed_items(board: GridInventory) -> Dictionary:
	var crossed: Dictionary = {}
	for entry in board.bags():
		var bag_uid := _bag_uid(entry)
		if bag_uid == 0:
			continue
		for uid in board.straddlers_of(bag_uid):
			crossed[uid] = true
	return crossed


static func _bag_uid(entry: Variant) -> int:
	if entry is int:
		return int(entry)
	if entry is ItemInstance:
		return entry.uid
	if entry is Dictionary:
		return int(entry.get("uid", 0))
	return 0

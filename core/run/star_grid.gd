extends RefCounted

const Matcher := preload("res://core/inventory/star_match.gd")

const SIZES := {"ruler": Vector2i(4, 2), "cross": Vector2i(3, 3), "fork": Vector2i(4, 4)}


## 这个型号的几条线，每条是按顺序的本地格；不认识的型号 = 空
static func lanes_of(model: String) -> Array:
	match model:
		"ruler":
			return [_line(Vector2i(0, 0), Vector2i(1, 0), 4)]
		"cross":
			return [_line(Vector2i(0, 1), Vector2i(1, 0), 3), _line(Vector2i(1, 0), Vector2i(0, 1), 3)]
		"fork":
			return [_line(Vector2i(0, 1), Vector2i(1, 0), 4), _line(Vector2i(1, 0), Vector2i(0, 1), 4), _line(Vector2i(0, 0), Vector2i(1, 1), 4)]
	return []


static func read(grid: GridInventory, bag_uid: int, model: String, elements: Dictionary, sealed: Dictionary, recolor: Dictionary = {}) -> Array:
	if grid == null or bag_uid <= 0:
		return []
	var lanes := lanes_of(model)
	if lanes.is_empty():
		return []
	var w: int = SIZES[model].x
	var h: int = SIZES[model].y
	var bag: ItemInstance = grid.get_item(bag_uid)
	if bag == null or bag.def == null or bag.def.shape == null or not bag.def.is_bag:
		return []
	var rot: int = bag.rotation
	if rot < 0 or rot > 3:
		return []
	var shape: Array = bag.def.cells_rotated(0)
	if shape.size() != w * h:
		return []
	var seen: Dictionary = {}
	for v: Variant in shape:
		if typeof(v) != TYPE_VECTOR2I:
			return []
		var c: Vector2i = v
		if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h or seen.has(c):
			return []
		seen[c] = true
	var origin: Vector2i = bag.origin
	for y: int in range(h):
		for x: int in range(w):
			if grid.bag_at(origin + bag.def.shape.transform_point(Vector2i(x, y), rot)) != bag_uid:
				return []
	var out: Array = []
	for lane: Array in lanes:
		var text: String = ""
		var uids: Array[int] = []
		for local: Vector2i in lane:
			var uid: int = grid.cell_uid(origin + bag.def.shape.transform_point(local, rot))
			if uid <= 0 or uid == bag_uid or sealed.has(uid) or uids.has(uid):
				continue
			if grid.bag_of(uid) != bag_uid:
				continue
			var item: ItemInstance = grid.get_item(uid)
			if item == null or item.def == null:
				continue
			var id: StringName = item.def.id
			var raw: Variant = null
			if elements.has(id):
				raw = elements[id]
			elif elements.has(String(id)):
				raw = elements[String(id)]
			var letter: String = _letter(raw, item.rotation)
			if recolor.has(uid) and int(recolor[uid][0]) == out.size():
				letter = String(recolor[uid][1])
			if id == RuleBreakers.BLANK and item == RuleBreakers.blank(grid):
				letter = Matcher.ANY     # UNIQUE-02 空白铭牌
			if letter.is_empty():
				continue
			text += letter
			uids.append(uid)
		out.append({"text": text, "uids": uids})
	return out


static func _line(start: Vector2i, step: Vector2i, n: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i: int in range(n):
		cells.append(start + step * i)
	return cells


static func _letter(raw: Variant, rotation: int) -> String:
	var t: int = typeof(raw)
	if t != TYPE_STRING and t != TYPE_STRING_NAME:
		return ""
	var s: String = str(raw)
	if s.length() < 1 or s.length() > 2:
		return ""
	for i: int in range(s.length()):
		if not "ABCD".contains(s[i]):
			return ""
	if s.length() == 1:
		return s
	return s[posmod(rotation, 2)]

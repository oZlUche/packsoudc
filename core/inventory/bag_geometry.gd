extends RefCounted

const GEAR_ID := &"gear_case"
const MAX_SIDE := 64
const INITIAL_DIMS := Vector4i(1, 2, 2, 2)

static func dims(bag: ItemInstance) -> Vector4i:
	if bag == null or bag.def == null or bag.def.id != GEAR_ID:
		return Vector4i.ZERO
	if bag.state.has("gear_dims"):
		var parsed := _parse_dims(bag.state.get("gear_dims"))
		if parsed.x >= 1:
			return parsed
	return INITIAL_DIMS

static func expanded(bag: ItemInstance, left: bool, vertical: bool) -> Vector4i:
	var d := dims(bag)
	if d == Vector4i.ZERO:
		return Vector4i.ZERO
	var out := d
	if left:
		if vertical:
			out.y += 1
		else:
			out.x += 1
	else:
		if vertical:
			out.w += 1
		else:
			out.z += 1
	return out

static func apply(bag: ItemInstance, d: Vector4i) -> bool:
	if bag == null or bag.def == null or bag.def.id != GEAR_ID:
		return false
	if bag.container_id != 0:
		return false
	if not _valid_dims(d):
		return false
	_install(bag, d)
	bag.state["gear_dims"] = [int(d.x), int(d.y), int(d.z), int(d.w)]
	return true

static func restore(bag: ItemInstance) -> bool:
	if bag == null or bag.def == null or bag.def.id != GEAR_ID:
		return false
	if not bag.state.has("gear_dims"):
		return false
	var d := _parse_dims(bag.state.get("gear_dims"))
	if d.x < 1:
		return false
	_install(bag, d)
	bag.state["gear_dims"] = [int(d.x), int(d.y), int(d.z), int(d.w)]
	if bag.state.get("gear_buckle", false) == true:
		preload("res://core/inventory/gear_buckle.gd").restore(bag)
		preload("res://core/inventory/gear_evolution.gd").restore(bag)
	return true

static func _install(bag: ItemInstance, d: Vector4i) -> void:
	var copy := bag.def.duplicate(true) as ItemDef
	copy.shape = _make_shape(d)
	bag.def = copy

static func _make_shape(d: Vector4i) -> ItemShape:
	var shape := ItemShape.new()
	var cells: Array[Vector2i] = []
	var wl := d.x
	var hl := d.y
	var wr := d.z
	var hr := d.w
	for y in range(hl):
		for x in range(wl):
			cells.append(Vector2i(x, y))
	for y in range(hr):
		for x in range(wr):
			cells.append(Vector2i(wl + x, y))
	shape.cells = cells
	return shape

static func _valid_dims(d: Vector4i) -> bool:
	if d.x < 1 or d.y < 1 or d.z < 1 or d.w < 1:
		return false
	if d.x > MAX_SIDE or d.y > MAX_SIDE or d.z > MAX_SIDE or d.w > MAX_SIDE:
		return false
	if d.x + d.z > MAX_SIDE:
		return false
	if maxi(d.y, d.w) > MAX_SIDE:
		return false
	return true

static func _parse_dims(value: Variant) -> Vector4i:
	if typeof(value) != TYPE_ARRAY:
		return Vector4i(-1, -1, -1, -1)
	var arr: Array = value
	if arr.size() != 4:
		return Vector4i(-1, -1, -1, -1)
	var vals: Array[int] = [0, 0, 0, 0]
	for i in range(4):
		var x: Variant = arr[i]
		var ty := typeof(x)
		if ty != TYPE_INT and ty != TYPE_FLOAT:
			return Vector4i(-1, -1, -1, -1)
		var f: float = float(x)
		if is_nan(f) or is_inf(f):
			return Vector4i(-1, -1, -1, -1)
		if f < 1.0 or f > float(MAX_SIDE):
			return Vector4i(-1, -1, -1, -1)
		if f != floor(f):
			return Vector4i(-1, -1, -1, -1)
		vals[i] = int(f)
	var d := Vector4i(vals[0], vals[1], vals[2], vals[3])
	if not _valid_dims(d):
		return Vector4i(-1, -1, -1, -1)
	return d

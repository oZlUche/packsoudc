## COLLECTOR-07 展示柜的尺寸：记在这一只的状态里（[constant KEY] = [宽, 高]），形状按它现造，定义文件不动。
## 离场时展示柜是配发物，不带出，下一趟照定义重新配一只，尺寸自然回到原样。
extends RefCounted

const KEY := "case_dims"
const MAX_SIDE := 64


## 眼下在棋盘上看到的宽、高（转过九十度的按转过的算）；不是展示柜返回零
static func dims(box: ItemInstance) -> Vector2i:
	if box == null or box.def == null or box.def.shape == null or not box.def.bag_exhibit:
		return Vector2i.ZERO
	var far := Vector2i.ZERO
	for c in box.def.cells_rotated(box.rotation):
		far = far.max(c)
	return far + Vector2i.ONE


## 换成 [param size]（转回零度，宽高就是棋盘上的宽高）。还摆在容器里的不许直接改
static func apply(box: ItemInstance, size: Vector2i) -> bool:
	if dims(box) == Vector2i.ZERO or box.container_id != 0 or not _valid(size):
		return false
	_install(box, size)
	box.rotation = 0
	return true


## 读档：状态里记过尺寸就照着装回去
static func restore(box: ItemInstance) -> void:
	var raw: Variant = box.state.get(KEY)
	if not (raw is Array) or (raw as Array).size() != 2:
		return
	var size := Vector2i(int(raw[0]), int(raw[1]))
	if _valid(size):
		_install(box, size)


static func _valid(size: Vector2i) -> bool:
	return size.x >= 1 and size.y >= 1 and size.x <= MAX_SIDE and size.y <= MAX_SIDE


static func _install(box: ItemInstance, size: Vector2i) -> void:
	var cells: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			cells.append(Vector2i(x, y))
	var shape := ItemShape.new()
	shape.cells = cells
	var def := box.def.duplicate(true) as ItemDef
	def.shape = shape
	box.def = def
	box.state[KEY] = [size.x, size.y]

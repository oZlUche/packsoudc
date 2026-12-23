## 拾荒者补丁包读档：把存在实例状态里的补丁格并回包形（只动这一件的私有定义）。
## 打补丁、拆补丁、负重裁剪这些一局里的动作见 core/run/scavenger_patch.gd；读档还原住在 core/inventory（101 第 5 刀：低层不认识一局）
extends RefCounted

const PATCH_KEY := "scav_patch_cells"


static func restore(bag: ItemInstance) -> void:
	if bag == null or bag.def == null or bag.def.shape == null:
		return
	if not bag.state.has(PATCH_KEY):
		return
	var patch_variant: Variant = bag.state.get(PATCH_KEY, [])
	if not (patch_variant is Array):
		return
	var patch: Array = patch_variant as Array
	var cells: Array[Vector2i] = bag.def.shape.cells.duplicate()
	for raw_variant in patch:
		if not (raw_variant is Array):
			continue
		var raw: Array = raw_variant as Array
		if raw.size() < 2:
			continue
		var v: Vector2i = Vector2i(int(raw[0]), int(raw[1]))
		if not cells.has(v):
			cells.append(v)
	var new_shape: ItemShape = ItemShape.new()
	new_shape.cells = cells
	var new_def: ItemDef = bag.def.duplicate(true) as ItemDef
	new_def.shape = new_shape
	bag.def = new_def

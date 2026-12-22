extends RefCounted

const GearMap := preload("res://core/run/gear_material_map.gd")
const A := preload("res://tests/battle/test_p04_call.gd")


static func run_card(t: TestCase) -> void:
	t.begin("机关师改装材质映射")

	t.eq(GearMap.classify(ItemInstance.create(A._def(&"brass_gear", []))), "gear", "黄铜齿轮按id识别")
	t.eq(GearMap.classify(null), "", "空实例不分类")

	t.eq(GearMap.classify(ItemInstance.create(_mat(&"raw_no_tag", [&"poison"], "herb"))), "", "缺material标签不识别")
	t.eq(GearMap.classify(ItemInstance.create(_mat(&"poison_first", [&"material", &"poison", &"fire"], "herb"))), "poison", "毒优先于火和材质")
	t.eq(GearMap.classify(ItemInstance.create(_mat(&"fire_second", [&"material", &"fire"], "herb"))), "fire", "火标签优先于材质")
	t.eq(GearMap.classify(ItemInstance.create(_mat(&"herb_third", [&"material"], "herb"))), "herb", "草药材质")
	t.eq(GearMap.classify(ItemInstance.create(_mat(&"metal_fourth", [&"material"], "metal"))), "metal", "金属材质")
	t.eq(GearMap.classify(ItemInstance.create(_mat(&"other_mat", [&"material"], "wood"))), "", "不适用材质返回空串")

	for rot in 4:
		var box_def := _bag_def(&"mechanism_box", 3, 2)
		var box := ItemInstance.create(box_def)
		var board := GridInventory.new(Vector2i(10, 9), box.uid + 100000, true)
		t.check(board.place(box, Vector2i(2, 2), rot), "机关匣入盘 %d" % rot)

		var left_def := _mat(&"left_poison", [&"material", &"poison"], "metal")
		var left := _add_local(board, t, box, left_def, Vector2i(0, 0), 0, "左列毒材入匣 %d" % rot)

		var right_def := _mat(&"right_fire", [&"material", &"fire"], "metal")
		var right := _add_local(board, t, box, right_def, Vector2i(1, 0), 0, "右区火材入匣 %d" % rot)

		var inner_def := _mat(&"inner_herb", [&"material"], "herb")
		var inner := _add_local(board, t, box, inner_def, Vector2i(1, 1), 0, "匣内非左列草药入匣 %d" % rot)

		var probe_local: Dictionary = {"origin": _edge_local(rot), "rot": 0}
		var probe_global: Dictionary = GridInventory.to_global(box, probe_local, left, box.origin, box.rotation)
		var edge_cell: Vector2i = probe_global["origin"]
		var box_size := box.def.shape.size_rotated(box.rotation)
		var outer_pos := Vector2i(box.origin.x + box_size.x, edge_cell.y)

		var outer_def := _bag_def(&"outer_bag", 2, 2)
		var outer := _add(board, t, outer_def, outer_pos, 0, "独立外包入盘 %d" % rot)

		var outer_item_def := _mat(&"outer_metal", [&"material"], "metal")
		var outer_item := _add_local(board, t, outer, outer_item_def, Vector2i(1, 1), 0, "外包金属材料入包 %d" % rot)

		var straddle_def := _shape_mat(&"straddle_fire", [&"material", &"fire"], "metal", [Vector2i(0, 0), Vector2i(1, 0)])
		var straddler := _add(board, t, straddle_def, edge_cell, 0, "跨包火材入盘 %d" % rot)

		var count := board.item_count()
		var disabled := GearMap.compile(board, box, false, true)
		t.eq(disabled.size(), 0, "关闭改装时不给任何映射 %d" % rot)

		var boxed := GearMap.compile(board, box, true, false)
		t.eq(boxed.size(), 1, "仅左列计入 %d" % rot)
		t.eq(boxed.get(left.uid, ""), "poison", "左列毒材生效 %d" % rot)
		t.check(not boxed.has(right.uid), "右区材料不计 %d" % rot)
		t.check(not boxed.has(inner.uid), "匣内非左列材料不计 %d" % rot)
		t.check(not boxed.has(outer_item.uid), "关传动不计外包材料 %d" % rot)
		t.check(not boxed.has(straddler.uid), "关传动不计跨包材料 %d" % rot)
		t.check(not boxed.has(box.uid), "机关匣本身不计 %d" % rot)
		t.check(not boxed.has(outer.uid), "外包本身不计 %d" % rot)

		var trained := GearMap.compile(board, box, true, true)
		t.eq(trained.size(), 2, "开传动仅补入完整外包材料 %d" % rot)
		t.eq(trained.get(left.uid, ""), "poison", "传动仍保留左列材料 %d" % rot)
		t.eq(trained.get(outer_item.uid, ""), "metal", "完整落在别的包中的材料计入 %d" % rot)
		t.check(not trained.has(right.uid), "传动仍排除右区材料 %d" % rot)
		t.check(not trained.has(inner.uid), "传动仍排除匣内非左列材料 %d" % rot)
		t.check(not trained.has(straddler.uid), "跨包物品一律排除 %d" % rot)
		t.check(not trained.has(box.uid), "机关匣本身一律排除 %d" % rot)
		t.check(not trained.has(outer.uid), "外包本身一律排除 %d" % rot)

		t.eq(board.item_count(), count, "编译不改棋盘 %d" % rot)
		t.eq(GearMap.compile(board, null, true, true).size(), 0, "无匣不产出 %d" % rot)

	var partial_box_def := _bag_def(&"partial_box", 3, 2)
	var partial_box := ItemInstance.create(partial_box_def)
	var partial_board := GridInventory.new(Vector2i(8, 6), partial_box.uid + 200000, true)
	t.check(partial_board.place(partial_box, Vector2i(2, 2), 0), "偏列测试机关匣入盘")
	var partial_def := _shape_mat(&"left_cross", [&"material"], "herb", [Vector2i(0, 0), Vector2i(1, 0)])
	_add_local(partial_board, t, partial_box, partial_def, Vector2i(0, 1), 0, "跨出左列的材料入匣")
	t.eq(GearMap.compile(partial_board, partial_box, true, false).size(), 0, "未完全落在左列的材料不计")
	t.eq(GearMap.compile(partial_board, partial_box, true, true).size(), 0, "传动也不把匣内跨列材料当外包")


static func _mat(id: StringName, tags: Array, material: String) -> ItemDef:
	var d := A._def(id, [])
	d.tags.clear()
	for tag in tags:
		d.tags.append(StringName(tag))
	d.material = material
	return d


static func _shape_mat(id: StringName, tags: Array, material: String, points: Array) -> ItemDef:
	var d := _mat(id, tags, material)
	var cells: Array[Vector2i] = []
	for p in points:
		cells.append(Vector2i(p))
	d.shape.cells = cells
	return d


static func _bag_def(id: StringName, w: int, h: int) -> ItemDef:
	var d := A._def(id, [])
	d.is_bag = true
	var cells: Array[Vector2i] = []
	for y in range(h):
		for x in range(w):
			cells.append(Vector2i(x, y))
	d.shape.cells = cells
	return d


static func _add(board: GridInventory, t: TestCase, def: ItemDef, at: Vector2i, rot: int, label: String) -> ItemInstance:
	var it := ItemInstance.create(def)
	t.check(board.place(it, at, rot), label)
	return it


static func _add_local(board: GridInventory, t: TestCase, bag: ItemInstance, def: ItemDef, local_origin: Vector2i, local_rot: int, label: String) -> ItemInstance:
	var it := ItemInstance.create(def)
	var local: Dictionary = {"origin": local_origin, "rot": local_rot}
	var mapped: Dictionary = GridInventory.to_global(bag, local, it, bag.origin, bag.rotation)
	var at: Vector2i = mapped["origin"]
	var rot: int = int(mapped["rot"])
	t.check(board.place(it, at, rot), label)
	return it


static func _edge_local(rot: int) -> Vector2i:
	match posmod(rot, 4):
		0:
			return Vector2i(2, 0)
		1:
			return Vector2i(2, 0)
		2:
			return Vector2i(0, 1)
		3:
			return Vector2i(2, 1)
	return Vector2i.ZERO

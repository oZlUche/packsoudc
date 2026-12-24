extends RefCounted

const BagGeometry := preload("res://core/inventory/bag_geometry.gd")
const A := preload("res://tests/battle/test_p04_call.gd")

static func run_card(t: TestCase) -> void:
	var gear_def := _gear_def()
	var bag := ItemInstance.create(gear_def)
	t.eq(BagGeometry.dims(bag), Vector4i(1, 2, 2, 2), "初始左1x2右2x2")
	t.eq(BagGeometry.expanded(bag, true, false), Vector4i(2, 2, 2, 2), "左区横扩")
	t.eq(BagGeometry.expanded(bag, true, true), Vector4i(1, 3, 2, 2), "左区纵扩")
	t.eq(BagGeometry.expanded(bag, false, false), Vector4i(1, 2, 3, 2), "右区横扩")
	t.eq(BagGeometry.expanded(bag, false, true), Vector4i(1, 2, 2, 3), "右区纵扩")
	t.eq(BagGeometry.dims(bag), Vector4i(1, 2, 2, 2), "expanded不修改实例")

	var corner := ItemInstance.create(_gear_def())
	var corner_d := BagGeometry.expanded(corner, true, true)
	t.check(BagGeometry.apply(corner, corner_d), "缺角扩容套用")
	var shape := corner.def.shape
	t.eq(shape.cells.size(), 7, "缺角形状七格")
	t.check(not shape.cells.has(Vector2i(1, 2)), "右下第一格不占地")
	t.check(not shape.cells.has(Vector2i(2, 2)), "右下第二格不占地")
	t.check(shape.cells.has(Vector2i(0, 2)), "左区向下延伸")
	var rotated := shape.cells_rotated(1)
	t.eq(rotated.size(), 7, "旋转后仍七格")
	t.eq(shape.size_rotated(1), Vector2i(3, 3), "旋转后包围盒")
	t.check(not rotated.has(Vector2i(0, 1)), "旋转后缺角一")
	t.check(not rotated.has(Vector2i(0, 2)), "旋转后缺角二")

	var chain := ItemInstance.create(_gear_def())
	t.check(BagGeometry.apply(chain, BagGeometry.expanded(chain, true, false)), "连续左横扩")
	t.eq(BagGeometry.dims(chain), Vector4i(2, 2, 2, 2), "连续左横扩尺寸")
	t.check(BagGeometry.apply(chain, BagGeometry.expanded(chain, false, false)), "连续右横扩")
	t.eq(BagGeometry.dims(chain), Vector4i(2, 2, 3, 2), "连续右横扩尺寸")
	t.check(BagGeometry.apply(chain, BagGeometry.expanded(chain, false, true)), "连续右纵扩")
	t.eq(BagGeometry.dims(chain), Vector4i(2, 2, 3, 3), "连续右纵扩尺寸")
	t.check(BagGeometry.apply(chain, BagGeometry.expanded(chain, true, true)), "连续左纵扩")
	t.eq(BagGeometry.dims(chain), Vector4i(2, 3, 3, 3), "连续左纵扩尺寸")
	t.eq(chain.def.shape.cells.size(), 15, "连续扩容总面积")

	var shared := _gear_def()
	var a := ItemInstance.create(shared)
	var b := ItemInstance.create(shared)
	t.eq(shared.shape.cells.size(), 6, "共享模板初始六格")
	t.check(BagGeometry.apply(a, Vector4i(2, 2, 2, 2)), "隔离a扩容")
	t.eq(shared.shape.cells.size(), 6, "共享模板未被修改")
	t.eq(b.def, shared, "b仍引用共享模板")
	t.eq(BagGeometry.dims(b), Vector4i(1, 2, 2, 2), "b尺寸不受影响")
	t.check(a.def != shared, "a已换私有副本")
	var first_def: ItemDef = a.def
	t.eq(first_def.shape.cells.size(), 8, "a第一次扩容八格")
	t.check(BagGeometry.apply(a, Vector4i(1, 3, 2, 2)), "a再次扩容")
	t.eq(first_def.shape.cells.size(), 8, "旧副本未被修改")
	t.eq(a.def.shape.cells.size(), 7, "a新副本七格")

	var json_bag := ItemInstance.create(_gear_def())
	var json_text := JSON.stringify({"gear_dims": [2, 3, 2, 2]})
	var parsed = JSON.parse_string(json_text)
	t.check(typeof(parsed) == TYPE_DICTIONARY, "JSON解析成功")
	json_bag.state["gear_dims"] = parsed["gear_dims"]
	t.check(BagGeometry.restore(json_bag), "JSON往返恢复成功")
	t.eq(BagGeometry.dims(json_bag), Vector4i(2, 3, 2, 2), "JSON往返尺寸")
	t.eq(json_bag.def.shape.cells.size(), 10, "JSON往返缺角面积")
	t.check(not json_bag.def.shape.cells.has(Vector2i(2, 2)), "JSON缺角一")
	t.check(not json_bag.def.shape.cells.has(Vector2i(3, 2)), "JSON缺角二")
	t.eq(typeof(json_bag.state["gear_dims"][0]), TYPE_INT, "恢复后写回普通int数组")

	var no_rec := ItemInstance.create(gear_def)
	t.check(not BagGeometry.restore(no_rec), "无记录不恢复")
	t.eq(no_rec.def, gear_def, "无记录不改定义")

	var other_def: ItemDef = A._def(&"other_bag", [])
	var other := ItemInstance.create(other_def)
	t.eq(BagGeometry.dims(other), Vector4i.ZERO, "非匣尺寸归零")
	t.check(not BagGeometry.apply(other, Vector4i(1, 2, 2, 2)), "非匣拒绝套用")
	t.eq(other.def, other_def, "非匣定义不变")

	var bad := ItemInstance.create(_gear_def())
	var bad_before: ItemDef = bad.def
	t.check(not BagGeometry.apply(bad, Vector4i(0, 2, 2, 2)), "零宽拒绝")
	t.check(not BagGeometry.apply(bad, Vector4i(32, 2, 33, 2)), "总宽超限拒绝")
	t.check(not BagGeometry.apply(bad, Vector4i(1, 65, 2, 2)), "高度超限拒绝")
	t.check(not BagGeometry.apply(bad, Vector4i(1, 2, 2, -1)), "负值拒绝")
	t.eq(bad.def, bad_before, "非法套用不改定义")
	t.check(not bad.state.has("gear_dims"), "非法套用不写记录")

	var huge := ItemInstance.create(_gear_def())
	var huge_before: ItemDef = huge.def
	huge.state["gear_dims"] = [1, 2, 999999999, 2]
	t.check(not BagGeometry.restore(huge), "超大非法恢复拒绝")
	t.eq(huge.def, huge_before, "超大非法恢复不改定义")
	t.eq(BagGeometry.dims(huge), Vector4i(1, 2, 2, 2), "超大非法记录回退初始")

	var short := ItemInstance.create(gear_def)
	short.state["gear_dims"] = [1, 2, 2]
	t.check(not BagGeometry.restore(short), "长度不足拒绝")
	t.eq(short.def, gear_def, "长度不足不改定义")

	var frac := ItemInstance.create(gear_def)
	frac.state["gear_dims"] = [1.5, 2, 2, 2]
	t.check(not BagGeometry.restore(frac), "非整数拒绝")
	t.eq(frac.def, gear_def, "非整数不改定义")

	var text := ItemInstance.create(gear_def)
	text.state["gear_dims"] = "bad"
	t.check(not BagGeometry.restore(text), "非数组拒绝")
	t.eq(text.def, gear_def, "非数组不改定义")

static func _gear_def() -> ItemDef:
	var d: ItemDef = A._def(&"gear_case", [])
	d.shape = _initial_shape()
	return d

static func _initial_shape() -> ItemShape:
	var s := ItemShape.new()
	var cells: Array[Vector2i] = []
	for y in range(2):
		cells.append(Vector2i(0, y))
	for y in range(2):
		for x in range(2):
			cells.append(Vector2i(1 + x, y))
	s.cells = cells
	return s


static func run_geometry_restore(t: TestCase) -> void:
	var db := ItemDatabase.new()
	db.load_dir()
	var template := db.get_def(&"gear_case")
	for rot in 4:
		var board := GridInventory.new(Vector2i(6, 6), 0, true)
		var box := ItemInstance.create(template)
		t.check(BagGeometry.apply(box, Vector4i(2, 2, 3, 3)), "两区扩展的独立几何夹具")
		t.check(board.place(box, Vector2i.ZERO, rot), "旋转摆放")
		var mat := ItemInstance.create(db.get_def(&"miasma_sac"))
		var p := box.def.shape.transform_point(Vector2i(1, 0), rot)
		t.check(board.place(mat, p), "新增从动列可放材料")
		var q := box.def.shape.transform_point(Vector2i(4, 2), rot)
		var right := ItemInstance.create(db.get_def(&"brass_gear"))
		t.check(board.place(right, q), "新增主动行列可共同占格")
		var restored := GridInventory.from_dict(JSON.parse_string(JSON.stringify(board.to_dict())), db)
		var copy := restored.get_item(box.uid)
		t.check(copy != null, "读档恢复实例")
		if copy == null:
			continue
		t.eq(restored.cell_uid(p), mat.uid, "左区归属")
		t.eq(restored.cell_uid(q), right.uid, "右区归属")
		t.eq(copy.def.shape.cell_count(), 13, "先恢复缺角再落位")
		t.eq(template.shape.cell_count(), 6, "模板隔离")
		var materials := preload("res://core/run/gear_material_map.gd").compile(restored, copy, true, false)
		t.eq(materials.get(mat.uid), "poison", "新从动列编译")
		t.check(not materials.has(right.uid), "右区不误判")

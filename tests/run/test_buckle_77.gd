extends RefCounted

const GearBuckle = preload("res://core/inventory/gear_buckle.gd")
const BagGeometry = preload("res://core/inventory/bag_geometry.gd")
const GearExpandTest = preload("res://tests/run/test_move_75.gd")

static func run_card(t: TestCase) -> void:
	t.begin("gear_buckle")
	_test_available_and_upgrade(t)
	_test_rejections(t)
	_test_template_isolation(t)
	_test_repeat(t)
	_test_restore(t)
	_test_expansions(t)
	_test_same_side(t)

static func _test_available_and_upgrade(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(8, 8), 700, true)
	var ground := ItemStash.new(701)
	var bag := _blue_case(1, 2, 2, 2)
	t.check(board.place(bag, Vector2i(2, 2), 0), "放置蓝色机关匣")
	t.check(GearBuckle.available(bag, 5), "5级蓝色未取可用")
	t.check(GearBuckle.available(bag, 9), "高等级蓝色未取可用")
	t.check(not GearBuckle.available(bag, 4), "低于5级不可用")
	t.check(GearBuckle.commit(board, ground, bag, 5, -1), "仅升品提交成功")
	t.eq(bag.def.rarity, 3, "升品后稀有度为紫")
	t.check(bag.state.get("gear_buckle", false) == true, "记录已取标记")
	t.check(not GearBuckle.available(bag, 5), "已取后不可再用")
	t.eq(bag.origin, Vector2i(2, 2), "仅升品不移动原点")
	t.eq(BagGeometry.dims(bag), Vector4i(1, 2, 2, 2), "仅升品不改变几何")

static func _test_rejections(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(8, 8), 702, true)
	var ground := ItemStash.new(703)
	t.check(not GearBuckle.available(null, 5), "空实例不可用")
	var other := ItemInstance.create(GearExpandTest._item_def())
	t.check(not GearBuckle.available(other, 5), "其他道具不可用")
	var purple_template := _blue_template()
	purple_template.rarity = 3
	var purple := ItemInstance.create(purple_template)
	t.check(not GearBuckle.available(purple, 5), "紫色机关匣不可重复升品")

	var raw_template := _blue_template()
	var raw := ItemInstance.create(raw_template)
	t.check(not GearBuckle.commit(board, ground, raw, 4, -1), "等级不足提交失败")
	t.check(not GearBuckle.commit(board, ground, raw, 5, -2), "非法选择下界失败")
	t.check(not GearBuckle.commit(board, ground, raw, 5, 4), "非法选择上界失败")
	t.eq(raw.def.rarity, 2, "失败不改稀有度")
	t.check(not raw.state.has("gear_buckle"), "失败不写已取标记")
	t.check(GearBuckle.available(raw, 5), "失败后仍可用")

	var tiny_board := GridInventory.new(Vector2i(2, 2), 704, true)
	var tiny_ground := ItemStash.new(705)
	var tiny := _blue_case(1, 1, 1, 1)
	t.check(tiny_board.place(tiny, Vector2i(0, 0), 0), "小盘放置机关匣")
	t.check(not GearBuckle.commit(tiny_board, tiny_ground, tiny, 5, 0), "几何扩展失败拒绝提交")
	t.eq(tiny.def.rarity, 2, "扩展失败不改稀有度")
	t.check(not tiny.state.has("gear_buckle"), "扩展失败不写已取标记")
	t.eq(BagGeometry.dims(tiny), Vector4i(1, 1, 1, 1), "扩展失败不改几何")
	t.check(tiny_board.has_item(tiny.uid), "扩展失败棋盘不变")
	t.check(GearBuckle.available(tiny, 5), "扩展失败后仍可用")

static func _test_template_isolation(t: TestCase) -> void:
	var template := _blue_template()
	var first := ItemInstance.create(template)
	var second := ItemInstance.create(template)
	var board := GridInventory.new(Vector2i(8, 8), 706, true)
	var ground := ItemStash.new(707)
	t.check(GearBuckle.commit(board, ground, first, 5, -1), "模板实例升品成功")
	t.eq(first.def.rarity, 3, "实例变为紫色")
	t.eq(template.rarity, 2, "原模板保持蓝色")
	t.eq(second.def.rarity, 2, "同模板另一实例保持蓝色")
	t.check(first.state.get("gear_buckle", false) == true, "升品实例写入标记")
	t.check(not second.state.has("gear_buckle"), "另一实例不共享标记")

static func _test_repeat(t: TestCase) -> void:
	var template := _blue_template()
	var bag := ItemInstance.create(template)
	var board := GridInventory.new(Vector2i(8, 8), 708, true)
	var ground := ItemStash.new(709)
	t.check(GearBuckle.commit(board, ground, bag, 5, -1), "首次升品成功")
	t.check(not GearBuckle.commit(board, ground, bag, 5, -1), "重复升品拒绝")
	t.check(not GearBuckle.commit(board, ground, bag, 5, 0), "已取后扩展拒绝")
	t.eq(bag.def.rarity, 3, "重复提交保持紫色")
	t.check(bag.state.get("gear_buckle", false) == true, "重复提交保持标记")
	t.eq(ground.item_count(), 0, "重复提交不产生掉落")

static func _test_restore(t: TestCase) -> void:
	var template := _blue_template()
	var loaded := ItemInstance.create(template)
	loaded.state["gear_dims"] = [2, 2, 2, 2]
	loaded.state["gear_buckle"] = true
	t.check(BagGeometry.restore(loaded), "读档先恢复几何")
	GearBuckle.restore(loaded)
	t.eq(BagGeometry.dims(loaded), Vector4i(2, 2, 2, 2), "恢复几何保持不变")
	t.eq(loaded.def.rarity, 3, "读档恢复紫色")
	t.check(loaded.state.get("gear_buckle", false) == true, "读档保留已取标记")
	t.eq(template.rarity, 2, "读档不改模板")
	GearBuckle.restore(loaded)
	t.eq(loaded.def.rarity, 3, "重复读档恢复仍为紫色")

	var plain := ItemInstance.create(template)
	GearBuckle.restore(plain)
	t.eq(plain.def.rarity, 2, "无标记实例不恢复紫色")
	GearBuckle.restore(null)     # 空实例读档不报错（报错由测试框架记成 SCRIPT ERROR）

static func _test_expansions(t: TestCase) -> void:
	var expected := [
		Vector4i(1, 2, 3, 2),
		Vector4i(1, 2, 2, 3),
		Vector4i(2, 2, 2, 2),
		Vector4i(1, 3, 2, 2),
	]
	for choice in range(4):
		var board := GridInventory.new(Vector2i(12, 9), 720 + choice, true)
		var ground := ItemStash.new(730 + choice)
		var bag := _blue_case(1, 2, 2, 2)
		t.check(board.place(bag, Vector2i(2, 2), 0), "放置扩展用机关匣 choice=%d" % choice)
		t.check(GearBuckle.commit(board, ground, bag, 5, choice), "扩展并升品成功 choice=%d" % choice)
		t.eq(BagGeometry.dims(bag), expected[choice], "扩展尺寸正确 choice=%d" % choice)
		t.eq(bag.def.rarity, 3, "扩展后变为紫色 choice=%d" % choice)
		t.check(bag.state.get("gear_buckle", false) == true, "扩展后写入标记 choice=%d" % choice)
		t.check(not GearBuckle.available(bag, 5), "扩展后不可重复取用 choice=%d" % choice)

static func _test_same_side(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(12, 9), 740, true)
	var ground := ItemStash.new(741)
	var main_bag := _blue_case(1, 2, 2, 2)
	t.check(board.place(main_bag, Vector2i(2, 2), 0), "放置同侧验证主匣")
	var left_outer := _blue_case(1, 1, 1, 1)
	var right_outer := _blue_case(1, 1, 1, 1)
	t.check(board.place(left_outer, Vector2i(0, 2), 0), "放置左侧非同侧障碍")
	t.check(board.place(right_outer, Vector2i(5, 2), 0), "放置右侧同侧障碍")
	t.check(GearBuckle.commit(board, ground, main_bag, 5, 0), "主动横扩同侧提交成功")
	t.eq(BagGeometry.dims(main_bag), Vector4i(1, 2, 3, 2), "主动横扩在右侧增宽")
	t.check(board.has_item(left_outer.uid), "左侧非同侧障碍保留")
	t.check(not board.has_item(right_outer.uid), "右侧同侧障碍离开棋盘")
	t.check(ground.has_item(right_outer.uid), "右侧同侧障碍落在地上")
	t.eq(ground.item_count(), 1, "同侧验证仅掉落1件")
	t.eq(main_bag.def.rarity, 3, "同侧验证同时升为紫色")
	t.check(board.has_item(main_bag.uid), "同侧验证主匣仍在棋盘")

static func _blue_template() -> ItemDef:
	var def: ItemDef = GearExpandTest._item_def()
	def.id = &"gear_case"
	def.is_bag = true
	def.rarity = 2
	return def

static func _blue_case(lw: int, lh: int, rw: int, rh: int) -> ItemInstance:
	var bag: ItemInstance = GearExpandTest._gear_case(lw, lh, rw, rh)
	bag.def.rarity = 2
	return bag

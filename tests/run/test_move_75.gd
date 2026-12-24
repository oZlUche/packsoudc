extends RefCounted

const GearExpand = preload("res://core/inventory/gear_expand.gd")
const BagGeometry = preload("res://core/inventory/bag_geometry.gd")

static func run_card(t: TestCase) -> void:
	t.begin("gear_expand")
	_test_left_expand(t)
	_test_right_and_vertical(t)
	_test_boundary_shift(t)
	_test_conflict_drops(t)
	_test_capacity_reject(t)
	_test_impossible_direction(t)
	_test_vertical_pendulum(t)
	_test_rotation_plan(t)

static func _test_left_expand(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(12, 9), 600, true)
	var ground := ItemStash.new(601)
	var bag := _gear_case(1, 2, 2, 2)
	t.check(board.place(bag, Vector2i(2, 2), 0), "放置主匣")
	var p := GearExpand.plan(board, bag, true, false)
	t.eq(p.origin, Vector2i(1, 2), "左扩原点左移")
	t.eq(p.drops.size(), 0, "左扩无掉落")
	t.check(GearExpand.commit(board, ground, bag, true, false), "提交左扩")
	t.eq(BagGeometry.dims(bag), Vector4i(2, 2, 2, 2), "左区宽变为2")
	t.eq(bag.origin, Vector2i(1, 2), "提交后原点")

static func _test_right_and_vertical(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(12, 9), 602, true)
	var ground := ItemStash.new(603)
	var bag := _gear_case(1, 2, 2, 2)
	board.place(bag, Vector2i(2, 2), 0)
	t.check(GearExpand.commit(board, ground, bag, false, false), "提交右扩")
	t.eq(BagGeometry.dims(bag), Vector4i(1, 2, 3, 2), "右区宽变为3")

	var board2 := GridInventory.new(Vector2i(12, 9), 604, true)
	var ground2 := ItemStash.new(605)
	var bag2 := _gear_case(1, 2, 2, 2)
	board2.place(bag2, Vector2i(2, 2), 0)
	t.check(GearExpand.commit(board2, ground2, bag2, false, true), "提交右区纵扩")
	t.eq(BagGeometry.dims(bag2), Vector4i(1, 2, 2, 3), "右区高变为3")

static func _test_boundary_shift(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(6, 6), 606, true)
	var ground := ItemStash.new(607)
	var bag := _gear_case(1, 2, 2, 2)
	t.check(board.place(bag, Vector2i(0, 0), 0), "贴左边放置")
	var p := GearExpand.plan(board, bag, true, false)
	t.eq(p.origin, Vector2i(0, 0), "贴边左扩反向平移回0")
	t.check(GearExpand.commit(board, ground, bag, true, false), "提交贴边左扩")
	t.eq(bag.origin, Vector2i(0, 0), "最终原点")
	t.eq(BagGeometry.dims(bag), Vector4i(2, 2, 2, 2), "贴边左扩成功")

static func _test_conflict_drops(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(12, 9), 608, true)
	var ground := ItemStash.new(609)
	var main_bag := _gear_case(1, 2, 2, 2)
	t.check(board.place(main_bag, Vector2i(2, 2), 0), "主匣放置")
	var outer := _gear_case(1, 1, 1, 1)
	t.check(board.place(outer, Vector2i(0, 2), 0), "外包放置")
	var item := ItemInstance.create(_item_def())
	t.check(board.place(item, Vector2i(1, 2), 0), "外包内放道具")

	var p := GearExpand.plan(board, main_bag, true, false)
	t.eq(p.drops.size(), 2, "弹出外包和道具")
	t.check(p.drops.has(outer.uid), "drops含外包uid")
	t.check(p.drops.has(item.uid), "drops含道具uid")

	t.check(GearExpand.commit(board, ground, main_bag, true, false), "提交冲突左扩")
	t.check(ground.has_item(outer.uid), "外包掉地上")
	t.check(ground.has_item(item.uid), "道具掉地上")
	t.check(not board.has_item(outer.uid), "外包不在棋盘")
	t.check(not board.has_item(item.uid), "道具不在棋盘")
	t.check(board.has_item(main_bag.uid), "主匣仍在棋盘")
	t.eq(ground.item_count(), 2, "地上2件")
	t.eq(board.item_count(), 1, "棋盘只剩主匣")

static func _test_capacity_reject(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(12, 9), 610, true)
	var ground := ItemStash.new(611, 1)
	var main_bag := _gear_case(1, 2, 2, 2)
	board.place(main_bag, Vector2i(2, 2), 0)
	var outer := _gear_case(1, 1, 1, 1)
	board.place(outer, Vector2i(0, 2), 0)
	var item := ItemInstance.create(_item_def())
	board.place(item, Vector2i(1, 2), 0)

	t.check(not GearExpand.commit(board, ground, main_bag, true, false), "容量不足拒绝")
	t.check(board.has_item(main_bag.uid) and board.has_item(outer.uid) and board.has_item(item.uid), "棋盘不变")
	t.eq(ground.item_count(), 0, "地面不变")

static func _test_impossible_direction(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(2, 2), 612, true)
	var bag := _gear_case(1, 1, 1, 1)
	t.check(board.place(bag, Vector2i(0, 0), 0), "小盘放置")
	t.eq(GearExpand.plan(board, bag, true, false), {}, "空棋盘也放不下左扩")

static func _test_vertical_pendulum(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(8, 8), 613, true)
	var ground := ItemStash.new(614)
	var bag := _gear_case(1, 2, 2, 2)
	board.place(bag, Vector2i(2, 2), 0)
	t.check(GearExpand.commit(board, ground, bag, true, true), "左区纵扩提交")
	t.eq(BagGeometry.dims(bag), Vector4i(1, 3, 2, 2), "左区高变为3")
	var pole := ItemInstance.create(_rect_item(&"pendulum", 1, 3))
	t.check(board.place(pole, Vector2i(2, 2), 0), "1×3可装入左区")

static func _test_rotation_plan(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(12, 12), 615, true)
	var bag := _gear_case(1, 2, 2, 2)
	t.check(board.place(bag, Vector2i(2, 2), 1), "旋转90度放置")
	var p := GearExpand.plan(board, bag, true, false)
	t.eq(p.origin, Vector2i(2, 1), "旋转后左扩原点随扩张反方向移动")
	t.eq(p.drops.size(), 0, "旋转后无冲突")

static func _gear_case(lw: int, lh: int, rw: int, rh: int) -> ItemInstance:
	var def := ItemDef.new()
	def.is_bag = true
	def.id = &"gear_case"
	def.shape = ItemShape.new()
	def.shape.cells = [Vector2i.ZERO]
	var inst := ItemInstance.create(def)
	if not BagGeometry.apply(inst, Vector4i(lw, lh, rw, rh)):
		push_error("setup gear_case failed")
	return inst

static func _item_def() -> ItemDef:
	var def := ItemDef.new()
	def.id = &"test_item"
	def.shape = ItemShape.new()
	def.shape.cells = [Vector2i.ZERO]
	return def

static func _rect_item(id: StringName, w: int, h: int) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	var cells: Array[Vector2i] = []
	for y in range(h):
		for x in range(w):
			cells.append(Vector2i(x, y))
	def.shape.cells = cells
	return def


static func run_full_ground(t: TestCase) -> void:
	for rot in 4:
		for left in [true, false]:
			for vertical in [true, false]:
				var board := GridInventory.new(Vector2i(6,6), 91, true)
				var ground := ItemStash.new(92, 1)
				ground.insert(ItemInstance.create(_item_def()))
				var bag := _gear_case(1,2,2,2)
				bag.set_pinned(true)
				var origin := Vector2i(1,0) if rot == 2 and not vertical else Vector2i.ONE
				if rot == 2 and not vertical and not left:
					board = GridInventory.new(Vector2i(4,2), 91, true)
				t.check(board.place(bag, origin, rot), "放匣")
				var it := ItemInstance.create(_item_def())
				var home := origin + bag.def.shape.transform_point(Vector2i.ZERO, rot)
				t.check(board.place(it, home), "放入局部原点")
				var seq := board.place_seq
				var events := []
				board.placed.connect(func(x): events.append(x.uid))
				t.check(GearExpand.commit(board, ground, bag, left, vertical), "满地面无冲突仍扩展")
				t.eq(board.cell_uid(home), it.uid, "旧格不漂移")
				t.eq(board.get_item(it.uid), it, "保留原实例")
				t.eq(board.place_seq, seq, "不刷新顺序")
				t.eq(events.size(), 0, "不重发置入")


static func run_cross(t: TestCase) -> void:
	var board := GridInventory.new(Vector2i(5, 2), 95, true)
	var ground := ItemStash.new(96, 1)
	var bag := _gear_case(1,2,2,2)
	var outer := _gear_case(1,2,1,2)
	var item := ItemInstance.create(_rect_item(&"bridge",2,1))
	item.state["charges"] = 3
	t.check(board.place(bag, Vector2i.ZERO), "主包")
	t.check(board.place(outer, Vector2i(3,0)), "相邻包")
	t.check(board.place(item, Vector2i(2,0)), "跨双包")
	var before := board.to_dict()
	var preview := GearExpand.plan(board, bag, false, false)
	t.eq(preview.drops, [outer.uid, item.uid], "跨包只预报一次")
	t.check(not GearExpand.commit(board, ground, bag, false, false), "拒绝容量不足")
	t.eq(board.to_dict(), before, "预览和失败均零修改")
	ground.capacity = 2
	t.check(GearExpand.commit(board, ground, bag, false, false), "刚好容纳")
	t.eq(ground.get_item(item.uid), item, "原物落地")
	t.eq(item.state.charges, 3, "保留次数")
	t.eq(ground.item_count(), 2, "落地不重复")
	t.check(GearExpand.commit(board, ground, bag, false, false), "连续右扩")
	t.eq(BagGeometry.dims(bag).z, 4, "累计两列")
	t.check(GearExpand.plan(board, bag, false, false).is_empty(), "不能再横扩")
	t.check(GearExpand.plan(board, bag, false, true).is_empty(), "不能再纵扩")

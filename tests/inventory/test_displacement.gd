## 顶替式放置：把东西压在别人身上放手，挡路的被挤出来（架构文档 3.2）。
##
## 这一组分两层测：
##
## - **容器层**（[method GridInventory.place_displacing]）：谁会被顶、顶不动时
##   容器有没有原样留住。这层只管腾地方，不管腾出来的东西归谁。
## - **拖拽层**（[DragLayer]）：顶出来一件就接着上手，多于一件全到地上，
##   没地方安置就整件事作废。
##
## [b]重点在失败路径。[/b] 顶替这类操作，成功时一眼就能看出对不对，
## 出问题的永远是中途放弃的那条路 —— 半数物品被摘下、另一半不知去向，
## 而界面上只是「这一下好像没反应」。所以每条失败路径都得断言容器毫发无损。
extends RefCounted

const CELL := InventoryView.CELL


static func _def(id: String, rows: Array, tags: Array = []) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(rows)
	var t: Array[StringName] = []
	for tag in tags:
		t.append(StringName(tag))
	d.tags = t
	return d


static func _bag_def(id: String, rows: Array) -> ItemDef:
	var d := _def(id, rows)
	d.is_bag = true
	return d


#region 容器层
static func run(t: TestCase) -> void:
	t.begin("顶替 · 容器层")

	ItemInstance.reset_uid_counter()
	var dot := _def("dot", ["1"])
	var wide := _def("wide", ["11"])
	var inv := GridInventory.new(Vector2i(4, 4), 1)

	# --- 地形与占用是两件事 ---
	var sitting := ItemInstance.create(dot)
	inv.place(sitting, Vector2i(1, 1), 0)

	t.check(inv.terrain_allows(dot, Vector2i(1, 1), 0),
		"被占着的格子，**地形**上仍然是允许的 —— 这正是能顶的前提")
	t.check(not inv.can_place_def(dot, Vector2i(1, 1), 0),
		"但直接放进去不行")
	t.check(not inv.terrain_allows(dot, Vector2i(9, 9), 0), "出界的地形不允许")
	t.check(not inv.terrain_allows(wide, Vector2i(3, 0), 0), "伸出界外的也不允许")

	# --- 顶掉一件 ---
	var comer := ItemInstance.create(dot)
	var victims = inv.place_displacing(comer, Vector2i(1, 1), 0)
	t.not_null(victims, "压在一件上面，顶得动")
	t.eq(victims.size(), 1, "顶出来一件")
	t.eq(victims[0].uid, sitting.uid, "顶出来的就是原来坐在那儿的")
	t.check(inv.has_item(comer.uid), "新来的进去了")
	t.check(not inv.has_item(sitting.uid), "被顶的离开了容器")
	t.eq(inv.cell_uid(Vector2i(1, 1)), comer.uid, "那一格改姓了")

	# --- 顶掉两件，且同一件只算一次 ---
	inv.clear()
	var a := ItemInstance.create(dot)
	var b := ItemInstance.create(dot)
	var c := ItemInstance.create(wide)   # 两格宽，会和横跨它的落点重叠两次
	inv.place(a, Vector2i(0, 0), 0)
	inv.place(b, Vector2i(3, 0), 0)
	inv.place(c, Vector2i(1, 0), 0)

	var row := _def("row", ["1111"])
	t.eq(inv.displaced_by(row, Vector2i(0, 0), 0).size(), 3,
		"横跨一整行压住三件；两格宽的那件被压了两格，仍只算一件")

	var bar := ItemInstance.create(row)
	var many = inv.place_displacing(bar, Vector2i(0, 0), 0)
	t.not_null(many, "一次顶三件也顶得动")
	t.eq(many.size(), 3, "三件都交还给了调用方")
	t.eq(inv.item_count(), 1, "容器里只剩新来的这一件")

	# --- 顶不动：地形不允许时原样不动 ---
	inv.clear()
	var keeper := ItemInstance.create(dot)
	inv.place(keeper, Vector2i(3, 3), 0)
	var reject := ItemInstance.create(wide)
	t.is_null(inv.place_displacing(reject, Vector2i(3, 3), 0),
		"伸出界外，顶谁都没用")
	t.check(inv.has_item(keeper.uid), "**失败后原来那件还在原位**")
	t.eq(inv.cell_uid(Vector2i(3, 3)), keeper.uid, "占用表也没被动过")
	t.eq(inv.item_count(), 1, "没有半途留下的残迹")


static func run_bags_are_not_displaced(t: TestCase) -> void:
	t.begin("顶替 · 包是地基，不参与顶替")

	ItemInstance.reset_uid_counter()
	var bag := _bag_def("bag4", ["11", "11"])
	var dot := _def("dot", ["1"])
	var board := GridInventory.new(Vector2i(6, 6), 1, true)

	var b := ItemInstance.create(bag)
	board.place(b, Vector2i(0, 0), 0)

	# 往包上丢东西：该落进包里，而不是把包掀掉
	var item := ItemInstance.create(dot)
	t.check(board.place(item, Vector2i(0, 0), 0), "包覆盖的空格直接放得进去")
	t.check(board.has_item(b.uid), "包还在")

	# 再丢一件压在它上面：顶掉的只能是普通物品
	var second := ItemInstance.create(dot)
	var victims = board.place_displacing(second, Vector2i(0, 0), 0)
	t.not_null(victims, "压在包里的物品上，顶得动")
	t.eq(victims.size(), 1, "只顶出来那件普通物品")
	t.eq(victims[0].uid, item.uid, "顶的是物品，不是包")
	t.check(board.has_item(b.uid), "**包纹丝不动**")

	# 拖一个包去顶别人：拒绝
	var other := ItemInstance.create(bag)
	t.is_null(board.place_displacing(other, Vector2i(0, 0), 0),
		"包自己也不能靠顶替落地 —— 一整袋内容物没有着落")
	t.eq(board.bags().size(), 1, "棋盘上仍然只有一个包")

	# 包外的格子：地形就不允许，谈不上顶
	t.check(not board.terrain_allows(dot, Vector2i(4, 4), 0),
		"没有包覆盖的格子，地形不允许")
#endregion


#region 拖拽层
static func _view(inv: GridInventory, at: Vector2) -> InventoryView:
	var v := InventoryView.new()
	v.inventory = inv
	v.position = at
	v.size = Vector2(inv.size) * CELL
	return v


static func _center(view: InventoryView, cell: Vector2i) -> Vector2:
	return view.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


static func run_drag_single(t: TestCase) -> void:
	t.begin("顶替 · 顶出一件就接着上手")

	ItemInstance.reset_uid_counter()
	var dot := _def("dot", ["1"])
	var src := GridInventory.new(Vector2i(4, 4), 1)
	var dst := GridInventory.new(Vector2i(4, 4), 2)
	var view_a := _view(src, Vector2.ZERO)
	var view_b := _view(dst, Vector2(400, 0))

	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)

	var sitting := ItemInstance.create(dot)
	dst.place(sitting, Vector2i(1, 1), 0)
	var comer := ItemInstance.create(dot)
	src.place(comer, Vector2i(0, 0), 0)

	# lambda 按值捕获局部变量，直接往捕获来的变量里写是写不出去的；
	# 拿一个数组当信箱，捕获到的是同一个引用
	var mail := {"instances": [], "grabbed": false}
	drag.items_displaced.connect(
		func(instances: Array, grabbed: bool) -> void:
			mail["instances"] = instances
			mail["grabbed"] = grabbed
	)

	view_a.grab_requested.emit(view_a, comer.uid, Vector2(24, 24))
	t.check(drag.drop_at(_center(view_b, Vector2i(1, 1))), "压着放手，算落地成功")
	t.check(dst.has_item(comer.uid), "新来的占住了那一格")
	t.check(not dst.has_item(sitting.uid), "被顶的离开了棋盘")

	t.eq((mail["instances"] as Array).size(), 1, "上报了一件")
	t.check(mail["grabbed"], "上报说它已经拿在手上")
	t.check(drag.is_dragging(), "**放完手反而还在拖 —— 被顶出来的那件自动上手**")
	t.eq(drag._inst.uid, sitting.uid, "手上拿的就是被顶出来的那件")

	# 接着把它放到别处，链路要走得通
	t.check(drag.drop_at(_center(view_a, Vector2i(2, 2))), "它能正常落到别处")
	t.check(src.has_item(sitting.uid), "落到了源容器")
	t.check(not drag.is_dragging(), "这下才真的结束")

	for v in [view_a, view_b]:
		v.free()
	drag.free()


static func run_drag_many(t: TestCase) -> void:
	t.begin("顶替 · 顶出多件全到地上")

	ItemInstance.reset_uid_counter()
	var dot := _def("dot", ["1"])
	var row := _def("row", ["111"])
	var src := GridInventory.new(Vector2i(4, 4), 1)
	var dst := GridInventory.new(Vector2i(4, 4), 2)
	var stash := ItemStash.new(3)
	var view_a := _view(src, Vector2.ZERO)
	var view_b := _view(dst, Vector2(400, 0))

	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)
	drag.stash = stash

	var v1 := ItemInstance.create(dot)
	var v2 := ItemInstance.create(dot)
	dst.place(v1, Vector2i(0, 0), 0)
	dst.place(v2, Vector2i(2, 0), 0)
	var comer := ItemInstance.create(row)
	src.place(comer, Vector2i(0, 0), 0)

	var mail := {"grabbed": true}
	drag.items_displaced.connect(
		func(_instances: Array, grabbed: bool) -> void: mail["grabbed"] = grabbed
	)

	view_a.grab_requested.emit(view_a, comer.uid, Vector2(24, 24))
	t.check(drag.drop_at(_center(view_b, Vector2i(0, 0))), "压着两件放手，落地成功")
	t.check(dst.has_item(comer.uid), "新来的进去了")
	t.check(stash.has_item(v1.uid) and stash.has_item(v2.uid),
		"**两件都到了地上**，一件都不能丢")
	t.check(not drag.is_dragging(), "多于一件时不自动上手 —— 手只有一只")
	t.check(not mail["grabbed"], "上报说的是「都到地上了」")

	for v in [view_a, view_b]:
		v.free()
	drag.free()


static func run_drag_no_stash(t: TestCase) -> void:
	t.begin("顶替 · 没地方安置就整件事作废")

	ItemInstance.reset_uid_counter()
	var dot := _def("dot", ["1"])
	var row := _def("row", ["111"])
	var src := GridInventory.new(Vector2i(4, 4), 1)
	var dst := GridInventory.new(Vector2i(4, 4), 2)
	var view_a := _view(src, Vector2.ZERO)
	var view_b := _view(dst, Vector2(400, 0))

	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)
	# 故意不给地上

	var v1 := ItemInstance.create(dot)
	var v2 := ItemInstance.create(dot)
	dst.place(v1, Vector2i(0, 0), 0)
	dst.place(v2, Vector2i(2, 0), 0)
	var comer := ItemInstance.create(row)
	src.place(comer, Vector2i(0, 0), 0)

	# 预览就该先说清楚做不到，而不是等放手才失败
	view_a.grab_requested.emit(view_a, comer.uid, Vector2(24, 24))
	drag.update_preview(_center(view_b, Vector2i(0, 0)))
	t.check(not view_b._preview_valid,
		"没有地上时，会顶出多件的落点直接判非法 —— 不给做不到的承诺")

	t.check(not drag.drop_at(_center(view_b, Vector2i(0, 0))), "放手也不成立")
	t.check(src.has_item(comer.uid), "拖着的那件退回了源容器")
	t.check(dst.has_item(v1.uid) and dst.has_item(v2.uid),
		"**原来的两件还在原位**，没有被摘下来之后无处可去")
	t.eq(dst.cell_uid(Vector2i(0, 0)), v1.uid, "占用表也复原了")
	t.eq(dst.cell_uid(Vector2i(2, 0)), v2.uid, "两格都复原了")

	# 单件仍然可以顶：没有地上只挡住「多件」这一种情况
	drag.cancel()
	var single := ItemInstance.create(dot)
	src.place(single, Vector2i(3, 3), 0)
	view_a.grab_requested.emit(view_a, single.uid, Vector2(24 + CELL * 3, 24 + CELL * 3))
	t.check(drag.drop_at(_center(view_b, Vector2i(0, 0))),
		"顶一件不需要地上，它直接上手")
	t.check(drag.is_dragging(), "确实上手了")
	drag.cancel()

	for v in [view_a, view_b]:
		v.free()
	drag.free()


static func run_drag_full_stash(t: TestCase) -> void:
	t.begin("顶替 · 地上塞不下就整批退回")

	ItemInstance.reset_uid_counter()
	var dot := _def("dot", ["1"])
	var row := _def("row", ["111"])
	var src := GridInventory.new(Vector2i(4, 4), 1)
	var dst := GridInventory.new(Vector2i(4, 4), 2)
	# 只放得下一件的地上：收得下第一件，收不下第二件
	var stash := ItemStash.new(3, 1)
	var view_a := _view(src, Vector2.ZERO)
	var view_b := _view(dst, Vector2(400, 0))

	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)
	drag.stash = stash

	var v1 := ItemInstance.create(dot)
	var v2 := ItemInstance.create(dot)
	dst.place(v1, Vector2i(0, 0), 0)
	dst.place(v2, Vector2i(2, 0), 0)
	var comer := ItemInstance.create(row)
	src.place(comer, Vector2i(0, 0), 0)

	view_a.grab_requested.emit(view_a, comer.uid, Vector2(24, 24))
	t.check(not drag.drop_at(_center(view_b, Vector2i(0, 0))), "塞不下，这一下不成立")
	t.eq(stash.item_count(), 0,
		"**地上一件都没留下** —— 进了一半是比不生效更糟的结果")
	t.check(dst.has_item(v1.uid) and dst.has_item(v2.uid), "棋盘上的两件都回到了原位")
	t.check(src.has_item(comer.uid), "拖着的那件退回了源容器")

	for v in [view_a, view_b]:
		v.free()
	drag.free()
#endregion


#region 包旋转脱落（拖拽层）
static func run_drag_bag_rotate_sheds(t: TestCase) -> void:
	t.begin("顶替 · 拖着包按 R，内容物跟着转，跨包的到地上")

	ItemInstance.reset_uid_counter()
	var bag_def := _bag_def("bag6", ["11", "11", "11"])
	var dot := _def("dot", ["1"])
	var tall := _def("tall", ["1", "1"])

	var board := GridInventory.new(Vector2i(8, 8), 1, true)
	var stash := ItemStash.new(2)
	var bv := _view(board, Vector2.ZERO)

	var drag := DragLayer.new()
	drag.register_view(bv)
	drag.stash = stash

	var bag := ItemInstance.create(bag_def)
	var other := ItemInstance.create(bag_def)
	board.place(bag, Vector2i(1, 1), 0)              # (1..2, 1..3)
	board.place(other, Vector2i(1, 4), 0)            # (1..2, 4..6)，放下面：转成 3x2 向右长
	var inside := ItemInstance.create(dot)
	var bridge := ItemInstance.create(tall)
	board.place(inside, Vector2i(1, 1), 0)
	board.place(bridge, Vector2i(2, 3), 0)           # 竖 1x2，横跨上下两个包

	var mail := {"shed": []}
	drag.items_shed.connect(func(instances: Array) -> void: mail["shed"] = instances)

	# 抓包的 (1,1) 格，转一下，原地放下
	bv.grab_requested.emit(bv, bag.uid, _center(bv, Vector2i(1, 1)))
	t.check(not board.has_item(bridge.uid), "抓起包时跨包的那件也离开了棋盘")
	drag.rotate_dragged()
	t.eq(drag._rot, 1, "带内容物的包拖拽中也能转")
	drag.update_preview(_center(bv, Vector2i(1, 1)))
	t.check(bv._preview_valid, "落点合法")
	t.check(bv._preview_costly, "但有代价 —— 预览是黄的，放手前就看得见")

	t.check(drag.drop_at(_center(bv, Vector2i(1, 1))), "放得下")
	t.eq(bag.rotation, 1, "包转过来了")
	t.check(board.has_item(inside.uid), "整件在里面的跟着转，留下")
	t.eq(board.bag_of(inside.uid), bag.uid, "仍归这个包")
	t.check(stash.has_item(bridge.uid), "**跨包的到了地上**")
	t.eq((mail["shed"] as Array).size(), 1, "上报了脱落的那件")

	bv.free()
	drag.free()


static func run_drag_bag_cancel_restores_straddler(t: TestCase) -> void:
	t.begin("顶替 · 抓起再取消，跨包的那件回到原处")

	ItemInstance.reset_uid_counter()
	var bag_def := _bag_def("bag6", ["11", "11", "11"])
	var tall := _def("tall", ["1", "1"])
	var board := GridInventory.new(Vector2i(8, 8), 1, true)
	var bv := _view(board, Vector2.ZERO)
	var drag := DragLayer.new()
	drag.register_view(bv)

	var bag := ItemInstance.create(bag_def)
	board.place(bag, Vector2i(1, 1), 0)
	board.place(ItemInstance.create(bag_def), Vector2i(1, 4), 0)
	var bridge := ItemInstance.create(tall)
	board.place(bridge, Vector2i(2, 3), 0)

	bv.grab_requested.emit(bv, bag.uid, _center(bv, Vector2i(1, 1)))
	drag.rotate_dragged()
	drag.cancel()
	t.check(board.has_item(bridge.uid), "**取消之后跨包的那件回来了**")
	t.eq(bridge.origin, Vector2i(2, 3), "回到原处")
	t.eq(bag.rotation, 0, "包的朝向也回到原样")

	bv.free()
	drag.free()


static func run_drag_bag_rotate_no_stash(t: TestCase) -> void:
	t.begin("顶替 · 脱落没地方去就不让放")

	ItemInstance.reset_uid_counter()
	var bag_def := _bag_def("bag6", ["11", "11", "11"])
	var tall := _def("tall", ["1", "1"])

	var board := GridInventory.new(Vector2i(8, 8), 1, true)
	var bv := _view(board, Vector2.ZERO)
	var drag := DragLayer.new()
	drag.register_view(bv)
	# 故意不给地上

	var bag := ItemInstance.create(bag_def)
	board.place(bag, Vector2i(1, 1), 0)
	board.place(ItemInstance.create(bag_def), Vector2i(1, 4), 0)
	var bridge := ItemInstance.create(tall)
	board.place(bridge, Vector2i(2, 3), 0)

	bv.grab_requested.emit(bv, bag.uid, _center(bv, Vector2i(1, 1)))
	drag.rotate_dragged()
	drag.update_preview(_center(bv, Vector2i(1, 1)))
	t.check(not bv._preview_valid, "没地方接脱落的东西，预览直接判非法")
	t.check(not drag.drop_at(_center(bv, Vector2i(1, 1))), "放手也不成立")
	t.check(board.has_item(bag.uid) and board.has_item(bridge.uid), "**包连同跨包的那件整体退回**")
	t.eq(bag.rotation, 0, "朝向也回到原样")
	t.eq(bridge.origin, Vector2i(2, 3), "跨包的那件位置没变")

	bv.free()
	drag.free()
#endregion


## MOD-668：两块都塞满、没有地面，顶出来的那件取消时没处放 —— 整个交换退回
static func run_cancel_undoes_swap(t: TestCase) -> void:
	t.begin("MOD-668 · 顶出来的那件没地方放，右键取消：交换整个退回，一件不少")
	ItemInstance.reset_uid_counter()
	var dot := _def("dot", ["1"])
	var full := GridInventory.new(Vector2i(2, 1), 2)
	var left := ItemInstance.create(dot)
	var right := ItemInstance.create(dot)
	full.place(left, Vector2i(0, 0), 0)
	full.place(right, Vector2i(1, 0), 0)
	var src := GridInventory.new(Vector2i(1, 1), 1)
	var comer := ItemInstance.create(dot)
	src.place(comer, Vector2i.ZERO, 0)
	var view_a := _view(src, Vector2.ZERO)
	var view_b := _view(full, Vector2(400, 0))
	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)
	var seats := func() -> Array: return [src.cell_uid(Vector2i.ZERO), full.cell_uid(Vector2i(0, 0)), full.cell_uid(Vector2i(1, 0))]
	var before: Array = seats.call()

	view_a.grab_requested.emit(view_a, comer.uid, Vector2(24, 24))
	t.check(drag.drop_at(_center(view_b, Vector2i(0, 0))) and drag._inst == left, "顶出左边那件，拿在手上")
	drag.cancel()
	t.eq(seats.call(), before, "取消：两件各回原处")
	t.check(not drag.is_dragging(), "手空了")

	view_a.grab_requested.emit(view_a, comer.uid, Vector2(24, 24))
	drag.drop_at(_center(view_b, Vector2i(0, 0)))
	drag.drop_at(_center(view_b, Vector2i(1, 0)))
	t.check(drag._inst == right, "拿着左边那件又顶出右边那件")
	drag.cancel()
	t.eq(seats.call(), before, "连着顶了两次再取消：三件各回原处")

	view_a.grab_requested.emit(view_a, comer.uid, Vector2(24, 24))
	drag.drop_at(_center(view_b, Vector2i(0, 0)))
	drag.drop_at(_center(view_a, Vector2i.ZERO))
	t.eq([src.cell_uid(Vector2i.ZERO), full.cell_uid(Vector2i(0, 0))], [left.uid, comer.uid], "有地方放就照常放下，交换算数")
	for v in [view_a, view_b]:
		v.free()
	drag.free()


static func run_cancel_undoes_bag_swap(t: TestCase) -> void:
	t.begin("MOD-668 · 换下棋盘上装着东西的包，再取消：新包回去，旧包连东西回原位")
	ItemInstance.reset_uid_counter()
	var dot := _def("dot", ["1"])
	var bag := _bag_def("bag4", ["11", "11"])
	var board := GridInventory.new(Vector2i(2, 2), 1, true)
	var worn := ItemInstance.create(bag)
	var inside := ItemInstance.create(dot)
	board.place(worn, Vector2i.ZERO, 0)
	board.place(inside, Vector2i(1, 1), 0)
	var full := GridInventory.new(Vector2i(2, 2), 2)
	var spare := ItemInstance.create(bag)
	full.place(spare, Vector2i.ZERO, 0)
	var view_a := _view(board, Vector2.ZERO)
	var view_b := _view(full, Vector2(400, 0))
	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)
	view_b.grab_requested.emit(view_b, spare.uid, Vector2(24, 24))
	t.check(drag.drop_at(_center(view_a, Vector2i.ZERO)) and drag._inst == worn, "换上新包，旧包在手上")
	t.eq(board.cell_uid(Vector2i(1, 1)), inside.uid, "包里的东西留在原位")
	drag.cancel()
	t.check(board.has_item(worn.uid) and worn.origin == Vector2i.ZERO, "旧包回原位")
	t.eq(board.cell_uid(Vector2i(1, 1)), inside.uid, "包里的东西还在")
	t.check(full.has_item(spare.uid) and not board.has_item(spare.uid), "新包回去")
	for v in [view_a, view_b]:
		v.free()
	drag.free()


static func frame_scroll_moves_landing(t: TestCase, root: Window) -> void:
	t.begin("MOD-665 · 拿着东西滚动，鼠标不动：绿格跟着换到真会落下的那一行")
	ItemInstance.reset_uid_counter()
	var board := GridInventory.new(Vector2i(4, 8), 1)
	var item := ItemInstance.create(_def("dot", ["1"]))
	board.place(item, Vector2i.ZERO, 0)
	var view := _view(board, Vector2.ZERO)
	root.add_child(view)
	var drag := DragLayer.new()
	root.add_child(drag)
	drag.register_view(view)
	view.grab_requested.emit(view, item.uid, Vector2(24, 24))
	var at := _center(view, Vector2i(2, 3))
	drag.point_at(at)
	t.eq(view._preview_origin, Vector2i(2, 3), "滚动前")
	view.position.y -= CELL
	drag._process(0.0)
	t.eq(view._preview_origin, Vector2i(2, 4), "滚了一行")
	t.check(drag.drop_at(at), "放得下")
	t.eq(item.origin, Vector2i(2, 4), "落在绿格那儿")
	view.free()
	drag.free()


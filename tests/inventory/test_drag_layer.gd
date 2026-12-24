## 拖拽状态机的逻辑测试。
##
## 视图不进场景树，直接设 position / size；鼠标位置由测试给定。
## 这样整条「抓取 → 预览 → 旋转 → 放手 / 取消」的链路都能自动验证，
## 不必靠手工拖拽去撞那些失败路径。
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


static func _view(inv: GridInventory, at: Vector2) -> InventoryView:
	var v := InventoryView.new()
	v.inventory = inv
	v.position = at
	v.size = Vector2(inv.size) * CELL
	return v


## 某格中心的全局坐标
static func _center(view: InventoryView, cell: Vector2i) -> Vector2:
	return view.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


static func run(t: TestCase) -> void:
	t.begin("DragLayer")

	ItemInstance.reset_uid_counter()
	var bar := _def("bar", ["1", "1", "1"])
	var big := _def("big", ["11", "11"])
	var gun := _def("gun", ["1"], ["weapon"])

	var src := GridInventory.new(Vector2i(4, 4), 1)
	var dst := GridInventory.new(Vector2i(4, 4), 2)
	var view_a := _view(src, Vector2.ZERO)
	var view_b := _view(dst, Vector2(400, 0))

	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)

	# --- 命中测试 ---
	t.check(drag.view_at(Vector2(10, 10)) == view_a, "左侧坐标应命中 view_a")
	t.check(drag.view_at(Vector2(410, 10)) == view_b, "右侧坐标应命中 view_b")
	t.is_null(drag.view_at(Vector2(300, 10)), "两者之间的空白不应命中任何视图")

	# --- 抓取：物品立刻离开源容器 ---
	var a := ItemInstance.create(bar)
	src.place(a, Vector2i(0, 0), 0)
	t.check(not drag.is_dragging(), "初始不在拖拽中")
	view_a.grab_requested.emit(view_a, a.uid, Vector2(24, 24))  # 抓住 (0,0) 格
	t.check(drag.is_dragging(), "抓取后应进入拖拽态")
	t.eq(src.item_count(), 0, "抓取时物品即从源容器移除")
	t.eq(src.cell_uid(Vector2i(0, 1)), GridInventory.EMPTY_UID, "源占用表已清空")

	# --- 跨容器放手 ---
	t.check(drag.drop_at(_center(view_b, Vector2i(1, 0))), "放到 view_b 应成功")
	t.check(not drag.is_dragging(), "放手后退出拖拽态")
	t.eq(dst.item_count(), 1, "目标容器应有 1 件")
	t.eq(a.origin, Vector2i(1, 0), "落点应为抓取格所在位置")
	t.eq(a.container_id, 2, "container_id 应更新")

	# --- 抓取偏移：抓住长条中段，落点要相应前移 ---
	var b := ItemInstance.create(bar)
	src.place(b, Vector2i(0, 0), 0)
	view_a.grab_requested.emit(view_a, b.uid, Vector2(24, 24 + CELL))  # 抓住 (0,1)，即中段
	drag.drop_at(_center(view_a, Vector2i(2, 2)))
	t.eq(b.origin, Vector2i(2, 1), "抓中段放到 (2,2)，物品原点应落在 (2,1)")

	# --- 放到容器外：退回源容器原位 ---
	var c := ItemInstance.create(big)
	src.place(c, Vector2i(0, 0), 0)
	view_a.grab_requested.emit(view_a, c.uid, Vector2(24, 24))
	t.check(not drag.drop_at(Vector2(300, 300)), "放到空白处应判为未落入容器")
	t.check(src.has_item(c.uid), "应退回源容器")
	t.eq(c.origin, Vector2i(0, 0), "应退回原位")
	t.eq(c.rotation, 0, "应退回原朝向")

	# --- 放到非法位置：同样退回 ---
	view_a.grab_requested.emit(view_a, c.uid, Vector2(24, 24))
	t.check(not drag.drop_at(_center(view_a, Vector2i(3, 3))), "2x2 放在 (3,3) 会越界")
	t.check(src.has_item(c.uid), "越界后应退回源容器")
	t.eq(c.origin, Vector2i(0, 0), "越界后应退回原位")

	# --- 取消拖拽 ---
	view_a.grab_requested.emit(view_a, c.uid, Vector2(24, 24))
	t.check(drag.is_dragging(), "取消前处于拖拽态")
	drag.cancel()
	t.check(not drag.is_dragging(), "取消后退出拖拽态")
	t.check(src.has_item(c.uid), "取消后物品退回源容器")
	t.eq(c.origin, Vector2i(0, 0), "取消后回到原位")

	# --- 拖拽中旋转 ---
	var narrow := GridInventory.new(Vector2i(3, 1), 3)
	var view_c := _view(narrow, Vector2(0, 400))
	drag.register_view(view_c)

	var d := ItemInstance.create(bar)
	src.remove(c.uid)
	src.place(d, Vector2i(0, 0), 0)
	view_a.grab_requested.emit(view_a, d.uid, Vector2(24, 24))
	t.check(not drag.drop_at(_center(view_c, Vector2i(0, 0))), "竖条直接放进 3x1 应失败")
	t.check(src.has_item(d.uid), "失败后退回源容器")

	view_a.grab_requested.emit(view_a, d.uid, Vector2(24, 24))
	drag.rotate_dragged()
	t.check(drag.drop_at(_center(view_c, Vector2i(0, 0))), "旋转后放进 3x1 应成功")
	t.eq(d.rotation, 1, "落地后朝向应为旋转后的值")
	t.eq(narrow.item_count(), 1, "3x1 容器应收下这件")
	# 277 第 5 条：滚轮下滚 = 逆时针一步
	var narrow2 := GridInventory.new(Vector2i(3, 1), 3)
	var view_c2 := _view(narrow2, Vector2(0, 600))
	drag.register_view(view_c2)
	view_c.grab_requested.emit(view_c, d.uid, Vector2(24, 24))
	drag.rotate_dragged(-1)
	drag.rotate_dragged(-1)
	t.check(drag.drop_at(_center(view_c2, Vector2i(0, 0))), "逆时针转两步（1 → 0 → 3）还是横的")
	t.eq(d.rotation, 3, "从朝向 1 逆两步 = 朝向 3")

	# --- 标签过滤 ---
	var slot := GridInventory.new(Vector2i(1, 1), 4)
	slot.accept_filter = func(d_: ItemDef) -> bool: return d_.tags.has(&"weapon")
	var view_d := _view(slot, Vector2(400, 400))
	drag.register_view(view_d)

	var e := ItemInstance.create(big)
	src.place(e, Vector2i(0, 0), 0)
	view_a.grab_requested.emit(view_a, e.uid, Vector2(24, 24))
	t.check(not drag.drop_at(_center(view_d, Vector2i(0, 0))), "无标签物品放不进武器槽")
	t.check(src.has_item(e.uid), "被拒后退回源容器")

	var g := ItemInstance.create(gun)
	src.remove(e.uid)
	src.place(g, Vector2i(0, 0), 0)
	view_a.grab_requested.emit(view_a, g.uid, Vector2(24, 24))
	t.check(drag.drop_at(_center(view_d, Vector2i(0, 0))), "带 weapon 标签可放进武器槽")

	# --- 落点预览的合法性判定 ---
	var h := ItemInstance.create(big)
	src.place(h, Vector2i(0, 0), 0)
	var occupied := ItemInstance.create(big)
	dst.place(occupied, Vector2i(0, 0), 0)

	view_a.grab_requested.emit(view_a, h.uid, Vector2(24, 24))
	drag.update_preview(_center(view_b, Vector2i(2, 2)))
	t.check(view_b._preview_on, "光标所在视图应显示预览")
	t.check(view_b._preview_valid, "空位处预览应为合法")
	t.check(not view_a._preview_on, "非光标所在视图应清除预览")

	# 压着别人不再是「非法」，而是「会顶人」—— 预览必须把这两档分开，
	# 否则玩家要么以为这一下没生效，要么不知道自己挤走了什么
	drag.update_preview(_center(view_b, Vector2i(0, 0)))
	t.check(view_b._preview_valid, "压着一件的位置是合法落点（会顶掉它）")
	t.eq(view_b._preview_victims.size(), 1, "预览点名了会被顶掉的那一件")
	# 「点名的是谁」问容器，不写死 —— 前面的用例往 dst 里放过东西，
	# 写死某个实例只会测出上面那些用例的摆放顺序
	var named: int = view_b._preview_victims[0]
	var overlaps := false
	for pc in view_b._preview_cells:
		if dst.cell_uid(view_b._preview_origin + pc) == named:
			overlaps = true
	t.check(overlaps, "点名的那件确实压在落点上")

	# 2x2 摆在 4x4 的 (3,3)，右下角伸出界外。地形不允许，顶谁都没用
	drag.update_preview(_center(view_b, Vector2i(3, 3)))
	t.check(not view_b._preview_valid, "伸出界外的落点仍是非法")
	t.check(view_b._preview_victims.is_empty(), "非法落点不该点名任何受害者")

	drag.update_preview(_center(view_d, Vector2i(0, 0)))
	t.check(not view_d._preview_valid, "标签不符时预览应为非法")

	drag.update_preview(Vector2(300, 300))
	t.check(not view_b._preview_on, "光标离开视图后预览应清除")

	drag.cancel()
	t.check(not view_b._preview_on, "结束拖拽应清掉所有预览")

	# --- 拖拽期间不接受第二次抓取 ---
	var i := ItemInstance.create(gun)
	src.place(i, Vector2i(3, 3), 0)
	view_a.grab_requested.emit(view_a, h.uid, Vector2(24, 24))
	var dragging_uid := h.uid
	view_a.grab_requested.emit(view_a, i.uid, Vector2(24 + CELL * 3, 24 + CELL * 3))
	t.check(src.has_item(i.uid), "已在拖拽中时，第二件不应被抓起")
	drag.drop_at(_center(view_a, Vector2i(0, 0)))
	t.check(src.has_item(dragging_uid), "第一件正常落地")

	# 释放节点，避免无头进程退出时报泄漏
	for v in [view_a, view_b, view_c, view_d]:
		v.free()
	drag.free()


## 某格中心在视图内的局部坐标，用于模拟「点在这一格上」
static func _grab(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


static func _bag_def(id: String, rows: Array) -> ItemDef:
	var d := _def(id, rows)
	d.is_bag = true
	return d


static func run_bag_drag(t: TestCase) -> void:
	t.begin("DragLayer · 拖包")

	ItemInstance.reset_uid_counter()
	var bag_def := _bag_def("bag6", ["11", "11", "11"])   # 2 宽 3 高
	var dot := _def("dot", ["1"])

	var board_a := GridInventory.new(Vector2i(6, 6), 1, true)
	var board_b := GridInventory.new(Vector2i(6, 6), 2, true)
	var view_a := _view(board_a, Vector2.ZERO)
	var view_b := _view(board_b, Vector2(500, 0))
	var drag := DragLayer.new()
	drag.register_view(view_a)
	drag.register_view(view_b)

	var bag := ItemInstance.create(bag_def)
	board_a.place(bag, Vector2i(0, 0), 0)
	var a := ItemInstance.create(dot)
	var b := ItemInstance.create(dot)
	board_a.place(a, Vector2i(0, 0), 0)
	board_a.place(b, Vector2i(1, 2), 0)

	# --- 点物品格抓物品 ---
	view_a.grab_requested.emit(view_a, a.uid, _grab(Vector2i(0, 0)))
	t.check(drag.is_dragging(), "点物品格应抓起该物品")
	t.check(board_a.has_item(bag.uid), "抓物品不应把包一起带走")
	drag.cancel()
	t.eq(board_a.item_count(), 3, "取消后恢复")

	# --- 包内的空格确实归包所有 ---
	var empty_cell := Vector2i(0, 1)
	t.eq(board_a.cell_uid(empty_cell), GridInventory.EMPTY_UID, "该格没有物品")
	t.eq(board_a.bag_at(empty_cell), bag.uid, "该格被包覆盖")

	# --- 抓起包，内容物一起离开 ---
	view_a.grab_requested.emit(view_a, bag.uid, _grab(empty_cell))
	t.check(drag.is_dragging(), "点包的空白处应抓起包")
	t.eq(board_a.item_count(), 0, "包与内容物一起离开棋盘")
	t.eq(board_a.usable_cell_count(), 0, "包走了，可用格归零")

	# 抓的是包的 (0,1) 格，落到 (2,2) 则包的原点在 (2,1)
	t.check(drag.drop_at(_center(view_b, Vector2i(2, 2))), "放到另一块棋盘应成功")
	t.eq(bag.rotation, 0, "没按 R，朝向保持 0")

	# --- 内容物保持相对位置 ---
	t.eq(board_b.item_count(), 3, "目标棋盘收到包与两件内容物")
	t.eq(bag.origin, Vector2i(2, 1), "包的原点按抓取偏移落位")
	t.eq(a.origin, Vector2i(2, 1), "内容物相对偏移 (0,0) 保持")
	t.eq(b.origin, Vector2i(3, 3), "内容物相对偏移 (1,2) 保持")
	t.eq(board_b.bag_of(a.uid), bag.uid, "容纳关系保持")
	t.eq(board_b.usable_cell_count(), 6, "包在新棋盘上照常提供 6 格")

	# --- 压到另一个包上 = 替换它（087 作者定）：旧包被顶到手上 ---
	var blocker := ItemInstance.create(bag_def)
	board_a.place(blocker, Vector2i(0, 0), 0)
	view_b.grab_requested.emit(view_b, bag.uid, _grab(Vector2i(2, 1)))  # 抓包的左上角
	drag.update_preview(_center(view_a, Vector2i(0, 0)))
	t.check(view_a._preview_valid and view_a._preview_victims.has(blocker.uid), "压在别的包上：预览合法、标着要替换谁")
	t.check(drag.drop_at(_center(view_a, Vector2i(0, 0))), "放下：替换成功")
	t.check(board_a.has_item(bag.uid) and bag.origin == Vector2i(0, 0), "新包落在旧包的位置")
	t.eq(board_a.item_count(), 3, "新包连内容物都在目标棋盘上")
	t.eq(board_b.item_count(), 0, "原棋盘空了")
	t.check(drag.is_dragging() and not board_a.has_item(blocker.uid), "旧包被顶出来拿在手上")
	drag.cancel()
	t.check(board_a.has_item(blocker.uid), "取消：旧包放回目标棋盘的空处")
	board_a.remove(blocker.uid)

	# --- 落点预览 ---
	view_a.grab_requested.emit(view_a, bag.uid, _grab(Vector2i(0, 1)))
	drag.update_preview(_center(view_b, Vector2i(3, 1)))     # 抓的是 (0,1) 格：落到 (3,1) 包的原点在 (3,0)
	t.check(view_b._preview_on, "光标所在棋盘显示预览")
	t.check(view_b._preview_valid, "空处应判为合法")
	drag.cancel()
	t.eq(board_a.item_count(), 3, "取消后整体退回")
	t.check(not view_b._preview_on, "结束拖拽清掉预览")

	# --- 作者 11-04（调试模式报错）：拿着空包、底下没包可换 —— 预览照常出、红的、不点名谁（之前传了无类型数组，set_preview 直接报错）---
	var empty_bag := ItemInstance.create(bag_def)
	board_b.place(empty_bag, Vector2i(0, 0), 0)
	view_b.grab_requested.emit(view_b, empty_bag.uid, _grab(Vector2i(0, 0)))
	drag.update_preview(_center(view_a, Vector2i(4, 4)))
	t.check(view_a._preview_on and not view_a._preview_valid and view_a._preview_victims.is_empty(), "空包压在放不下也没包可换的地方：红预览、没有受害者")
	drag.cancel()

	for v in [view_a, view_b]:
		v.free()
	drag.free()


## 反馈（开局拖物品「有时对不准格子」）：残影在格子视图上方时吸附到会落下的那一格，和落点重合；光标在格子里怎么偏都一样
static func run_ghost_snap(t: TestCase) -> void:
	t.begin("DragLayer · 残影吸附：在格子视图上方，残影的位置 = 会落下的那一格，不随光标在格内的偏移漂")
	ItemInstance.reset_uid_counter()
	var big := _def("big", ["11", "11"])
	var inv := GridInventory.new(Vector2i(6, 6), 1)
	var view := _view(inv, Vector2(100, 50))
	var drag := DragLayer.new()
	drag.register_view(view)
	var a := ItemInstance.create(big)
	inv.place(a, Vector2i(0, 0), 0)
	# 抓住物品右下角那一格（cell (1,1)）
	drag._on_grab_requested(view, a.uid, (Vector2(1, 1) + Vector2(0.5, 0.5)) * CELL)
	t.check(drag.is_dragging(), "抓起来了")
	# 光标落在格 (3,2) 里的不同位置：落点都是 (3,2) - (1,1) = (2,1)，残影都画在这一格
	var want := view.global_position - drag.global_position + Vector2(2, 1) * CELL
	for off: Vector2 in [Vector2(1, 1), Vector2(CELL * 0.5, CELL * 0.5), Vector2(CELL - 1, CELL - 1), Vector2(1, CELL - 1)]:
		var mouse: Vector2 = view.position + Vector2(3, 2) * CELL + off
		t.eq(drag.target_origin(view, mouse), Vector2i(2, 1), "光标在格内 %s：落点 (2,1)" % str(off))
		t.eq(drag.ghost_anchor(mouse), want, "光标在格内 %s：残影吸附在落点上" % str(off))
	# 不在任何视图上方：逐像素跟手，被抓的那一格压在光标下
	var free := Vector2(700, 500)
	t.eq(drag.ghost_anchor(free), free - drag.global_position - Vector2(1.5, 1.5) * CELL, "棋盘外：跟手")
	# 光标略出棋盘左上边界，但整块大半还压在棋盘上：仍算落在这个视图，落点吸进边界 (0,0)
	drag.cancel()
	drag._on_grab_requested(view, a.uid, Vector2(0.5, 0.5) * CELL)     # 这次抓左上格
	var outside: Vector2 = view.position + Vector2(-3, -3)
	t.check(drag.view_at(outside) == view, "光标略出边界：按整块压在棋盘上的面积判定")
	t.eq(drag.target_origin(view, outside), Vector2i(0, 0), "略出边界：落点吸进边界")
	t.check(drag.view_at(free) == null, "离得远：仍是棋盘外")
	drag.cancel()


static func frame_hidden_drag_does_not_grab(t: TestCase, root: Window) -> void:
	t.begin("审查 A2 · 收起（藏起来、停用）的那一屏的拖拽层不从地上抓东西；拿着东西时被藏起来 / 释放先放回原处")
	ItemInstance.reset_uid_counter()
	var stash := ItemStash.new(2, 0)
	var ground := GroundLayer.new()
	ground.stash = stash
	ground.size = Vector2(400, 300)
	root.add_child(ground)
	var item := ItemInstance.create(_def("rock", ["1"]))
	stash.admit(item)
	# 底下一块（地图上的背包）、上面一块（商店，收起了）
	var low_host := Control.new()
	root.add_child(low_host)
	var low := DragLayer.new()
	low_host.add_child(low)
	low.register_view(ground)
	ground.attach(low)
	var top_host := Control.new()
	root.add_child(top_host)
	var top := DragLayer.new()
	top_host.add_child(top)
	top.register_view(ground)
	ground.attach(top)
	t.check(ground.top_drag() == top, "上面那块开着：它接抓取")
	top_host.visible = false
	top_host.process_mode = Node.PROCESS_MODE_DISABLED
	t.check(ground.top_drag() == low, "收起（藏起来、停用）之后：底下那块接")
	ground.grab_requested.emit(ground, item.uid, Vector2(10, 10))
	t.check(not top.is_dragging(), "藏起来的那块没抓")
	t.check(low.is_dragging(), "底下那块抓起来了")
	low.cancel()
	t.check(stash.has_item(item.uid), "取消放回地上")
	# 拿着东西时被释放：放回原处，不丢
	ground.grab_requested.emit(ground, item.uid, Vector2(10, 10))
	t.check(low.is_dragging() and not stash.has_item(item.uid), "又拿起来了")
	low_host.remove_child(low)
	t.check(not low.is_dragging() and stash.has_item(item.uid), "拖拽层离开场景树：手上的放回地上")
	low.free()
	top_host.queue_free()
	low_host.queue_free()
	ground.queue_free()


static func frame_hidden_parent_view_takes_no_drop(t: TestCase, root: Window) -> void:
	t.begin("反馈 · 开局屏棋盘左半边吸附不上：藏起来的那一栏里的地上视图（自己 visible 还是 true）不截落点")
	ItemInstance.reset_uid_counter()
	var hidden_host := Control.new()
	hidden_host.visible = false
	root.add_child(hidden_host)
	var ground := GroundLayer.new()
	ground.stash = ItemStash.new(2, 0)
	ground.size = Vector2(240, 320)
	hidden_host.add_child(ground)
	var board := GridInventory.new(Vector2i(6, 4), 1)
	var view := _view(board, Vector2.ZERO)
	root.add_child(view)
	var drag := DragLayer.new()
	root.add_child(drag)
	drag.register_view(ground)     # 先登记的先比（和开局屏一样）
	drag.register_view(view)
	t.check(ground.visible and not ground.is_visible_in_tree(), "地上视图自己 visible，外框藏着")
	t.check(not DragLayer.shown(ground) and DragLayer.shown(view), "按场景树算：地上不算露着，棋盘露着")
	t.eq(drag.view_at(_center(view, Vector2i(0, 0))), view, "棋盘左半边：落点是棋盘，不是藏起来的地上")
	t.eq(drag.view_at(_center(view, Vector2i(5, 3))), view, "右半边照旧")
	hidden_host.visible = true
	t.eq(drag.view_at(_center(view, Vector2i(0, 0))), ground, "那一栏显示出来之后它才接落点")
	drag.queue_free()
	view.queue_free()
	hidden_host.queue_free()


## 作者 2026-11-27：拿一个包换另一个包，新包按原位盖得住的旧东西留在原处不掉；盖不住的才到地上（逐件判断，不重排）
static func run_bag_swap_keeps_fitting(t: TestCase) -> void:
	t.begin("DragLayer · 换包：新包盖得住的旧东西原位留下")
	ItemInstance.reset_uid_counter()
	var tall := _bag_def("bag6", ["11", "11", "11"])     # 2 宽 3 高
	var square := _bag_def("bag4", ["11", "11"])
	var wide := _bag_def("bag9", ["111", "111", "111"])
	var dot := _def("dot", ["1"])
	var bar := _def("bar", ["1", "1"])

	var board := GridInventory.new(Vector2i(6, 6), 1, true)
	var shelf := GridInventory.new(Vector2i(6, 6), 2, true)
	var view := _view(board, Vector2.ZERO)
	var view_s := _view(shelf, Vector2(500, 0))
	var stash := ItemStash.new(3, 0)
	var drag := DragLayer.new()
	drag.stash = stash
	drag.register_view(view)
	drag.register_view(view_s)

	var old := ItemInstance.create(tall)
	board.place(old, Vector2i(0, 0), 0)
	var a := ItemInstance.create(dot)
	var b := ItemInstance.create(dot)
	var c := ItemInstance.create(bar)
	board.place(a, Vector2i(0, 0), 0)
	board.place(c, Vector2i(1, 0), 0)     # (1,0)-(1,1)
	board.place(b, Vector2i(1, 2), 0)
	var a_seq := a.placed_seq

	# --- 部分盖得住：2×2 的包换 2×3 的包，上面两行的留下，最下一行的掉 ---
	var sq := ItemInstance.create(square)
	shelf.place(sq, Vector2i(0, 0), 0)
	view_s.grab_requested.emit(view_s, sq.uid, _grab(Vector2i(0, 0)))
	drag.update_preview(_center(view, Vector2i(0, 0)))
	t.check(view._preview_valid and view._preview_victims.has(old.uid), "预览：合法、标着要替换的包")
	t.check(view._preview_victims.has(b.uid) and not view._preview_victims.has(a.uid) and not view._preview_victims.has(c.uid),
		"预览：只把会掉的那件标出来")
	t.check(drag.drop_at(_center(view, Vector2i(0, 0))), "放下：替换成功")
	t.check(board.has_item(a.uid) and a.origin == Vector2i(0, 0), "盖得住的 dot 留在原处")
	t.check(board.has_item(c.uid) and c.origin == Vector2i(1, 0) and c.rotation == 0, "盖得住的 bar 原位原朝向")
	t.eq(board.bag_of(a.uid), sq.uid, "留下的东西归新包")
	t.eq(a.placed_seq, a_seq, "原地没动不算重新置入")
	t.check(not board.has_item(b.uid) and stash.has_item(b.uid), "盖不住的那件到地上")
	t.check(drag.is_dragging() and not board.has_item(old.uid), "旧包拿在手上")
	drag.cancel()

	# --- 全部盖得住：3×3 换 2×2，一件都不掉；没有地上也能换 ---
	if board.has_item(old.uid):
		board.remove(old.uid)     # 取消时旧包回到棋盘空处，挪开它
	drag.stash = null
	var big := ItemInstance.create(wide)
	shelf.place(big, Vector2i(3, 0), 0)
	view_s.grab_requested.emit(view_s, big.uid, _grab(Vector2i(3, 0)))     # 抓包的左上角
	t.check(drag.drop_at(_center(view, Vector2i(0, 0))), "没有地上、旧东西全盖得住：照样能换")
	t.check(board.has_item(a.uid) and board.has_item(c.uid), "两件都留下")
	t.eq(board.bag_of(c.uid), big.uid, "归新包")
	drag.cancel()
	if board.has_item(sq.uid):
		board.remove(sq.uid)

	# --- 有一件要掉、又没有地上：不能换 ---
	var b2 := ItemInstance.create(dot)
	board.place(b2, Vector2i(2, 2), 0)
	var sq2 := ItemInstance.create(square)
	shelf.place(sq2, Vector2i(0, 3), 0)
	view_s.grab_requested.emit(view_s, sq2.uid, _grab(Vector2i(0, 3)))
	t.check(not drag.drop_at(_center(view, Vector2i(0, 0))), "会掉一件但没地方去：不换")
	t.check(board.has_item(big.uid) and board.has_item(b2.uid), "棋盘原样")

	for v in [view, view_s]:
		v.free()
	drag.free()


## 换包的纯模型：新包不收的标签照样掉；手上那包自己的内容物优先占格
static func run_bag_swap_model(t: TestCase) -> void:
	t.begin("GridInventory · 换包按原位逐件保留")
	ItemInstance.reset_uid_counter()
	var tall := _bag_def("bag6", ["11", "11", "11"])
	var potion_bag := _bag_def("belt", ["11", "11", "11"])
	potion_bag.bag_accept_tags = [&"potion"] as Array[StringName]
	var dot := _def("dot", ["1"])
	var potion := _def("potion", ["1"], ["potion"])
	var board := GridInventory.new(Vector2i(6, 6), 1, true)
	var old := ItemInstance.create(tall)
	board.place(old, Vector2i(0, 0), 0)
	var d := ItemInstance.create(dot)
	var p := ItemInstance.create(potion)
	board.place(d, Vector2i(0, 0), 0)
	board.place(p, Vector2i(1, 0), 0)
	var belt := ItemInstance.create(potion_bag)
	var res := board.replace_bag(old.uid, belt, {}, Vector2i(0, 0), 0)
	t.check(res["ok"], "换上药水带")
	t.check(board.has_item(p.uid) and p.origin == Vector2i(1, 0), "药水原位留下")
	t.check((res["shed"] as Array).has(d) and not board.has_item(d.uid), "药水带不收的掉出来")
	t.eq(res["old"], old, "交还旧包")

	# 手上的包带着东西：它的内容物占了的格，旧东西就掉
	var shelf := GridInventory.new(Vector2i(6, 6), 2, true)
	var carry := ItemInstance.create(tall)
	shelf.place(carry, Vector2i(0, 0), 0)
	var mine := ItemInstance.create(potion)
	shelf.place(mine, Vector2i(1, 0), 0)
	var payload := shelf.detach_bag(carry.uid)
	var res2 := board.replace_bag(belt.uid, carry, payload, Vector2i(0, 0), 0)
	t.check(res2["ok"], "带内容物的包也能换")
	t.check(board.has_item(mine.uid) and mine.origin == Vector2i(1, 0), "手上那包的内容物落位")
	t.check((res2["shed"] as Array).has(p), "被它占了格的旧药水掉出来")


## 11-30（作者）：包里有锁住的（【基石】、随身之物）也能换包 —— 新包按原位容得下就留在原处转到新包上；
## 容不下（形状盖不住、新包不收这类）就不换；包自己是【基石】照旧不换
static func run_bag_swap_with_locked_items(t: TestCase) -> void:
	t.begin("DragLayer · 换包：包里锁住的道具原位转到新包上")
	ItemInstance.reset_uid_counter()
	var tall := _bag_def("bag6", ["11", "11", "11"])
	var square := _bag_def("bag4", ["11", "11"])
	var potion_bag := _bag_def("belt", ["11", "11", "11"])
	potion_bag.bag_accept_tags = [&"potion"] as Array[StringName]
	var dot := _def("dot", ["1"])

	var board := GridInventory.new(Vector2i(6, 6), 1, true)
	var shelf := GridInventory.new(Vector2i(6, 6), 2, true)
	var view := _view(board, Vector2.ZERO)
	var view_s := _view(shelf, Vector2(500, 0))
	var stash := ItemStash.new(5, 0)
	var drag := DragLayer.new()
	drag.stash = stash
	drag.register_view(view)
	drag.register_view(view_s)

	var old := ItemInstance.create(tall)
	board.place(old, Vector2i(0, 0), 0)
	var stone := ItemInstance.create(dot)
	stone.set_stone(true)
	board.place(stone, Vector2i(0, 0), 0)
	var pin := ItemInstance.create(dot)
	pin.set_pinned(true, true)     # 可以挪的随身之物：离不开棋盘
	board.place(pin, Vector2i(1, 1), 0)
	var loose := ItemInstance.create(dot)
	board.place(loose, Vector2i(1, 2), 0)
	t.check(board.is_locked(old.uid), "前提：包上有【基石】，包本身挪不动")

	# --- 新包不收这类：锁住的会掉，不换 ---
	var belt := ItemInstance.create(potion_bag)
	shelf.place(belt, Vector2i(0, 0), 0)
	view_s.grab_requested.emit(view_s, belt.uid, _grab(Vector2i(0, 0)))
	drag.update_preview(_center(view, Vector2i(0, 0)))
	t.check(not view._preview_valid, "预览：新包容不下【基石】，红的")
	t.check(not drag.drop_at(_center(view, Vector2i(0, 0))), "类型冲突：不换")
	t.check(board.has_item(old.uid) and board.bag_of(stone.uid) == old.uid, "棋盘原样")
	drag.cancel()

	# --- 形状盖得住锁住的两件，盖不住的普通那件掉地上：能换 ---
	var sq := ItemInstance.create(square)
	shelf.place(sq, Vector2i(3, 0), 0)
	view_s.grab_requested.emit(view_s, sq.uid, _grab(Vector2i(3, 0)))
	drag.update_preview(_center(view, Vector2i(0, 0)))
	t.check(view._preview_valid and view._preview_victims.has(old.uid), "预览：合法、标着要替换的包")
	t.check(drag.drop_at(_center(view, Vector2i(0, 0))), "包上有锁住的道具：照样能换")
	t.check(board.has_item(stone.uid) and stone.origin == Vector2i(0, 0) and stone.is_stone(), "【基石】原位留下，还是基石")
	t.eq(board.bag_of(stone.uid), sq.uid, "【基石】归新包")
	t.check(board.has_item(pin.uid) and board.bag_of(pin.uid) == sq.uid, "随身之物原位转到新包上")
	t.check(not board.has_item(loose.uid) and stash.has_item(loose.uid), "盖不住的普通道具到地上")
	t.check(drag.is_dragging() and not board.has_item(old.uid), "旧包拿在手上")
	drag.cancel()
	if board.has_item(old.uid):
		board.remove(old.uid)

	# --- 形状盖不住锁住的：不换 ---
	var low := ItemInstance.create(tall)
	shelf.place(low, Vector2i(0, 3), 0)
	view_s.grab_requested.emit(view_s, low.uid, _grab(Vector2i(0, 3)))
	t.check(not drag.drop_at(_center(view, Vector2i(0, 1))), "新包会把【基石】挤出去：不换")
	t.eq(board.bag_of(stone.uid), sq.uid, "棋盘原样")
	drag.cancel()

	# --- 包自己是【基石】：不换 ---
	sq.set_stone(true)
	t.check(not board.replace_bag_plan(sq.uid, ItemInstance.create(tall), {}, Vector2i(0, 0), 0)["ok"], "包自己是【基石】：不被替换")

	for v in [view, view_s]:
		v.free()
	drag.free()


static func frame_side_items(t: TestCase, root: Window) -> void:
	t.begin("ItemSide · 一格的纸符拿在手里能转，放下指着另一边；从地上拿起回到没转的朝向；存读后朝向还在")
	ItemInstance.reset_uid_counter()
	var stash := ItemStash.new(2, 0)
	var ground := GroundLayer.new()
	ground.stash = stash
	ground.size = Vector2(400, 300)
	root.add_child(ground)
	var board := GridInventory.new(Vector2i(3, 3), 1, false)
	var view := _view(board, Vector2(600, 0))
	root.add_child(view)
	var drag := DragLayer.new()
	root.add_child(drag)
	drag.register_view(ground)
	drag.register_view(view)
	ground.attach(drag)
	var slip := ItemInstance.create(_def("slip", ["1"], ["charm"]))
	stash.admit(slip)
	slip.rotation = 2
	ground.grab_requested.emit(ground, slip.uid, Vector2(10, 10))
	t.check(drag.drop_at(_center(view, Vector2i(1, 1))), "从地上放进棋盘")
	t.eq([slip.rotation, ItemSide.of(slip)], [0, [Vector2i(1, 2)] as Array[Vector2i]], "朝下")
	view.grab_requested.emit(view, slip.uid, _grab(Vector2i(1, 1)))
	drag.rotate_dragged()
	t.check(drag.drop_at(_center(view, Vector2i(1, 1))), "转一下放回同一格")
	t.eq([slip.rotation, ItemSide.of(slip)], [1, [Vector2i(0, 1)] as Array[Vector2i]], "朝左")
	t.eq(int(slip.to_dict()["rot"]), 1, "朝向写进存档")
	for v: Node in [drag, view, ground]:
		v.queue_free()

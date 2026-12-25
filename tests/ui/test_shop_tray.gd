## 商店「临时放置」（作者 2026-12-25 报：成交后放在里面的道具拿不出来）：右栏的空处盖在它上面，鼠标点到的是右栏。
## 用真鼠标事件走一遍：整块都点得着，成交后拖得进背包、双击得进背包
extends RefCounted

const Shop := preload("res://tests/ui/test_shop_keys.gd")


static func _at(root: Window, p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = Vector2.ONE
	root.push_input(e, true)


static func _press(root: Window, p: Vector2, down: bool, twice := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.double_click = twice
	root.push_input(e, true)


static func wait_take_out(t: TestCase, root: Window) -> void:
	t.hold()
	t.begin("商店「临时放置」：成交后的东西能拖进背包，也能双击进背包")
	var o := Shop._open(root)
	var screen = o["screen"]
	var s: ShopSession = o["session"]
	var run: RunState = screen.flow.run
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bought: Array[ItemInstance] = []
	for i in 2:     # 两件一格的货落在地上
		var inst := ItemInstance.create(run.items.get_def(&"bandage"))
		s.board.clear()
		s.board.place(inst, Vector2i.ZERO, 0)
		s._commit_owned()
		s.board.remove(inst.uid)
		run.storage.insert(inst)
		t.check(s.deal(), "成交")
		bought.append(inst)
	for i in 4:
		await root.get_tree().process_frame
	var tray: Control = screen._tray
	t.eq(tray.stash.items().size(), 2, "都在临时放置里")
	for uid: int in tray.pages[0]:
		_at(root, tray.global_position + tray.item_rect(uid).get_center())
		t.eq(root.gui_get_hovered_control(), tray, "鼠标点得到它")

	var view: InventoryView = screen._inv.board_view
	var free := Vector2i(-1, -1)
	for y in run.board.size.y:
		for x in run.board.size.x:
			if free.x < 0 and run.board.can_place_item(bought[0], Vector2i(x, y), bought[0].rotation):
				free = Vector2i(x, y)
	t.check(free.x >= 0, "背包有空格")
	var from: Vector2 = tray.global_position + tray.item_rect(bought[0].uid).get_center()
	var to := view.global_position + view.cell_origin_px(free) + Vector2.ONE * view.cell_px * 0.5
	_at(root, from)
	_press(root, from, true)
	t.check(screen.drag_layer().is_dragging(), "拿得起来")
	screen.drag_layer().point_at(to)     # 无头没有真光标：告诉拖拽层手在哪
	_press(root, to, false)
	t.check(run.board.has_item(bought[0].uid) and not run.storage.has_item(bought[0].uid), "拖进了背包")

	for i in 2:
		await root.get_tree().process_frame     # 剩下的重新排过
	var rest: Vector2 = tray.global_position + tray.item_rect(bought[1].uid).get_center()
	_at(root, rest)
	_press(root, rest, true, true)
	_press(root, rest, false)
	t.check(run.board.has_item(bought[1].uid) and not run.storage.has_item(bought[1].uid), "双击进了背包")
	screen.queue_free()
	Shop.Support.cleanup(Shop.PREFIX)
	t.release()

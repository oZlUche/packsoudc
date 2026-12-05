## 作者 12-05：背包 / 搜索 / 战利品界面里，道具拖到没有包的格子 = 直接掉到地上（不把操作限死在棋盘外）
extends RefCounted

const SCREEN := Vector2(1600, 900)


static func _def(id: StringName, rows: Array, bag := false) -> ItemDef:
	var d := ItemDef.new()
	d.id = id
	d.display_name = String(id)
	d.shape = ItemShape.from_ascii(rows)
	d.is_bag = bag
	return d


## 地（铺满屏）+ 一块要包的 6x6 棋盘，左上 2x2 放一个包
static func _rig(outside_to_ground := true) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var stash := ItemStash.new(2, 0)
	var board := GridInventory.new(Vector2i(6, 6), 1, true)
	var bag := ItemInstance.create(_def(&"t_bag", ["11", "11"], true))
	board.place(bag, Vector2i(0, 0), 0)
	var ground := GroundLayer.new()
	ground.fills_screen = true
	ground.size = SCREEN
	ground.stash = stash
	ground._sync_norms()
	var view := InventoryView.new()
	view.inventory = board
	view.position = Vector2(400, 200)
	view.size = Vector2(board.size) * InventoryView.CELL
	var drag := DragLayer.new()
	drag.register_view(view)
	drag.register_view(ground)
	drag.stash = stash
	drag.drop_outside_to_stash = outside_to_ground
	return {"ground": ground, "view": view, "drag": drag, "board": board, "stash": stash, "bag": bag}


static func _free(rig: Dictionary) -> void:
	for k in ["ground", "view", "drag"]:
		(rig[k] as Node).free()


static func _cell_center(view: InventoryView, c: Vector2i) -> Vector2:
	return view.position + (Vector2(c) + Vector2(0.5, 0.5)) * InventoryView.CELL


static func _grab(rig: Dictionary, inst: ItemInstance) -> void:
	var view: InventoryView = rig["view"]
	view.grab_requested.emit(view, inst.uid, (Vector2(inst.origin) + Vector2(0.5, 0.5)) * InventoryView.CELL)


static func run_bagless_cell_drops_to_ground(t: TestCase) -> void:
	t.begin("12-05 · 道具拖到棋盘里没包的格子：掉到地上，落点 = 放手点")
	var rig := _rig()
	var board: GridInventory = rig["board"]
	var stash: ItemStash = rig["stash"]
	var drag: DragLayer = rig["drag"]
	var view: InventoryView = rig["view"]
	var dot := ItemInstance.create(_def(&"t_dot", ["1"]))
	t.check(board.place(dot, Vector2i(0, 0), 0), "先放进包里")
	_grab(rig, dot)
	var release := _cell_center(view, Vector2i(4, 4))
	t.check(drag.bagless_cell_at(release), "(4,4) 没有包")
	t.check(drag.drop_view_at(release) == null, "落点按棋盘外算")
	drag.update_preview(release)
	t.check(not view.preview_ok(), "棋盘不画能放的预览（这一下在地上）")
	t.check(drag.drop_ok_at(release), "光标显示能放")
	t.check(drag.drop_at(release), "松手算落下")
	t.check(stash.has_item(dot.uid) and not board.has_item(dot.uid), "到了地上，不在棋盘")
	var want := release / SCREEN
	t.check(stash.spot_of(dot.uid).distance_to(want) < 0.05, "落点在放手处附近（%s vs %s）" % [str(stash.spot_of(dot.uid)), str(want)])
	_free(rig)


static func run_covered_cell_still_places(t: TestCase) -> void:
	t.begin("12-05 · 包里的空格照旧放进包；包拖到空格照旧放上棋盘")
	var rig := _rig()
	var board: GridInventory = rig["board"]
	var stash: ItemStash = rig["stash"]
	var drag: DragLayer = rig["drag"]
	var view: InventoryView = rig["view"]
	var dot := ItemInstance.create(_def(&"t_dot", ["1"]))
	board.place(dot, Vector2i(0, 0), 0)
	_grab(rig, dot)
	var to := _cell_center(view, Vector2i(1, 1))
	t.check(not drag.bagless_cell_at(to), "(1,1) 有包")
	t.check(drag.drop_at(to), "放下")
	t.check(board.has_item(dot.uid) and board.get_item(dot.uid).origin == Vector2i(1, 1), "进了包里的 (1,1)")
	# 空包拖到没包的地方 = 摆包
	var bag2 := ItemInstance.create(_def(&"t_bag2", ["1"], true))
	drag.grab_free(bag2, stash, Vector2i.ZERO, 0, Vector2i.ZERO)     # 游离的包直接上手
	if drag.is_dragging():
		var at := _cell_center(view, Vector2i(4, 4))
		t.check(not drag.bagless_cell_at(at), "拖的是包：空格不算地上")
		drag.update_preview(at)
		t.check(drag.drop_at(at), "包放下")
		t.check(board.has_item(bag2.uid) and board.is_covered(Vector2i(4, 4)), "包摆在 (4,4)")
	else:
		t.check(false, "grab_free 没拿起包")
	_free(rig)


static func run_locked_and_no_ground_bounce(t: TestCase) -> void:
	t.begin("12-05 · 锁住的道具、或这一屏不许落地：拖到没包的格子照旧弹回")
	var rig := _rig()
	var board: GridInventory = rig["board"]
	var stash: ItemStash = rig["stash"]
	var drag: DragLayer = rig["drag"]
	var view: InventoryView = rig["view"]
	var dot := ItemInstance.create(_def(&"t_dot", ["1"]))
	board.place(dot, Vector2i(0, 0), 0)
	dot.set_locked(true)
	_grab(rig, dot)
	var release := _cell_center(view, Vector2i(4, 4))
	t.check(not drag.bagless_cell_at(release), "锁住的不落地")
	t.check(not drag.drop_at(release), "弹回")
	t.check(board.has_item(dot.uid) and not stash.has_item(dot.uid), "还在包里")
	_free(rig)

	var rig2 := _rig(false)
	var board2: GridInventory = rig2["board"]
	var drag2: DragLayer = rig2["drag"]
	var view2: InventoryView = rig2["view"]
	var dot2 := ItemInstance.create(_def(&"t_dot", ["1"]))
	board2.place(dot2, Vector2i(0, 0), 0)
	_grab(rig2, dot2)
	var r2 := _cell_center(view2, Vector2i(4, 4))
	t.check(not drag2.bagless_cell_at(r2), "店里这类「拖出去 = 放回」的屏不算地上")
	t.check(not drag2.drop_at(r2), "弹回")
	t.check(board2.has_item(dot2.uid), "还在包里")
	_free(rig2)

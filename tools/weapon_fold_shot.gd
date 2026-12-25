## 折起来截图：长枪按钮、原地折、展不开拿在手上、横着的长条
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/weapon_fold_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "weapon_fold_shot"
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go.call_deferred()


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _pin(view: InventoryView, uid: int) -> void:
	for tip in root.find_children("*", "HoverTip", true, false):
		if (tip as HoverTip).is_inside_tree():
			(tip as HoverTip).pin_actions(view, uid)
			return


## 按悬停窗里的按钮，和玩家点的一样
func _press(text: String) -> void:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == text:
			b.pressed.emit()
			return
	print("没有按钮 ", text)


func _go() -> void:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	f.meta.tech_levels.merge({"board_cols": 3, "board_rows": 3})
	f.derive_techs()
	f.new_run()
	var setup = game.base()
	setup.show_page(1)
	await _shot("0_setup", 60)
	var board: GridInventory = setup.board
	for it: ItemInstance in board.items():
		if not it.def.is_bag:
			board.remove(it.uid)
	var put := func(id: StringName) -> ItemInstance:
		var it := ItemInstance.create(f.items.get_def(id))
		it.uid = f.meta.allocate_uid()
		for rot in 4:
			for y in board.size.y:
				for x in board.size.x:
					if board.can_place_def(it.def, Vector2i(x, y), rot, it.uid) and board.place(it, Vector2i(x, y), rot):
						return it
		print("放不下 ", id, " 棋盘 ", board.size)
		return null
	var spear: ItemInstance = put.call(&"long_spear")
	var view: InventoryView = setup._board_view
	var px := func(it: ItemInstance) -> Vector2: return view.global_position + (Vector2(it.origin + it.cells()[0]) + Vector2.ONE * 0.5) * view.cell_px
	setup._refresh()
	if spear == null:
		await _shot("1_board")
		quit()
		return
	root.warp_mouse(px.call(spear))
	await _shot("1_hover", 60)
	_pin(view, spear.uid)
	await _shot("2_pinned", 30)
	_press(UiText.t("half.fold"))
	for id: StringName in [&"longsword"]:
		var it: ItemInstance = put.call(id)
		if it != null:
			WeaponFold.turn_in_place(board, it, true)
	setup._refresh()
	root.warp_mouse(px.call(spear))
	await _shot("3_folded", 60)
	_pin(view, spear.uid)
	await _shot("4_folded_pinned", 30)
	print("占满 ", board.free_cell_count(), " 折着 ", board.items().map(func(i: ItemInstance) -> Array: return [i.def.id, i.origin, i.rotation]))
	var crowd: ItemInstance = put.call(&"shortsword")     # 挤住，长枪展不开
	print("挤着 ", crowd != null)
	setup._refresh()
	for id: StringName in [&"long_spear", &"short_spear", &"siege_spear", &"longsword", &"door_bar", &"balance_pole"]:
		var art := ItemPainter.art_of(WeaponFold.folded_def(f.items.get_def(id)), 96)
		if art != null:
			art.get_image().save_png("%s/art_%s.png" % [_dir, id])
	_press(UiText.t("half.unfold"))
	print("拿在手上 ", setup._drag.is_dragging())
	root.warp_mouse(px.call(spear) + Vector2(60, 60))
	setup._drag.update_preview(px.call(spear) + Vector2(60, 60))
	await _shot("5_hold", 10)
	setup._drag.cancel()
	S.cleanup(PREFIX)
	quit()

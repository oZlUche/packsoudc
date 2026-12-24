## STACK-01 截图：研究、拖到能叠的东西上、选了叠放、叠好、叠不上
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/stack_01_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "stack_01_shot"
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


func _go() -> void:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	f.meta.tech_levels.merge({"hauling": 2, "board_cols": 1, "board_stack": 2})
	f.meta.insight = 9
	f.derive_techs()
	f.new_run()
	var setup = game.base()
	for i in f.characters.size():
		if f.characters[i].id == &"marcus":
			setup.choose_character(i)
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.show_page(1)
	await _shot("setup", 60)
	var board: GridInventory = setup.board
	var at := (board.bags()[0] as ItemInstance).origin
	var put := func(id: StringName, cell: Vector2i, rot := 0) -> ItemInstance:
		var it := ItemInstance.create(f.items.get_def(id))
		it.uid = f.meta.allocate_uid()
		if not board.place(it, cell, rot):
			push_error("放不下 %s" % id)
		return it
	var shield: ItemInstance = put.call(&"round_shield", at)
	var knife: ItemInstance = put.call(&"knife", at + Vector2i(2, 0))
	setup._refresh()
	var view: InventoryView = setup._board_view
	var px := func(cell: Vector2i) -> Vector2: return view.global_position + (Vector2(cell) + Vector2.ONE * 0.5) * view.cell_px
	for step in [["offer", at + Vector2i(1, 1), false], ["stack", at + Vector2i(1, 1), true], ["refuse", at + Vector2i(1, 0), true]]:
		root.warp_mouse(px.call(knife.origin))
		await process_frame
		view.grab_requested.emit(view, knife.uid, (Vector2(knife.origin) + Vector2.ONE * 0.5) * view.cell_px)
		if step[2]:
			setup._drag.toggle_stacking()
		root.warp_mouse(px.call(step[1]))
		await process_frame
		setup._drag.update_preview(px.call(step[1]))
		await _shot(step[0], 10)
		setup._drag.cancel()
	if not BoardStack.put(board, _lift(board, knife), at + Vector2i(1, 1), 0, true):
		push_error("叠不上")
	setup._refresh()
	root.warp_mouse(px.call(at))
	await _shot("done", 60)
	for tip in root.find_children("*", "HoverTip", true, false):
		if (tip as HoverTip).is_inside_tree():
			(tip as HoverTip).pin_actions(view, shield.uid)
			break
	await _shot("pinned", 40)
	var tech := preload("res://ui/game/tech_panel.gd").new()
	root.add_child(tech)
	tech.set_anchors_preset(Control.PRESET_FULL_RECT)
	tech.setup(f, null)
	tech.select(&"board_stack")
	await _shot("tech", 30)
	S.cleanup(PREFIX)
	quit()


func _lift(board: GridInventory, it: ItemInstance) -> ItemInstance:
	board.remove(it.uid)
	return it

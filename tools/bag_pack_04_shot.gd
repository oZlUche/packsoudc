## BAG-PACK-04 截图：棋盘布袋和套娃袋、井口袋和分水袋（摆对、摆错、转向）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/bag_pack_04_shot.gd -- <输出目录> <zh|en>
extends SceneTree

const Ui := preload("res://tests/ui/test_tech_new_01_ui.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames: int = 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _lay(run: RunState, rows: Array) -> void:
	for bags in [false, true]:
		for it: ItemInstance in run.board.items().duplicate():
			if run.board.acts_as_bag(it.def) == bags:
				run.board.remove(it.uid)
	for row: Array in rows:
		var it := ItemInstance.create(run.items.get_def(row[0]))
		if not run.board.place(it, row[1], row[2] if row.size() > 2 else 0):
			print("SCRIPT 摆不下 ", row)


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "knife", "seed": 3})
	var o := Vector2i.ZERO
	_lay(f.run, [[&"checker_bag", o], [&"knife", o], [&"copper_ore", Vector2i(2, 0)], [&"raw_salt", Vector2i(0, 2)],
		[&"nesting_bag", Vector2i(4, 0)], [&"broadsword", Vector2i(4, 0)], [&"knife", Vector2i(5, 0)], [&"knife", Vector2i(6, 0)]])
	await _shot("checker_nesting", 60)
	_lay(f.run, [[&"well_bag", o], [&"raw_salt", Vector2i(1, 0)], [&"raw_salt", Vector2i(3, 1)], [&"raw_salt", Vector2i(1, 3)], [&"raw_salt", Vector2i(0, 1)], [&"knife", Vector2i(1, 1)],
		[&"tide_line_bag", Vector2i(4, 0)], [&"knife", Vector2i(4, 0)], [&"knife", Vector2i(5, 3)], [&"knife", Vector2i(6, 1)]])
	await _shot("well_tide")
	f.run.board.remove(Ui.of_board(f.run.board, &"raw_salt").uid)
	await _shot("well_loose")
	_lay(f.run, [[&"tide_line_bag", o, 1], [&"knife", Vector2i(3, 0)], [&"knife", o],
		[&"nesting_bag", Vector2i(4, 3), 1], [&"knife", Vector2i(5, 3), 1], [&"raw_salt", Vector2i(5, 4)], [&"checker_bag", Vector2i(0, 3)]])
	await _shot("turned")
	quit()

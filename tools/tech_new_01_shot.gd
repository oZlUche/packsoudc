## TECH-NEW-01 截图：预演两次、活结放下一件、休息点换柄、出征页装夹层、科技树。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/tech_new_01_shot.gd -- <输出目录> <zh|en>
extends SceneTree

const Ui := preload("res://tests/ui/test_tech_new_01_ui.gd")
const Strap := preload("res://tests/ui/test_strap_01.gd")
const LEVELS := {"false_bottom": 2, "rehearsal": 2, "quick_release": 2, "spare_handles": 2}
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


func _open() -> Node:
	var game: Node = Ui.open_game(root, LEVELS.merged({"thorough_search": 1, "scouting": 1, "smithy": 2, "warehouse": 2, "level_remove": 1}))
	UiText.lang = _lang
	return game


func _go() -> void:
	await process_frame
	var game := _open()
	var f: GameFlow = game.flow
	f.meta.commissions.grants["tech"] = true
	f._go(GameFlow.Screen.META)
	game.base().show_tab("tech")
	game.base().tech_panel().show_tree(TechDef.TREE_MECHANISM)
	game.base().tech_panel().select(&"rehearsal")
	await _shot("techs", 80)
	Ui.close_game(game)
	await process_frame
	await process_frame

	game = _open()
	f = game.flow
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "broadsword,knife,iron_spear", "seed": 3})
	await _shot("prebattle")
	var pre: Node = game.overlay()
	pre.rehearse()
	KnackModule.of(f.run).toggle_aside(Ui.of_board(f.run.board, &"iron_spear"))
	pre.rehearse()
	await _shot("rehearsed")
	NodeTrial.leave(f)
	Ui.close_game(game)
	await process_frame
	await process_frame

	game = _open()
	f = game.flow
	NodeTrial.enter(f, {"kind": "rest", "items": "broadsword,iron_spear", "seed": 3})
	await _shot("camp")
	(game.overlay().find_child("HandleKey", true, false) as Button).pressed.emit()
	SpareHandle.act(f.run, Ui.of_board(f.run.board, &"iron_spear"), "cut")
	await _shot("cut")
	SpareHandle.act(f.run, Ui.of_board(f.run.board, &"broadsword"), "fit")
	await _shot("fit")
	NodeTrial.leave(f)
	Ui.close_game(game)
	await process_frame
	await process_frame

	game = _open()
	f = game.flow
	f.new_run()
	var setup: Node = game.base()
	setup.show_page(1)
	var bag: ItemInstance = Strap.lay(setup.board, f)[0]
	setup.board.place(ItemInstance.create(f.items.get_def(&"copper_ore")), Vector2i.ZERO, 0)
	FalseBottom.put(setup.board, bag, 0, 2)
	setup.board.touch()
	await _shot("bottom")
	Ui.close_game(game)
	quit()

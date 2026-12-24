## STRAP-01 截图：开局屏的改包窗「穿带」页、系上之后的棋盘和悬浮窗、科技树。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/strap_01_shot.gd -- <输出目录> <zh|en>
extends SceneTree

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Strap := preload("res://tests/ui/test_strap_01.gd")
const PREFIX := "strap01_shot"
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String) -> void:
	for i in 30:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var game: Node = Setup._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["bag_strap", "bag_fold", "bag_ballast", "bag_lining"]:
		f.meta.tech_levels[id] = 3
	f.meta.tech_levels["warehouse"] = 2
	f.derive_techs()
	f._go(GameFlow.Screen.META)
	f.new_run()
	var setup = game.base()
	setup.choose_character(0)
	setup.show_page(1)
	var put := Strap.lay(setup.board, f)
	await _shot("board_before")
	var box: BagFoldBox = setup.open_fold(put[1].uid)     # 普通皮包：四页都在
	box.turn_to("strap")
	await _shot("box_plain")
	box.close()
	box = setup.open_fold(put[0].uid)
	await _shot("box_fanny")
	box.confirm()
	await _shot("board_strapped")
	setup.warn(DragLayer.refused_notice(setup.board, put[0].uid))
	await _shot("lift_notice")
	S.cleanup(PREFIX)
	quit()

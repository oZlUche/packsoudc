## STEWARD-01 截图：营地出征页的【照上回再来】、差额单、挑替代、出发前的便条。字号用最大一档
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/steward_01_shot.gd -- <目录> zh|en
extends SceneTree

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const T := preload("res://tests/ui/test_steward_01.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String) -> void:
	for i in 25:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var game = Fixture._game(root, T.PREFIX, true)
	var f: GameFlow = game.flow
	var m := f.meta
	UiText.lang = _lang
	UiTheme.set_text_size(&"large")
	for id in ["base_tour", "god_pick", "level_pick"]:
		m.coach_seen.append(id)
	T.ready_trip(game, [&"knife", &"whetstone", &"ration"])
	game.base().show_tab("expedition")
	await _shot("camp")
	f.new_run(true)
	await _shot("ready")
	game.base().cancel()
	m.warehouse.remove(T.first(m, &"whetstone").uid)
	T.first(m, &"ration").set_locked(true)
	m.grant([f.items.get_def(&"vegetable_soup"), f.items.get_def(&"iron_ore")])
	m.last_trip["character"] = "gone"
	m.last_carry_funds = 20
	f.new_run(true)
	await _shot("sheet")
	game.base().repeat_sheet.pick()
	await _shot("pick")
	game.base().repeat_sheet.close()
	await _shot("ready_short")
	game.free()
	quit()

## SEARCH-01 截图：架子（刚来、拿了两件）、枯井（两层、断绳）、兽窝（刚来、拿了一件）。字号用最大一档
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/search_01_shot.gd -- <目录> zh|en
extends SceneTree

const Bench := preload("res://tests/run/test_search_01.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go.call_deferred()


func _shot(name: String) -> void:
	for i in 40:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _at(game: GameDirector, spot: String) -> GameFlow:
	NodeTrial.enter(game.flow, {"kind": "search", "spot": spot, "seed": 5})
	return game.flow


func _go() -> void:
	var game: GameDirector = load("res://ui/game/game.tscn").instantiate()
	game.save_path = "user://search_01_shot_run.json"
	game.meta_path = "user://search_01_shot_meta.json"
	game.settings_path = "user://search_01_shot_settings.json"
	root.add_child(game)
	await process_frame
	UiText.lang = _lang
	UiTheme.set_text_size(&"large")
	var f := _at(game, PuzzleSpot.SHELF)
	await _shot("shelf")
	f.spot_act(PuzzleSpot.TAKE, 0)
	f.spot_act(PuzzleSpot.TAKE, 4)
	await _shot("shelf_taken")
	f = _at(game, PuzzleSpot.WELL)
	await _shot("well")
	Bench._rig(f, 2)
	f.spot_act(PuzzleSpot.LOWER)
	var screen := game._overlay as SpotScreen
	for inst: ItemInstance in screen.found.items().duplicate():
		screen.swap(screen.found, inst.uid)
	f.spot_act(PuzzleSpot.LOWER)
	await _shot("well_layer")
	f.spot_act(PuzzleSpot.LOWER)
	await _shot("well_broke")
	f = _at(game, PuzzleSpot.DEN)
	Bench._rig(f, 4)
	f.spot_act(PuzzleSpot.TAKE, 1)
	await _shot("den")
	f.hide_overlay()
	await _shot("map")
	quit()

## SEEN-01 截图：同一则事件第一、二、三次打开，第三次停在选过的那项上；设置里那一项。字号用最大一档
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/seen_01_shot.gd -- <目录> zh|en
extends SceneTree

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


func _go() -> void:
	var game: GameDirector = load("res://ui/game/game.tscn").instantiate()
	game.save_path = "user://seen_01_shot_run.json"
	game.meta_path = "user://seen_01_shot_meta.json"
	game.settings_path = "user://seen_01_shot_settings.json"
	root.add_child(game)
	await process_frame
	UiText.lang = _lang
	UiTheme.set_text_size(&"large")
	for i in 3:
		NodeTrial.enter(game.flow, {"kind": "event", "id": "event_clock_vendor", "coins": 50})
		if i == 2:
			await process_frame
			var b := (game.overlay().get("_option_btns") as Array)[0] as InkOption
			var at := InputEventMouseMotion.new()
			at.position = root.get_final_transform() * b.get_global_transform_with_canvas() * (b.size * 0.5)
			at.global_position = at.position
			Input.parse_input_event(at)
			for n in 90:
				await process_frame
		await _shot("seen_%d" % (i + 1))
		game.flow.choose_event(0)
	var page: Control = load("res://ui/game/settings_screen.gd").new()
	page.set("flow", game.flow)
	page.set("font", UiPalette.cjk_font())
	page.z_index = 200
	root.add_child(page)
	page.call("open", {})
	await process_frame
	var btn := page.get("_seen_btn") as Control
	for s in page.find_children("*", "ScrollContainer", true, false):
		if s.is_ancestor_of(btn):
			(s as ScrollContainer).ensure_control_visible(btn)
	await _shot("settings")
	quit()

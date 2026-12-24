## AILMENT-01 截图：战前屏上写着流血减半、中毒减半的发条哨兵。字号用最大一档
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/ailment_01_shot.gd -- <目录> zh|en
extends SceneTree


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var game: GameDirector = load("res://ui/game/game.tscn").instantiate()
	game.save_path = "user://ailment_01_shot_run.json"
	game.meta_path = "user://ailment_01_shot_meta.json"
	game.settings_path = "user://ailment_01_shot_settings.json"
	root.add_child(game)
	await process_frame
	UiText.lang = a[1]
	UiTheme.set_text_size(&"large")
	print("进不去：", NodeTrial.enter(game.flow, {"kind": "battle", "id": "clockwork_sentry", "chapter": "clockwork_hourglass"}))
	for i in 60:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/ailment_%s.png" % [a[0], a[1]])
	quit()

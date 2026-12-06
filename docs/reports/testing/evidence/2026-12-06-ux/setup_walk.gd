## 用独立 XDG_DATA_HOME 和 --profile=slice 运行。UX_SHOTS 指向已有的临时目录。
extends SceneTree

func _initialize() -> void:
	exercise.call_deferred()

func settle() -> void:
	for i in 12:
		await process_frame

func capture(label: String) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	var filename := OS.get_environment("UX_LANG") + "-" + label + ".png"
	print("capture ", filename, " ", root.size, " error=", root.get_texture().get_image().save_png(OS.get_environment("UX_SHOTS").path_join(filename)))

func click(control: Control) -> void:
	var pos := control.get_global_transform_with_canvas() * (control.size / 2)
	var move := InputEventMouseMotion.new()
	move.position = pos
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = down
		root.push_input(event, true)
	await settle()

func exercise() -> void:
	var settings := GameSettings.new()
	settings.language = OS.get_environment("UX_LANG")
	settings.text_size = &"large" if settings.language == "en" else &"medium"
	settings.save_to("user://ux-settings.json")
	var game = load("res://ui/game/game.tscn").instantiate()
	game.settings_path = "user://ux-settings.json"
	game.save_path = "user://ux-run.json"
	game.meta_path = "user://ux-meta.json"
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.start_new_game()
	flow.choose_event(0)
	await capture("tutorial")
	if not game.base().tutorial_ask_open():
		quit(2)
		return
	game.base().decline_tutorial()
	flow.new_run()
	var setup = game.base()
	await capture("character")
	print("chapter=", setup.chapter().id, " character=", setup.character().id)
	setup.next_page()
	await capture("kit")
	var hint: Control = setup.preset_hint_box()
	print("hint=",hint.visible, " hint_rect=",hint.get_global_rect())
	for i in [1, 2]:
		var tag: Control = setup._preset_btns[i]
		print("tag=", i," focus=",tag.focus_mode," tip=",tag.tooltip_text.replace("\n"," / "))
		await click(tag)
		print("clicked=",i," actual_index=",setup.preset_index," hint=",hint.visible)
		await capture("kit-%d" % i)
	setup.next_page()
	await capture("map")
	print("fixed_supply=",setup.fixed_supply_tip(setup.chapter()))
	quit()

## 用独立用户目录和 --profile=slice 运行。
extends SceneTree

func _initialize() -> void:
	exercise.call_deferred()

func press(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)
		await process_frame

func exercise() -> void:
	var game = load("res://ui/game/game.tscn").instantiate()
	root.add_child(game)
	game.flow.start_new_game()
	game.flow.choose_event(0)
	if not game.base().tutorial_ask_open():
		quit(2)
		return
	game.base().decline_tutorial()
	game.flow.new_run()
	var setup = game.base()
	print("roster=", setup._characters.map(func(c: CharacterDef): return c.id))
	setup.next_page()
	for i in 12:
		await process_frame
	var owners := {}
	var preset_visits := 0
	for i in 40:
		await press(KEY_TAB)
		var focus := root.gui_get_focus_owner()
		var label := (focus as Button).text if focus is Button else str(focus)
		owners[label] = int(owners.get(label, 0)) + 1
		if focus != null and setup._preset_btns.has(focus):
			preset_visits += 1
	print("Tab x40 owners=", owners, " preset_visits=", preset_visits)
	var owner := root.gui_get_focus_owner()
	if owner != null:
		owner.release_focus()
	print("before Enter page=", setup._page, " preset=", setup.preset_index)
	await press(KEY_ENTER)
	print("after Enter page=", setup._page, " preset=", setup.preset_index)
	game.queue_free()
	await process_frame
	quit()

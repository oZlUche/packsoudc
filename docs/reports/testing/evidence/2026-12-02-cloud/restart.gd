extends SceneTree
const Support := preload("res://tests/run/flow_support.gd")
func _initialize() -> void:
	go.call_deferred()

func go() -> void:
	if not OS.get_environment("XDG_DATA_HOME").get_file().begins_with("qa-test-"):
		push_error("需要专用 XDG_DATA_HOME，最后一级目录名须以 qa-test- 开头")
		quit(2)
		return
	var cash := OS.get_cmdline_user_args().has("cash")
	var boot = load("res://ui/boot.tscn").instantiate()
	root.add_child(boot)
	current_scene = boot
	print("BOOT ",boot.lang)
	while current_scene == boot or current_scene == null:
		await process_frame
	var game = current_scene
	var f: GameFlow = game.flow
	print("MENU ",f.settings.language," profile=", f.profile," debug=",f.settings.debug_mode)
	if OS.get_cmdline_user_args().has("write"):
		f.start_new_game()
		f.choose_event(0)
		game.base().decline_tutorial()
		if cash:
			f.meta.funds = 731
			f.save_meta()
		f.new_run()
		var setup = game.base()
		setup.show_page(1)
		setup.choose_preset(1)
		setup.show_page(2)
		if cash:
			for i in setup._chapters.size():
				if setup._chapters[i].id == &"free_mode":
					setup.choose_chapter(i)
					break
			setup.set_carry_funds(30)
			print("funds_before=", f.meta.funds, " carry_request=",setup.carry_funds)
		setup.set_run_seed(1202)
		setup.preview().finish()
		var entries: Array = setup.preview().entry_ids()
		if entries.size() > 0:
			setup.pick_spawn(int(entries[0]))
			setup.close_hint()
		print("depart=",Support.depart(setup))
	else:
		print("continue=",f.continue_game()," screen=",GameFlow.Screen.keys()[f.screen]," meta_funds=",f.meta.funds)
	if f.run == null:
		quit(0 if cash and not OS.get_cmdline_user_args().has("write") else 1)
		return
	var ids := []
	for it in f.run.board.items():
		ids.append(it.def.id)
	ids.sort()
	print("STATE ",f.run.chapter.id," ",f.run.run_seed," ",f.run.travel.current_id," ",ids)
	if OS.get_cmdline_user_args().has("write"):
		for i in 120:
			await process_frame
		print("after_120_frames has_run_file=",f.has_save()," meta_funds=",f.meta.funds," wallet=",f.run.wallet.balance)
		if OS.get_cmdline_user_args().has("save"):
			print("save_and_quit=",f.save_and_quit())
	quit()

extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const OUT := "res://docs/reports/testing/run-star-09/"


func _initialize() -> void:
	go.call_deferred()


func shot(id: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	print(id, " png=", root.get_texture().get_image().save_png(OUT + id + ".png"))


func go() -> void:
	var p := Support.paths("runstar09")
	var game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = p.run
	game.meta_path = p.meta
	game.settings_path = p.settings
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for ch in flow.chapters:
		if ch.grants_unlock != &"":
			flow.meta.grant_unlock(ch.grants_unlock)
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	setup.show_page(1)
	for i in setup._chapters.size():
		if setup._chapters[i].allow_carry_in and flow.tutorial_number(setup._chapters[i]) == 0:
			setup.choose_chapter(i)
			break
	print("chapter ", setup.chapter().id, " char ", setup.character().id, " button ", setup._star_button.visible)
	setup._star_button.pressed.emit()
	await shot("offer")
	setup._star_button.pressed.emit()
	var loan: ItemInstance = setup._star_loan()
	if loan == null:
		print("no loan")
		quit(2)
		return
	print("loan ", loan.origin)
	setup._star_button.pressed.emit()
	print("returned ", setup._star_loan() == null)
	setup._star_button.pressed.emit()
	setup._star_button.pressed.emit()
	loan = setup._star_loan()
	for x in [0,2]:
		var stone := ItemInstance.create(flow.items.get_def(&"whetstone"))
		flow.meta.warehouse.admit(stone)
		if InventoryService.transfer_auto(flow.meta.warehouse, stone.uid, setup.board):
			setup.board.remove(stone.uid)
			print("stone ", setup.board.place(stone, loan.origin + Vector2i(x,0)))
	setup._star_button.pressed.emit()
	print("nonempty kept ", setup._star_loan() == loan)
	await shot("loadout")
	flow.next_run_seed = 5
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	print("depart ", setup.can_depart(), Support.depart(setup))
	var s := flow.run
	if s == null:
		quit(3)
		return
	print("core ", s.star_core.to_dict())
	Support.skip_opening_pick(game.base(), s)
	await shot("map")
	var results := []
	s.events.battle_finished.connect(func(_n,r,_w): results.append(r.initial.sides[0].resources.armor[0]))
	var dist := MapNavigator.distance_map(s.map, s.travel.current_id)
	var target := -1
	for n: MapNode in s.map.nodes.values():
		if n.type == &"battle" and dist.has(n.id) and (target == -1 or dist[n.id] < dist[target]):
			target = n.id
	print("seed ", s.run_seed, " target ", target, " start ", s.travel.current_id)
	if target >= 0:
		print("walk ", Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), " screen ", flow.screen)
		await shot("prebattle")
		print("start ", flow.start_battle())
	print("armor ", results, " state ", s.star_core.to_dict())
	await shot("battle")
	var ok := results.size() == 1 and s.star_core.distance._last_ids[0] == "AA"
	game.queue_free()
	await process_frame
	await process_frame
	Support.cleanup("runstar09")
	var t := TestCase.new()
	preload("res://tests/run/test_run_star_09.gd").run_star(t)
	print("checks ", t.checks, " failures ", t.failures)
	quit(0 if ok and t.passed() and t.checks >= 18 else 4)

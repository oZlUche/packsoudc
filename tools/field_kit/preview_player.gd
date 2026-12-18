extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const Cases := preload("res://tests/ui/test_stats_strip_216.gd")
const ContainerScreen := preload("res://ui/game/container_screen.gd")
const PREFIX := "art_board_preview"
var flow: GameFlow
var target: String
var win: BagWindow

func _initialize() -> void:
	call_deferred("_start")

func _capture(tag: String, node: Control = null) -> void:
	for frame in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if node != null:
		var area := Rect2i(node.get_global_rect())
		print(tag, area)
		pic = pic.get_region(area)
	assert(pic.save_png(target.path_join(tag+".png")) == OK)

func _start() -> void:
	target = OS.get_cmdline_user_args()[0]
	flow = Cases._flow(PREFIX)
	var run := flow.run
	var characters := TestSupport.load_content("free_mode", ["characters"])
	for ch in characters.characters:
		if ch.id == &"marcus":
			run.character = ch
			break
	assert(run.character != null)
	print("BOARD ",run.board.size)
	win = BagWindow.new()
	win.setup_bag(run, UiPalette.cjk_font(), quit)
	root.add_child(win)
	await process_frame
	win.position = Vector2(32,32)
	await _capture("start",win)
	win.free()
	run.board = GridInventory.new(Vector2i(9,6),1,true)
	var board := run.board
	for entry in [["tool_roll",4,2],["war_pack",0,0],["lone_king_pack",4,0],["sack",7,0],["bag_leather",0,3],["treasure_satchel",3,3],["bag_long",3,5],["hunting_bag",7,3]]:
		assert(board.place(ItemInstance.create(run.items.get_def(entry[0])),Vector2i(entry[1],entry[2])))
	assert(board.place(ItemInstance.create(run.items.get_def("fanny_pack")),Vector2i(6,3),1))
	var pool := ["steel_axe","plate_cuirass","ale","big_pumpkin","panacea","smoked_fish","brass_compass","healing_draught","star_astrolabe","blood_ruby","emerald","ration","blood_tusk","dried_fruit","dried_herbs","silver_brooch","fire_crystal","arc_coil_core","crystal_shards"]
	for id in pool + pool + pool + pool:
		var it := ItemInstance.create(run.items.get_def(id))
		for pos in 54:
			var at := Vector2i(pos%9,floori(pos/9.0))
			if board.can_place_item(it,at,0):
				assert(board.place(it,at))
				break
	win = BagWindow.new()
	win.setup_bag(run, UiPalette.cjk_font(), quit)
	root.add_child(win)
	await process_frame
	win.position = Vector2(32,32)
	for i in 54:
		assert(board.cell_uid(Vector2i(i%9, floori(i/9.0))) != GridInventory.EMPTY_UID, str(i))
	print("FULL_54")
	var origin := win.panel.board_view.global_position
	for cover in [false,true]:
		win.set_cover(cover)
		for mode in 3:
			var tab := win._tabs.get_child(mode) as Button
			tab.pressed.emit()
			await _capture(("cover" if cover else "page")+str(mode),win)
			assert(win.sidebar == mode)
			assert(not cover or win._leaf.position.x > win.frame.get_rect().end.x)
			for i in 3:
				assert((win._tabs.get_child(i) as Button).button_pressed == (mode == i))
			assert(win.card.visible == (mode != BagWindow.Sidebar.BODY))
			assert(win.body_board.visible == (mode != BagWindow.Sidebar.STATS))
			assert(win.panel.board_view.global_position == origin)
			assert(win._tabs.get_global_rect().end.x < win.close_button.global_position.x)
			assert(win.get_global_rect().encloses(win.panel.strip.get_global_rect()))
	win.set_cover(false)
	win.set_sidebar(BagWindow.Sidebar.STATS)
	if OS.get_cmdline_user_args().has("--live"):
		return
	win.panel.board_view.set_footprints(true)
	await _capture("drag",win)
	win.free()
	var screen = ContainerScreen.new()
	screen.flow = flow
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.LOOT
	root.add_child(screen)
	screen.open({"container":LootPacker.board_of([&"ale",&"brass_compass",&"steel_axe",&"panacea"] as Array[StringName],Vector2i(6,4),run.items)})
	await _capture("loot",screen._overlay_frame)
	screen.free()
	flow = null
	Support.cleanup(PREFIX)
	print("PLAYER_BOARD_OK")
	quit()

extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const Cases := preload("res://tests/ui/test_stats_strip_216.gd")
const ContainerScreen := preload("res://ui/game/container_screen.gd")
var stage := SubViewport.new()
const PREFIX := "art_board_preview"
var flow: GameFlow
var target: String
var win: BagWindow

func _initialize() -> void:
	call_deferred("_start")

func _capture(tag: String) -> void:
	for frame in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var pic := stage.get_texture().get_image()
	assert(pic.get_size() == Vector2i(1920,1080))
	assert(pic.save_png(target.path_join(tag+".png")) == OK)

func _open_tools() -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_RIGHT if down else 0
		event.position = win._header.get_global_rect().get_center()
		event.global_position = event.position
		stage.push_input(event, true)
		await process_frame

func _start() -> void:
	target = OS.get_cmdline_user_args()[0]
	stage.size = Vector2i(1920,1080)
	stage.size_2d_override = Vector2i(1778,1000)
	stage.size_2d_override_stretch = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var host := SubViewportContainer.new()
	host.size = root.get_visible_rect().size
	root.add_child(host)
	host.add_child(stage)
	host.scale = root.get_visible_rect().size / Vector2(stage.size)
	flow = Cases._flow(PREFIX)
	var run := flow.run
	var characters := TestSupport.load_content("free_mode", ["characters"])
	for ch in characters.characters:
		if ch.id == &"marcus":
			run.character = ch
			break
	assert(run.character != null)
	var map = load("res://ui/game/map_screen.gd").new()
	map.flow = flow
	map.font = UiPalette.cjk_font()
	stage.add_child(map)
	map.open({})
	# 测试局跳过开局选牌遮罩和教程，保留真实地图与 HUD。
	for frame in 4:
		await process_frame
	if map._level_pick != null:
		map._level_pick.hide()
	if map.coach() != null:
		map.coach().hide()
	print("BOARD ",run.board.size)
	win = BagWindow.new()
	win.setup_bag(run, UiPalette.cjk_font(), quit)
	stage.add_child(win)
	await process_frame
	win.move_to(((Vector2(stage.size_2d_override) - win.size) * 0.5).floor())
	await _capture("start")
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
	stage.add_child(win)
	await process_frame
	win.move_to(((Vector2(stage.size_2d_override) - win.size) * 0.5).floor())
	for i in 54:
		assert(board.cell_uid(Vector2i(i%9, floori(i/9.0))) != GridInventory.EMPTY_UID, str(i))
	print("FULL_54")
	var origin := win.panel.board_view.global_position
	assert(win.body_board == null and win._tabs == null)
	await _capture("packed")
	assert(not win.views.visible)
	var edges := win.frame.get_rect().grow(-BoardFrame.RECESS_INSET)
	var info := win.attribute_rect()
	assert(info.position.y == edges.position.y and info.end.y == edges.end.y)
	assert(info.encloses(win.card.get_rect()))
	print("ALIGNED ", info.position.y, " ", info.end.y)
	await _open_tools()
	assert(win.views.visible and win._trial_button.visible)
	await _capture("tools")
	(win.views.get_child(1) as Button).pressed.emit()
	assert(win.view_mode() == InventoryView.VIEW_LINKS and not win._trial_button.visible)
	(win.views.get_child(0) as Button).pressed.emit()
	assert(win.view_mode() == InventoryView.VIEW_NORMAL and not win.views.visible)
	await _open_tools()
	win._trial_button.pressed.emit()
	var planner := win.get_child(-1)
	assert(planner.get_script() == preload("res://ui/game/layout_trial_window.gd"))
	planner.queue_free()
	await process_frame
	print("TOOLS_OK")
	print("WIN ", win.get_global_rect(), " ", win.get_global_transform_with_canvas())
	assert(win.panel.board_view.global_position == origin)
	assert(win.get_global_rect().encloses(win.card.get_global_rect()))
	assert(win.get_global_rect().encloses(win.panel.strip.get_global_rect()))
	if OS.get_cmdline_user_args().has("--live"):
		return
	win.panel.board_view.set_footprints(true)
	await _capture("drag")
	win.free()
	var ids: Array[StringName] = [&"ale",&"brass_compass",&"steel_axe",&"panacea"]
	await _dual("loot", Vector2i(6,4), ids)
	if OS.get_cmdline_user_args().has("--dual"):
		await _dual("small", Vector2i(3,2), [&"brass_compass",&"emerald",&"ration"], &"search")
		await _dual("medium", Vector2i(6,4), ids + ([&"smoked_fish",&"emerald",&"silver_brooch",&"blood_ruby"] as Array[StringName]), &"chest")
		var large: Array[StringName] = []
		for id in pool:
			large.append(StringName(id))
		await _dual("large", Vector2i(9,6), large)
		await _dual("tall", Vector2i(8,12), large + large, &"search")
	map.free()
	flow = null
	Support.cleanup(PREFIX)
	print("PLAYER_BOARD_OK")
	quit()

var _dual_cell := 0.0

func _dual(tag: String, dims: Vector2i, ids: Array[StringName], kind := &"") -> void:
	var screen = ContainerScreen.new()
	screen.theme = UiTheme.build()
	screen.flow = flow
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.LOOT
	stage.add_child(screen)
	var box := LootPacker.board_of(ids, dims, flow.run.items)
	var payload := {"container": box}
	if kind != &"":
		var node := MapNode.new()
		node.type = kind
		var session := SearchSession.new(node, flow.run.node_rules.search, flow.run.items, RandomNumberGenerator.new())
		session.haul_box = box
		payload = {"session": session}
	screen.open(payload)
	if tag != "loot":
		screen._loot.reveal_all()
	await _capture(tag)
	var left: Rect2 = screen._source_panel.get_global_rect()
	var right: Rect2 = screen._pack_panel.get_global_rect()
	if tag == "small":
		assert(left.size.y < right.size.y and left.position.y == right.position.y)
	else:
		assert(left.position.y == right.position.y and left.end.y == right.end.y)
	assert(screen._loot_box.global_position.y == screen._inv.board_view.global_position.y)
	assert(left.encloses(screen._take_btn.get_global_rect()))
	if _dual_cell == 0:
		_dual_cell = screen._loot.cell_px
	assert(screen._loot.cell_px == _dual_cell)
	assert(Rect2(Vector2.ZERO, Vector2(stage.size_2d_override)).encloses(left.merge(right)))
	assert(screen._loot.cell_px == screen._inv.board_view.cell_px)
	assert(screen.find_children("*", "CharacterCard", true, false).is_empty())
	if tag == "tall":
		assert(screen._loot_box.size.y == flow.run.board.size.y * _dual_cell)
		var bar: VScrollBar = screen._loot_box.get_v_scroll_bar()
		assert(bar.visible and bar.global_position.x > screen._loot_frame.get_global_rect().end.x)
		screen._loot_box.scroll_vertical = 9999
		await _capture("scrolled")
		assert(screen._loot_box.scroll_vertical == (box.size.y - flow.run.board.size.y) * _dual_cell)
		screen.take_all()
		await _capture("empty")
		assert(not screen._take_btn.visible)
	print(tag, " ", box.size, " ", screen.frame_kind(), " ", screen._source_panel.get_global_rect(), " ", screen._pack_panel.get_global_rect(), " ", screen._loot.cell_px, " ", screen._loot_box.size)
	screen.free()

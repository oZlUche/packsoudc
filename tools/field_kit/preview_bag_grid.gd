extends SceneTree

# Run with Compatibility and pass an output directory after --.
const BAGS := [
	["war_pack",0,0], ["bag_leather",4,0], ["lone_king_pack",7,0],
	["treasure_satchel",7,2], ["sack",0,3], ["hunting_bag",2,3],
	["bag_small",4,3], ["belt_potion",6,3], ["herb_pouch",7,4],
	["quiver",9,4], ["etched_rune_bag",4,5], ["studded_satchel",0,6],
	["rune_pouch",2,6], ["tool_roll",6,6], ["bag_long",4,7], ["fanny_pack",8,7],
]
const ITEMS := [
	["plate_cuirass",3,0], ["steel_axe",6,0], ["ale",7,0],
	["big_pumpkin",7,2], ["healing_draught",9,0], ["panacea",0,2],
	["smoked_fish",2,2], ["star_astrolabe",4,3], ["blood_ruby",4,2],
]
const SIZE := Vector2i(624,504)
var db := ItemDatabase.new()
var viewport := SubViewport.new()
var dest: String

func _initialize() -> void:
	call_deferred("_capture")

func _shot(name_tag: String) -> void:
	for frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var pic := viewport.get_texture().get_image()
	var err := pic.save_png(dest.path_join(name_tag+".png"))
	assert(err == OK)

func _capture() -> void:
	if OS.get_cmdline_user_args().size() != 1:
		printerr("Pass an output folder after --")
		quit(1)
		return
	dest = OS.get_cmdline_user_args()[0]
	if DirAccess.make_dir_recursive_absolute(dest) != OK:
		quit(1)
		return
	db.load_dir()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var background := ColorRect.new()
	background.size = SIZE
	background.color = Color("211d1a")
	viewport.add_child(background)
	var pad := TextureRect.new()
	var art := preload("res://tools/field_kit/art.gd").new()
	pad.texture = ImageTexture.create_from_image(art._linen(Vector2i(10,8),art.CLOTH["bag_small"],12))
	pad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pad.position = Vector2(6,6)
	pad.size = Vector2(612,492)
	viewport.add_child(pad)
	for mode in [InventoryView.BagGrid.OFF, InventoryView.BagGrid.ALWAYS, InventoryView.BagGrid.DRAG]:
		var prefix: String = ["A","B","C"][mode]
		var grid := GridInventory.new(Vector2i(10,8),1,true)
		var board := InventoryView.new()
		board.show_adjacency = false
		board.idle_tint = false
		board.seams = {"seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
		if mode == InventoryView.BagGrid.DRAG:
			assert(board.bag_grid == mode)
		else:
			board.bag_grid = mode
		for data in BAGS:
			var placed := grid.place(ItemInstance.create(db.get_def(data[0])),Vector2i(data[1],data[2]))
			assert(placed)
		board.set_inventory(grid)
		viewport.add_child(board)
		board.cell_px = 60
		board.position = Vector2(12,12)
		var drag := DragLayer.new()
		viewport.add_child(drag)
		drag.register_view(board)
		await _shot(prefix+"0")
		for data in ITEMS:
			var placed := grid.place(ItemInstance.create(db.get_def(data[0])),Vector2i(data[1],data[2]))
			assert(placed)
		board.queue_redraw()
		await _shot(prefix+"1")
		var axe := ItemInstance.create(db.get_def("great_axe"))
		var pos := Vector2(102,162)
		var motion := InputEventMouseMotion.new()
		motion.position = pos
		motion.global_position = pos
		viewport.push_input(motion,true)
		drag.grab_free(axe,null,Vector2i.ZERO,0,Vector2i(1,2))
		drag.update_preview(pos)
		print(prefix," mouse ",drag.get_global_mouse_position()," preview ",board.preview_ok()," footprints ",board.footprints)
		assert(board.footprints and board.preview_ok())
		await _shot(prefix+"2")
		var dropped := drag.drop_at(pos)
		assert(dropped and not board.footprints and grid.cell_uid(Vector2i(1,5)) == axe.uid)
		assert(grid.bag_at(Vector2i(1,5)) != grid.bag_at(Vector2i(1,0)))
		await _shot(prefix+"3")
		board.grab_requested.emit(board, axe.uid, pos - board.position)
		assert(drag.is_dragging() and board.footprints)
		drag.cancel()
		assert(not board.footprints and grid.cell_uid(Vector2i(1,5)) == axe.uid)
		drag.unregister_view(board)
		drag.free()
		board.free()
	print("BAG_GRID_OK")
	background.free()
	pad.free()
	await _rotations()
	quit()

# Exercise the inventory's actual detach/attach path. Each 4x4 bay gives a
# rectangular bag room to turn without changing any of its neighbours.
func _rotations() -> void:
	const SIDE := 16
	const PX := 48
	var grid := GridInventory.new(Vector2i(SIDE,SIDE),1,true)
	var board := InventoryView.new()
	var bags: Array[ItemInstance] = []
	var contents: Array[ItemInstance] = []
	var examples := ["ale","healing_draught","brass_compass","emerald",
		"ration","blood_tusk","dried_fruit","healing_draught",
		"dried_herbs","arrows","crystal_shards","silver_brooch",
		"fire_crystal","arc_coil_core","brass_compass","brass_compass"]
	viewport.size = Vector2i.ONE * SIDE * PX
	board.show_adjacency = false
	board.idle_tint = false
	board.seams = {"pad":"e0cba9","seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
	board.set_inventory(grid)
	viewport.add_child(board)
	board.cell_px = PX
	for i in BAGS.size():
		var bag := ItemInstance.create(db.get_def(BAGS[i][0]))
		bags.append(bag)
		var placed := grid.place(bag,_bay(i,bag.def.shape.size_rotated(0)))
		assert(placed)
	for filled in [false,true]:
		if filled:
			for i in bags.size():
				var item := ItemInstance.create(db.get_def(examples[i]))
				var placed := grid.place(item,bags[i].origin)
				assert(placed,examples[i])
				contents.append(item)
		for rot in 4:
			for i in bags.size():
				var bag := bags[i]
				var payload := grid.detach_bag(bag.uid)
				var origin := _bay(i,bag.def.shape.size_rotated(rot))
				var placed := grid.attach_bag(payload,origin,rot)
				assert(placed and bag.rotation == rot)
				for offset in bag.cells():
					assert(grid.bag_at(origin + offset) == bag.uid)
				if filled:
					assert(contents[i].rotation == rot and grid.bag_of(contents[i].uid) == bag.uid)
			board.queue_redraw()
			await _shot(("loaded" if filled else "empty")+str(rot))
			board.set_footprints(true)
			await _shot(("drag_loaded" if filled else "drag_empty")+str(rot))
			board.set_footprints(false)
		for i in bags.size():
			var bag := bags[i]
			var payload := grid.detach_bag(bag.uid)
			var restored := grid.attach_bag(payload,_bay(i,bag.def.shape.size_rotated(0)),0)
			assert(restored and (not filled or contents[i].origin == bag.origin))
	board.free()
	print("ROTATIONS_OK")

func _bay(index: int, extent: Vector2i) -> Vector2i:
	return Vector2i(index % 4, floori(index / 4.0))*4 + Vector2i(Vector2(Vector2i(4,4)-extent) / 2.0)

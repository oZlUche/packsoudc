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
		drag.unregister_view(board)
		drag.free()
		board.free()
	print("BAG_GRID_OK")
	quit()

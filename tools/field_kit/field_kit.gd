extends Control

# Run this scene directly (F6). No RunState or player save is created.
const Art := preload("res://tools/field_kit/art.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const CELL := 118.0
const AT := Vector2(328, 144)
const SIZE := Vector2(944, 708)
const EARLY := [
	["bag_leather",0,0], ["bag_small",3,0],
	["ration",0,0], ["wild_berry",1,0], ["honey_jar",0,2], ["rope_coil",3,0],
]
const MID := [
	["herb_pouch",5,0], ["treasure_satchel",4,3], ["sack",0,3],
	["dried_herbs",5,0], ["dried_fruit",6,1], ["amethyst_geode",4,3],
	["gilded_ring",6,3], ["wooden_idol",0,3], ["silk_scroll",1,1],
]
const LATE := [
	["war_pack",0,0], ["bag_leather",4,0], ["belt_potion",7,0],
	["herb_pouch",0,3], ["fanny_pack",0,5], ["sack",2,3],
	["treasure_satchel",4,3,1], ["studded_satchel",6,3], ["fanny_pack",6,5],
	["ration",0,0], ["wild_berry",1,0], ["brass_compass",2,0], ["ale",3,0],
	["smoked_fish",0,1,1], ["dried_fruit",2,1], ["honey_jar",3,1],
	["amethyst_geode",4,0], ["poxiao_token",6,0], ["gilded_ring",6,1],
	["fruit_wine",7,0], ["ale",7,2], ["rope_coil",0,2], ["wild_berry",1,2],
	["silk_scroll",2,2], ["fruit_wine",6,2],
	["dried_herbs",0,3], ["dried_herbs",1,3], ["dried_fruit",0,4], ["ration",1,4],
	["smoked_fish",0,5,1], ["wooden_idol",2,3], ["ale",3,3],
	["rope_coil",3,4], ["dried_fruit",3,5], ["brass_compass",4,3],
	["gilded_ring",5,3], ["poison_vial",4,4], ["ale",5,4],
	["wild_berry",4,5], ["honey_jar",5,5], ["poison_vial",7,3],
	["smoked_fish",6,4,1], ["ration",6,5], ["dried_fruit",7,5],
]
var db := ItemDatabase.new()
var art := Art.new()
var board := InventoryView.new()
var drag := DragLayer.new()
var stage := 3
var hint := Label.new()
var failed := false
var focus := ReferenceRect.new()

func _ready() -> void:
	db.load_dir()
	art.install(db)
	for id in Art.ITEMS + Art.CLOTH.keys():
		if ItemPainter.art_of(Art.legacy_def(db,id), CELL) == null:
			push_error("Missing kit texture: " + id)
			failed = true
	board.position = AT
	board.cell_px = CELL
	board.seams = {"pad":"#393431", "seam":"#191713", "hi":"#a69882", "hi_alpha":0.44}
	board.idle_tint = false
	board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(board)
	add_child(drag)
	drag.register_view(board)
	drag.displace_to_stash = false
	hint.position = Vector2(0,904)
	hint.size = Vector2(1600,42)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", FONT)
	hint.add_theme_font_size_override("font_size", 25)
	hint.modulate = Color("f5dab0")
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hint)
	focus.mouse_filter = MOUSE_FILTER_IGNORE
	focus.editor_only = false
	focus.border_color = Color("fff3ae")
	focus.border_width = 3
	board.add_child(focus)
	focus.hide()
	_load_stage(3)
	if "--proof" in OS.get_cmdline_user_args():
		_proof()

func _exit_tree() -> void:
	art.restore()

func _load_stage(n: int) -> void:
	drag.cancel()
	stage = n
	var grid := GridInventory.new(Vector2i(8,6), 1, true)
	var entries: Array = [EARLY, EARLY + MID, LATE][n-1]
	for entry in entries:
		var inst := ItemInstance.create(Art.legacy_def(db,entry[0]))
		if not grid.place(inst, Vector2i(entry[1],entry[2]), entry[3] if entry.size() > 3 else 0):
			push_error("Cannot place " + str(entry))
			failed = true
	board.set_inventory(grid)
	print("field kit ", stage, " bags=", grid.bags().size(), " total=",grid.items().size())
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE and not drag.is_dragging():
			_scale_board(CELL if board.cell_px == InventoryView.CELL else InventoryView.CELL)
		if event.keycode >= KEY_1 and event.keycode <= KEY_3:
			_load_stage(event.keycode - KEY_0)

func _scale_board(px: float) -> void:
	board.cell_px = px
	board.position = AT + (SIZE - board.size) * 0.5
	queue_redraw()

func _process(_delta: float) -> void:
	focus.hide()
	_inspect(board.cell_at_local(board.get_local_mouse_position()))

func _inspect(local_cell: Vector2i) -> void:
	var grid := board.inventory
	var msg := "左键拖放   ·   滚轮旋转   ·   Ctrl 拿包   ·   Esc 取消   ·   空格切换原尺寸"
	if Rect2i(Vector2i.ZERO,grid.size).has_point(local_cell) and not drag.is_dragging():
		var uid := board.uid_at_cell(local_cell)
		if uid != GridInventory.EMPTY_UID:
			var item := grid.get_item(uid)
			msg = item.def.display_name
			var bags := PackedStringArray()
			for parent in grid.bags_touching(uid):
				bags.append(grid.get_item(parent).def.display_name)
			if bags.size() > 1:
				var rect := board.item_rect(uid)
				focus.position = rect.position
				focus.size = rect.size
				focus.show()
				msg += "    跨包摆放    " + "  /  ".join(bags)
	hint.text = msg

func _panel(rect: Rect2, bg: String, edge: String, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(bg)
	style.border_color = Color(edge)
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1c"))
	var frame := Rect2(board.position,board.size)
	_panel(frame.grow(26),"50301e","bc8548",24)
	_panel(frame.grow(18),"70472f","d4a467",17)
	_panel(frame.grow(7),"261b15","352218",8)
	for dx in [-14,board.size.x+14]:
		for dy in [-14,board.size.y+14]:
			var p := board.position + Vector2(dx,dy)
			draw_circle(p,9,Color("422619"))
			draw_circle(p,7,Color("cc9049"))
			draw_circle(p-Vector2(2,2),3,Color("f9d991"))
	for i in 3:
		var pos := Vector2(408 + i*270, 37)
		var active := stage == i+1
		_panel(Rect2(pos,Vector2(244,56)), "714428" if active else "302722", "d2a463" if active else "604533", 10)
		draw_string(FONT,pos+Vector2(0,38),["1   初始","2   途中","3   满载"][i],HORIZONTAL_ALIGNMENT_CENTER,244,26,Color("f6dcac"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 3:
			if Rect2(408+i*270,37,244,56).has_point(event.position):
				_load_stage(i+1)

func _proof() -> void:
	var dest := OS.get_cmdline_user_args()[-1]
	for n in [1,2,3]:
		_load_stage(n)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		if shot.save_png(dest.path_join("stage%d.png" % n)) != OK:
			failed = true
		if n == 2:
			var scroll := board.inventory.cell_uid(Vector2i(1,1))
			board.grab_requested.emit(board,scroll,Vector2(CELL+30,CELL+30))
			if not drag.drop_at(board.global_position + Vector2(30,CELL+30)):
				failed = true
			if board.inventory.cell_uid(Vector2i(0,1)) != scroll or board.inventory.bags_touching(scroll).size() != 2:
				failed = true
	var grid := board.inventory
	set_process(false)
	_inspect(Vector2i(2,2))
	await RenderingServer.frame_post_draw
	if not focus.visible or get_viewport().get_texture().get_image().save_png(dest.path_join("cross.png")) != OK:
		failed = true
	focus.hide()
	_inspect(Vector2i(-1,-1))
	for y in 6:
		for x in 8:
			if grid.cell_uid(Vector2i(x,y)) == GridInventory.EMPTY_UID:
				push_error("Unexpected empty cell: %s" % Vector2i(x,y))
				failed = true
	for cell in [Vector2i(2,2),Vector2i(6,2)]:
		var uid := grid.cell_uid(cell)
		if grid.bags_touching(uid).size() != 2:
			failed = true
		board.grab_requested.emit(board,uid,board.cell_origin_px(cell)+Vector2(30,30))
		if not drag.is_dragging():
			failed = true
		drag.cancel()
		if grid.cell_uid(cell) != uid:
			failed = true
	_scale_board(InventoryView.CELL)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(dest.path_join("stage4.png")) != OK:
		failed = true
	print("FIELD_KIT_OK=",not failed)
	get_tree().quit(1 if failed else 0)

extends Control

# Both InventoryViews share one placement. Only the art and shadow pass vary.
const Art := preload("res://tools/field_kit/art.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const IDS := ["apple","cheese","ale","poison_vial","gilded_ring","book","ration","silk_scroll"]
const BAGS := [
	["war_pack",0,0,0], ["studded_satchel",4,0,0], ["fanny_pack",4,2,0],
	["sack",0,3,1], ["treasure_satchel",3,3,0]
]
# Values index IDS. Each multi-cell object is listed only once.
const ROWS := [
	[0,1,2,3,5,-1],
	[0,1,2,3,-1,-1],
	[6,7,-1,-1,-1,4],
	[6,6,0,3,4,2],
	[1,1,0,3,4,2]
]
const ACTIONS := ["1   左侧阴影", "2   右侧阴影", "空格   切换尺寸"]
const GRID := Vector2i(6,5)
var kit := Art.new()
var db := ItemDatabase.new()
var grid := GridInventory.new(GRID,1,true)
var views: Array[InventoryView] = []
var pictures := [{},{}]
var shadows := [false,true]
var cell := 112
var failed := false

func _ready() -> void:
	db.load_dir()
	kit.install(db)
	for row in BAGS:
		_place(db.get_def(row[0]),row[1],row[2],row[3])
	for y in ROWS.size():
		for x in ROWS[y].size():
			var index: int = ROWS[y][x]
			if index < 0:
				continue
			var id: String = IDS[index]
			var def: ItemDef
			if id in ["apple","cheese","book"]:
				def = ItemDef.new()
				def.id = id
				def.shape = ItemShape.new()
				if id == "book":
					def.shape.cells = [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]
			else:
				def = db.get_def(id)
			_place(def,x,y,0)
	for side in 2:
		var view := InventoryView.new()
		views.append(view)
		view.idle_tint = false
		view.mouse_filter = MOUSE_FILTER_IGNORE
		view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		view.seams = {"pad":"#32251f"}
		for inst in grid.items():
			if inst.def.is_bag:
				continue
			view.veiled[inst.uid] = true
			var id := String(inst.def.id)
			if not pictures[side].has(id):
				var tex := load("res://tools/field_kit/angles/" + ("a_" if side == 0 else "b_") + id + ".png") as Texture2D
				if tex == null or Vector2i(tex.get_size()) != inst.def.shape.size_rotated(0)*160:
					push_error("Check artwork: " + id)
					failed = true
					continue
				var img := tex.get_image()
				img.generate_mipmaps()
				pictures[side][id] = ImageTexture.create_from_image(img)
		add_child(view)
		view.set_inventory(grid)
		var sprites := Control.new()
		sprites.mouse_filter = MOUSE_FILTER_IGNORE
		view.add_child(sprites)
		sprites.draw.connect(_objects.bind(side,sprites))
	_update_views()
	if "--proof" in OS.get_cmdline_user_args():
		_proof()

func _exit_tree() -> void:
	kit.restore()

func _place(def: ItemDef,x: int,y: int,rot: int) -> void:
	if not grid.place(ItemInstance.create(def),Vector2i(x,y),rot):
		failed = true
		push_error("Invalid layout: " + String(def.id))

func _objects(side: int, canvas: Control) -> void:
	var scale_px := cell / 60.0
	for inst in grid.items():
		if inst.def.is_bag:
			continue
		var tex: Texture2D = pictures[side].get(String(inst.def.id))
		if tex == null:
			continue
		var rect := views[side].item_rect(inst.uid)
		if shadows[side]:
			# Weighted 3x3 silhouette, constant screen lighting on all materials.
			for y in [-1,0,1]:
				for x in [-1,0,1]:
					var weight := (2 if x == 0 else 1) * (2 if y == 0 else 1)
					var copy := rect
					copy.position += (Vector2(1.0,1.8) + Vector2(x,y)*1.25)*scale_px
					canvas.draw_texture_rect(tex,copy,false,Color(0.13,0.07,0.03,0.016*weight))
		canvas.draw_texture_rect(tex,rect,false)

func _update_views() -> void:
	for side in 2:
		var view := views[side]
		view.cell_px = cell
		view.position = Vector2(414+side*772,485) - Vector2(GRID)*cell*0.5
		view.get_child(-1).queue_redraw()
	queue_redraw()

func _text(s: String, x: float,y: float,sz: int,col: String) -> void:
	draw_string(FONT,Vector2(x-375,y),s,HORIZONTAL_ALIGNMENT_CENTER,750,sz,Color(col))

func _box(rect: Rect2,fill: String,edge: String,radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(fill)
	box.set_border_width_all(2)
	box.border_color = Color(edge)
	box.set_corner_radius_all(radius)
	draw_style_box(box,rect)

func _button(i: int) -> Rect2:
	return Rect2(360+i*300,859,280,60)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201c1b"))
	_text("行囊试摆    /    视角与接触阴影",800,65,32,"e9cca0")
	for side in 2:
		var panel := Rect2(views[side].position,Vector2(GRID)*cell)
		var center := panel.get_center()
		_box(panel.grow(21),"53321f","ab7847",19)
		_box(panel.grow(12),"35241c","d3a268",11)
		for x in [-1,1]:
			for y in [-1,1]:
				var pin := center + Vector2(x,y)*(panel.size*0.5+Vector2(14,14))
				draw_circle(pin,5,Color("d4a663"))
				draw_circle(pin-Vector2.ONE,2,Color("ffe2aa"))
		_text(("A    斜视" if side == 0 else "B    正交") + ("   ·   有阴影" if shadows[side] else "   ·   无阴影"),center.x,panel.position.y-52,30,"f6e5c4")
	for i in 3:
		var active: bool = shadows[i] if i < 2 else cell == 60
		var b := _button(i)
		_box(b,"634630" if active else "2c2622","d5a663" if active else "78604b",12)
		_text(ACTIONS[i],b.get_center().x,b.position.y+39,24,"f4ddb9")
	_text("每格 %d 像素    ·    6 × 5 格    ·    5 个包    ·    8 种道具" % cell,800,967,21,"c3ad93")

func _toggle(i: int) -> void:
	if i == 2:
		cell = 60 if cell == 112 else 112
	else:
		shadows[i] = not shadows[i]
	_update_views()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 3:
			if _button(i).has_point(event.position):
				_toggle(i)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var action := [KEY_1,KEY_2,KEY_SPACE].find(event.keycode)
		if action >= 0:
			_toggle(action)

func _proof() -> void:
	for y in GRID.y:
		for x in GRID.x:
			if grid.cell_uid(Vector2i(x,y)) == GridInventory.EMPTY_UID:
				failed = true
	if grid.bags_touching(grid.cell_uid(Vector2i(1,2))).size() != 2:
		failed = true
	for step in [["compare",-1],["no-shadow",1],["reverse",0],["both",1],["original",0],["actual",2]]:
		if step[1] >= 0:
			_toggle(step[1])
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file := OS.get_cmdline_user_args()[-1].path_join(step[0]+".png")
		if get_viewport().get_texture().get_image().save_png(file) != OK:
			failed = true
	print("ANGLE_PROOF_OK=",not failed)
	get_tree().quit(1 if failed else 0)

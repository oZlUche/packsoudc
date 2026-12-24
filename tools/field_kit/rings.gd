extends Control

# A single linen bag. All six rings use the same shape, scale and lighting.
const Art := preload("res://tools/field_kit/art.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const TIERS := ["普通","优良","稀有","史诗","传说","神话"]
const EVERYDAY := ["ration","apple","ale","poison_vial","brass_compass","dried_herbs",
	"rope_coil","wild_berry","honey_jar","ale","ration","poison_vial"]
const GRID := Vector2i(6,3)
const MIXED := [9,0,16,5,12,8]
const BUTTONS := ["1   依次排放","2   混合摆放","3   揭晓档位","空格   切换尺寸"]
var kit := Art.new()
var grid := GridInventory.new(GRID,1,true)
var canvas := Control.new()
var sprites := {}
var cloth: Texture2D
var rings: Array[ItemInstance] = []
var mixed := false
var reveal := false
var cell := 150
var bare := false
var failed := false

func _ready() -> void:
	var bag := ItemDef.new()
	bag.id = &"sample_linen"
	bag.is_bag = true
	bag.shape = ItemShape.new()
	var cells: Array[Vector2i] = []
	for y in GRID.y:
		for x in GRID.x:
			cells.append(Vector2i(x,y))
	bag.shape.cells = cells
	if not grid.place(ItemInstance.create(bag),Vector2i.ZERO):
		failed = true
	var fabric := kit._linen(GRID, Art.CLOTH["bag_small"])
	fabric.generate_mipmaps()
	cloth = ImageTexture.create_from_image(fabric)
	for id in EVERYDAY:
		if sprites.has(id):
			continue
		var folder := "angles/b_" if id in ["ration","apple","ale","poison_vial"] else "sprites/@2x/"
		_load_sprite(id,folder+id)
	for i in TIERS.size():
		var id := "ring_%d" % i
		_load_sprite(id,"rings/"+id)
		var def := ItemDef.new()
		def.id = id
		def.shape = ItemShape.new()
		def.rarity = i
		def.display_name = TIERS[i]
		rings.append(ItemInstance.create(def))
	add_child(canvas)
	canvas.mouse_filter = MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.draw.connect(_draw_bag)
	_arrange()
	if "--proof" in OS.get_cmdline_user_args():
		_proof()

func _load_sprite(id: String, path: String) -> void:
	var tex := load("res://tools/field_kit/"+path+".png") as Texture2D
	if tex == null or Vector2i(tex.get_size()) != Vector2i(160,160):
		push_error(path)
		failed = true
		return
	var img := tex.get_image()
	img.generate_mipmaps()
	sprites[id] = ImageTexture.create_from_image(img)

func _arrange() -> void:
	var previous: Array[int] = []
	for item in grid.items():
		if not item.def.is_bag:
			previous.append(item.uid)
	for uid in previous:
		grid.remove(uid)
	var next := 0
	for slot in GRID.x * GRID.y:
		var tier := MIXED.find(slot) if mixed else slot-6
		var item: ItemInstance
		if tier >= 0 and tier < rings.size():
			item = rings[tier]
		else:
			var def := ItemDef.new()
			def.id = EVERYDAY[next]
			def.shape = ItemShape.new()
			item = ItemInstance.create(def)
			next += 1
		@warning_ignore("integer_division")
		if not grid.place(item,Vector2i(slot%GRID.x,slot/GRID.x)):
			failed = true
			push_error("Cannot fill slot %d" % slot)
	_refresh()

func _refresh() -> void:
	canvas.size = Vector2(GRID)*cell
	canvas.position = Vector2(800,474)-canvas.size/2
	canvas.queue_redraw()
	queue_redraw()

func _draw_bag() -> void:
	canvas.draw_texture_rect(cloth,Rect2(Vector2.ZERO,canvas.size),false)
	if bare:
		return
	for inst in grid.items():
		if inst.def.is_bag:
			continue
		var rect := Rect2(Vector2(inst.origin)*cell,Vector2.ONE*cell)
		if not rings.has(inst):
			rect = rect.grow(-0.055*cell)
		Art.draw_sprite(canvas,sprites[String(inst.def.id)],rect,cell/60.0,true)
	if reveal:
		for ring in rings:
			var pos := Vector2(ring.origin)*cell+Vector2(cell*0.5,cell-4)
			var fs := 15 if cell == 60 else 20
			canvas.draw_rect(Rect2(pos-Vector2(fs+5,fs),Vector2(fs*2+10,fs+3)),Color("36291ff5"))
			canvas.draw_string(FONT,pos-Vector2(fs+4,1),ring.def.display_name,HORIZONTAL_ALIGNMENT_CENTER,fs*2+8,fs,Color("fff1d2"))

func _line(s: String,center: Vector2,fs: int,color: String) -> void:
	draw_string(FONT,center-Vector2(650,0),s,HORIZONTAL_ALIGNMENT_CENTER,1300,fs,Color(color))

func _frame(bounds: Rect2,fill: String,line: String,radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(fill)
	box.set_border_width_all(2)
	box.border_color = Color(line)
	box.set_corner_radius_all(radius)
	draw_style_box(box,bounds)

func _button(i: int) -> Rect2:
	return Rect2(260+i*275,817,255,60)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201c1b"))
	var bounds := Rect2(canvas.position,canvas.size)
	var top := canvas.position.y
	_line("帝国指环",Vector2(800,top-111),44,"f1d4a0")
	_line("混合摆放   /   找出六枚指环，按稀有度排序" if mixed else "普通    ·    优良    ·    稀有    ·    史诗    ·    传说    ·    神话",Vector2(800,top-58),24,"d1b68e")
	_frame(bounds.grow(26),"50301e","bc8548",24)
	_frame(bounds.grow(17),"764c31","cd9a61",16)
	_frame(bounds.grow(7),"261b15","352218",8)
	for dx in [-15,canvas.size.x+15]:
		for dy in [-15,canvas.size.y+15]:
			var p := canvas.position+Vector2(dx,dy)
			draw_circle(p,8,Color("382414"))
			draw_circle(p,6,Color("ce954c"))
			draw_circle(p-Vector2(2,2),2,Color("ffe5a7"))
	for i in 4:
		var active: bool = [not mixed,mixed,reveal,cell==60][i]
		var b := _button(i)
		_frame(b,"654529" if active else "2c2622","d5a663" if active else "78604b",12)
		_line(BUTTONS[i],b.get_center()+Vector2(0,8),23,"f4ddb9")
	_line("每格 %d 像素    ·    浅亚麻    ·    正交视角" % cell,Vector2(800,925),21,"c3ad93")

func _action(i: int) -> void:
	if i < 2:
		mixed = i == 1
		reveal = false
		_arrange()
		return
	if i == 2:
		reveal = not reveal
	else:
		cell = 60 if cell == 150 else 150
	_refresh()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 4:
			if _button(i).has_point(event.position):
				_action(i)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var i := [KEY_1,KEY_2,KEY_3,KEY_SPACE].find(event.keycode)
		if i >= 0:
			_action(i)

func _proof() -> void:
	var empty: Image
	for step in [["linen",-1],["rings",-1],["rings-mixed",1],["rings-key",2],["rings-small",2],["rings-60",0]]:
		bare = step[0] == "linen"
		if step[1] >= 0:
			_action(step[1])
		if step[0] == "rings-small":
			_action(3)
		_refresh()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if bare:
			empty = img
			continue
		if grid.items().size() != 19:
			failed = true
		for i in 6:
			var ring := rings[i]
			if ring.rarity() != i or grid.cell_uid(ring.origin) != ring.uid or grid.bag_of(ring.uid) == GridInventory.EMPTY_UID:
				failed = true
			if step[0] == "rings":
				var p := Vector2i(canvas.position)+ring.origin*cell+Vector2i(75,84)
				if img.get_pixelv(p) != empty.get_pixelv(p):
					push_error("Ring center not transparent: %d" % i)
					failed = true
		if img.save_png(OS.get_cmdline_user_args()[-1].path_join(step[0]+".png")) != OK:
			failed = true
	print("RING_PROOF_OK=",not failed)
	get_tree().quit(1 if failed else 0)

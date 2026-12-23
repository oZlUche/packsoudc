extends "res://tools/field_kit/rings.gd"

const ORDER := [3,11,12,8,16,1,14,0,9,17,5,7,10,4,2,6,13,15]
const EFFECT := preload("res://tools/field_kit/relic.gdshader")
var art_items: Array[ItemInstance] = []
var effects := {}
var clock := 0.0
var paused := false
var compare := false
var capturing := false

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
	add_child(canvas)
	canvas.mouse_filter = MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.draw.connect(_draw_bag)
	_load_sprite("angled","angles/a_cheese")
	_load_sprite("flat","angles/b_cheese")
	for row in 3:
		for tier in 6:
			var id := "%s_%d" % [["vial","ring","cheese"][row],tier]
			_load_sprite(id,("rings/" if row == 1 else "alchemy/")+id)
			var def := ItemDef.new()
			def.id = id
			def.shape = ItemShape.new()
			def.rarity = tier
			def.display_name = TIERS[tier]
			var item := ItemInstance.create(def)
			art_items.append(item)
			if tier >= 4:
				var fx := Sprite2D.new()
				var mat := ShaderMaterial.new()
				mat.shader = EFFECT
				mat.set_shader_parameter("kind",row)
				mat.set_shader_parameter("mythical",tier == 5)
				fx.texture = sprites[id]
				fx.material = mat
				effects[item.uid] = fx
				canvas.add_child(fx)
	_arrange()
	var args := OS.get_cmdline_user_args()
	capturing = "--record" in args or "--proof" in args
	if "--record" in args:
		_record()
	elif "--proof" in args:
		_proof()

func _process(delta: float) -> void:
	if not paused and not capturing:
		_set_time(clock+delta)

func _set_time(t: float) -> void:
	clock = fmod(t,12.0)
	for fx in effects.values():
		fx.material.set_shader_parameter("seconds",clock)

func _arrange() -> void:
	for item in art_items:
		if grid.bag_of(item.uid) != GridInventory.EMPTY_UID:
			grid.remove(item.uid)
	for i in 18:
		var item := art_items[ORDER[i] if mixed else i]
		@warning_ignore("integer_division")
		if not grid.place(item,Vector2i(i%6,i/6)):
			push_error("Cannot fill slot %d" % i)
			failed = true
	_refresh()

func _refresh() -> void:
	super()
	for item in art_items:
		if effects.has(item.uid):
			var fx: Sprite2D = effects[item.uid]
			fx.visible = not compare or item.origin.y != 2
			fx.position = (Vector2(item.origin)+Vector2(0.5,0.5))*cell
			if item == art_items[5]:
				fx.position.y += cell*0.04
			fx.scale = Vector2.ONE*cell/160.0

func _draw_bag() -> void:
	canvas.draw_texture_rect(cloth,Rect2(Vector2.ZERO,canvas.size),false)
	for item in art_items:
		var tex: Texture2D = sprites[String(item.def.id)]
		if compare and item.origin.y == 2:
			if item.origin.x < 1 or item.origin.x > 3:
				continue
			tex = sprites[["angled","flat","cheese_0"][item.origin.x-1]]
		elif effects.has(item.uid):
			continue
		var rect := Rect2(Vector2(item.origin)*cell,Vector2.ONE*cell)
		Art.draw_sprite(canvas,tex,rect,cell/60.0,true)

func _button(i: int) -> Rect2:
	return Rect2(255+i*220,817,210,60)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201c1b"))
	var bounds := Rect2(canvas.position,canvas.size)
	var top := canvas.position.y
	_line("药水   ·   指环   ·   奶酪",Vector2(800,top-111),42,"f1d4a0")
	if mixed:
		_line("混合摆放    /    找出三件传说与三件神话",Vector2(800,top-58),24,"d1b68e")
	else:
		for i in 6:
			_line(TIERS[i],Vector2(canvas.position.x+(i+0.5)*cell,top-50),22,"d1b68e")
	_frame(bounds.grow(26),"50301e","bc8548",24)
	_frame(bounds.grow(17),"764c31","cd9a61",16)
	_frame(bounds.grow(7),"261b15","352218",8)
	for dx in [-15,canvas.size.x+15]:
		for dy in [-15,canvas.size.y+15]:
			var p := canvas.position+Vector2(dx,dy)
			draw_circle(p,8,Color("382414"))
			draw_circle(p,6,Color("ce954c"))
			draw_circle(p-Vector2(2,2),2,Color("ffe5a7"))
	if compare:
		for i in 3:
			_line(["原斜视","纯俯视","薄侧边"][i],Vector2(canvas.position.x+(i+1.5)*cell,bounds.end.y+65),22,"e7cda8")
	var labels := ["1   依次排放","2   混合摆放","3   继续动效" if paused else "3   暂停动效","4   奶酪对照","空格   切换尺寸"]
	for i in 5:
		var active: bool = [not mixed and not compare,mixed,paused,compare,cell==60][i]
		var b := _button(i)
		_frame(b,"654529" if active else "2c2622","d5a663" if active else "78604b",12)
		_line(labels[i],b.get_center()+Vector2(0,8),22,"f4ddb9")
	_line("每格 %d 像素    ·    浅亚麻    ·    正交视角" % cell,Vector2(800,925),21,"c3ad93")

func _action(i: int) -> void:
	if i in [0,1,3]:
		compare = i == 3 and not compare
		mixed = i == 1
		_arrange()
	elif i == 2:
		paused = not paused
		queue_redraw()
	else:
		cell = 60 if cell == 150 else 150
		_refresh()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 5:
			if _button(i).has_point(event.position):
				_action(i)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var i := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_SPACE].find(event.keycode)
		if i >= 0:
			_action(i)

func _proof() -> void:
	for step in [["alchemy",0,0.6],["alchemy-b",0,2.1],["alchemy-mixed",1,3.8],["cheese",3,1.0],["alchemy-small",4,0.6],["alchemy-60",0,0.6]]:
		_action(step[1])
		_set_time(step[2])
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if grid.items().size() != 19 or effects.size() != 6:
			failed = true
		for i in 18:
			var item := art_items[i]
			if item.rarity() != i%6 or grid.cell_uid(item.origin) != item.uid or grid.bag_of(item.uid) == GridInventory.EMPTY_UID:
				failed = true
		if img.save_png(OS.get_cmdline_user_args()[-1].path_join(step[0]+".png")) != OK:
			failed = true
	print("ALCHEMY_PROOF_OK=",not failed)
	get_tree().quit(1 if failed else 0)

func _record() -> void:
	var dir := OS.get_cmdline_user_args()[-1].path_join("alchemy_frames")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 360:
		if i == 210:
			_action(1)
		_set_time(i/30.0)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.save_jpg(dir.path_join("%04d.jpg" % i),0.97) != OK:
			failed = true
	print("ALCHEMY_RECORD_OK=",not failed)
	get_tree().quit(1 if failed else 0)

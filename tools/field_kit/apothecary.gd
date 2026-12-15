extends Control

const Art := preload("res://tools/field_kit/art.gd")
const Bake := preload("res://tools/field_kit/bake_food.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const GRID := Vector2i(9,6)
const IDS := preload("res://tools/field_kit/food.gd").IDS + Bake.SHEETS["tonics"] + Bake.SHEETS["remedies"]
const SLOTS := [0,1,3,5,23,9,10,11,36,37,38,40,41,14,7,19,20,21,
	12,13,26,18,8,25,42,43,35,46,49]
const REFERENCES := ["salve","healing_draught","sealed_wine_jar","ale","antidote_satchel",
	"ration","bandage_roll","vegetable_soup","roast_meat_2","roast_meat_4"]
var gallery := false
var db := ItemDatabase.new()
var grid := GridInventory.new(GRID,1,true)
const TRIM := 12
var old_cloth: Texture2D
var cloth: Texture2D
var plain := {}
var compare := false
var baseline := ""
var small := false
var failed := false

func _ready() -> void:
	db.load_dir()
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
	var old := Art.new()._linen(GRID,Art.CLOTH["bag_small"])
	old.generate_mipmaps()
	old_cloth = ImageTexture.create_from_image(old)
	var fabric := Art.new()._linen(GRID,Art.CLOTH["bag_small"],TRIM)
	fabric.generate_mipmaps()
	cloth = ImageTexture.create_from_image(fabric)
	for i in IDS.size():
		var def := db.get_def(IDS[i])
		var item := ItemInstance.create(def)
		if not grid.place(item,Vector2i(SLOTS[i]%GRID.x,SLOTS[i]/GRID.x)) or grid.bag_of(item.uid) == GridInventory.EMPTY_UID:
			push_error(def.id)
			failed = true
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px)
			if tex == null or Vector2i(tex.get_size()) != def.shape.size_rotated(0)*px:
				push_error(def.id)
				failed = true
	var used := 0
	for p in cells:
		if grid.cell_uid(p) != GridInventory.EMPTY_UID:
			used += 1
	if used != 49:
		failed = true
	var args := OS.get_cmdline_user_args()
	gallery = "--references" in args
	if gallery and "--proof" in args:
		await RenderingServer.frame_post_draw
		var ref_img := get_viewport().get_texture().get_image()
		if ref_img.save_png(args[-1].path_join("references.png")) != OK:
			failed = true
		print("REFERENCES_OK=",not failed)
		get_tree().quit(1 if failed else 0)
		return
	if "--before" in args:
		baseline = args[args.find("--before")+1]
		_set_compare(true)
	if "--proof" in args:
		for mode in [false,true]:
			small = mode
			_set_compare(not baseline.is_empty() or mode)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var file := "brush-pair.png" if compare else "apothecary.png"
			if not baseline.is_empty():
				file = "angles-small.png" if small else "angles-large.png"
			if img.save_png(args[-1].path_join(file)) != OK:
				failed = true
		print("APOTHECARY_OK=",not failed," items=",grid.items().size()-1)
		get_tree().quit(1 if failed else 0)

func _set_compare(on: bool) -> void:
	compare = on
	if compare and not baseline.is_empty():
		var dir := baseline if small else baseline.path_join("@2x")
		for id in IDS:
			var img := Image.load_from_file(dir.path_join(id+".png"))
			if img == null:
				failed = true
				continue
			plain[id] = ImageTexture.create_from_image(img)
	elif compare and plain.is_empty():
		var cache := {}
		for key in Bake.SHEETS:
			var sheet := Image.load_from_file("res://tools/field_kit/masters/"+key+".png")
			sheet.convert(Image.FORMAT_RGBA8)
			for i in Bake.SHEETS[key].size():
				var id: String = Bake.SHEETS[key][i]
				var dims := db.get_def(id).shape.size_rotated(0)*160
				var raw := Bake.current_cut(sheet,key,i,cache)
				plain[id] = ImageTexture.create_from_image(Bake._fit(raw,dims,160,Bake.SCALE.get(id,0.83),id))
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		if baseline.is_empty():
			_set_compare(not compare)
		else:
			small = not small
			_set_compare(true)

func _label(words: String, center: Vector2, fs: int) -> void:
	draw_string(FONT,center-Vector2(400,0),words,HORIZONTAL_ALIGNMENT_CENTER,800,fs,Color("eed0a3"))

func _bag(center: Vector2, px: int, title: String, original := false) -> void:
	var dims := Vector2(GRID)*px
	var rect := Rect2(center-dims*0.5,dims)
	_label(title,Vector2(center.x,rect.position.y-38),24)
	draw_rect(rect.grow(12),Color("ad7944"))
	draw_rect(rect.grow(10),Color("59351e"))
	if original and not baseline.is_empty():
		draw_texture_rect(old_cloth,rect,false)
	else:
		draw_texture_rect(cloth,rect.grow(px*TRIM/120.0),false)
	for item in grid.items():
		if item.def.is_bag:
			continue
		var pos := rect.position+Vector2(item.origin)*px
		if original:
			draw_texture_rect(plain[item.def.id],Rect2(pos,Vector2(item.def.shape.size_rotated(0))*px),false)
		elif not ItemPainter.draw_art(self,item.def,0,pos,px):
			failed = true

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	if gallery:
		for row in 2:
			var y := 294+430*row
			_label("纯正视" if row == 0 else "纯俯视",Vector2(800,y-175),34)
			for i in 5:
				var def := db.get_def(REFERENCES[row*5+i])
				var center := Vector2(220+i*290,y)
				var dims := Vector2(def.shape.size_rotated(0))
				var px := 240.0/maxf(dims.x,dims.y)
				if not ItemPainter.draw_art(self,def,0,center-dims*px*0.5,px):
					failed = true
				_label(def.display_name,center+Vector2(0,160),25)
		return
	if not baseline.is_empty():
		for side in 2:
			var x := 410+780*side
			var title := "修改前" if side == 0 else "修改后"
			if small:
				_bag(Vector2(x,285),60,title+"    ·    60 像素",side == 0)
				_bag(Vector2(x,755),48,title+"    ·    48 像素",side == 0)
			else:
				_bag(Vector2(x,515),80,title+"    ·    80 像素",side == 0)
	elif compare:
		_label("同尺寸笔触对照",Vector2(800,166),38)
		_bag(Vector2(410,515),80,"原始色块",true)
		_bag(Vector2(1190,515),80,"干刷笔触   ·   12%")
	else:
		_label("行囊补给   ·   食物与药剂",Vector2(800,83),38)
		_bag(Vector2(800,356),72,"每格 72 像素")
		_bag(Vector2(475,803),60,"每格 60 像素")
		_bag(Vector2(1100,800),48,"每格 48 像素")

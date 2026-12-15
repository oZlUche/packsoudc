extends Control

const Art := preload("res://tools/field_kit/art.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const Bake := preload("res://tools/field_kit/bake_food.gd")
const IDS := [
	"roast_meat_0","roast_meat_1","roast_meat_2","roast_meat_3","roast_meat_4",
	"ration","dried_fruit","candied_fruit","salted_meat","vegetable_soup",
	"ale","mead","strong_spirits","meat_stew",
	"field_rations","fruit_wine","smoked_fish","sealed_wine_jar"
]
var db := ItemDatabase.new()
var cloth: Texture2D
# Linear indices on an 8 x 5 board. Keep the other thirteen foods stationary.
const SLOTS := [0,1,3,5,14,7,8,9,10,11,29,21,31,12,16,17,18,19]
const LABELS := ["上一版 B", "简化画法", "简化画法 ＋ 调整份量"]
var previous := {}
var compact := {}
var failed := false

func _ready() -> void:
	db.load_dir()
	var fabric := Art.new()._linen(Vector2i(8,5),Art.CLOTH["bag_small"])
	fabric.generate_mipmaps()
	cloth = ImageTexture.create_from_image(fabric)
	_reference(Bake.PREVIOUS,previous)
	_reference({"cuts": Bake.SHEETS["cuts"]},compact)
	var occupied := {}
	for i in IDS.size():
		var def := db.get_def(IDS[i])
		for cell in def.shape.cells:
			var p: Vector2i = _slot(i)+cell
			if occupied.has(p) or not Rect2i(0,0,8,5).has_point(p):
				failed = true
			occupied[p] = def.id
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px)
			if tex == null or Vector2i(tex.get_size()) != def.shape.size_rotated(0)*px:
				push_error(def.id)
				failed = true
	if occupied.size() != 34 or previous.size() != 18 or compact.size() != 5:
		failed = true
	var args := OS.get_cmdline_user_args()
	if "--proof" in args:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.save_png(args[-1].path_join("portions.png")) != OK:
			failed = true
		print("FOOD_PROOF_OK=",not failed)
		get_tree().quit(1 if failed else 0)

func _reference(sheets: Dictionary, dest: Dictionary) -> void:
	for key in sheets:
		var sheet := Image.load_from_file("res://tools/field_kit/masters/"+key+".png")
		sheet.convert(Image.FORMAT_RGBA8)
		for i in sheets[key].size():
			var id: String = sheets[key][i]
			if id.is_empty():
				continue
			var dims := Vector2i.ONE if id.begins_with("roast_meat_") else db.get_def(id).shape.size_rotated(0)
			var raw := Bake.cut(sheet,key,i)
			dest[id] = ImageTexture.create_from_image(Bake._fit(raw,dims*60,60,Bake.SCALE.get(id,0.83)))

func _slot(i: int) -> Vector2i:
	return Vector2i(SLOTS[i]%8,SLOTS[i]/8)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201c1b"))
	for side in 3:
		var x := 280+520*side
		draw_string(FONT,Vector2(x-250,86),LABELS[side],HORIZONTAL_ALIGNMENT_CENTER,500,32,Color("f1d4a0"))
		for px: int in [60,48]:
			var center := Vector2(x,335 if px == 60 else 735)
			var origin := center-Vector2(4,2.5)*px
			var label := "每格 %d 像素    ·    占用 %d / 40 格" % [px,34 if side == 2 else 28]
			draw_string(FONT,Vector2(x-250,origin.y-38),label,HORIZONTAL_ALIGNMENT_CENTER,500,21,Color("d9c0a1"))
			var rect := Rect2(origin,Vector2(8,5)*px)
			draw_rect(rect.grow(10),Color("ad7944"))
			draw_rect(rect.grow(8),Color("5a3822"))
			draw_texture_rect(cloth,rect,false)
			for i in IDS.size():
				var id: String = IDS[i]
				var def := db.get_def(id)
				var pos := origin+Vector2(_slot(i))*px
				if side == 0 or (side == 1 and compact.has(id)):
					var tex: Texture2D = previous[id] if side == 0 else compact[id]
					draw_texture_rect(tex,Rect2(pos,tex.get_size()*px/60.0),false)
				elif not ItemPainter.draw_art(self,def,0,pos,px):
					failed = true

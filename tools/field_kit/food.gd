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
var old := {}
var compare := false
var failed := false

func _ready() -> void:
	db.load_dir()
	var fabric := Art.new()._linen(Vector2i(5,5),Art.CLOTH["bag_small"])
	fabric.generate_mipmaps()
	cloth = ImageTexture.create_from_image(fabric)
	var args := OS.get_cmdline_user_args()
	compare = "--roasts" in args
	var study: Image
	if compare:
		study = Image.load_from_file("res://tools/field_kit/masters/roasts_detailed.png")
		study.convert(Image.FORMAT_RGBA8)
	var occupied := {}
	for i in IDS.size():
		var id: String = IDS[i]
		var def := db.get_def(id)
		for cell in def.shape.cells:
			var p: Vector2i = _slot(i)+cell
			if occupied.has(p) or not Rect2i(0,0,5,5).has_point(p):
				failed = true
			occupied[p] = id
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px)
			if tex == null or Vector2i(tex.get_size()) != def.shape.size_rotated(0)*px:
				push_error(id)
				failed = true
		if compare and i < 5:
			var tile := study.get_region(Rect2i(i%3*512,i/3*512,512,512))
			var raw := tile.get_region(Art.opaque_bounds(tile))
			raw.fix_alpha_edges()
			old[id] = ImageTexture.create_from_image(Bake._fit(raw,Vector2i(160,160),160,Bake.SCALE.get(id,0.83)))
		elif not compare and "--originals" in args:
			var path := args[args.find("--originals")+1].path_join(id+".png")
			old[id] = ImageTexture.create_from_image(Image.load_from_file(path))
	if occupied.size() != 25:
		failed = true
	if "--proof" in args:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.save_png(args[-1].path_join("food.png")) != OK:
			failed = true
		print("FOOD_PROOF_OK=",not failed)
		get_tree().quit(1 if failed else 0)

func _slot(i: int) -> Vector2i:
	return Vector2i(i%5,i/5) if i<14 else Vector2i(i-14,3)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201c1b"))
	for side in 2:
		var before := side == 0 and not old.is_empty()
		var px := 60 if side == 0 and not before else 140
		var center := Vector2(415+770*side,525)
		var origin := center-Vector2.ONE*px*2.5
		var label := "原图" if before else "新图"
		if compare:
			label = "A   细密笔触" if before else "B   概括笔触"
		draw_string(FONT,Vector2(center.x-350,122),"%s   ·   每格 %d 像素" % [label,px],HORIZONTAL_ALIGNMENT_CENTER,700,30,Color("f1d4a0"))
		var rect := Rect2(origin,Vector2.ONE*5*px)
		draw_rect(rect.grow(12),Color("ad7944"))
		draw_rect(rect.grow(9),Color("5a3822"))
		draw_texture_rect(cloth,rect,false)
		for i in IDS.size():
			var def := db.get_def(IDS[i])
			var pos := origin+Vector2(_slot(i))*px
			if before and old.has(IDS[i]):
				draw_texture_rect(old[IDS[i]],Rect2(pos,Vector2(def.shape.size_rotated(0))*px),false)
			elif not ItemPainter.draw_art(self,def,0,pos,px):
				failed = true

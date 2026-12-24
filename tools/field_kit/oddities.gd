extends Control

const Art := preload("res://tools/field_kit/art.gd")
const Study := preload("res://tools/field_kit/treasures.gd")
const GRID := Vector2i(12,11)
const BASE := {
	"golden_laurel": Vector2i(0,0),
	"bronze_ritual_vessel": Vector2i(8,5),
	"gilded_bust": Vector2i(9,0),
	"golden_peacock": Vector2i(4,0),
	"golden_colossus": Vector2i(0,4),
	"golden_chariot": Vector2i(4,5),
	"ale": Vector2i(0,2),
	"amethyst_geode": Vector2i(9,2),
	"imperial_seal": Vector2i(4,3),
	"sealed_wine_jar": Vector2i(6,3),
	"roast_meat_4": Vector2i(1,7),
	"silver_mask": Vector2i(8,7),
	"star_astrolabe": Vector2i(4,7),
	"bronze_mirror": Vector2i(0,9),
	"marble_head": Vector2i(7,9),
	"jeweled_crown": Vector2i(3,9),
	"healing_draught": Vector2i(3,0),
	"clay_figure": Vector2i(7,0),
	"panacea": Vector2i(8,0),
	"field_rations": Vector2i(2,2),
	"bitter_root": Vector2i(11,2),
	"smoked_fish": Vector2i(3,5),
	"fruit_wine": Vector2i(7,5),
	"styptic_dressing": Vector2i(11,5),
	"roast_meat_1": Vector2i(5,9),
	"roast_meat_2": Vector2i(10,7),
	"roast_meat_3": Vector2i(9,10),
	"gold_bar": Vector2i(9,9),
	"meat_stew": Vector2i(6,8),
	"dried_fruit": Vector2i(3,2),
	"silver_nugget": Vector2i(7,2),
	"blood_ruby": Vector2i(3,3),
	"pearl_pendant": Vector2i(8,3),
	"bandage_roll": Vector2i(3,4),
	"roast_meat_0": Vector2i(9,4),
	"mead": Vector2i(10,4),
	"vegetable_soup": Vector2i(0,7),
	"antidote_kit": Vector2i(3,8),
	"stone_figurine": Vector2i(6,7),
	"strong_spirits": Vector2i(10,8),
	"candied_fruit": Vector2i(2,9),
	"bandage": Vector2i(5,10),
	"antidote_satchel": Vector2i(11,10),
	"salted_meat": Vector2i(11,9),
}
# Entries in reading order for each of the six silhouettes.
const INSERTS := {
	"emerald": Vector2i(1,1),
	"salve": Vector2i(4,0),
	"gold_nugget": Vector2i(6,2),
	"insect_amber": Vector2i(9,0),
	"poison_vial": Vector2i(11,0),
	"ration": Vector2i(0,4),
	"jade_cicada": Vector2i(2,4),
	"strong_salve": Vector2i(6,5),
	"golden_cicada": Vector2i(9,6),
}
var db := ItemDatabase.new()
var boards := [GridInventory.new(GRID,1,true),GridInventory.new(GRID,1,true)]
var cloth: Texture2D
var effects := {}
var clock := 0.0
var rhythm := preload("res://tools/field_kit/mythic_clock.gd").new()
var paused := false
var capturing := false
var small := false
var failed := false
var compare_motion := false
var previous_ruby: Image
var previous_motion: Shader
var previous_vessel: Texture2D

# --before compares with 591ec0b27. --before-motion compares the five effects with d802d2d03.
func _baseline(dir: String) -> bool:
	var art := dir.path_join("assets/items")
	previous_ruby = Image.load_from_file(art.path_join("blood_ruby.png" if compare_motion else "@2x/blood_ruby.png"))
	var source := FileAccess.get_file_as_string(dir.path_join("tools/field_kit/mythic.gdshader"))
	if previous_ruby == null or source.is_empty():
		return false
	previous_motion = Shader.new()
	previous_motion.code = source
	if compare_motion:
		return previous_ruby.get_size() == Vector2i(60,60)
	var vessel := Image.load_from_file(art.path_join("bronze_ritual_vessel.png"))
	if vessel == null or vessel.get_size() != Vector2i(180,120):
		return false
	previous_vessel = ImageTexture.create_from_image(vessel)
	return previous_ruby.get_size() == Vector2i(160,160)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	compare_motion = "--before-motion" in args
	if compare_motion or "--before" in args:
		var index := args.find("--before-motion" if compare_motion else "--before")+1
		if index >= args.size() or not _baseline(args[index]):
			push_error("Missing or invalid baseline")
			get_tree().quit(1)
			return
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
	var fabric := Art.new()._linen(GRID,Art.CLOTH["bag_small"],Study.TRIM)
	fabric.generate_mipmaps()
	cloth = ImageTexture.create_from_image(fabric)
	for side in 2:
		if not _populate(boards[side],bag,side):
			push_error("Invalid inventory on side %d" % side)
			get_tree().quit(1)
			return
	capturing = "--record" in args or "--proof" in args
	if capturing:
		_capture(args[-1],"--record" in args)

func _populate(grid: GridInventory, bag: ItemDef, side: int) -> bool:
	if not grid.place(ItemInstance.create(bag),Vector2i.ZERO):
		return false
	var slots := BASE.duplicate()
	var filled := side == 1 or previous_motion != null
	var before := side == 0 and filled
	if filled:
		slots.merge(INSERTS)
	var gaps: Array[Vector2i] = []
	var irregular := 0
	var used := 0
	for id in slots:
		var def := db.get_def(id)
		if def == null:
			return false
		var item := ItemInstance.create(def)
		if not grid.place(item,slots[id]) or grid.bag_of(item.uid) == GridInventory.EMPTY_UID:
			push_error(id)
			return false
		var span := def.shape.size_rotated(0)
		used += def.shape.cells.size()
		if span.x*span.y != def.shape.cells.size():
			irregular += 1
			for y in span.y:
				for x in span.x:
					if Vector2i(x,y) not in def.shape.cells:
						gaps.append(item.origin+Vector2i(x,y))
		if id in Study.MYTHS:
			if before and not compare_motion and id in ["golden_chariot","golden_colossus"]:
				continue
			var shader := previous_motion if before else Study.MOTION
			var sprite: Sprite2D
			if before and id == "blood_ruby":
				sprite = Study.make_effect(def,previous_ruby,shader)
			elif id in ["golden_chariot","golden_colossus","blood_ruby"]:
				sprite = Study.make_effect(def,ItemPainter.art_of(def,60).get_image(),shader)
			else:
				sprite = Study.make_effect(def,null,shader)
			if sprite.texture.get_width() == item.size().x*60:
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			add_child(sprite)
			effects[item.uid] = sprite
	for p in gaps:
		if p not in INSERTS.values() or (grid.cell_uid(p) == GridInventory.EMPTY_UID) == filled:
			return false
	print("BOARD ",side," items=",slots.size()," used=",used," shapes=",irregular," gaps=",gaps.size())
	return irregular == 6 and gaps.size() == 9 and used == 114+int(filled)*9 and slots.size() == 44+int(filled)*9

func _capture(dir: String, video: bool) -> void:
	var frames := dir.path_join("frames")
	if video:
		DirAccess.make_dir_recursive_absolute(frames)
	var samples := [0.0,1.29,1.29,1.36] if compare_motion else [0.0,1.81,1.81,2.52]
	for i in (576 if video else 4):
		small = not video and i == 2
		_time(i/24.0 if video else samples[i])
		if not video or i == 0:
			queue_redraw()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if video:
			if img.save_jpg(frames.path_join("%04d.jpg" % i),0.98) != OK:
				failed = true
		elif img.save_png(dir.path_join(["rest.png","mix.png","small.png","beat.png"][i])) != OK:
			failed = true
	print("ODDITIES_PROOF_OK=",not failed," video=",video)
	get_tree().quit(1 if failed else 0)

func _time(t: float) -> void:
	clock = t
	rhythm.advance(t)
	for sprite in effects.values():
		rhythm.apply(sprite.material)

func _process(delta: float) -> void:
	if not paused and not capturing:
		_time(clock+delta)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			small = not small
		elif event.keycode == KEY_P:
			paused = not paused
		queue_redraw()

func _label(words: String, center: Vector2, fs: int, tint := "eed0a3") -> void:
	draw_string(Study.FONT,center-Vector2(350,0),words,HORIZONTAL_ALIGNMENT_CENTER,700,fs,Color(tint))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	var px := 48 if small else 60
	for side in 2:
		var center := Vector2(410+780*side,514)
		var dims := Vector2(GRID)*px
		var rect := Rect2(center-dims*0.5,dims)
		var title := "空缺留白    ·    44 件" if side == 0 else "填满 9 处空缺    ·    53 件"
		if previous_motion != null:
			title = "修改前    ·    53 件" if side == 0 else "修改后    ·    53 件"
		_label(title,Vector2(center.x,rect.position.y-54),30)
		draw_rect(rect.grow(14),Color("ad7944"))
		draw_rect(rect.grow(12),Color("59351e"))
		draw_texture_rect(cloth,rect.grow(px*Study.TRIM/120.0),false)
		var grid: GridInventory = boards[side]
		for item in grid.items():
			if item.def.is_bag:
				continue
			var pos := rect.position+Vector2(item.origin)*px
			if effects.has(item.uid):
				var sprite: Sprite2D = effects[item.uid]
				sprite.scale = Vector2(item.size()*px)/sprite.texture.get_size()
				sprite.position = pos+Vector2(item.def.shape.size_rotated(0))*px*0.5
			elif side == 0 and previous_vessel != null and item.def.id == &"bronze_ritual_vessel":
				draw_texture_rect(previous_vessel,Rect2(pos,Vector2(3,2)*px),false)
			elif not ItemPainter.draw_art(self,item.def,0,pos,px):
				failed = true
	_label("每格 %d 像素      ·      空格切换尺寸      ·      P 暂停或继续" % px,Vector2(800,935),21,"c9af8a")

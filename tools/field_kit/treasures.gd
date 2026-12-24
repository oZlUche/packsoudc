extends Control

const Art := preload("res://tools/field_kit/art.gd")
const Bake := preload("res://tools/field_kit/bake_treasures.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const GRID := Vector2i(9,10)
const TRIM := 12
const TIERS := ["普通","优良","稀有","史诗","传说","神话"]
# Each dot is occupied by a preceding multi-cell item.
const ORIGINAL := (
	"healing_draught amethyst_geode . ration gold_bar . dried_fruit clay_figure silver_nugget " +
	". . . salve blood_ruby meat_stew . . pearl_pendant " +
	"bandage_roll roast_meat_1 . sealed_wine_jar . fruit_wine silver_mask . bitter_root " +
	"insect_amber strong_salve roast_meat_0 . . . . . ale " +
	"bronze_mirror . smoked_fish roast_meat_2 . imperial_seal field_rations roast_meat_4 . " +
	". . . emerald gold_nugget poison_vial . . . " +
	"marble_head roast_meat_3 . star_astrolabe . mead jeweled_crown . styptic_dressing " +
	". salted_meat vegetable_soup . . panacea . . . " +
	"jade_cicada antidote_kit stone_figurine strong_spirits candied_fruit . golden_cicada bandage antidote_satchel "
)
const LAYOUT := (
	"healing_draught amethyst_geode . ration gold_bar . dried_fruit clay_figure silver_nugget " +
	". . . salve blood_ruby meat_stew . . pearl_pendant " +
	"bandage_roll roast_meat_1 . sealed_wine_jar . fruit_wine silver_mask . bitter_root " +
	"insect_amber strong_salve roast_meat_0 . . . . . . " +
	"bronze_mirror . smoked_fish gold_nugget imperial_seal . field_rations roast_meat_4 . " +
	". . . emerald . . . . . " +
	"marble_head . poison_vial star_astrolabe . mead jeweled_crown . styptic_dressing " +
	". . vegetable_soup . . panacea . . . " +
	"jade_cicada antidote_kit stone_figurine strong_spirits candied_fruit . ale . antidote_satchel " +
	"roast_meat_3 . salted_meat roast_meat_2 . golden_cicada . . bandage "
)
const MYTHS := ["blood_ruby","imperial_seal","star_astrolabe","golden_chariot","golden_colossus"]
const MOTION := preload("res://tools/field_kit/mythic.gdshader")
var effects := {}
var baseline := ""
var originals := {}
var clock := 0.0
var rhythm := preload("res://tools/field_kit/mythic_clock.gd").new()
var paused := false
var capturing := false
var db := ItemDatabase.new()
var grid := GridInventory.new(GRID,1,true)
var cloth: Texture2D
var ranks: Array[ItemDef] = []
var failed := false
var small := false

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
	var fabric := Art.new()._linen(GRID,Art.CLOTH["bag_small"],TRIM)
	fabric.generate_mipmaps()
	cloth = ImageTexture.create_from_image(fabric)
	var slots := LAYOUT.split(" ",false)
	var seen := {}
	if slots.size() != GRID.x*GRID.y:
		failed = true
	for i in slots.size():
		if slots[i] in [".","-"]:
			continue
		var def := db.get_def(slots[i])
		if def == null or seen.has(slots[i]):
			push_error(slots[i])
			failed = true
			continue
		seen[slots[i]] = true
		if def.tags.has(&"valuable"):
			ranks.append(def)
		var item := ItemInstance.create(def)
		if not grid.place(item,Vector2i(i%GRID.x,floori(float(i) / GRID.x))) or grid.bag_of(item.uid) == GridInventory.EMPTY_UID:
			push_error(def.id)
			failed = true
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px)
			if tex == null or Vector2i(tex.get_size()) != def.shape.size_rotated(0)*px:
				push_error(def.id)
				failed = true
		if slots[i] in MYTHS:
			var sprite := make_effect(def)
			add_child(sprite)
			effects[def.id] = sprite
	for p in cells:
		if (grid.cell_uid(p) == GridInventory.EMPTY_UID) != (slots[p.y*GRID.x+p.x] == "-"):
			failed = true
	for sheet in Bake.SHEETS.values():
		for id in sheet:
			if not seen.has(id):
				failed = true
	if ranks.size() != 18 or seen.size() != 47:
		failed = true
	ranks.sort_custom(func(a: ItemDef,b: ItemDef): return a.rarity < b.rarity)
	var args := OS.get_cmdline_user_args()
	if "--before" in args:
		baseline = args[args.find("--before")+1]
		for sub in ["","@2x/"]:
			for id in seen:
				var path := baseline.path_join(sub+id+".png")
				var img := Image.load_from_file(path)
				if img == null:
					push_error(path)
					get_tree().quit(1)
					return
				img.generate_mipmaps()
				originals[sub+id] = ImageTexture.create_from_image(img)
	if effects.size() != 3:
		failed = true
	capturing = "--record" in args or "--proof" in args
	if capturing:
		_capture(args[-1],"--record" in args)

static func make_effect(def: ItemDef, source: Image = null, motion: Shader = MOTION) -> Sprite2D:
	var sprite := Sprite2D.new()
	var mat := ShaderMaterial.new()
	if def.id == &"blood_ruby" and motion == MOTION:
		mat.shader = preload("res://tools/field_kit/ruby_sweep.gdshader")
	else:
		mat.shader = motion
		mat.set_shader_parameter("kind",MYTHS.find(String(def.id)))
	sprite.material = mat
	var img := source if source != null else ItemPainter.art_of(def,160).get_image()
	img.generate_mipmaps()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return sprite

func _capture(dir: String, video: bool) -> void:
	var frames := dir.path_join("myth-frames")
	if video:
		DirAccess.make_dir_recursive_absolute(frames)
	for i in (288 if video else 3):
		small = not video and i == 2
		_time(i/24.0 if video else [0.0,2.1,2.1][i])
		if not video or i == 0:
			queue_redraw()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if video:
			if img.save_jpg(frames.path_join("%04d.jpg" % i),0.97) != OK:
				failed = true
		elif img.save_png(dir.path_join(["myth-rest.png","myth.png","myth-small.png"][i])) != OK:
			failed = true
	print("TREASURE_PROOF_OK=",not failed," items=",grid.items().size()-1," valuables=",ranks.size()," video=",video)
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
	draw_string(FONT,center-Vector2(350,0),words,HORIZONTAL_ALIGNMENT_CENTER,700,fs,Color(tint))

func _bag(center: Vector2, px: int, before := false) -> void:
	var dims := Vector2(GRID)*px
	var rect := Rect2(center-dims*0.5,dims)
	var label := "每格 %d 像素" % px
	if not baseline.is_empty():
		label = ("修改前   ·   81 / 90 格" if before else "修改后   ·   90 / 90 格")+"     "+label
	_label(label,Vector2(center.x,rect.position.y-38),24)
	draw_rect(rect.grow(14),Color("ad7944"))
	draw_rect(rect.grow(12),Color("59351e"))
	draw_texture_rect(cloth,rect.grow(px*TRIM/120.0),false)
	if before:
		var old := ORIGINAL.split(" ",false)
		for i in old.size():
			if old[i] == ".":
				continue
			var tex: Texture2D = originals[("@2x/" if px>60 else "")+old[i]]
			var loc := Vector2(i%GRID.x,floori(float(i) / GRID.x))*px+rect.position
			draw_texture_rect(tex,Rect2(loc,tex.get_size()*px/(160.0 if px>60 else 60.0)),false)
		return
	for item in grid.items():
		if item.def.is_bag:
			continue
		var pos := rect.position+Vector2(item.origin)*px
		if effects.has(item.def.id):
			var sprite: Sprite2D = effects[item.def.id]
			sprite.scale = Vector2.ONE*px/160.0
			sprite.position = pos+Vector2(item.def.shape.size_rotated(0))*px*0.5
		elif not ItemPainter.draw_art(self,item.def,0,pos,px):
			failed = true

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	var px := 48 if small else 80
	if not baseline.is_empty():
		_bag(Vector2(410,516),px,true)
		_bag(Vector2(1190,516),px)
	else:
		_bag(Vector2(490,516),px)
		_label("贵重品",Vector2(1210,110),32)
		for i in ranks.size():
			var def := ranks[i]
			var y := 162+i*40
			var scale_px := 36.0/def.shape.size_rotated(0).x
			scale_px = minf(scale_px,36.0/def.shape.size_rotated(0).y)
			var pos := Vector2(1020,y-7)-Vector2(def.shape.size_rotated(0))*scale_px/2
			if not ItemPainter.draw_art(self,def,0,pos,scale_px):
				failed = true
			draw_string(FONT,Vector2(1060,y),def.display_name,HORIZONTAL_ALIGNMENT_LEFT,230,22,Color("eed8ba"))
			_label(TIERS[def.rarity],Vector2(1360,y),20,"d0b38b")
			if i+1 < ranks.size() and ranks[i+1].rarity != def.rarity:
				draw_line(Vector2(997,y+13),Vector2(1400,y+13),Color("594531"),1)
	_label("47 件道具      ·      空格切换尺寸      ·      P 暂停或继续",Vector2(800,964),20,"c9af8a")

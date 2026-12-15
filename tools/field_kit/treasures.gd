extends Control

const Art := preload("res://tools/field_kit/art.gd")
const Bake := preload("res://tools/field_kit/bake_treasures.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const GRID := Vector2i(9,9)
const TRIM := 12
const TIERS := ["普通","优良","稀有","史诗","传说","神话"]
# Each dot is occupied by a preceding multi-cell item.
const LAYOUT := (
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
		if slots[i] == ".":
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
		if not grid.place(item,Vector2i(i%GRID.x,i/GRID.x)) or grid.bag_of(item.uid) == GridInventory.EMPTY_UID:
			push_error(def.id)
			failed = true
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px)
			if tex == null or Vector2i(tex.get_size()) != def.shape.size_rotated(0)*px:
				push_error(def.id)
				failed = true
	for p in cells:
		if grid.cell_uid(p) == GridInventory.EMPTY_UID:
			failed = true
	for sheet in Bake.SHEETS.values():
		for id in sheet:
			if not seen.has(id):
				failed = true
	if ranks.size() != 18 or seen.size() != 47:
		failed = true
	ranks.sort_custom(func(a: ItemDef,b: ItemDef): return a.rarity < b.rarity)
	var args := OS.get_cmdline_user_args()
	if "--proof" in args:
		for mode in [false,true]:
			small = mode
			queue_redraw()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var file := "treasure-small.png" if small else "treasure.png"
			if img.save_png(args[-1].path_join(file)) != OK:
				failed = true
		print("TREASURE_PROOF_OK=",not failed," items=",seen.size()," valuables=",ranks.size())
		get_tree().quit(1 if failed else 0)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		small = not small
		queue_redraw()

func _label(words: String, center: Vector2, fs: int, tint := "eed0a3") -> void:
	draw_string(FONT,center-Vector2(350,0),words,HORIZONTAL_ALIGNMENT_CENTER,700,fs,Color(tint))

func _bag(center: Vector2, px: int) -> void:
	var dims := Vector2(GRID)*px
	var rect := Rect2(center-dims*0.5,dims)
	_label("每格 %d 像素" % px,Vector2(center.x,rect.position.y-38),23)
	draw_rect(rect.grow(14),Color("ad7944"))
	draw_rect(rect.grow(12),Color("59351e"))
	draw_texture_rect(cloth,rect.grow(px*TRIM/120.0),false)
	for item in grid.items():
		if item.def.is_bag:
			continue
		var pos := rect.position+Vector2(item.origin)*px
		if not ItemPainter.draw_art(self,item.def,0,pos,px):
			failed = true

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	if small:
		_bag(Vector2(443,510),60)
		_bag(Vector2(1160,510),48)
	else:
		_bag(Vector2(490,508),84)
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
	_label("食物 18    ·    药剂及治疗用品 11    ·    贵重品 18        /        空格切换尺寸",Vector2(800,952),20,"c9af8a")

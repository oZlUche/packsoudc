extends Control

# Use the game's inventory renderer over the art study's standard linen.
const Art := preload("res://tools/field_kit/art.gd")
const FONT := preload("res://assets/fonts/serif_regular.otf")
const GRID := Vector2i(9,5)
const LAYOUT := (
	"ale . brass_compass dried_fruit gold_bar . healing_draught amethyst_geode . " +
	". . bronze_official_seal emerald ration silver_brooch . . . " +
	"roast_meat_2 . bandage_roll silver_nugget blood_ruby jade_cicada glazed_inkstone meat_stew . " +
	"jeweled_crown . poison_vial gilded_ring salve warped_obsidian pearl_pendant sealed_wine_jar . " +
	". . insect_amber roast_meat_3 . mead gold_nugget . ."
)
const METAL_LAYOUT := (
	"ale . silver_nugget silver_bar . silver_ingot_large . . silver_goblet " +
	". . gold_nugget gold_bar . gold_ingot . . . " +
	"roast_meat_2 . gilded_ring emerald blood_ruby silver_brooch glazed_inkstone meat_stew . " +
	"amethyst_geode . gold_torque . healing_draught gilded_phiale . sealed_wine_jar . " +
	". . brass_compass bronze_official_seal . bandage_roll dried_fruit . ."
)
const SIZES := [80,60,48]
const CENTER := Vector2(606,508)
const DETAIL := Vector2(1194,508)
var db := ItemDatabase.new()
var grid := GridInventory.new(GRID,1,false)
var board := InventoryView.new()
var cloth: Texture2D
var tile: Texture2D
var selected := 0
var capturing := false
var baseline := false
var metals := false

func _ready() -> void:
	metals = "--metals" in OS.get_cmdline_user_args()
	db.load_dir()
	if not _populate():
		get_tree().quit(1)
		return
	var art := Art.new()
	cloth = ImageTexture.create_from_image(art._linen(GRID,Art.CLOTH["bag_small"],12))
	tile = ImageTexture.create_from_image(art._linen(Vector2i.ONE,Art.CLOTH["bag_small"],12))
	board.show_adjacency = false
	board.idle_tint = false
	board.seams = {"seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
	board.set_inventory(grid)
	add_child(board)
	var args := OS.get_cmdline_user_args()
	baseline = "--baseline" in args
	_set_cell_size(1 if "--normal" in args else (2 if "--small" in args else 0))
	capturing = "--record" in args or "--proof" in args
	if capturing:
		_capture(args[-1],"--record" in args)

func _populate() -> bool:
	var slots := (METAL_LAYOUT if metals else LAYOUT).split(" ",false)
	var seen := {}
	if slots.size() != GRID.x*GRID.y:
		return false
	for i in slots.size():
		var id := slots[i]
		var at := Vector2i(i%GRID.x,floori(float(i) / GRID.x))
		if id == ".":
			if grid.cell_uid(at) == GridInventory.EMPTY_UID:
				push_error("Unexpected gap at "+str(at))
				return false
			continue
		var def := db.get_def(id)
		if def == null or seen.has(id) or not grid.place(ItemInstance.create(def),at):
			push_error("Cannot place "+id+" at "+str(at))
			return false
		seen[id] = true
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px)
			if not tex or Vector2i(tex.get_size()) != def.shape.size_rotated(0)*px:
				push_error("Texture size mismatch for "+id)
				return false
	return true

func _set_cell_size(index: int) -> void:
	selected = index
	board.cell_px = SIZES[index]
	board.position = CENTER-Vector2(GRID)*board.cell_px*0.5
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not capturing and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_set_cell_size((selected+1)%SIZES.size())

func _label(words: String, x: int, y: int, fs: int, tint: String) -> void:
	draw_string(FONT,Vector2(x-400,y),words,HORIZONTAL_ALIGNMENT_CENTER,800,fs,Color(tint))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	var px := board.cell_px
	var dims := Vector2(GRID)*px
	_label("行囊混装    ·    每格 %d 像素" % int(px),int(CENTER.x),256,31,"f5d6a5")
	_label("釉彩砚" if metals else "血色红宝石",int(DETAIL.x),256,31,"f5d6a5")
	draw_texture_rect(cloth,Rect2(CENTER-dims*0.5,dims).grow(0.1*px),false)
	draw_texture_rect(tile,Rect2(DETAIL-Vector2.ONE*180,Vector2.ONE*360),false)
	ItemPainter.draw_art(self,db.get_def("glazed_inkstone" if metals else "blood_ruby"),0,DETAIL-Vector2.ONE*160,320)
	var state := "六件待绘道具沿用旧图" if baseline else "贵重品、食物与药剂"
	if metals:
		state = "金银器与釉彩砚重绘前" if baseline else "金银器与釉彩砚重绘后"
	_label("%d 件    ·    %s" % [grid.items().size(),state],int(CENTER.x),778,23,"d8b683")
	_label("单格道具    ·    局部放大" if metals else "中心加速    ·    快亮慢退",int(DETAIL.x),778,23,"d8b683")
	_label("空格切换 80 / 60 / 48 像素",800,925,20,"bc9e80")

func _capture(dir: String, video: bool) -> void:
	var frames := dir.path_join("frames")
	if video:
		DirAccess.make_dir_recursive_absolute(frames)
	for i in (288 if video else SIZES.size()):
		if not video:
			_set_cell_size(i)
		if not video or i == 0:
			# Allow the shared render targets to join the scene tree.
			for warmup in 4:
				await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var result := img.save_jpg(frames.path_join("%04d.jpg" % i),0.99) if video else img.save_png(dir.path_join("mixed-%d.png" % int(board.cell_px)))
		if result != OK:
			get_tree().quit(1)
			return
	print("MIXED_OK items=",grid.items().size()," record=",video," baseline=",baseline)
	get_tree().quit()

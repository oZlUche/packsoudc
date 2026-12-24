extends Control

# Keep the painted ruby and neighbors fixed while comparing sweep timing.
const FONT := preload("res://assets/fonts/serif_regular.otf")
const Art := preload("res://tools/field_kit/art.gd")
const SWEEP := preload("res://tools/field_kit/ruby_sweep.gdshader")
# Columns A to D toggle the two effects independently.
const LABELS := ["A   匀速基准", "B   中心加速", "C   快亮慢退", "D   加速＋快亮慢退"]
const SLOTS := {
	"gold_bar": Vector2i(0,0), "dried_fruit": Vector2i(2,0), "meat_stew": Vector2i(3,0),
	"ale": Vector2i(0,1), "blood_ruby": Vector2i(2,1), "imperial_seal": Vector2i(3,1),
	"bandage_roll": Vector2i(2,2)
}
const FPS := 48
const PERIOD := 3.0
const GRID := Vector2i(5,3)
const RUBY := &"blood_ruby"
var db := ItemDatabase.new()
var grid := GridInventory.new(GRID,1,false)
var cloth: Texture2D
var tile: Texture2D
var effects: Array[Sprite2D] = []
var small: Array[Sprite2D] = []
var clock := 0.0
var paused := false
var slow := false
var capturing := false
var px := 60

func _ready() -> void:
	db.load_dir()
	for id in SLOTS:
		var def := db.get_def(id)
		if def == null or not grid.place(ItemInstance.create(def),SLOTS[id]):
			push_error("Ruby study layout: "+id)
			get_tree().quit(1)
			return
	var art := Art.new()
	cloth = ImageTexture.create_from_image(art._linen(GRID,Art.CLOTH["bag_small"],12))
	tile = ImageTexture.create_from_image(art._linen(Vector2i.ONE,Art.CLOTH["bag_small"],12))
	for i in LABELS.size():
		for native_px: int in [160,60]:
			var texture := load("res://tools/field_kit/ruby_sweep_%d.png" % native_px) as Texture2D
			if texture == null or texture.get_size() != Vector2.ONE*native_px:
				get_tree().quit(1)
				return
			var sprite := Sprite2D.new()
			sprite.texture = texture
			var mat := ShaderMaterial.new()
			mat.shader = SWEEP
			sprite.material = mat
			mat.set_shader_parameter("accelerate_center",i in [1,3])
			mat.set_shader_parameter("fast_attack",i in [2,3])
			sprite.position = Vector2(_column(i),356 if native_px == 160 else 736)
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			if native_px == 160:
				sprite.scale = Vector2.ONE*2.0
			else:
				small.append(sprite)
			add_child(sprite)
			effects.append(sprite)
	var args := OS.get_cmdline_user_args()
	if "--small" in args:
		_cell(48)
	capturing = "--record" in args or "--proof" in args
	if capturing:
		_capture(args[-1],"--record" in args)

func _column(i: int) -> int:
	return 212+i*392

func _time(t: float) -> void:
	clock = fposmod(t,PERIOD)
	for sprite in effects:
		sprite.material.set_shader_parameter("seconds",clock)

func _process(delta: float) -> void:
	if not paused and not capturing:
		_time(clock+delta*(0.5 if slow else 1.0))

func _cell(value: int) -> void:
	px = value
	for sprite in small:
		sprite.scale = Vector2.ONE*px/60.0
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if capturing or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE:
			paused = not paused
		KEY_S:
			slow = not slow
		KEY_V:
			_cell(48 if px == 60 else 60)
		KEY_LEFT, KEY_RIGHT:
			paused = true
			_time(clock+(-1.0 if event.keycode == KEY_LEFT else 1.0)/FPS)
	queue_redraw()

func _label(words: String, x: int, y: int, fs: int, tint: String) -> void:
	draw_string(FONT,Vector2(x-400,y),words,HORIZONTAL_ALIGNMENT_CENTER,800,fs,Color(tint))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	_label("血色红宝石    ·    心形切面   ·   1.5×   ·   每 3 秒一次",800,72,36,"f5d6a5")
	for i in LABELS.size():
		var x := _column(i)
		_label(LABELS[i],x,150,29,"eac58b")
		draw_texture_rect(tile,Rect2(x-180,176,360,360),false)
		var dims := Vector2(GRID)*px
		var rect := Rect2(Vector2(x,736)-dims*0.5,dims)
		draw_texture_rect(cloth,rect.grow(0.1*px),false)
		for item in grid.items():
			if item.def.id != RUBY:
				ItemPainter.draw_art(self,item.def,0,rect.position+Vector2(item.origin)*px,px)
	_label("背包实机    ·    每格 %d 像素" % px,800,608,24,"dcb987")
	var state := "暂停" if paused else ("半速" if slow else "原速")
	_label(state+"     ·     空格 暂停或继续     ·     S 变速     ·     V 切换格宽     ·     左右键逐帧",800,935,20,"c5ac8b")

func _capture(dir: String, record: bool) -> void:
	var samples := [0.0,0.62,0.70,0.78,0.90,1.04,1.10,1.65,0.49,0.85,0.96,1.19,1.31,0.96]
	var frames := dir.path_join("frames")
	if record:
		DirAccess.make_dir_recursive_absolute(frames)
	for i in (int(PERIOD*FPS) if record else samples.size()):
		if not record and i == samples.size()-1:
			_cell(48)
		_time(float(i)/FPS if record else samples[i])
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var result := img.save_jpg(frames.path_join("%04d.jpg" % i),0.99) if record else img.save_png(dir.path_join("sweep-%d.png" % i))
		if result != OK:
			get_tree().quit(1)
			return
	print("SWEEP_OK modes=",LABELS.size()," items=",grid.items().size()," record=",record)
	get_tree().quit()

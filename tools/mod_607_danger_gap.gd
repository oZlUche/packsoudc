## MOD-607 危险区异级边界的留缝与同级合并（只读：不改地图、危险等级、编辑器区表，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_607_danger_gap.gd -- --table
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_607_danger_gap.gd -- --table --shots <目录>
## 手摆四例（长边贴邻、极近两点、包围、孤点与相近同级）与自由模式 7、11 号图，缩放 1 / 1.6、平移前后，四种做法（原样、按等级、收紧点圈、异级裁剪）各拼一遍、量一遍。
## 有窗口且给了 --shots：每个情形亮、暗两种底图各一张四宫格（四种做法），另给长边贴邻与自由模式 7 号图缩放 1.6 与平移后的四宫格。
## 退出 0 = 同一情形拼两遍结果相同，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const ZS := preload("res://ui/map/danger_zones.gd")
const SEED := 20266070
const WAIT := 3
const LIGHT_BG := Color("#e6d5ae")     # 亮底图的代用纸色（只为对照亮暗，不取真实底图）

static var all_ok := true

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _shots := ""
var _real := false
var _begun := false
var _canvas: Mod607Canvas = null
var _label: Label = null
var _jobs: Array = []
var _job: Dictionary = {}
var _cell := 0
var _frames := 0
var _sheet: Image = null
var _cases: Array = []


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid
	_real = DisplayServer.get_name() != "headless"
	var args := OS.get_cmdline_user_args()
	var at := args.find("--shots")
	if at >= 0 and at + 1 < args.size():
		_shots = args[at + 1]
		DirAccess.make_dir_recursive_absolute(_shots)


static func place(g: MapGraph) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 1000)
	var view := MapView.new()
	vp.add_child(view)
	view.size = Vector2(1600, 1000)
	view.graph = g
	view.fit()
	var out := {"pos": view.positions(), "zoom": view.zoom, "pan": view.pan}
	vp.free()
	return out


func _begin() -> void:
	var rows := Mod607Survey.run_all(ZS, MapView.NODE_RADIUS, place)
	var again := Mod607Survey.run_all(ZS, MapView.NODE_RADIUS, place)
	var same := str(Mod607Survey.table(rows)) == str(Mod607Survey.table(again))
	all_ok = all_ok and same
	print("# MOD-607 危险区异级边界的留缝与同级合并\n")
	print("留缝余量（每边）= 抖动 %.1f + 半条虚线 %.1f + 半道缝 %.1f = %.1f；节点半径 %.0f；逐点提示圈半径 = 节点半径 + %.0f。拼两遍结果%s。\n" % [
		float(ZS.WOBBLE), float(ZS.EDGE_WIDTH) * 0.5, Mod607Build.SEP * 0.5, Mod607Build.margin(ZS), MapView.NODE_RADIUS, Mod607Build.HINT, "相同" if same else "不同"])
	for c in Mod607Survey.cases(place):
		var g: MapGraph = c["graph"]
		var n := [0, 0, 0]
		for id in g.node_ids():
			n[Mod607Build.level_of(g, id)] += 1
		print("%s：点 %d（普通 %d · 中危 %d · 高危 %d）· 区表 %d 片 · 起始缩放 %.2f" % [c["name"], g.node_ids().size(), n[0], n[1], n[2], g.zones.size(), float(c["zoom"])])
	print("")
	print("\n".join(Mod607Survey.table(rows)))
	if not (_real and _shots != ""):
		return
	_cases = Mod607Survey.cases(place)
	_canvas = Mod607Canvas.new()
	_canvas.zs = ZS
	_canvas.node_r = MapView.NODE_RADIUS
	_canvas.size = Vector2(1600, 1000)
	root.size = Vector2i(1600, 1000)
	root.add_child(_canvas)
	_label = Label.new()
	_label.position = Vector2(16, 10)
	_label.add_theme_font_size_override("font_size", 40)
	_canvas.add_child(_label)
	for c in _cases:
		for light in [true, false]:
			_jobs.append({"case": c, "light": light, "zoom": 1.0, "shift": Vector2.ZERO, "stem": "%s_%s" % [_stem(c["name"]), "light" if light else "dark"]})
	for i in [0, 4]:
		var c: Dictionary = _cases[i]
		_jobs.append({"case": c, "light": true, "zoom": 1.6, "shift": Vector2.ZERO, "stem": "%s_zoom16" % _stem(c["name"])})
		_jobs.append({"case": c, "light": true, "zoom": 1.0, "shift": Mod607Survey.PAN_SHIFT, "stem": "%s_pan" % _stem(c["name"])})


static func _stem(name: String) -> String:
	return {"长边贴邻": "long", "极近两点": "close", "包围": "surround", "孤点与相近同级": "isolated", "自由模式 7": "free7", "自由模式 11": "free11"}.get(name, "case")


func tick(_delta: float) -> bool:
	if not _begun:
		_begun = true
		_begin()
		if _jobs.is_empty():
			_end()
		return false
	if _jobs.is_empty() and _job.is_empty():
		return false
	if _job.is_empty():
		_job = _jobs.pop_front()
		_cell = 0
		_sheet = Image.create(1600, 1000, false, Image.FORMAT_RGB8)
		_setup()
		return false
	_frames += 1
	if _frames < WAIT:
		return false
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(800, 500, Image.INTERPOLATE_LANCZOS)
	_sheet.blit_rect(img, Rect2i(0, 0, 800, 500), Vector2i((_cell % 2) * 800, (_cell >> 1) * 500))
	_cell += 1
	if _cell < Mod607Build.METHODS.size():
		_setup()
		return false
	_sheet.save_jpg(_shots.path_join("%s.jpg" % _job["stem"]), 0.85)
	_job = {}
	if _jobs.is_empty():
		_end()
	return false


func _setup() -> void:
	var c: Dictionary = _job["case"]
	var sc := Mod607Survey.screen_of(c, float(_job["zoom"]), _job["shift"])
	var method: String = Mod607Build.METHODS[_cell]
	_canvas.graph = c["graph"]
	_canvas.screen = sc
	_canvas.built = Mod607Build.build(ZS, c["graph"], sc, MapView.NODE_RADIUS, method)
	_canvas.light = bool(_job["light"])
	_canvas.bg = LIGHT_BG if _canvas.light else UiPalette.bg()
	_label.text = method
	_label.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05) if _canvas.light else Color(0.95, 0.92, 0.85))
	_canvas.queue_redraw()
	_frames = 0


func _end() -> void:
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 重拼 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.sort()
	return out

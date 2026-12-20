## MOD-623 危险区缩放后普通节点的误覆盖与外缘自交（只读：不改地图、危险等级、区表、节点位置与点击判定，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_623_neutral_cutout.gd -- --table
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_623_neutral_cutout.gd -- --table --shots <目录>
## 自由模式 7、11 号图与手摆两例（普通点被包围、密集长边），缩放 1.0～1.6 每 0.1 一档、每档四个平移，三种做法（原样、局部退让、退让加逐点提示）各拼一遍、量一遍；
## 原样另做逐段重放（零件、并块、磨圆、抖动、最终），给出每个被染普通点的首段与首因、每块外缘自交的首段。
## 有窗口且给了 --shots：每个情形缩放 1.6 亮、暗两张四宫格（原样 / 局部退让 / 退让加逐点提示 / 退让加逐点提示平移后挪回同坐标），自由模式 7 另加缩放 1.0。
## 退出 0 = 逐段重放与 shapes() 全部一致、同一情形拼两遍结果相同，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const ZS := preload("res://ui/map/danger_zones.gd")
const SEED := 20266230
const WAIT := 3
const LIGHT_BG := Color("#e6d5ae")     # 亮底图的代用纸色（只为对照亮暗，不取真实底图）
const SHOT_SHIFT := Vector2(137.3, 59.7)

static var all_ok := true

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _shots := ""
var _real := false
var _begun := false
var _canvas: Mod623Canvas = null
var _label: Label = null
var _jobs: Array = []
var _job: Dictionary = {}
var _cell := 0
var _frames := 0
var _sheet: Image = null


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
	var res := Mod623Survey.run_all(ZS, MapView.NODE_RADIUS, place)
	var again := Mod623Survey.run_all(ZS, MapView.NODE_RADIUS, place)
	var same := str(Mod623Survey.table(res["rows"])) == str(Mod623Survey.table(again["rows"]))
	var match_all := true
	for t in res["traces"]:
		match_all = match_all and bool(t["tr"]["must_match"])
	all_ok = all_ok and same and match_all
	print("# MOD-623 危险区缩放后普通节点的误覆盖与外缘自交\n")
	print("节点半径 %.0f；局部退让挖掉的圈 = 节点半径 + %.0f；逐点提示圈 = 节点半径 + %.0f。缩放 = 起始缩放 × %s；平移 %s。拼两遍结果%s，逐段重放与 shapes() %s。\n" % [
		MapView.NODE_RADIUS, Mod623Fix.CUT, Mod623Fix.HINT, "、".join(PackedStringArray(Mod623Cases.ZOOMS.map(func(z: float) -> String: return "%.1f" % z))),
		"、".join(PackedStringArray(Mod623Cases.SHIFTS.map(func(v: Vector2) -> String: return "(%.0f, %.0f)" % [v.x, v.y]))),
		"相同" if same else "不同", "全部一致" if match_all else "有不一致"])
	for c in Mod623Cases.all(place):
		var g: MapGraph = c["graph"]
		var n := [0, 0, 0]
		for id in g.node_ids():
			n[clampi(g.get_node(id).danger, 0, 2)] += 1
		print("%s：点 %d（普通 %d · 中危 %d · 高危 %d）· 区表 %d 片 · 起始缩放 %.2f" % [c["name"], g.node_ids().size(), n[0], n[1], n[2], g.zones.size(), float(c["zoom"])])
	print("\n## 合计\n")
	print("\n".join(Mod623Survey.totals(res["rows"])))
	print("\n## 原样逐段首因（平移 0）\n")
	print("\n".join(Mod623Survey.trace_table(res["traces"])))
	print("\n## 总表\n")
	print("\n".join(Mod623Survey.table(res["rows"])))
	if not (_real and _shots != ""):
		return
	_canvas = Mod623Canvas.new()
	_canvas.zs = ZS
	_canvas.node_r = MapView.NODE_RADIUS
	_canvas.size = Vector2(1600, 1000)
	root.size = Vector2i(1600, 1000)
	root.add_child(_canvas)
	_label = Label.new()
	_label.position = Vector2(16, 10)
	_label.add_theme_font_size_override("font_size", 40)
	_canvas.add_child(_label)
	var cases := Mod623Cases.all(place)
	for c in cases:
		# 手摆两例放大后会滑出画面：整体挪到画面中间（只为看得见，量表不挪）
		var base := Vector2.ZERO
		if not String(c["name"]).begins_with("自由模式"):
			var sc := Mod623Cases.screen_of(c, 1.6)
			var mid := Vector2.ZERO
			for id in sc:
				mid += sc[id]
			base = Vector2(800, 500) - mid / float(sc.size())
		for light in [true, false]:
			_jobs.append({"case": c, "light": light, "zoom": 1.6, "base": base, "stem": "%s_z16_%s" % [_stem(c["name"]), "light" if light else "dark"]})
	_jobs.append({"case": cases[0], "light": true, "zoom": 1.0, "base": Vector2.ZERO, "stem": "free7_z10_light"})


static func _stem(name: String) -> String:
	return {"自由模式 7": "free7", "自由模式 11": "free11", "普通点被包围": "surrounded", "密集长边": "dense_long"}.get(name, "case")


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
	if _cell < 4:
		_setup()
		return false
	_sheet.save_jpg(_shots.path_join("%s.jpg" % _job["stem"]), 0.85)
	_job = {}
	if _jobs.is_empty():
		_end()
	return false


## 第四格：退让加逐点提示在平移后拼，再整体挪回 —— 与第三格同坐标，肉眼可比
func _setup() -> void:
	var c: Dictionary = _job["case"]
	var method: String = Mod623Fix.METHODS[mini(_cell, 2)]
	var base: Vector2 = _job["base"]
	var shift := SHOT_SHIFT if _cell == 3 else Vector2.ZERO
	var sc := Mod623Cases.screen_of(c, float(_job["zoom"]), base + shift)
	var b := Mod623Fix.build(ZS, c["graph"], sc, MapView.NODE_RADIUS, method)
	if _cell == 3:
		b = _moved(b, -shift)
		sc = Mod623Cases.screen_of(c, float(_job["zoom"]), base)
	_canvas.graph = c["graph"]
	_canvas.screen = sc
	_canvas.built = b
	_canvas.marked = Mod623Survey.measure(ZS, c["graph"], sc, b, MapView.NODE_RADIUS)["hit"]
	_canvas.light = bool(_job["light"])
	_canvas.bg = LIGHT_BG if _canvas.light else UiPalette.bg()
	_label.text = method + ("（平移后挪回）" if _cell == 3 else "")
	_label.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05) if _canvas.light else Color(0.95, 0.92, 0.85))
	_canvas.queue_redraw()
	_frames = 0


static func _moved(b: Dictionary, by: Vector2) -> Dictionary:
	var shapes: Array = []
	for s in b["shapes"]:
		var d: Dictionary = (s as Dictionary).duplicate()
		d["poly"] = _shift(s["poly"], by)
		var inn: Array = []
		for ip in s["inner"]:
			inn.append(_shift(ip, by))
		d["inner"] = inn
		shapes.append(d)
	var hints: Array = []
	for h in b["hints"]:
		var d: Dictionary = (h as Dictionary).duplicate()
		d["ring"] = _shift(h["ring"], by)
		hints.append(d)
	return {"method": b["method"], "shapes": shapes, "hints": hints, "unsafe": b["unsafe"]}


static func _shift(p: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		out.append(v + by)
	return out


func _end() -> void:
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 重拼与重放 %s" % ["不变" if same_rand else "有变",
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

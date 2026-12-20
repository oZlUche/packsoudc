## MOD-635 危险区长路贴点与平移时的轮廓稳定性（只读：不改危险级、区表、地图数据与 ui/map/danger_zones.gd，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_635_danger_stable.gd -- --table
##     xvfb-run -s "-screen 0 1700x1100x24" godot --path . --script res://tools/mod_635_danger_stable.gd -- --shots=<目录>
## 两个真实地图视图（1600×1000）：原入口（MapView）与副本（[Mod635View]，只换危险区形状来源）吃同一串缩放平移。
## 退出 0 = 副本每帧误染、漏点、虚线穿点、交叉、剖不开都是 0，同一倍率平移不切换分组、同坐标差值为 0，
## 且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const SEED := 20266350

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _opts := {}
var _stage := 0
var _port: SubViewport = null
var _shots: Array = []
var _shot_i := 0
var _wait := 0


func run() -> void:
	_opts = split_args(OS.get_cmdline_user_args()).opts
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid


func _view(as_copy: bool) -> MapView:
	var v: MapView = Mod635View.new() if as_copy else MapView.new()
	v.size = Vector2(1600, 1000)
	_port.add_child(v)
	return v


func tick(_delta: float) -> bool:
	if _stage == 0:
		_stage = 1
		_port = SubViewport.new()
		_port.size = Vector2i(1600, 1000)
		root.add_child(_port)
		return false
	if _stage == 1:
		_stage = 2
		if _opts.has("shots"):
			_plan_shots()
			return false
		_table()
		return false
	if _stage == 2:
		_shoot()
	return false


func _node_r() -> float:
	return float(MapView.NODE_RADIUS)


func _table() -> void:
	var zs: GDScript = load("res://ui/map/danger_zones.gd")
	var o := _view(false)
	var c := _view(true)
	var all_rows: Array = []
	var totals: Array = []
	var ok := true
	for cs in Mod635Cases.all():
		var ro := Mod635Survey.walk(zs, cs, o, Mod635FixedLayout.of, _node_r(), "原入口")
		var rc := Mod635Survey.walk(zs, cs, c, Mod635FixedLayout.of, _node_r(), "副本")
		var to := Mod635Survey.total(ro)
		var tc := Mod635Survey.total(rc)
		totals.append([cs["name"], to, tc])
		all_rows.append_array(ro)
		all_rows.append_array(rc)
		ok = ok and tc["misdye_frames"] == 0 and tc["miss_frames"] == 0 and tc["dash_frames"] == 0 and tc["cross_frames"] == 0 \
			and tc["unfill_frames"] == 0 and tc["switches"] == 0 and tc["drift_bad"] == 0 and float(tc["drift_max"]) < 0.001
	print("# MOD-635 危险区长路贴点与平移时的轮廓稳定性\n")
	print("每个情形：铺满后连续缩放 %s 倍，每档缩放往返平移 %d 步再让缓存重建一次，共 %d 帧；原入口与副本各走一遍。节点半径 %d。\n" % [
		str(Mod635Cases.ZOOMS), Mod635Cases.PANS.size(), Mod635Cases.ZOOMS.size() * Mod635Survey.STEPS.size(), int(_node_r())])
	print("## 合计\n")
	print("\n".join(Mod635Report.totals(totals)))
	print("\n## 逐帧\n")
	print("\n".join(Mod635Report.frames(all_rows)))
	o.queue_free()
	c.queue_free()
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 副本 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "全清" if ok else "有残留"])
	print("MOD635 %s" % ("OK" if same_rand and same_uid and same_files and ok else "FAIL"))
	finish(0 if same_rand and same_uid and same_files and ok else 1)


## 截图：每个情形缩放 1.6 倍起点，原入口 / 副本 × 亮 / 暗 四宫格；另加平移「去 2」那一帧挪回同坐标的副本
func _plan_shots() -> void:
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for cs in Mod635Cases.all():
		for zf in ([1.0, 1.6] if cs["key"] == "free7" else ([1.5, 1.6] if cs["key"] == "mid_high" else [1.6])):
			_shots.append({"case": cs, "zoom": zf})
	_shot_i = 0
	_wait = 0


var _cells: Array = []
var _imgs: Array = []
var _cell_i := 0


func _shoot() -> void:
	if _shot_i >= _shots.size():
		finish(0)
		return
	var sh: Dictionary = _shots[_shot_i]
	if _cells.is_empty() and _cell_i == 0:
		for spec in [[false, true], [true, true], [false, false], [true, false]]:
			_cells.append(spec)
	if _wait == 0:
		for ch in _port.get_children():
			ch.queue_free()
		var spec: Array = _cells[_cell_i]
		var bg := ColorRect.new()
		bg.color = Color("e9dcc0") if spec[1] else Color("2a2520")
		bg.size = Vector2(1600, 1000)
		_port.add_child(bg)
		var v := _view(spec[0])
		var st := Mod635Survey.setup(v, sh["case"], Mod635FixedLayout.of)
		var mid := Vector2(800, 500)
		v.zoom = float(st["z0"]) * float(sh["zoom"])
		v.pan = mid - (mid - (st["pan0"] as Vector2)) * float(sh["zoom"])
		v.set("_skin_light", spec[1])
		v.queue_redraw()
	_wait += 1
	if _wait < 4:
		return
	var img := _port.get_texture().get_image()
	img.resize(800, 500, Image.INTERPOLATE_LANCZOS)
	_imgs.append(img)
	_wait = 0
	_cell_i += 1
	if _cell_i >= _cells.size():
		# 四宫格：上排亮（左原入口、右副本），下排暗
		var sheet := Image.create(1600, 1000, false, img.get_format())
		for i in 4:
			sheet.blit_rect(_imgs[i], Rect2i(0, 0, 800, 500), Vector2i((i % 2) * 800, int(i / 2.0) * 500))
		var name := "%s_z%d.jpg" % [sh["case"]["key"], int(round(float(sh["zoom"]) * 10))]
		sheet.save_jpg(String(_opts["shots"]).path_join(name), 0.82)
		_imgs = []
		_cell_i = 0
		_cells = []
		_shot_i += 1


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.sort()
	return out

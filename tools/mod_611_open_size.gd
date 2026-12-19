## MOD-611 开图尺寸记录与首次改窗时的镜头定位（只读：不改地图视图、地图屏、编辑器与设置，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_611_open_size.gd -- --table
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_611_open_size.gd -- --table --shots <目录>
## 两张图（自由模式种子 31、钟表沙漏种子 31 格阵）× 三种记法（宿主原样 / 开图记 / 就绪记，视图副本见 tools/mod_611_view.gd）× 四种搭法 × 七种动作，
## 各开一次图走一趟改窗口（中间夹一次没实际改尺寸与一次安全区往返）；再看编辑器里的视图（只换图、拖、滚轮、改窗口）。
## 有窗口且给了 --shots：两张图 × 宿主 / 开图记 × 直接 / 放大，改窗口前后各截一张拼成一张，标出改之前中央对着的那个世界坐标。
## 退出 0 = 两种新记法每次都对、宿主之外的结果与宿主在后续改尺寸上一致，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const SEED := 20266110
const WAIT := 4

static var all_ok := true

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _shots := ""
var _real := false
var _begun := false
var _jobs: Array = []
var _job: Dictionary = {}
var _phase := ""
var _frames := 0
var _port: SubViewport = null
var _host: Control = null
var _view: Mod611View = null
var _mark: Marker = null
var _img_before: Image = null


class Marker extends Control:
	var view: Control = null
	var world := Vector2.ZERO

	func _draw() -> void:
		if view == null:
			return
		var at: Vector2 = view.call("to_screen", world)
		draw_arc(at, 26.0, 0.0, TAU, 40, Color(0.1, 0.9, 1.0), 4.0, true)
		draw_line(at - Vector2(40, 0), at + Vector2(40, 0), Color(0.1, 0.9, 1.0), 3.0)
		draw_line(at - Vector2(0, 40), at + Vector2(0, 40), Color(0.1, 0.9, 1.0), 3.0)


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


static func make_view(rec: String) -> Control:
	var v := Mod611View.new()
	v.record = rec
	return v


func _begin() -> void:
	var holder := Control.new()
	root.add_child(holder)
	var runs := Mod611Survey.run_all(make_view, holder)
	var tally := Mod611Survey.tally(runs)
	print("# MOD-611 开图尺寸记录与首次改窗时的镜头定位\n")
	print("计数（首次实际改尺寸对 / 之后实际改尺寸都对 / 没实际改尺寸的几步都对 / 点击都中 / 总数）：")
	for rec in tally:
		print("- %s：%s" % [rec, " / ".join((tally[rec] as Array).map(func(x: Variant) -> String: return str(x)))])
		var t: Array = tally[rec]
		if rec != "宿主":
			all_ok = all_ok and t[0] == t[4] and t[1] == t[4] and t[2] == t[4] and t[3] == t[4]
		else:
			all_ok = all_ok and t[1] == t[4] and t[2] == t[4] and t[3] == t[4]
	print("\n## 总表\n")
	print("\n".join(Mod611Survey.table(runs)))
	print("\n## 逐步表（已有尺寸 · 直接 / 放大）\n")
	print("\n".join(Mod611Survey.steps(runs, func(r: Dictionary) -> bool: return r.setup == "已有尺寸" and (r.variant == "直接" or r.variant == "放大"))))
	holder.free()
	_editor()
	if _real and _shots != "":
		for m in Mod611Sim.maps():
			for rec in ["宿主", "开图记"]:
				for v in ["直接", "放大"]:
					_jobs.append({"map": m, "record": rec, "variant": v})


func _editor() -> void:
	var port := SubViewport.new()
	root.add_child(port)
	var ed: Control = load("res://ui/map_editor/map_editor.tscn").instantiate()
	port.add_child(ed)
	print("\n## 编辑器里的视图（自由模式种子 31，只换图、拖、滚轮、改窗口）\n")
	print("| 动作 | fit 后记的尺寸 | 步 | 视图尺寸 | 中央世界坐标 前 → 后 | 漂移 | 判定 | 点击 |")
	print("|---|---|---|---|---|---|---|---|")
	for v in Mod611Editor.VARIANTS:
		var r := Mod611Editor.run(ed, port, Mod611Sim.maps()[0].graph, v)
		for row in r.rows:
			var hit := true
			for c in row.clicks:
				hit = hit and int(c[0]) == int(c[1])
			all_ok = all_ok and bool(row.ok) and hit
			print("| %s | %d×%d | %s | %d×%d → %d×%d | (%.0f, %.0f) → (%.0f, %.0f) | %.1f | %s | %s |" % [v, r.last_at_fit.x, r.last_at_fit.y, row.step,
				row.from.x, row.from.y, row.to.x, row.to.y, row.before.anchor.x, row.before.anchor.y, row.after.anchor.x, row.after.anchor.y,
				(row.drift as Vector2).length(), row.got, "都中" if hit else "有偏"])
	port.free()


func tick(_delta: float) -> bool:
	if not _begun:
		_begun = true
		_begin()
		if _jobs.is_empty():
			_end()
		return false
	if _jobs.is_empty() and _job.is_empty():
		return false
	_frames += 1
	if _job.is_empty():
		_job = _jobs.pop_front()
		_setup(_job)
		_phase = "before"
		_frames = 0
		return false
	if _frames < WAIT:
		return false
	if _phase == "before":
		_img_before = _grab()
		_host.size = Mod611Sim.WIDE
		_port.size = Vector2i(Mod611Sim.WIDE)
		_mark.size = Mod611Sim.WIDE
		_mark.queue_redraw()
		_phase = "after"
		_frames = 0
		return false
	var after := _grab()
	var sheet := Image.create(1600, 500, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	_img_before.resize(800, 500, Image.INTERPOLATE_LANCZOS)
	after.resize(800, 450, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(_img_before, Rect2i(0, 0, 800, 500), Vector2i.ZERO)
	sheet.blit_rect(after, Rect2i(0, 0, 800, 450), Vector2i(800, 25))
	var stem := "%s_%s_%s" % ["free31" if String(_job.map.name).begins_with("自由") else "lattice31", "host" if _job.record == "宿主" else "open", "plain" if _job.variant == "直接" else "zoom"]
	sheet.save_jpg(_shots.path_join(stem + ".jpg"), 0.85)
	_port.queue_free()
	_job = {}
	if _jobs.is_empty():
		_end()
	return false


func _grab() -> Image:
	var img := _port.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _setup(job: Dictionary) -> void:
	_port = SubViewport.new()
	_port.size = Vector2i(Mod611Sim.S0)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_port)
	_host = Control.new()
	_host.size = Mod611Sim.S0
	_port.add_child(_host)
	_view = make_view(job.record)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(_view)
	_view.animate_moves = false
	var m: Dictionary = job.map
	_view.graph = m.graph
	_view.skin = m.skin
	_view.current_id = int(m.current)
	_view.open_at(0.0)
	var p := Mod611Probe.new(_view)
	if job.variant == "放大":
		p.wheel(Mod611Sim.S0 * Vector2(0.7, 0.35), 3)
	_mark = Marker.new()
	_mark.view = _view
	_mark.size = Mod611Sim.S0
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.world = _view.to_canvas(Mod611Sim.S0 / 2.0)
	_host.add_child(_mark)


func _end() -> void:
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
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

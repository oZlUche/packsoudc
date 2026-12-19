## MOD-595 地图首次切换分辨率时保留玩家选定的视野（只读：不改地图视图，不写设置与存档）：
##     xvfb-run -a -s "-screen 0 3840x2160x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_595_resize_focus.gd -- --table [--shots <目录>]
## 两部分分列：模拟改尺寸（直接改宿主控件尺寸，无头也能跑）与真实设置（照设置屏走 WindowSetup.apply 改窗口，
## 视口按项目的铺开模式跟着变；只有有窗口时才跑，无头标「未测」）。
## 退出 0 = 「已有尺寸」搭法下每次改尺寸都合规（保留中央 / 整图居中 / 锁定回正，或标出的纸面夹边、最小缩放修正）、
## 每次邻点点击都点中想点的点，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const SIM := preload("res://core/run/mod_595/mod595_sim.gd")
const PROBE := preload("res://core/run/mod_595/mod595_probe.gd")
const SEED := 20265950
## 真实设置：启动尺寸 → 档位 → 回启动尺寸 → 别的档位（同为 16:9）→ 回启动尺寸
const REAL_TRIP := [Vector2i(1920, 1080), Vector2i(1600, 1000), Vector2i(1280, 720), Vector2i(2560, 1440), Vector2i(1600, 1000)]
const REAL_VARIANTS := ["直接", "拖动"]
const WAIT := 4

static var all_ok := true

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _shots := ""
var _lines: PackedStringArray = []
var _real := false
## 真实设置的待办：[{map, variant}]；每一项一串步骤
var _todo: Array = []
var _cur: Dictionary = {}
var _steps: Array = []
var _frames := 0
var _area: Control = null
var _view: MapView = null
var _probe = null
var _rows: Array = []
var _start: Dictionary = {}
var _begun := false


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
	_lines.append("# MOD-595 地图首次切换分辨率时保留玩家选定的视野")
	_lines.append("")
	_lines.append("判法（本卡自己定）：改尺寸前后，窗口正中对着的地图点（锚点）不动 = 保留中央；改完整图放得下 = 应整图居中；按住空格 = 应把自己摆回正中（锁定回正）。")
	_lines.append("没保留时再分：缩放被抬到最小缩放 = 最小缩放修正；平移等于「保留后再按纸面软限制夹」= 纸面夹边；改尺寸前视图从没记过尺寸、改完整图居中 = 首次尺寸：整图居中；其余 = 跳走。")
	_lines.append("每次改完点窗口正中最近的点和它的一个邻点（真实鼠标事件喂视图），记想点的点与点出来的点。")


## 树跑起来以后（第一帧）才搭视图：初始化阶段加进去的控件不跟着宿主改尺寸
func _begin() -> void:
	_sim_part()
	if _real:
		for m in SIM.maps():
			for v in REAL_VARIANTS:
				_todo.append({"map": m, "variant": v})
	else:
		_lines.append("")
		_lines.append("## 真实设置")
		_lines.append("")
		_lines.append("未测（无头，没有窗口）。")


func _sim_part() -> void:
	_lines.append("")
	_lines.append("## 模拟改尺寸（宿主控件 %s → %s → … ，视图铺满宿主）" % [_v(SIM.S0), " → ".join(PackedStringArray(SIM.TRIP.map(func(x): return _v(x))))])
	for m in SIM.maps():
		_lines.append("")
		_lines.append("### %s（当前点 %d，底图 %s）" % [m.name, int(m.current), String(m.skin) if String(m.skin) != "" else "无"])
		_lines.append("")
		_lines.append("| 搭法 | 情形 | 开图缩放 | 改尺寸前记过尺寸 | 每次改尺寸：该 / 实（锚点漂移像素） | 夹边 / 缩放修正 | 邻点点击（想点→点出） | 往返累计漂移 |")
		_lines.append("|---|---|---:|---|---|---|---|---:|")
		for md in SIM.MODES:
			for v in SIM.VARIANTS:
				var r := SIM.run(func(): return MapView.new(), root, m.graph, m.skin, int(m.current), v, md)
				_lines.append(_row(md, v, r))
				if md == "已有尺寸":
					for row in r.rows:
						if not bool(row.ok):
							all_ok = false
				for row in r.rows:
					for c in row.clicks:
						if int(c[0]) != int(c[1]):
							all_ok = false


func _row(md: String, v: String, r: Dictionary) -> String:
	var steps: PackedStringArray = []
	var fixes: PackedStringArray = []
	var clicks: PackedStringArray = []
	for row in r.rows:
		var mark := "" if bool(row.ok) else " ✗"
		steps.append("%s→%s：%s / %s（%.0f）%s" % [_v(row.from), _v(row.to), row.want, row.got, (row.drift as Vector2).length(), mark])
		if (row.clamp as Vector2) != Vector2.ZERO:
			fixes.append("夹 (%.0f, %.0f)" % [row.clamp.x, row.clamp.y])
		if absf(float(row.zoom_fix)) > 1e-6:
			fixes.append("缩放 %+.3f" % float(row.zoom_fix))
		var cs: PackedStringArray = []
		for c in row.clicks:
			cs.append("%d→%d" % [int(c[0]), int(c[1])])
		clicks.append(" ".join(cs))
	var uniq: Array = []
	for c in clicks:
		if not uniq.has(c):
			uniq.append(c)
	return "| %s | %s | %.3f | %s | %s | %s | %s | %.0f |" % [md, v, float(r.start.zoom), "否" if (r.start.last as Vector2) == Vector2.ZERO else "是",
		"<br>".join(steps), "、".join(fixes) if not fixes.is_empty() else "无", "<br>".join(PackedStringArray(uniq)), (r.drift as Vector2).length()]


static func _v(x) -> String:
	return "%d×%d" % [int(x.x), int(x.y)]


#region 真实设置（照设置屏：WindowSetup.apply 改窗口，项目铺开模式决定视口）

func tick(_delta: float) -> bool:
	if _done:
		return true
	if not _begun:
		_begun = true
		_begin()
		return false
	if _cur.is_empty():
		if _todo.is_empty():
			_end()
			return true
		_cur = _todo.pop_front()
		_steps = _plan(_cur)
		_frames = 0
		return false
	if _frames > 0:
		_frames -= 1
		return false
	if _steps.is_empty():
		_real_table()
		_area.queue_free()
		_cur = {}
		return false
	var st: Dictionary = _steps.pop_front()
	(st.do as Callable).call()
	_frames = int(st.get("wait", WAIT))
	return false


func _settings(res: Vector2i) -> GameSettings:
	var s := GameSettings.new()
	s.window_mode = WindowSetup.WINDOWED
	s.resolution = res
	return s


func _set_window(res: Vector2i) -> void:
	if WindowSetup.PRESETS.has(res):
		WindowSetup.apply(_settings(res), root)     # 设置屏选档走的就是这一句（不存盘）
	else:
		root.size = res     # 启动尺寸（项目设计尺寸），不是设置里的档位


func _plan(job: Dictionary) -> Array:
	var steps: Array = [{"do": _reset}, {"do": _build.bind(job)}, {"do": _first.bind(job), "wait": 1}]
	var i := 0
	for res in REAL_TRIP:
		i += 1
		var box := {}
		steps.append({"do": _switch.bind(box, res)})
		steps.append({"do": _after.bind(box, res, job, i), "wait": 1})
	return steps


func _reset() -> void:
	_set_window(Vector2i(1600, 1000))
	_rows = []
	_start = {}


func _build(job: Dictionary) -> void:
	var m: Dictionary = job.map
	_area = Control.new()
	_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_area)
	_view = MapView.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)     # 地图屏的搭法：先设铺满再加进去
	_area.add_child(_view)
	_view.animate_moves = false
	_view.graph = m.graph
	_view.skin = m.skin
	_view.current_id = int(m.current)
	_view.open_at(0.0)
	_probe = PROBE.new(_view)
	if job.variant == "拖动":
		_probe.drag(Vector2(-260, 140))


func _first(job: Dictionary) -> void:
	_start = _probe.snap()
	_shot(job, "0_start")


func _switch(box: Dictionary, res: Vector2i) -> void:
	box.s = _probe.snap()
	_set_window(res)


func _after(box: Dictionary, res: Vector2i, job: Dictionary, k: int) -> void:
	var after: Dictionary = _probe.snap()
	var j: Dictionary = _probe.judge(box.s, after)
	j.merge({"res": res, "window": root.size, "before": box.s, "after": after, "clicks": _probe.neighbor_clicks()})
	_rows.append(j)
	_shot(job, "%d_%dx%d" % [k, res.x, res.y])


func _shot(job: Dictionary, tag: String) -> void:
	if _shots == "":
		return
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		return
	img.convert(Image.FORMAT_RGB8)
	var c: Vector2 = Vector2(img.get_size()) / 2.0
	for d in range(-9, 10):     # 窗口正中画个十字（存出来的图上）
		for q in [Vector2i(roundi(c.x) + d, roundi(c.y)), Vector2i(roundi(c.x), roundi(c.y) + d)]:
			if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
				img.set_pixelv(q, Color(0.1, 0.9, 1.0))
	img.resize(960, int(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	var stem := "%s_%s" % ["free31" if String(job.map.name).begins_with("自由") else "hourglass31", "plain" if job.variant == "直接" else "drag"]
	img.save_jpg(_shots.path_join("%s_%s.jpg" % [stem, tag]), 0.85)


func _real_table() -> void:
	var job := _cur
	_lines.append("")
	if _lines.find("## 真实设置（WindowSetup.apply 改窗口；项目铺开模式 canvas_items + expand，设计尺寸 1600×1000）") < 0:
		_lines.append("## 真实设置（WindowSetup.apply 改窗口；项目铺开模式 canvas_items + expand，设计尺寸 1600×1000）")
		_lines.append("")
		_lines.append("设置里的档位全是 16:9；从启动的 16:10 窗口第一次选档，视口才变宽，之后档位之间互切视口不变（同宽高比）。「回启动尺寸」是直接改窗口回 1600×1000，不是设置里的档位。")
		_lines.append("")
	_lines.append("### %s · %s（开图缩放 %.3f，视图开图时记过尺寸：%s）" % [job.map.name, job.variant, float(_start.zoom),
		"否" if (_start.last as Vector2) == Vector2.ZERO else "是"])
	_lines.append("")
	_lines.append("| 改到 | 窗口 | 视图尺寸 | 锚点（前 → 后，画布坐标） | 该 / 实 | 漂移像素 | 夹边 / 缩放修正 | 邻点点击 | 截图 |")
	_lines.append("|---|---|---|---|---|---:|---|---|---|")
	var i := 0
	for row in _rows:
		i += 1
		var cs: PackedStringArray = []
		for c in row.clicks:
			cs.append("%d→%d" % [int(c[0]), int(c[1])])
			if int(c[0]) != int(c[1]):
				all_ok = false
		var fix := "无"
		if (row.clamp as Vector2) != Vector2.ZERO:
			fix = "夹 (%.0f, %.0f)" % [row.clamp.x, row.clamp.y]
		elif absf(float(row.zoom_fix)) > 1e-6:
			fix = "缩放 %+.3f" % float(row.zoom_fix)
		var res: Vector2i = row.res
		_lines.append("| %s%s | %s | %s | (%.0f, %.0f) → (%.0f, %.0f) | %s / %s | %.0f | %s | %s | %s |" % [_v(res),
			"（档位）" if WindowSetup.PRESETS.has(res) else "（启动尺寸）", _v(row.window), _v(row.after.size),
			row.before.anchor.x, row.before.anchor.y, row.after.anchor.x, row.after.anchor.y, row.want, row.got,
			(row.drift as Vector2).length(), fix, " ".join(cs), "%d_%dx%d" % [i, res.x, res.y] if _shots != "" else "—"])
	var end: Dictionary = _probe.snap()
	_lines.append("")
	_lines.append("往返后锚点相对开图漂移 %.0f 像素。" % (((end.anchor as Vector2) - (_start.anchor as Vector2)) * float(end.zoom)).length())

#endregion


func _end() -> void:
	print("\n".join(_lines))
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
	out.append(d.get_directories())
	return out

## MOD-598 编辑器按可见道路形状选边与重叠保护（只读：不改地图视图与编辑器，不写预设与存档）：
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_598_drawn_pick.gd -- --table [--shots <目录>]
## 鼠标一律经视口投递（有窗口时投给窗口本身，无头时投给一个 1600×1000 的子视口），记视图的信号、编辑器前后的边表（按身份）、
## 独立选择器（按画出来的折线量屏幕距离、点优先、压着不止一条不删、Shift 只认同种类同方向）此刻会怎样。
## 有窗口且给了 --shots：六个情形各截原边序与倒排、点击前（叠上候选线与点击点）与点击后四张。
## 退出 0 = 每次点击都投递进了视图、独立选择器在原边序与倒排下结果相同，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_598/mod598_survey.gd")
const W := preload("res://core/run/mod_598/mod598_walk.gd")
const PICK := preload("res://core/run/mod_598/mod598_pick.gd")
const SCENE := "res://ui/map_editor/map_editor.tscn"
const SEED := 20265980
const WAIT := 4
const COLORS := [Color(1.0, 0.25, 0.2), Color(0.2, 0.6, 1.0), Color(0.2, 0.85, 0.3), Color(1.0, 0.8, 0.1)]

static var all_ok := true

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _shots := ""
var _lines: PackedStringArray = []
var _real := false
var _begun := false
var _ed = null
var _w = null
var _port: Viewport = null
var _ov: Control = null
var _ov_p := Vector2.ZERO
var _jobs: Array = []
var _job: Dictionary = {}
var _phase := ""
var _frames := 0
var _shot_rows: Array = []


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
	_lines.append("# MOD-598 编辑器按可见道路形状选边与重叠保护")
	_lines.append("")
	_lines.append("独立选择器（本卡自己写）：点击点离某个点不超过节点命中半径（屏幕 %.0f）就是点；否则量到每条边**画出来的折线**（同一环上的圆弧、画进岔路口的经路口中心的折线、传送的直线）的屏幕距离，选边半径（屏幕 %.0f）内只有一条 = 唯一道路，才模拟删除；不止一条 = 多条道路，不删。" % [PICK.node_r + 2.0, PICK.edge_pick])
	_lines.append("Shift 连拆：只认与当前模式同种类（普通 / 传送）、同方向（单行只认从选中点出发的那条）的边，一条就拆，没有就连，不止一条不动。道路按「两头 + 种类 + 方向 + 代价」加同名第几条认，不用边表下标。")
	_lines.append("现有做法：视图先点、再按边序取第一条**两头直线**压着的边发信号；编辑器右键边就删信号里那条，Shift 拆两点之间按边序先找到的那条（不分种类、方向）。")


func _begin() -> void:
	if _real:
		root.size = Vector2i(1600, 1000)
		_port = root
	else:
		var vp := SubViewport.new()
		vp.size = Vector2i(1600, 1000)
		root.add_child(vp)
		_port = vp
	_ed = load(SCENE).instantiate()
	_port.add_child(_ed)
	W.settle(_ed)
	W.settle(_ed)
	_w = W.new(_ed, _port)
	var r := S.run_all(_w)
	_table(r)
	if _real and _shots != "":
		_plan_shots(r.info)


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
		_phase = "pre"
		_frames = 0
		return false
	if _frames < WAIT:
		return false
	if _phase == "pre":
		_capture(_job, "1_before")
		_ov.visible = false
		var row: Dictionary = _w.click(_job.name, "截图", _job.p, MOUSE_BUTTON_RIGHT)
		_shot_rows.append([_job, row])
		_phase = "post"
		_frames = 0
		return false
	_capture(_job, "2_after")
	_job = {}
	if _jobs.is_empty():
		_shot_table()
		_end()
	return false


#region 截图
func _plan_shots(info: Dictionary) -> void:
	var base := S.build(S.SEED)
	_w.load_graph(S.copy(base))
	var mids := {}
	for ab in S.NAMED:
		mids[ab] = S.point_on(_w, ab[0], ab[1])
		if PICK.select(_w.view, _w.graph(), mids[ab]).what == "点":
			mids[ab] = S.point_on(_w, ab[0], ab[1], 0.25)
	var plans: Array = []
	for ab in S.NAMED:
		plans.append({"stem": "named_%d_%d" % [ab[0], ab[1]], "g": base, "p": mids[ab], "zoom": 1.0, "name": "截图：%s" % PICK.label(S.edge_of(base, ab[0], ab[1]))})
	if info.has("oneway"):
		var a: int = info.oneway[0]
		var b: int = info.oneway[1]
		var one := S.copy(base)
		var e1 := S.edge_of(one, a, b)
		e1.from_id = a
		e1.to_id = b
		e1.directed = true
		one.connect_nodes(b, a, e1.kind, e1.action_cost).directed = true
		_w.load_graph(S.copy(one))
		plans.append({"stem": "oneway_%d_%d" % [a, b], "g": one, "p": S.point_on(_w, a, b), "zoom": 1.0, "name": "截图：反向单行 %d ⇢ %d / %d ⇢ %d" % [a, b, b, a]})
	if info.has("parallel"):
		var c: int = info.parallel[0]
		var d: int = info.parallel[1]
		var par := S.copy(base)
		par.connect_nodes(c, d, MapEdge.PORTAL, 3)
		_w.load_graph(S.copy(par))
		plans.append({"stem": "parallel_%d_%d" % [c, d], "g": par, "p": S.point_on(_w, c, d), "zoom": 1.0, "name": "截图：平行传送 %d — %d" % [c, d]})
	var x: Dictionary = info.get("crossing", {})
	if not x.is_empty():
		var cr := S.copy(base)
		var lay = _w.view.get("_layout")
		cr.connect_nodes(int(x.c), int(x.d), lay.edge_kind(cr, int(x.c), int(x.d)))
		plans.append({"stem": "cross_%d_%d" % [int(x.c), int(x.d)], "g": cr, "p": x.at, "zoom": 1.0, "name": "截图：交叉 %d — %d × %d — %d" % [int(x.c), int(x.d), int(x.a), int(x.b)]})
	for pl in plans:
		for rev in [false, true]:
			var j: Dictionary = pl.duplicate()
			j["rev"] = rev
			_jobs.append(j)
	_ov = Control.new()
	_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ov.draw.connect(_draw_ov)
	_port.add_child(_ov)


func _setup(job: Dictionary) -> void:
	var c := S.copy(job.g)
	if bool(job.rev):
		S.reverse_order(c)
	_w.load_graph(c)
	_w.aim(job.p, float(job.zoom))
	_ov_p = job.p
	var r: Rect2 = _w.view.get_global_rect()
	_ov.position = r.position
	_ov.size = r.size
	_ov.visible = true
	_ov.queue_redraw()


## 叠层：选边半径内的候选线按距离依次上色（红、蓝、绿、黄），点击点画十字
func _draw_ov() -> void:
	if _w == null:
		return
	var g: MapGraph = _w.graph()
	var pos: Dictionary = _w.view.positions()
	var sel := PICK.select(_w.view, g, _ov_p)
	var k := 0
	for cand in sel.cands:
		var e := PICK.find(g, String(cand[1]))
		if e == null:
			continue
		var pts := PICK.drawn(_w.view, g, e, pos)
		var sp := PackedVector2Array()
		for q in pts:
			sp.append(_w.view.to_screen(q))
		_ov.draw_polyline(sp, Color(COLORS[k % COLORS.size()], 0.75), 5.0 - 1.5 * float(k), true)
		k += 1
	var c: Vector2 = _w.view.to_screen(_ov_p)
	_ov.draw_line(c - Vector2(12, 0), c + Vector2(12, 0), Color.WHITE, 2.0)
	_ov.draw_line(c - Vector2(0, 12), c + Vector2(0, 12), Color.WHITE, 2.0)
	_ov.draw_arc(c, PICK.edge_pick, 0.0, TAU, 24, Color.WHITE, 1.0)


func _capture(job: Dictionary, tag: String) -> void:
	var img := root.get_texture().get_image()
	var r: Rect2 = _w.view.get_global_rect()
	var c := Vector2(_w.view.to_screen(job.p)) + r.position
	var half := Vector2(360, 240)
	var box := Rect2i(Vector2i((c - half).clamp(r.position, r.end - half * 2.0)), Vector2i(half * 2.0))
	img = img.get_region(box)
	img.resize(960, int(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.save_jpg(_shots.path_join("%s_%s_%s.jpg" % [job.stem, "rev" if bool(job.rev) else "orig", tag]), 0.85)


func _shot_table() -> void:
	_lines.append("")
	_lines.append("## 截图（真实窗口；`1_before` 叠层：选边半径内的画出来的线按距离红、蓝、绿、黄，白十字 = 点击点；`2_after` = 右键之后）")
	_lines.append("")
	_lines.append("| 截图 | 边序 | 信号（费用） | 编辑器实删 | 独立选择器 | 对照 |")
	_lines.append("|---|---|---|---|---|---|")
	for pr in _shot_rows:
		var job: Dictionary = pr[0]
		var row: Dictionary = pr[1]
		_lines.append("| %s_%s | %s | %s | %s | %s | %s |" % [job.stem, "rev" if bool(job.rev) else "orig", "倒排" if bool(job.rev) else "原", _sig(row),
			W._list(row.removed), _pick(row), row.verdict])
		if not bool(row.delivered):
			all_ok = false
#endregion


#region 表
func _sig(row: Dictionary) -> String:
	if String(row.signal) == "edge_pressed":
		return "edge_pressed %s（%d）" % [row.signal_arg, int(row.signal_cost)]
	return "%s %s" % [row.signal, row.signal_arg]


func _pick(row: Dictionary) -> String:
	var cs: PackedStringArray = []
	for c in row.cands:
		cs.append("%s（%.1f）" % [c[1], float(c[0])])
	var head := String(row.pick)
	var sim: Dictionary = row.sim
	if bool(sim.get("done", false)):
		head = "唯一道路 → 删 %s（费用 %d）" % [sim.id, int(sim.cost)]
	elif String(row.pick) == "点":
		head = "点 %d" % int((row.nodes as Array)[0][1])
	if not (row.shift_plan as Dictionary).is_empty():
		var sp: Dictionary = row.shift_plan
		head = "Shift %s模式：%s %s" % [sp.kind, sp.act, ", ".join(PackedStringArray(sp.ids))]
	return head + ("<br>候选：" + "<br>".join(cs) if not cs.is_empty() else "")


func _table(r: Dictionary) -> void:
	var info: Dictionary = r.info
	_lines.append("")
	_lines.append("自由模式原配置种子 %d（照生成器重试法 build），%d 条边。投递：%s。" % [int(info.seed), int(info.edges), "窗口本身（push_input）" if _real else "1600×1000 子视口（push_input，无头）"])
	_lines.append("")
	_lines.append("| 情形 | 来源 | 键 | 缩放 | 投递 | 信号（费用） | 编辑器实删 / 实加 | 独立选择器 | 对照 |")
	_lines.append("|---|---|---|---:|---|---|---|---|---|")
	var by_case := {}
	for row in r.rows:
		var key := "右" if int(row.button) == MOUSE_BUTTON_RIGHT else ("Shift+左" if bool(row.shift) else "左")
		var mode := "（传送模式）" if bool(row.portal_mode) else ""
		_lines.append("| %s | %s | %s%s | %.1f | %s | %s | %s / %s | %s | %s |" % [row.case, row.source, key, mode, float(row.zoom),
			"进了视图" if bool(row.delivered) else "**没进视图**", _sig(row), W._list(row.removed), W._list(row.added), _pick(row), row.verdict])
		if not bool(row.delivered):
			all_ok = false
		by_case[String(row.case)] = row
	# 原边序与倒排：独立选择器必须一样；现有做法记下变没变
	_lines.append("")
	_lines.append("## 只换边序的对照（倒排边表后同一点同一键）")
	_lines.append("")
	_lines.append("| 情形 | 现有：原 → 倒排（实删） | 现有变了 | 独立选择器：原 → 倒排 | 独立选择器变了 |")
	_lines.append("|---|---|---|---|---|")
	for c in by_case:
		if String(c).ends_with("，边序倒排"):
			continue
		var rc := String(c) + "，边序倒排"
		if not by_case.has(rc):
			continue
		var a: Dictionary = by_case[c]
		var b: Dictionary = by_case[rc]
		var pa := _pick(a).split("<br>")[0]
		var pb := _pick(b).split("<br>")[0]
		var cur_changed: bool = a.removed != b.removed
		var pick_changed := pa != pb
		if pick_changed:
			all_ok = false
		_lines.append("| %s | %s → %s | %s | %s → %s | %s |" % [c, W._list(a.removed), W._list(b.removed), "**变了**" if cur_changed else "没变", pa, pb, "**变了**" if pick_changed else "没变"])
	# 载入（校验）前后的边序
	_lines.append("")
	_lines.append("## 载入编辑器（校验）前后的边序")
	_lines.append("")
	_lines.append("| 情形 | 交进去与载入后边序一样 | 挪了位置的道路（交进去第几 → 载入后第几，从 1 数） |")
	_lines.append("|---|---|---|")
	for c in by_case:
		var row: Dictionary = by_case[c]
		if not row.has("load_order"):
			continue
		var lo: Dictionary = row.load_order
		var h: Array = lo.handed
		var l: Array = lo.loaded
		var moved: PackedStringArray = []
		var nudged := 0
		for i in h.size():
			var j := l.find(h[i])
			if absi(j - i) > 1:
				moved.append("%s（%d → %d）" % [h[i], i + 1, j + 1])
			elif j != i:
				nudged += 1
		if nudged > 0:
			moved.append("其余 %d 条各挪一位" % nudged)
		_lines.append("| %s | %s | %s |" % [c, "一样" if h == l else "**不一样**", "—" if moved.is_empty() else "<br>".join(moved)])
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
	out.sort()
	return out

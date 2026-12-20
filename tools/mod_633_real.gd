## MOD-633 真实窗口那一列：真开窗口（xvfb 下），鼠标、焦点、抢指针都由 tools/mod_633_real.py 经 X 服务器发，
## 不走 push_input。本进程只摆图、按指令换情形 / 重开 / 藏显，并逐帧记视图收到的事件、输入单例的掩码、焦点、
## 点边信号、道路前后差与副本吞掉几下。只动编辑器手上的内存副本，不写预设与存档。
##     xvfb-run -s "-screen 0 2000x1300x24" python3 tools/mod_633_real.py <临时目录> [--copy]
## 指令与结果都走临时目录里的文件（cmd / ack / geom.json / rows.json）。
extends CliTool

var _dir := ""
var _copy := false
var _ed: Node = null
var _view = null
var _base: MapGraph
var _tg := {}
var _cmd_n := 0
var _case := ""
var _target := ""
var _phase := "取消"
var _want := "删"
var _events: Array = []
var _got: Array = []
var _ids := {}
var _before: Array = []
var _mask := -1
var _focus := true
var _swallowed := 0
var _rows: Array = []
var _frame := 0
var _ready_done := false
var _reopen_keep: MapGraph = null


func run() -> void:
	var a := split_args(OS.get_cmdline_user_args())
	_dir = String(a.opts.get("dir", ""))
	_copy = a.opts.has("copy")
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	root.focus_exited.connect(func() -> void: _focus = false; _events.append("窗口失焦"))
	root.focus_entered.connect(func() -> void: _focus = true; _events.append("窗口回焦"))
	_open()


func _open() -> void:
	_ed = load("res://ui/map_editor/map_editor.tscn").instantiate()
	root.add_child(_ed)


func _bind() -> void:
	if _copy:
		Mod633View.install(_ed)
	_view = _ed.get("_view")
	_view.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null:
			_events.append("%s%s（掩码 %d）" % [Mod633Walk.btn(mb.button_index), "↓" if mb.pressed else "↑", int(mb.button_mask)]))
	_view.node_pressed.connect(func(id: int, b: int, s: bool) -> void: _got.append("点 %d（%s%s）" % [id, Mod633Walk.btn(b), "·Shift" if s else ""]))
	_view.edge_pressed.connect(func(e: MapEdge, b: int) -> void: _got.append("边 %s（%s）" % [String(_ids.get(e, "—")), Mod633Walk.btn(b)]))
	_view.animate_moves = false
	_swallowed = _latch_count()


func _latch_count() -> int:
	return int(_view.get("latch").get("swallowed")) if _copy else 0


func _load(key: String, g: MapGraph = null) -> void:
	_ed.call("_set_graph", Mod633Survey.copy(_base) if g == null else g)
	_ed.call("select", -1)
	_view.call("cancel_left")
	_view.zoom = 1.2
	_view.pan = ((_view.size as Vector2) / 2.0).floor() - (_tg[key] as Vector2) * 1.2
	_ids = Mod633Walk.ids(_ed.call("graph"))
	_before = Mod633Walk.order(_ed.call("graph"))


func _geom() -> void:
	_base = Mod633Survey.base_graph()
	_ed.call("_set_graph", Mod633Survey.copy(_base))
	var pt := Mod633Survey.with_portal(_view, _ed.call("graph"))
	_base = Mod633Survey.copy(_ed.call("graph"))
	_tg = Mod633Survey.targets(_view, _ed.call("graph"), pt)
	var win := Vector2(DisplayServer.window_get_position())
	var r: Rect2 = _view.get_global_rect()
	var c := r.position + ((_view.size as Vector2) / 2.0).floor() + win
	var half: Vector2 = ((_tg.b as Vector2) - _tg.a) / 2.0 * 1.2
	var out := {"c": [c.x, c.y], "a": [c.x - half.x, c.y - half.y], "b": [c.x + half.x, c.y + half.y],
		"win": [win.x, win.y, 1600, 1000], "view": [r.position.x + win.x, r.position.y + win.y, r.size.x, r.size.y]}
	store_text(_dir + "/geom.json", JSON.stringify(out))


func tick(_delta: float) -> bool:
	_frame += 1
	if not _ready_done:
		if _frame == 10:
			_bind()     # 先换视图、接线，过几帧排好版再量位置
		if _frame < 20:
			return false
		_ready_done = true
		if _reopen_keep == null:
			_geom()
		else:
			_load(_target, _reopen_keep)     # 重开：载回关之前那张图，同一处摆正
			_reopen_keep = null
			store_text(_dir + "/ack", str(_cmd_n))
		return false
	_record()
	_poll()
	return false


func _record() -> void:
	var m := Input.get_mouse_button_mask() as int
	if m != _mask:
		_mask = m
		_events.append("输入掩码 %d" % m)
	if not _ready_done:
		return
	var g: MapGraph = _ed.call("graph")
	var after := Mod633Walk.order(g)
	var d := Mod633Walk.diff(_before, after)
	_before = after
	_ids = Mod633Walk.ids(g)
	var sw := _latch_count() - _swallowed
	_swallowed = _latch_count()
	if _events.is_empty() and _got.is_empty() and d.removed.is_empty() and d.added.is_empty() and sw == 0:
		return
	if _case != "":
		_rows.append({"case": _case, "phase": _phase, "want": _want, "frame": _frame, "events": _events.duplicate(), "signals": _got.duplicate(),
			"removed": d.removed, "added": d.added, "swallow": "吞 %d 下" % sw if sw > 0 else "", "focused": _focus,
			"held": _view.get("latch").get("held") if _copy else null, "left_down": bool(_view.get("_left_down"))})
	_events.clear()
	_got.clear()


func _poll() -> void:
	var p := _dir + "/cmd"
	if not FileAccess.file_exists(p):
		return
	var parts := FileAccess.get_file_as_string(p).strip_edges().split(" ")
	if parts.size() < 2 or int(parts[0]) <= _cmd_n:
		return
	_cmd_n = int(parts[0])
	match parts[1]:
		"case":
			_case = parts[2].replace("_", " ")
			_target = parts[3]
			_want = parts[4]
			_phase = "取消"
			_load(_target)
		"follow":
			_phase = "后续"
		"hide", "show":
			(_ed as CanvasItem).visible = parts[1] == "show"
		"reopen":
			_reopen_keep = Mod633Survey.copy(_ed.call("graph"))
			root.remove_child(_ed)     # 关掉：先离树，再另开
			_ed.queue_free()
			_open()
			_ready_done = false     # 等新编辑器排好版再接线，接好才回 ack
			_frame = 0
			return
		"end":
			store_text(_dir + "/rows.json", JSON.stringify(_rows))
			store_text(_dir + "/ack", str(_cmd_n))
			finish(0)
			return
	store_text(_dir + "/ack", str(_cmd_n))


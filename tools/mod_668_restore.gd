extends SceneTree

# 668：拖拽中取消/隐藏/移除时物品原样放回的独立采集器
const Model := preload("res://core/run/mod_668/restore_check.gd")
const RELEASE := Vector2(800, 320)
const KINDS: Array[String] = ["single", "group", "ground"]
const CASES: Array[String] = ["cancel", "hide_drag", "hide_ancestor", "remove", "hide_remove", "show", "empty"]
const RISKS: Array[String] = ["auto", "stash", "loss"]
const NONE: Array[String] = []
const LOSS: Array[String] = ["missing_uid"]

var _calibration: Dictionary = {}
var _input_map := Transform2D.IDENTITY
var _elapsed := 0.0
var _db: ItemDatabase
var _parent: Node2D
var _board: GridInventory
var _stash: ItemStash
var _ground: GroundLayer
var _view: InventoryView
var _drag: DragLayer
var _uid: int = -1
var _ev: Array = []
var _ends: Array = []
var _cb: Array = []
var _bad: bool = false
var _first: Dictionary = {}

func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > 180.0:
		printerr("MOD-668 watchdog_timeout")
		quit(1)
	return false

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	_db = TestSupport.load_content().items
	var old_focus: ItemInstance = InventoryView.focused
	var rounds: Array = []
	var calib: Array = []
	for r: int in 2:
		ItemInstance.reset_uid_counter()
		var ok: bool = await _calibrate()
		calib.append({"round": r, "ok": ok, "data": _calibration})
		if not ok:
			_note(r, "calibrate", "calibrate", ["calibrate_failed"], NONE)
		var rows: Array = []
		for k: String in KINDS:
			for c: String in CASES:
				rows.append(await _row(r, k, c))
		for rk: String in RISKS:
			rows.append(await _risk(r, rk))
		rounds.append(rows)
	InventoryView.set_focused(old_focus, self)
	var same: bool = JSON.stringify(rounds[0]) == JSON.stringify(rounds[1])
	if not same:
		_note(-1, "rounds", "compare", ["nondeterministic"], NONE)
	var out: Dictionary = {"rows": rounds, "calibration": calib, "first_diff": _first, "deterministic_equal": same, "unexpected": _bad}
	print(JSON.stringify(out))
	quit(1 if _bad else 0)

# 搭建：父节点 → 地面 → 背包视图 → 拖拽层
func _setup(kind: String, sz: Vector2i) -> Array[int]:
	_parent = Node2D.new()
	root.add_child(_parent)
	_board = GridInventory.new(sz, 1, false)
	_stash = ItemStash.new(2, 0)
	_ground = GroundLayer.new()
	_ground.fills_screen = true
	_ground.stash = _stash
	_ground.size = root.get_visible_rect().size
	_view = InventoryView.new()
	_view.inventory = _board
	_view.size = Vector2(_board.size) * InventoryView.CELL
	_view.auto_tooltip = false
	_drag = DragLayer.new()
	_parent.add_child(_ground)
	_parent.add_child(_view)
	_parent.add_child(_drag)
	_drag.register_view(_view)
	_drag.register_view(_ground)
	_drag.stash = _stash
	var uids: Array[int] = []
	if kind == "ground":
		for x: float in [0.45, 0.65, 0.85]:
			var g: ItemInstance = _knife()
			_stash.insert(g, -1, Vector2(x, 0.5))
			_stash.landing_from[g.uid] = false
			_stash.tilts[g.uid] = 0.15
			uids.append(g.uid)
		_ground._scan()
		return uids
	var a: ItemInstance = _knife()
	_board.place(a, Vector2i.ZERO, 1)
	uids.append(a.uid)
	if kind == "group":
		var b: ItemInstance = _knife()
		_board.place(b, Vector2i(2, 0), 1)
		uids.append(b.uid)
		_view.set_selection(uids)
	return uids

func _knife() -> ItemInstance:
	return ItemInstance.create(_db.get_def(&"knife"))

# 信号挂接：先断开再按需连接，日志清零
func _hook(on: bool) -> void:
	var pairs: Array = [[_board.changed, _on_board], [_stash.changed, _on_stash], [_drag.drag_started, _on_start], [_drag.drag_finished, _on_end]]
	for p: Array in pairs:
		var sg: Signal = p[0]
		var cb: Callable = p[1]
		if sg.is_connected(cb):
			sg.disconnect(cb)
		if on:
			sg.connect(cb)
	_ev = []
	_ends = []
	_cb = []

func _on_board() -> void:
	_ev.append("board")

func _on_stash() -> void:
	_ev.append("stash")

func _on_start(uid: int) -> void:
	_ev.append(["start", uid])

func _on_end(uid: int, dropped: bool) -> void:
	_ev.append(["end", uid, dropped])
	_ends.append([uid, dropped])
	_cb.append(_snap())

# 原始值快照（无对象引用）
func _group_ids() -> Array[int]:
	var ids: Array[int] = []
	for it: ItemInstance in _drag.group_items():
		ids.append(it.uid)
	ids.sort()
	return ids

func _snap() -> Dictionary:
	var b: Array = []
	for it: ItemInstance in _board.items():
		b.append([it.uid, it.origin.x, it.origin.y, it.rotation])
	b.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) < int(y[0]))
	var g: Array = []
	for it: ItemInstance in _stash.items():
		var sp: Vector2 = _stash.spot_of(it.uid)
		g.append([it.uid, sp.x, sp.y, _stash.tilt_of(it.uid)])
	var sel: Array = []
	for u: Variant in _view.selected_uids():
		sel.append(int(u))
	sel.sort()
	var grp: Array = _drag._group
	var mot: Array = _drag._motion
	var clean: bool = not _drag.is_dragging() and _drag._source == null and grp.is_empty() \
		and mot.is_empty() and not _drag.is_processing_input() and not UiCursor.holding \
		and not _view._preview_on and _view._held == null and _drag._inst == null
	return {"uid": _uid, "held": _drag.is_dragging(), "cursor": UiCursor.holding, "preview": _view._preview_on,
		"input": _drag.is_processing_input(), "motion": _drag._motion.size(), "held_uid": _drag._inst.uid if _drag._inst != null else -1,
		"group": _group_ids(), "clean": clean,
		"board": b, "ground": g, "selected": sel, "ends": _ends.duplicate(true),
		"fall": _ground.is_landing(_uid), "events": _ev.duplicate(true)}

func _rec(row: Dictionary, stage: String) -> Dictionary:
	var s: Dictionary = _snap()
	(row["snaps"] as Dictionary)[stage] = s
	return s

func _src(kind: String) -> Vector2:
	if kind == "ground":
		return _ground.item_rect(_uid).get_center()
	return _view.global_position + Vector2.ONE * InventoryView.CELL * 0.5

# 真实输入抓取：按下 → 下一帧 → 移到背包上方预览
func _grab(src: Vector2) -> void:
	await _frames()
	_motion(src, false)
	_btn(src, MOUSE_BUTTON_LEFT, true)
	await process_frame
	_motion(_view.global_position + _view.size * 0.5, true)
	await _frames()

# 抓取校验：uid、组数量、光标、无提前结束
func _grabbed(kind: String) -> Array[String]:
	var d: Array[String] = []
	var starts: Array = _ev.filter(func(e: Variant) -> bool: return e is Array and (e as Array)[0] == "start")
	if starts.size() != 1 or int((starts[0] as Array)[1]) != _uid:
		d.append("grab_uid")
	var n: int = _drag.group_items().size()
	if (kind == "group" and n != 2) or (kind != "group" and n > 1):
		d.append("group_count")
	if not _drag.is_dragging():
		d.append("not_dragging")
	if _drag._inst == null or _drag._inst.uid != _uid:
		d.append("held_uid")
	if not _view._preview_on or not _drag.is_processing_input():
		d.append("preview_input")
	if not UiCursor.holding:
		d.append("cursor")
	if not _ends.is_empty():
		d.append("premature_end")
	return d

func _cbcheck(before: Dictionary, route: String) -> Array[String]:
	if _cb.is_empty():
		var d: Array[String] = ["no_callback"]
		return d
	var diffs := Model.check(before, _cb[0], route)
	# 归还的容器变更必须发生在抓取开始之后、失败结束之前。
	var events: Array = _cb[0]["events"]
	var start := events.find(["start", _uid])
	if route != "loss":
		var dest := "stash" if route == "stash" or _uid_in_ground(before) else "board"
		if start < 0 or events.rfind(dest) <= start:
			diffs.append("restore_order")
	return diffs

func _uid_in_ground(before: Dictionary) -> bool:
	for item: Array in before["ground"]:
		if item[0] == _uid:
			return true
	return false

func _trigger(c: String) -> void:
	match c:
		"cancel":
			_drag.cancel()
		"hide_drag", "empty":
			_drag.hide()
		"hide_ancestor":
			_parent.hide()
		"remove":
			_parent.remove_child(_drag)
		"hide_remove":
			_drag.hide()
			_parent.remove_child(_drag)
		"show":
			_drag.show()

func _chk(r: int, row: Dictionary, stage: String, diffs: Array[String], want: Array[String]) -> void:
	(row["checks"] as Dictionary)[stage] = diffs
	if diffs != want:
		row["ok"] = false
		_note(r, str(row["label"]), stage, diffs, want)

func _note(r: int, label: String, stage: String, diffs: Array[String], want: Array[String]) -> void:
	_bad = true
	if _first.is_empty():
		_first = {"round": r, "label": label, "stage": stage, "diffs": diffs, "want": want}

func _row(r: int, kind: String, c: String) -> Dictionary:
	var uids: Array[int] = _setup(kind, Vector2i(5, 5))
	_uid = uids[1] if kind == "ground" else uids[0]
	var row: Dictionary = {"label": "%s/%s" % [kind, c], "ok": true, "checks": {}, "snaps": {}}
	var route: String = "empty" if c == "empty" else ("show" if c == "show" else "restore")
	var after: String = "empty" if c == "empty" else "restore"
	_hook(true)
	await _frames()
	var before: Dictionary = _rec(row, "before")
	if kind == "ground" and (_stash.index_of(_uid) != 1 or not is_equal_approx(_stash.tilt_of(_uid), 0.15)):
		_chk(r, row, "setup", ["ground_pose"], NONE)
	if c != "empty":
		await _grab(_src(kind))
		_chk(r, row, "grab", _grabbed(kind), NONE)
	_rec(row, "pre")
	if kind == "group" and (before["selected"] != uids or (c != "empty" and _group_ids() != uids)):
		_chk(r, row, "members", ["selection"], NONE)
	if kind == "ground" and (_stash.index_of(_uid) != (-1 if c != "empty" else 1) or before["ground"].size() != 3):
		_chk(r, row, "source", ["ground_index"], NONE)
	_trigger(c)
	_chk(r, row, "immediate", Model.check(before, _rec(row, "immediate"), route), NONE)
	await process_frame
	_chk(r, row, "next", Model.check(before, _rec(row, "next"), route), NONE)
	if c == "show":
		# 可见时 show 不应结束拖拽；随后手动取消
		_drag.cancel()
		_chk(r, row, "show_cancel", Model.check(before, _rec(row, "show_cancel"), "restore"), NONE)
		await process_frame
	if route != "empty":
		_chk(r, row, "callback", _cbcheck(before, "restore"), NONE)
	# 空手松开左键，不得产生投放
	_btn(RELEASE, MOUSE_BUTTON_LEFT, false)
	await process_frame
	_chk(r, row, "release", Model.check(before, _rec(row, "release"), after), NONE)
	if _drag.get_parent() == null:
		_parent.add_child(_drag)
	_parent.show()
	_drag.show()
	await _frames()
	_chk(r, row, "reopen", Model.check(before, _rec(row, "reopen"), after), NONE)
	row["callbacks"] = _cb.duplicate(true)
	row["events"] = _ev.duplicate(true)
	# 重新抓取：日志重置，验证后取消
	_hook(false)
	_hook(true)
	var again: Dictionary = _rec(row, "regrab_before")
	await _grab(_src(kind))
	_chk(r, row, "regrab", _grabbed(kind), NONE)
	_drag.cancel()
	_chk(r, row, "regrab_cancel", Model.check(again, _rec(row, "regrab_cancel"), "restore"), NONE)
	_chk(r, row, "regrab_callback", _cbcheck(again, "restore"), NONE)
	_btn(RELEASE, MOUSE_BUTTON_LEFT, false)
	await process_frame
	_chk(r, row, "regrab_next", Model.check(again, _rec(row, "regrab_next"), "restore"), NONE)
	row["regrab_callbacks"] = _cb.duplicate(true)
	row["regrab_events"] = _ev.duplicate(true)
	_teardown()
	return row

# 风险行：抓取后原位被占，取消时走降级路线
func _risk(r: int, route: String) -> Dictionary:
	var uids: Array[int] = _setup("single", Vector2i(5, 5) if route == "auto" else Vector2i(2, 1))
	_uid = uids[0]
	if route == "loss":
		_drag.stash = null
	var row: Dictionary = {"label": "risk/" + route, "ok": true, "checks": {}, "snaps": {}}
	var want: Array[String] = LOSS if route == "loss" else NONE
	_hook(true)
	await _frames()
	var before: Dictionary = _rec(row, "before").duplicate(true)
	await _grab(_src("single"))
	_chk(r, row, "grab", _grabbed("single"), NONE)
	var blk: ItemInstance = _knife()
	if not _board.place(blk, Vector2i.ZERO, 1):
		_chk(r, row, "blocker", ["place_failed"], NONE)
	(before["board"] as Array).append([blk.uid, blk.origin.x, blk.origin.y, blk.rotation])
	_rec(row, "pre")
	var msg: String = "无法放回原位，改为自动装填"
	if route == "stash":
		msg += "（随后进地上）"
	elif route == "loss":
		msg += " + 放不回源容器，物品已丢失"
	row["expected_log"] = msg
	printerr("EXPECTED[%s] uid=%d: %s" % [route, _uid, msg])
	_drag.cancel()
	_chk(r, row, "callback", _cbcheck(before, route), want)
	_chk(r, row, "immediate", Model.check(before, _rec(row, "immediate"), route), want)
	await process_frame
	_chk(r, row, "next", Model.check(before, _rec(row, "next"), route), want)
	_btn(RELEASE, MOUSE_BUTTON_LEFT, false)
	await process_frame
	_chk(r, row, "release", Model.check(before, _rec(row, "release"), route), want)
	row["callbacks"] = _cb.duplicate(true)
	row["events"] = _ev.duplicate(true)
	_teardown()
	return row

# 清理：断开信号，释放全部节点与非引用计数对象
func _teardown() -> void:
	_hook(false)
	if _drag.get_parent() == null:
		_parent.add_child(_drag)
	_parent.free()
	_parent = null
	_ground = null
	_view = null
	_drag = null
	_board = null
	_stash = null
	_ev = []
	_ends = []
	_cb = []


func _frames() -> void:
	await process_frame
	await process_frame

func _send(e: InputEventMouse, point: Vector2) -> void:
	e.position = _input_map * point
	e.global_position = e.position
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _motion(point: Vector2, held: bool = true) -> void:
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_send(move, point)

func _btn(point: Vector2, button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	if button == MOUSE_BUTTON_RIGHT:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT | (MOUSE_BUTTON_MASK_RIGHT if down else 0)
	else:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	_send(e, point)

# 用空视口测量输入变换，再用独立的棋盘内坐标复核。
func _calibrate() -> bool:
	# 两轮均以原始窗口坐标测量，避免叠加上轮逆变换。
	_input_map = Transform2D.IDENTITY
	await _frames()
	var points: Array[Vector2] = []
	for p: Vector2 in [Vector2(4,4), Vector2(20,4), Vector2(4,20)]:
		_motion(p, false)
		points.append(root.get_mouse_position())
	var x := (points[1] - points[0]) / 16.0
	var y := (points[2] - points[0]) / 16.0
	var basis := Transform2D(x, y, points[0] - 4.0 * (x + y))
	_calibration = {"window": str(root.size), "viewport": str(root.get_visible_rect()), "input_to_view": str(basis)}
	if is_zero_approx(basis.determinant()):
		return false
	_input_map = basis.affine_inverse()
	var check: Vector2 = RELEASE
	_motion(check, false)
	await _frames()
	_calibration["expected"] = str(check)
	_calibration["observed"] = str(root.get_mouse_position())
	return check.distance_to(root.get_mouse_position()) <= 1.0

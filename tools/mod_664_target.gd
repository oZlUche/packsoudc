extends SceneTree
# 664：整包键（Ctrl）在真实输入路径与直接调用两种模式下的点击/悬浮对照模型

const Model = preload("res://core/run/mod_664/bag_target.gd")
const Fixture = preload("res://tests/ui/test_ctrl_whole_bag_274.gd")

var _t: float = 0.0
var _done: bool = false
var _m: Model
var _view: InventoryView
var _tip: HoverTip
var _push: bool = false
var _sigs: Array = []
var _rows: Array = []
var _fail: String = ""
var _ctx: String = ""
var _tag: String = ""
var _prev_focus: ItemInstance

func _initialize() -> void:
	call_deferred("_main")

func _process(delta: float) -> bool:
	_t += delta
	if _t > 20.0 and not _done:
		_finish({"ok": false, "error": "timeout"})
	return false

# 空 UID 统一成 -1
func _u(v: Variant) -> int:
	if v == null or int(v) == GridInventory.EMPTY_UID:
		return -1
	return int(v)

func _expect(ok: bool, msg: String) -> void:
	if not ok and _fail == "":
		_fail = "%s/%s#%d: %s" % [_ctx, _tag, _rows.size() - 1, msg]

func _main() -> void:
	_m = Model.new()
	_prev_focus = InventoryView.focused
	var traces := {}
	var diffs := {}
	for mode: String in ["push", "direct"]:
		_push = mode == "push"
		var rounds: Array = []
		for r: int in 2:
			_ctx = "%s#%d" % [mode, r]
			_rows = []
			_round()
			_expect(_rows.size() == 86, "采集不完整")
			rounds.append(_rows)
		traces[mode] = rounds
		diffs[mode] = _diff(rounds[0], rounds[1])
	var cross := _diff(traces["push"][0], traces["direct"][0])
	var ok: bool = _fail == "" and cross == "" and diffs["push"] == "" and diffs["direct"] == ""
	_finish({"ok": ok, "first_error": _fail, "mode_diff": cross, "round_diff": diffs, "traces": traces})

func _diff(a: Array, b: Array) -> String:
	for i: int in maxi(a.size(), b.size()):
		var sa: String = JSON.stringify(a[i]) if i < a.size() else "<none>"
		var sb: String = JSON.stringify(b[i]) if i < b.size() else "<none>"
		if sa != sb:
			return "%d: %s != %s" % [i, sa, sb]
	return ""

func _finish(out: Dictionary) -> void:
	_done = true
	if Input.is_key_pressed(KEY_CTRL):
		_key(false)
	InventoryView.set_focused(_prev_focus, self)
	_free_nodes()
	print(JSON.stringify(out))
	quit(0 if out.get("ok", false) else 1)

func _free_nodes() -> void:
	if is_instance_valid(_tip):
		_tip.free()
	if is_instance_valid(_view):
		_view.free()

# 一轮：新棋盘（夹具重置 UID）、新视图、独立悬浮窗
func _round() -> void:
	var parts: Array = Fixture._board()
	var board: GridInventory = parts[0]
	var bag: ItemInstance = parts[1]
	var knife: ItemInstance = parts[2]
	_view = InventoryView.new()
	_view.inventory = board
	_view.size = Vector2(board.size) * InventoryView.CELL
	_view.auto_tooltip = false
	root.add_child(_view)
	_tip = HoverTip.new()
	root.add_child(_tip)
	_tip.watch(_view)
	_view.grab_requested.connect(func(_v: ContainerView, uid: int, _p: Vector2) -> void: _sigs.append(["grab", uid]))
	_view.item_context.connect(func(_v: ContainerView, uid: int) -> void: _sigs.append(["menu", uid]))
	_view.item_picked.connect(func(_v: InventoryView, uid: int) -> void: _sigs.append(["pick", uid]))
	_view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: _sigs.append(["double", uid]))
	var kcells: Array = []
	for c: Vector2i in knife.cells():
		kcells.append(knife.origin + c)
	var inner := Vector2i(-1, -1)
	var outer := Vector2i(-1, -1)
	for y: int in board.size.y:
		for x: int in board.size.x:
			var c := Vector2i(x, y)
			if c in kcells:
				continue
			if _u(board.bag_at(c)) == bag.uid and inner.x < 0:
				inner = c
			elif _u(board.bag_at(c)) < 0 and _u(_view.uid_at_cell(c, false)) < 0 and outer.x < 0:
				outer = c
	_tag = "scan"
	_expect(inner.x >= 0 and outer.x >= 0, "找不到包内空格/包外格")
	if inner.x < 0 or outer.x < 0:
		_free_nodes()
		return
	var kp: Array = ["knife", kcells[0], knife.uid, bag.uid]
	var ip: Array = ["inner", inner, -1, bag.uid]
	var op: Array = ["outer", outer, -1, -1]
	# 每格 × Ctrl × 勾选模式：单击、双击、右键各一对
	for p: Array in [kp, ip, op]:
		for ctrl: bool in [false, true]:
			for pick: bool in [false, true]:
				_reset(pick, false)
				_tag = "%s c%d p%d" % [p[0], int(ctrl), int(pick)]
				for spec: Array in [[MOUSE_BUTTON_LEFT, false], [MOUSE_BUTTON_LEFT, true], [MOUSE_BUTTON_RIGHT, false]]:
					for down: bool in [true, false]:
						var m: int = 0
						if down:
							m = MOUSE_BUTTON_MASK_LEFT if spec[0] == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
						_act(p, spec[0], down, ctrl, false, spec[1], m)
	# 框选：预设刀为已选，Shift 从包内空格起拖，移动，右键撤销，再松开两键
	_reset(false, true)
	_tag = "box"
	_view.set_selection([knife.uid])
	_expect(knife.uid in _sel(), "预选刀失败")
	_act(ip, MOUSE_BUTTON_LEFT, true, false, true, false, MOUSE_BUTTON_MASK_LEFT)
	var mv := _motion(_px(outer), MOUSE_BUTTON_MASK_LEFT, true)
	var distance: float = _px(inner).distance_to(mv.position)
	var mr: Dictionary = _send(mv, "move")
	mr["distance"] = distance
	mr["threshold"] = InventoryView.BOX_START_PX
	_expect(distance >= InventoryView.BOX_START_PX and mr.box_pending, "达到阈值后仍保留起点")
	_expect(mr.boxing == true, "拖动中应仍在框选")
	_act(op, MOUSE_BUTTON_RIGHT, true, false, true, false, MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)
	_act(op, MOUSE_BUTTON_RIGHT, false, false, true, false, MOUSE_BUTTON_MASK_LEFT)
	_act(op, MOUSE_BUTTON_LEFT, false, false, true, false, 0)
	_expect(knife.uid in _sel(), "撤销框选后预选被清掉")
	# 悬浮：静止按/放 Ctrl 不应改变悬浮窗，轻移后才换目标
	_reset(false, false)
	_tag = "hover"
	var pos: Vector2 = _px(kcells[0])
	var r0: Dictionary = _send(_motion(pos, 0, false), "move")
	_tipx(r0, _m.hit(knife.uid, bag.uid, false, false))
	_key(true)
	var s1: Dictionary = _row("still_down", null)
	_expect(s1.held and s1.key, "Ctrl 按下后 whole_bag_key 应为真")
	_expect(s1.tip == r0.tip and s1.tip_uid == r0.tip_uid, "静止按 Ctrl 悬浮窗变了")
	var r1: Dictionary = _send(_motion(pos + Vector2(1, 0), 0, false), "move")
	_tipx(r1, _m.hit(knife.uid, bag.uid, true, false))
	# 按住 Ctrl 但事件不带 Ctrl：以事件为准
	_act(kp, MOUSE_BUTTON_LEFT, true, false, false, false, MOUSE_BUTTON_MASK_LEFT)
	_act(kp, MOUSE_BUTTON_LEFT, false, false, false, false, 0)
	_key(false)
	var s2: Dictionary = _row("still_up", null)
	_expect(not s2.held and not s2.key, "Ctrl 松开后 whole_bag_key 应为假")
	_expect(s2.tip == r1.tip and s2.tip_uid == r1.tip_uid, "静止松 Ctrl 悬浮窗变了")
	var r2: Dictionary = _send(_motion(pos, 0, false), "move")
	_tipx(r2, _m.hit(knife.uid, bag.uid, false, false))
	# 没按住 Ctrl 但事件带 Ctrl
	_act(kp, MOUSE_BUTTON_LEFT, true, true, false, false, MOUSE_BUTTON_MASK_LEFT)
	_act(kp, MOUSE_BUTTON_LEFT, false, true, false, false, 0)
	_free_nodes()

func _tipx(r: Dictionary, want: int) -> void:
	_expect(r.tip and r.tip_uid == want, "悬浮窗 uid %d 期望 %d" % [r.tip_uid, want])

func _reset(pick: bool, box: bool) -> void:
	_tip.hide_tip()
	if Input.is_key_pressed(KEY_CTRL):
		_key(false)
	InventoryView.set_focused(null, self)
	_view.clear_selection()
	_view.select_mode = pick
	_view.box_select = box

func _key(down: bool) -> void:
	_sigs = []
	var k := InputEventKey.new()
	k.keycode = KEY_CTRL
	k.physical_keycode = KEY_CTRL
	k.pressed = down
	Input.parse_input_event(k)
	Input.flush_buffered_events()

func _px(c: Vector2i) -> Vector2:
	return _view.cell_origin_px(c) + Vector2.ONE * _view.cell_px * 0.5

func _motion(p: Vector2, mask: int, shift: bool) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.button_mask = mask
	e.shift_pressed = shift
	e.ctrl_pressed = Input.is_key_pressed(KEY_CTRL)
	return e

# 发一次鼠标按键并对照模型
func _act(p: Array, btn: MouseButton, down: bool, ctrl: bool, shift: bool, dbl: bool, mask: int) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = btn
	e.pressed = down
	e.ctrl_pressed = ctrl
	e.shift_pressed = shift
	e.double_click = dbl
	e.button_mask = mask
	e.position = _px(p[1])
	var right: bool = btn == MOUSE_BUTTON_RIGHT
	var f0: int = _focus()
	var b0: bool = _boxing()
	var pending: bool = _view._box_from.x >= 0.0
	var row: Dictionary = _send(e, "%s%s%s" % ["R" if right else "L", "dbl" if dbl else "", "down" if down else "up"])
	var r: Dictionary = _m.click(p[2], p[3], ctrl, _view.select_mode, right, dbl, down, _view.box_select, shift, pending)
	row["expected"] = r
	row["cell"] = p[0]
	var want: Array = [] if r.signal_name == "" else [[r.signal_name, r.uid]]
	_expect(row.sig == want, "信号 %s 期望 %s" % [row.sig, want])
	var wf: int = f0 if r.focus == -2 else r.focus
	_expect(row.focus == wf, "焦点 %d 期望 %d" % [row.focus, wf])
	var wb: bool = b0
	if r.box_action == "start":
		wb = false
		_expect(row.box_pending and _view._box_from.is_equal_approx(e.position), "按下只登记框选起点")
	elif r.box_action in ["release", "cancel"]:
		wb = false
		_expect(not row.box_pending, "撤框或放开后起点应清除")
	_expect(row.boxing == wb, "框选 %s 期望 %s" % [row.boxing, wb])

func _send(ev: InputEventMouse, kind: String) -> Dictionary:
	_sigs = []
	if _push:
		var e := ev.duplicate() as InputEventMouse
		e.position += _view.get_global_rect().position
		e.global_position = e.position
		root.push_input(e, true)
	else:
		_view._gui_input(ev)
		if ev is InputEventMouseMotion:
			_tip._on_view_input(_view, ev)
	return _row(kind, ev)

func _row(kind: String, ev: InputEvent) -> Dictionary:
	var r: Dictionary = {"tag": _tag, "kind": kind, "ctrl": null, "shift": null, "pick_mode": _view.select_mode, "box_enabled": _view.box_select}
	if ev is InputEventWithModifiers:
		r.ctrl = (ev as InputEventWithModifiers).ctrl_pressed
		r.shift = (ev as InputEventWithModifiers).shift_pressed
	r.merge({"key": InventoryView.whole_bag_key(), "held": Input.is_key_pressed(KEY_CTRL),
		"focus": _focus(), "tip": _showing(), "tip_uid": _u(_tip.get("_uid")),
		"sel": _sel(), "box_pending": _view._box_from.x >= 0.0, "box_start": str(_view._box_from), "boxing": _boxing(), "sig": _sigs.duplicate(true)})
	_rows.append(r)
	return r

func _focus() -> int:
	return InventoryView.focused.uid if InventoryView.focused != null else -1

func _showing() -> bool:
	return _tip.is_showing()

func _boxing() -> bool:
	return _view.is_boxing()

func _sel() -> Array:
	var a: Array = []
	for u: Variant in _view.selected_uids():
		a.append(int(u))
	a.sort()
	return a

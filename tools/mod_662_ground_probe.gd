extends RefCounted
# 地面层探针:只做观察记录,不创建界面,不修改宿主,不写文件

const Model = preload("res://core/run/mod_662/input_owner.gd")

var _model: Model = Model.new()
var _g: GroundLayer = null
var _run: RunState = null
var _ground: int = 1
var _panels: Dictionary = {}   # 标签 -> Control
var _drags: Dictionary = {}    # 标签 -> DragLayer
var _cbs: Dictionary = {}      # 标签 -> {drag, dbl, exit} 回调
var _grab_cb: Callable
var _dbl_cb: Callable
var _inst: ItemInstance = null
var _uid: int = -1
var _signals: Dictionary = {}
var _handlers: Array[String] = []
var _errors: Array[String] = []
var _history: Array[Dictionary] = []
var _credited: String = ""
var _board_before: bool = false

# 在任何面板之前调用
func setup(g: GroundLayer, run: RunState) -> void:
	_g = g
	_run = run
	_ground = 1 if g.stash == run.storage else 2
	_grab_cb = _on_grab
	_dbl_cb = _on_double_count
	if not g.grab_requested.is_connected(_grab_cb):
		g.grab_requested.connect(_grab_cb)
	if not g.item_double_clicked.is_connected(_dbl_cb):
		g.item_double_clicked.connect(_dbl_cb)

# 每个面板完成设置并进入树后立即调用
func watch(label: String, panel: Control) -> void:
	if panel == null or _g == null:
		_errors.append("watch_invalid:" + label)
		return
	var dv: Variant = panel.call("drag_layer")
	var drag: DragLayer = dv as DragLayer
	_panels[label] = panel
	_drags[label] = drag
	_ground = 1 if _g.stash == _run.storage else 2
	if not _model.attach(label, 1, _ground):
		_errors.append("attach_failed:" + label)
	var cb: Dictionary = {}
	if drag != null:
		var dcb: Callable = _on_drag_started.bind(label)
		drag.drag_started.connect(dcb)
		cb["drag"] = dcb
	# 观察者在该面板处理函数之后连接,保证信号顺序
	var ocb: Callable = _after_upper if label == "upper" else _after_bag
	_g.item_double_clicked.connect(ocb)
	cb["dbl"] = ocb
	var ecb: Callable = _on_exit.bind(label)
	panel.tree_exiting.connect(ecb)
	cb["exit"] = ecb
	_cbs[label] = cb
	_history.append({"event": "watch", "label": label})

# 每次动作前重置
func begin(inst: ItemInstance) -> void:
	_inst = inst
	_uid = -1
	if inst != null:
		var u: Variant = inst.get("uid")
		_uid = int(u) if u != null else -1
	_signals = {}
	_handlers = []
	_errors = []
	_credited = ""
	_board_before = _run != null and _holds(_run.board, _uid)

func cancel_drags() -> void:
	for drag in _drags.values():
		if is_instance_valid(drag) and drag.is_dragging():
			drag.cancel()

# 上层直接记录调用，包括失败和重复调用。
func note_quick(label: String, uid: int) -> void:
	if uid != _uid:
		_errors.append("quick_uid")
	_credited = label
	_handlers.append("double:" + label)

func frame(stage: String, kind: String, hit: int) -> Dictionary:
	var locs: Array[String] = _locations()
	var flags: Dictionary = _flags()
	var top_label: String = _top_label()
	_ground = 1 if _g.stash == _run.storage else 2
	var expected: String = ""
	var errs: Array[String] = _errors.duplicate()
	var model_top: String = _model.top(_ground, flags)
	var grabs := _g.grab_requested.get_connections().size()
	var doubles := _g.item_double_clicked.get_connections().size()
	if grabs != 1 + _drags.size() or doubles != 1 + 2 * _drags.size():
		errs.append("connection_count")
	if kind == "before" and hit != _uid:
		errs.append("hit_uid")
	if kind == "grab" or kind == "double":
		if model_top != "":
			expected = ("drag:" if kind == "grab" else "double:") + model_top
		if _signals.get(kind, 0) != 1 or _signals.has(kind + "_other") or _signals.has("double" if kind == "grab" else "grab"):
			errs.append("signal_count_or_uid")
		var destination := "stash"
		if kind == "grab" and model_top != "":
			destination = expected
		if kind == "double" and model_top != "" and stage != "full":
			destination = "board"
		if not locs.has(destination):
			errs.append("expected_location:" + destination)
		var a: Array[String] = _model.audit(expected, _handlers.duplicate(), locs.duplicate())
		errs.append_array(a)
		if model_top != top_label:
			errs.append("top_mismatch:" + model_top + "!=" + top_label)
	elif locs.size() != 1:
		errs.append("location_count:" + str(locs.size()))
	if kind == "double":
		for label: String in _drags:
			if _signals.get("observer:" + label, 0) != 1:
				errs.append("observer_count:" + label)
	return {
		"grab_connections": grabs, "double_connections": doubles, "model_top": model_top,
		"stage": stage, "kind": kind, "hit": hit, "uid": _uid,
		"signals": _signals.duplicate(true),
		"handlers": _handlers.duplicate(),
		"locations": locs,
		"expected": expected,
		"top": top_label,
		"order": _model.order().duplicate(true),
		"flags": flags,
		"history": _history.duplicate(true),
		"errors": errs,
		"connections": _connections(),
	}

# ---- 信号回调 ----

func _on_grab(_view: ContainerView, uid: int, _pos: Vector2) -> void:
	_bump("grab")
	if uid != _uid:
		_bump("grab_other")

func _on_double_count(_view: ContainerView, uid: int) -> void:
	_bump("double")
	if uid != _uid:
		_bump("double_other")

func _on_drag_started(uid: int, label: String) -> void:
	_bump("drag_started:" + label)
	_handlers.append("drag:" + label)
	if uid != _uid:
		_errors.append("drag_uid:" + label + ":" + str(uid))

# 同一对象同一方法仅改变 bind 参数，不能作为两条独立的信号连接。
func _after_upper(view: ContainerView, uid: int) -> void:
	_bump("observer:upper")
	_on_double_after(view, uid, "upper")

func _after_bag(view: ContainerView, uid: int) -> void:
	_bump("observer:bag")
	_on_double_after(view, uid, "bag")

func release_target() -> Dictionary:
	for label: String in _drags:
		var drag: DragLayer = _drags[label]
		if not is_instance_valid(drag) or not drag.is_dragging():
			continue
		var point := drag.get_global_mouse_position()
		var target := drag.drop_view_at(point)
		var where := "outside"
		if target == _g:
			where = "ground"
		elif target != null:
			where = "board" if target.container() == _run.board else "other"
		return {"owner": label, "mouse": str(point), "view": where}
	return {"owner": "", "view": "none"}

func _on_double_after(_view: ContainerView, uid: int, label: String) -> void:
	if _credited != "" or _run == null or _board_before:
		return
	if _holds(_run.board, uid):
		_credited = label
		_handlers.append("double:" + label)

func _on_exit(label: String) -> void:
	_history.append({"event": "exit", "label": label})
	_model.detach(label)
	var cb: Dictionary = _cbs.get(label, {}) as Dictionary
	var drag: DragLayer = _drags.get(label) as DragLayer if is_instance_valid(_drags.get(label)) else null
	var panel: Control = _panels.get(label) as Control
	if cb.has("drag") and is_instance_valid(drag):
		var d: Callable = cb["drag"] as Callable
		if drag.drag_started.is_connected(d):
			drag.drag_started.disconnect(d)
	if cb.has("dbl") and is_instance_valid(_g):
		var o: Callable = cb["dbl"] as Callable
		if _g.item_double_clicked.is_connected(o):
			_g.item_double_clicked.disconnect(o)
	if cb.has("exit") and is_instance_valid(panel):
		var e: Callable = cb["exit"] as Callable
		if panel.tree_exiting.is_connected(e):
			panel.tree_exiting.disconnect(e)
	_cbs.erase(label)
	_panels.erase(label)
	_drags.erase(label)

# ---- 辅助 ----

func _bump(key: String) -> void:
	_signals[key] = int(_signals.get(key, 0)) + 1

func _holds(c: ItemContainer, uid: int) -> bool:
	return c != null and _inst != null and c.get_item(uid) == _inst

# 按身份统计位置,同一个仓库不重复计数
func _locations() -> Array[String]:
	var out: Array[String] = []
	if _g == null or _run == null:
		return out
	var seen: Dictionary = {}
	var conts: Array = [["stash", _g.stash], ["storage", _run.storage], ["board", _run.board]]
	for pair: Array in conts:
		var o: ItemContainer = pair[1] as ItemContainer
		if o == null or not is_instance_valid(o):
			continue
		var id: int = o.get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		if _holds(o, _uid):
			out.append(String(pair[0]))
	for label: String in _drags.keys():
		var drag: DragLayer = _drags[label] as DragLayer
		if drag == null or not is_instance_valid(drag):
			continue
		var id2: int = drag.get_instance_id()
		if seen.has(id2):
			continue
		seen[id2] = true
		var di: Variant = drag.get("_inst")
		if di is ItemInstance and _inst != null and (di as ItemInstance) == _inst:
			out.append("drag:" + label)
	return out

func _flags() -> Dictionary:
	var out: Dictionary = {}
	for label: String in _drags.keys():
		var drag: DragLayer = _drags[label] as DragLayer
		var panel: Control = _panels.get(label) as Control
		var ok: bool = drag != null and is_instance_valid(drag)
		var vis: Variant = drag.is_visible_in_tree() if ok else null
		out[label] = {
			"visible": bool(vis) if vis != null else false,
			"processing": drag.can_process() if ok else false,
			"in_tree": drag.is_inside_tree() if ok else false,
			"queued": drag.is_queued_for_deletion() if ok else true,
			"panel_queued": panel.is_queued_for_deletion() if is_instance_valid(panel) else true,
		}
	return out

func _top_label() -> String:
	if _g == null:
		return ""
	var t: Variant = _g.top_drag()
	if not (t is Object):
		return ""
	for label: String in _drags.keys():
		if _drags[label] == t:
			return label
	return "?"

func _connections() -> Array[String]:
	var out: Array[String] = []
	if is_instance_valid(_g):
		if _g.grab_requested.is_connected(_grab_cb):
			out.append("ground.grab_requested")
		if _g.item_double_clicked.is_connected(_dbl_cb):
			out.append("ground.item_double_clicked")
	for label: String in _cbs.keys():
		var cb: Dictionary = _cbs[label] as Dictionary
		var drag: DragLayer = _drags.get(label) as DragLayer if is_instance_valid(_drags.get(label)) else null
		var panel: Control = _panels.get(label) as Control
		if cb.has("drag") and is_instance_valid(drag) and drag.drag_started.is_connected(cb["drag"] as Callable):
			out.append(label + ".drag_started")
		if cb.has("dbl") and is_instance_valid(_g) and _g.item_double_clicked.is_connected(cb["dbl"] as Callable):
			out.append(label + ".double_observer")
		if cb.has("exit") and is_instance_valid(panel) and panel.tree_exiting.is_connected(cb["exit"] as Callable):
			out.append(label + ".tree_exiting")
	return out

## MOD-633：注入走查。经子视口 push_input 给实际编辑器投递鼠标，一步一事件；失焦 / 回焦用应用级通知往编辑器整棵树里传，
## 「松开丢了」= 掩码里去掉左键、不发事件（事件被别处接走）。每步记：指针、事件到没到视图、视图的左键候选 / 拖动、
## 挡（副本才有）与吞掉的理由、视野、点边信号、选中点、道路前后差（按边身份）、焦点。
## 编辑器、子视口与「重开」都由调用方造好、注入（core 不认识界面）；只动编辑器手上那张内存副本，不写文件。
class_name Mod633Walk
extends RefCounted

var ed: Object
var view
var port: Viewport
## 重开编辑器：调用方给的 Callable，返回新编辑器（已进视口、视图已就绪；副本的话已换好视图）
var reopen: Callable
var rows: Array = []
var at := Vector2.ZERO     # 指针（视图本地坐标）
var mask := 0
var shift := false
var focused := true
var _got: Array = []
var _seen := 0
var _ids: Dictionary = {}
var _p := Vector2.INF
var _zoom := 1.2


func _init(p_ed: Object, p_port: Viewport, p_reopen := Callable()) -> void:
	port = p_port
	reopen = p_reopen
	_bind(p_ed)


func _bind(p_ed: Object) -> void:
	ed = p_ed
	view = ed.get("_view")
	if "left_now" in view:
		view.set("left_now", func() -> bool: return mask & MOUSE_BUTTON_MASK_LEFT != 0)
	view.node_pressed.connect(func(id: int, b: int, s: bool) -> void: _got.append("点 %d（%s%s）" % [id, btn(b), "·Shift" if s else ""]))
	view.edge_pressed.connect(func(e: MapEdge, b: int) -> void: _got.append("边 %s（%s）" % [String(_ids.get(e, "—")), btn(b)]))
	view.empty_pressed.connect(func() -> void: _got.append("空白"))
	view.slot_pressed.connect(func(_s: Dictionary) -> void: _got.append("空位"))
	view.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouse:
			_seen += 1)


func is_copy() -> bool:
	return "latch" in view


static func btn(b: int) -> String:
	return {MOUSE_BUTTON_LEFT: "左", MOUSE_BUTTON_RIGHT: "右", MOUSE_BUTTON_MIDDLE: "中"}.get(b, str(b))


static func settle(n: Node) -> void:
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		settle(c)


func graph() -> MapGraph:
	return ed.call("graph")


## 边标识：两头 + 种类 + 代价，同名的按出现先后加「#第几条」
static func ids(g: MapGraph) -> Dictionary:
	var out := {}
	var seen := {}
	for e in g.edges:
		var a := mini(e.from_id, e.to_id)
		var b := maxi(e.from_id, e.to_id)
		var base := "%d—%d%s·%d" % [a, b, "·传送" if e.kind == MapEdge.PORTAL else "", e.action_cost]
		seen[base] = int(seen.get(base, 0)) + 1
		out[e] = base if seen[base] == 1 else "%s#%d" % [base, seen[base]]
	return out


static func order(g: MapGraph) -> Array:
	var m := ids(g)
	var out: Array = []
	for e in g.edges:
		out.append(m[e])
	return out


static func diff(before: Array, after: Array) -> Dictionary:
	var left := after.duplicate()
	var removed: Array = []
	for r in before:
		var i := left.find(r)
		if i >= 0:
			left.remove_at(i)
		else:
			removed.append(r)
	return {"removed": removed, "added": left}


## 换一张图（调用方给的副本），选中清空，按键全放开、焦点在；视野：画布点 [param p] 在视图正中，缩放 [param zoom]
func load_graph(g: MapGraph, p := Vector2.INF, zoom := 1.2) -> void:
	ed.call("_set_graph", g)
	ed.call("select", -1)
	view.animate_moves = false
	_p = p
	_zoom = zoom
	_place()
	at = ((view.size as Vector2) / 2.0).floor()
	mask = 0
	shift = false
	focused = true
	view.call("cancel_left")
	view.set("_dragging", false)
	if is_copy():
		view.get("latch").call("reset", "换图")


func _place() -> void:
	if _p != Vector2.INF:
		view.zoom = _zoom
		view.pan = ((view.size as Vector2) / 2.0).floor() - _p * _zoom


func window_of(local: Vector2) -> Vector2:
	return (view.get_global_transform_with_canvas() as Transform2D) * local


## 一步。[param op]：「左↓」「左↑」「右↓」「右↑」「中↓」「中↑」「移」（到 [param to]，视图本地坐标）、
## 「丢左↑」（左键放开但事件没到）、「失焦」「回焦」、「藏」「显」（编辑器整个藏起 / 再显示）、「重开」（关掉编辑器另开一个，载回同一张图）
func step(case_: String, op: String, to := Vector2.INF, note := "") -> Dictionary:
	var g := graph()
	_ids = ids(g)
	var before := order(g)
	var pan0: Vector2 = view.pan
	_got = []
	_seen = 0
	if is_copy():
		view.set("last_swallow", "")
	match op:
		"丢左↑":
			mask &= ~MOUSE_BUTTON_MASK_LEFT
		"失焦", "回焦":
			focused = op == "回焦"
			(ed as Node).propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN if focused else Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		"藏", "显":
			(ed as CanvasItem).visible = op == "显"
		"重开":
			var keep := MapGraph.from_dict(graph().to_dict())
			var old := ed as Node
			old.get_parent().remove_child(old)     # 关掉：先离树（输入不再落到它身上），再另开
			old.queue_free()
			var neo: Object = reopen.call()
			_bind(neo)
			load_graph(keep, _p, _zoom)
			mask = 0
		_:
			_push(op, to)
	var after := order(graph())
	var d := diff(before, after)
	var row := {"case": case_, "n": rows.size(), "op": op + ("·Shift" if shift and (op.ends_with("↓") or op.ends_with("↑")) else ""), "at": at, "window": window_of(at),
		"delivered": _seen > 0, "left_down": bool(view.get("_left_down")), "dragging": bool(view.get("_dragging")),
		"held": view.get("latch").get("held") if is_copy() else null, "swallow": String(view.get("last_swallow")) if is_copy() else "",
		"focused": focused, "mask": mask, "pan_moved": (view.pan as Vector2) - pan0, "zoom": float(view.zoom), "signals": _got.duplicate(),
		"selected": int(ed.call("selected_id")), "removed": d.removed, "added": d.added, "note": note}
	rows.append(row)
	return row


func _push(op: String, to: Vector2) -> void:
	var ev: InputEventMouse = null
	if op == "移":
		var mm := InputEventMouseMotion.new()
		mm.relative = to - at
		at = to
		ev = mm
	else:
		var b: int = {"左": MOUSE_BUTTON_LEFT, "右": MOUSE_BUTTON_RIGHT, "中": MOUSE_BUTTON_MIDDLE}[op.left(1)]
		var down := op.ends_with("↓")
		var mb := InputEventMouseButton.new()
		mb.button_index = b as MouseButton
		mb.pressed = down
		var bit: int = {MOUSE_BUTTON_LEFT: MOUSE_BUTTON_MASK_LEFT, MOUSE_BUTTON_RIGHT: MOUSE_BUTTON_MASK_RIGHT, MOUSE_BUTTON_MIDDLE: MOUSE_BUTTON_MASK_MIDDLE}[b]
		mask = (mask | bit) if down else (mask & ~bit)
		ev = mb
	var w := window_of(at)
	ev.position = w
	ev.global_position = w
	ev.shift_pressed = shift
	ev.button_mask = mask as MouseButtonMask
	if ev is InputEventMouseMotion:
		(ev as InputEventMouseMotion).relative *= float((view.get_global_transform_with_canvas() as Transform2D).get_scale().x)
	port.push_input(ev)


## 一串步：[[op, 目标（视图本地，缺省 = 不动）, Shift]]
func play(case_: String, ops: Array) -> Array:
	var out: Array = []
	for o in ops:
		shift = o.size() > 2 and bool(o[2])
		out.append(step(case_, o[0], o[1] if o.size() > 1 and o[1] is Vector2 else Vector2.INF))
	shift = false
	return out

## MOD-615：经窗口（视口的 push_input）给实际编辑器投递鼠标按下、移动、右键与松开，一步一事件，
## 每步记：指针（视图本地与窗口坐标）、事件、视图此刻的按键状态（左键候选 / 拖动中）、视野（平移、缩放）、
## 视图发出的信号（点号、边标识与费用、按键）、编辑器的选中点、道路前后差（按边身份）。
## 选哪条边完全由视图自己的命中决定（本卡不另做道路距离算法）。编辑器与子视口由调用方造好、注入（core 不认识界面）；
## 只动编辑器手上那张内存副本，不写文件。
class_name Mod615Walk
extends RefCounted

var ed: Object
var view
var port: Viewport
var rows: Array = []
var at := Vector2.ZERO     # 指针（视图本地坐标）
var mask := 0
var shift := false
var _got: Array = []
var _seen := 0
var _ids: Dictionary = {}


func _init(p_ed: Object, p_port: Viewport) -> void:
	ed = p_ed
	port = p_port
	view = ed.get("_view")
	view.node_pressed.connect(func(id: int, b: int, s: bool) -> void: _got.append("点 %d（%s%s）" % [id, _btn(b), "·Shift" if s else ""]))
	view.edge_pressed.connect(func(e: MapEdge, b: int) -> void: _got.append("边 %s（%s）" % [String(_ids.get(e, "—")), _btn(b)]))
	view.empty_pressed.connect(func() -> void: _got.append("空白"))
	view.slot_pressed.connect(func(_s: Dictionary) -> void: _got.append("空位"))
	view.right_pressed.connect(func() -> void: _got.append("右键停"))
	view.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouse:
			_seen += 1)


static func _btn(b: int) -> String:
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


## 换一张图（调用方给的副本），选中清空，视野摆好：画布点 [param p] 在视图正中，缩放 [param zoom]
func load_graph(g: MapGraph, p := Vector2.INF, zoom := 1.2) -> void:
	ed.call("_set_graph", g)
	ed.call("select", -1)
	view.animate_moves = false
	if p != Vector2.INF:
		view.zoom = zoom
		view.pan = (view.size as Vector2) / 2.0 - p * zoom
	at = (view.size as Vector2) / 2.0
	mask = 0
	shift = false
	view.call("cancel_left")
	view.set("_dragging", false)


func window_of(local: Vector2) -> Vector2:
	return (view.get_global_transform_with_canvas() as Transform2D) * local


## 一步：[param op] = "左↓" "左↑" "右↓" "右↑" "中↓" "中↑" "移"（移到 [param to]，视图本地坐标）
func step(case_: String, op: String, to := Vector2.INF, note := "") -> Dictionary:
	var g := graph()
	_ids = ids(g)
	var before := order(g)
	var pan0: Vector2 = view.pan
	_got = []
	_seen = 0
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
	var after := order(graph())
	var d := diff(before, after)
	var row := {"case": case_, "n": rows.size(), "op": op + ("·Shift" if shift and op != "移" else ""), "at": at, "window": w,
		"delivered": _seen > 0, "hover": op == "移" and mask == 0, "left_down": bool(view.get("_left_down")), "dragging": bool(view.get("_dragging")),
		"pan": view.pan, "pan_moved": (view.pan as Vector2) - pan0, "zoom": float(view.zoom), "signals": _got.duplicate(),
		"selected": int(ed.call("selected_id")), "removed": d.removed, "added": d.added, "note": note}
	rows.append(row)
	return row


## 一串步：[[op, 目标（视图本地，缺省 = 不动）, Shift]]
func play(case_: String, ops: Array) -> Array:
	var out: Array = []
	for o in ops:
		shift = o.size() > 2 and bool(o[2])
		out.append(step(case_, o[0], o[1] if o.size() > 1 and o[1] is Vector2 else Vector2.INF))
	shift = false
	return out

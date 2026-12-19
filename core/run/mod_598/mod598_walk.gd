## MOD-598：从窗口（视口的 push_input）投递鼠标给编辑器，记视图发出的信号、编辑器前后的边表（按身份）、
## 独立选择器（Mod598Pick）此刻会怎样，以及两边是否一致。窗口事件没进到视图（视图的 gui_input 没响）的单列，
## 不改用直接调视图方法补。只动编辑器手上那张图（调用方给的副本）；不改编辑器与视图，不写文件。
class_name Mod598Walk
extends RefCounted

const PICK := preload("res://core/run/mod_598/mod598_pick.gd")

var ed: Object
var view
var port: Viewport
var rows: Array = []
## 载入时的边序：交给编辑器的 / 编辑器载入并校验之后的
var load_order: Dictionary = {}
var _got: Array = []
var _seen_input := false
## 投递前的边身份（编辑器收到信号会先删边，之后就查不到了）
var _ids_before: Dictionary = {}


func _init(p_ed: Object, p_port: Viewport) -> void:
	ed = p_ed
	port = p_port
	view = ed.get("_view")
	PICK.read_consts(view)
	view.node_pressed.connect(_on_node)
	view.edge_pressed.connect(_on_edge)
	view.empty_pressed.connect(_on_empty)
	view.gui_input.connect(_on_input)


func _on_node(id: int, button: int, shift: bool) -> void:
	_got.append({"sig": "node_pressed", "arg": str(id), "button": button, "shift": shift})


func _on_edge(e: MapEdge, button: int) -> void:
	_got.append({"sig": "edge_pressed", "arg": String(_ids_before.get(e, "—")), "cost": e.action_cost, "button": button})


func _on_empty() -> void:
	_got.append({"sig": "empty_pressed", "arg": ""})


func _on_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		_seen_input = true


## 编辑器里的容器排版是延后做的；同一帧里要点得中就先手动排一遍（只排版，不改内容）
static func settle(n: Node) -> void:
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		settle(c)


func load_graph(g: MapGraph) -> void:
	var handed := PICK.order(g)
	ed.call("_set_graph", g)
	load_order = {"handed": handed, "loaded": PICK.order(graph())}


func graph() -> MapGraph:
	return ed.call("graph")


func portal_mode(on: bool) -> void:
	ed.set("portal_mode", on)


## 把画布点 [param p] 摆到视图里屏幕位置 [param at]（视图本地坐标；缺省 = 视图正中），缩放 [param zoom]
func aim(p: Vector2, zoom: float, at := Vector2(-1, -1)) -> void:
	view.zoom = zoom
	var s: Vector2 = view.size
	var to := s / 2.0 if at.x < 0.0 else at
	view.pan = to - p * zoom


## 窗口坐标：视图本地 → 视口
func _window_at(local: Vector2) -> Vector2:
	return (view.get_global_transform_with_canvas() as Transform2D) * local


func _push(button: int, pressed: bool, at: Vector2, shift: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button as MouseButton
	ev.pressed = pressed
	ev.position = at
	ev.global_position = at
	ev.shift_pressed = shift
	port.push_input(ev)


## 在画布点 [param p] 用鼠标点一下（左键 = 按下 + 松开；右键 = 按下），经窗口投递
func click(case_: String, source: String, p: Vector2, button: int, shift := false, note := "") -> Dictionary:
	var g := graph()
	var before := PICK.order(g)
	var sel := PICK.select(view, g, p)
	var sim := PICK.simulate(g, sel) if button == MOUSE_BUTTON_RIGHT else {}
	var shift_plan := {}
	var sel_id := int(ed.call("selected_id"))
	if shift and sel.what == "点" and sel_id >= 0 and sel_id != int(sel.node):
		shift_plan = PICK.shift_target(g, sel_id, int(sel.node), bool(ed.get("portal_mode")))
	_got = []
	_seen_input = false
	_ids_before = PICK.ids(g)
	var at := _window_at(view.to_screen(p))
	_push(button, true, at, shift)
	if button == MOUSE_BUTTON_LEFT:
		_push(button, false, at, shift)
	var after := PICK.order(graph())
	var d := diff(before, after)
	var sig: Dictionary = _got[0] if not _got.is_empty() else {}
	var row := {"case": case_, "source": source, "p": p, "zoom": float(view.zoom), "pan": view.pan, "button": button, "shift": shift,
		"portal_mode": bool(ed.get("portal_mode")), "selected": sel_id, "delivered": _seen_input,
		"signal": String(sig.get("sig", "无")), "signal_arg": String(sig.get("arg", "")), "signal_cost": int(sig.get("cost", -1)),
		"removed": d.removed, "added": d.added, "before": before, "after": after,
		"pick": sel.what, "pick_id": sel.id, "cands": sel.cands, "nodes": sel.nodes, "sim": sim, "shift_plan": shift_plan, "note": note}
	row["verdict"] = verdict(row)
	rows.append(row)
	return row


## 先左键点起点，再按住 Shift 左键点终点（两下都经窗口）
func shift_link(case_: String, source: String, a: int, b: int, note := "") -> Dictionary:
	var pos: Dictionary = view.positions()
	aim(pos[a], float(view.zoom))
	click(case_ + "（选起点）", source, pos[a], MOUSE_BUTTON_LEFT, false)
	rows.pop_back()
	aim(pos[b], float(view.zoom))
	return click(case_, source, pos[b], MOUSE_BUTTON_LEFT, true, note)


## 前后边表（按身份）的差：{removed, added}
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


## 现有做法与独立选择器比：窗口没投递到 / 一致 / 不一致（写清哪里不一样）
static func verdict(row: Dictionary) -> String:
	if not bool(row.delivered):
		return "窗口分发未通"
	var removed: Array = row.removed
	if bool(row.shift) and not (row.shift_plan as Dictionary).is_empty():
		var plan: Dictionary = row.shift_plan
		match String(plan.act):
			"拆":
				return "一致" if removed == plan.ids and (row.added as Array).is_empty() else "不一致：该拆 %s，实拆 %s" % [", ".join(PackedStringArray(plan.ids)), _list(removed)]
			"多条不动":
				return "不一致：对得上的不止一条该不动，实拆 %s" % _list(removed) if not removed.is_empty() else "一致"
			_:
				if removed.is_empty() and (row.added as Array).size() == 1:
					return "一致"
				return "不一致：该连一条%s，实拆 %s" % [String(plan.kind), _list(removed)]
	if int(row.button) != MOUSE_BUTTON_RIGHT:
		return "一致" if removed.is_empty() else "不一致：左键改了边"
	var sim: Dictionary = row.sim
	if bool(sim.get("done", false)):
		if removed == [sim.id]:
			return "一致"
		return "不一致：该删 %s，实删 %s" % [sim.id, _list(removed)]
	if removed.is_empty():
		return "一致"
	var why := "压着不止一条该不删" if String(row.pick) == "多条道路" else ("压着点该不删" if String(row.pick) == "点" else "什么都没压着该不删")
	return "不一致：%s，实删 %s" % [why, _list(removed)]


static func _list(a: Array) -> String:
	return "无" if a.is_empty() else ", ".join(PackedStringArray(a))

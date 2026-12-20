## MOD-633 独立副本：地图视图换成带「取消后这次按住」挡的子类，别的一概照原样。
## 只给工具与测试用，不接正式入口：[method install] 把实际编辑器里的视图就地换掉（同位置、同开关、同接线），
## 编辑器自己的代码一行不改。挡的规矩见 [Mod633Latch]。
class_name Mod633View
extends MapView

var latch := Mod633Latch.new()
## 最近一次被吞掉的理由（空 = 没吞）
var last_swallow := ""
## 回焦时问「左键此刻按不按着」；缺省读输入单例，注入走查换成走查自己的掩码
var left_now: Callable = func() -> bool: return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
var _held_graph: MapGraph = null


func _gui_input(event: InputEvent) -> void:
	last_swallow = ""
	var me := event as InputEventMouse
	if me != null and graph != null:
		if latch.held and graph != _held_graph:
			latch.reset("换图")
		var mb := event as InputEventMouseButton
		var button := 0
		var pressed := false
		if mb != null:
			button = mb.button_index
			pressed = mb.pressed
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			button = 0
		var why := latch.judge(button, pressed, int(me.button_mask))
		if why != "":
			last_swallow = why
			accept_event()
			return
		var was_down := _left_down
		super._gui_input(event)
		if button == MOUSE_BUTTON_RIGHT and pressed and was_down and not _left_down:
			latch.cancelled()
			_held_graph = graph
		return
	super._gui_input(event)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			latch.focus_out()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			latch.focus_in(bool(left_now.call()))
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				latch.reset("视图藏起")
				cancel_left()
		NOTIFICATION_EXIT_TREE:
			latch.reset("视图离开")


## 把编辑器 [param ed] 里的地图视图就地换成副本，返回副本。原视图释放。
static func install(ed: Node) -> Mod633View:
	var old: MapView = ed.get("_view")
	var v := Mod633View.new()
	v.show_backdrop = old.show_backdrop
	v.show_routes = old.show_routes
	v.show_free_slots = old.show_free_slots
	v.merge_junctions = old.merge_junctions
	v.size_flags_horizontal = old.size_flags_horizontal
	v.size_flags_vertical = old.size_flags_vertical
	v.node_pressed.connect(Callable(ed, "_on_node_pressed"))
	v.edge_pressed.connect(Callable(ed, "_on_edge_pressed"))
	v.slot_pressed.connect(Callable(ed, "add_node_at"))
	v.empty_pressed.connect(func() -> void: ed.call("select", -1))
	var row := old.get_parent()
	var at := old.get_index()
	row.remove_child(old)
	old.free()
	row.add_child(v)
	row.move_child(v, at)
	ed.set("_view", v)
	var g: MapGraph = ed.call("graph")
	v.graph = g
	v.selected_id = int(ed.call("selected_id"))
	return v

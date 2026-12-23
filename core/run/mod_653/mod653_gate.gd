## MOD-653：地图视图前面的一道闸 —— 只在顶栏看得见的那一块上，挡住落到地图上的左键；栏外一切照旧。
## 挂在视图的 gui_input 信号上（引擎先发信号、再给视图自己的 _gui_input；这里 accept_event 了视图就收不到）：
##  - 左键按下落在栏上：吞掉，视图不记按下（不走、不拖图）；
##  - 左键在栏外按下、移进栏上松开：这一下不算（视图的 cancel_left，等同右键取消），吞掉松开；
##  - 栏上按下、移到栏外松开：按下已被吞，视图没在按着，松开什么也不发；
##  - 栏藏着、「摆读数」时、闸关着：一概放行。读数悬停、两头圆钮、摆读数拖放都是栏上自己的控件先接，到不了视图，不受影响。
## [member cover] 由调用方给：Callable(窗口坐标 Vector2) -> String（压着的那块名字，"" = 栏外或栏不在）
class_name Mod653Gate
extends RefCounted

var view = null
var cover: Callable
var on := true
## 每次判定一行：{kind 按下/松开, at（视图坐标）, part, action 放行/吞掉/取消}
var rows: Array = []
var swallowed := 0
var cancelled := 0


func attach(p_view, p_cover: Callable) -> Mod653Gate:
	view = p_view
	cover = p_cover
	view.gui_input.connect(_on_input)
	return self


func detach() -> void:
	if view != null and is_instance_valid(view) and view.gui_input.is_connected(_on_input):
		view.gui_input.disconnect(_on_input)
	view = null


## 视图坐标 [param p] 压着栏上哪一块
func part_at(p: Vector2) -> String:
	if view == null or not cover.is_valid():
		return ""
	return String(cover.call(view.get_global_transform_with_canvas() * p))


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if not on or mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var part := part_at(mb.position)
	if mb.pressed:
		if part != "":
			swallowed += 1
			_row("按下", mb.position, part, "吞掉")
			view.accept_event()
		else:
			_row("按下", mb.position, part, "放行")
		return
	if part != "" and bool(view.get("_left_down")) and not bool(view.get("_dragging")):
		cancelled += 1
		_row("松开", mb.position, part, "取消")
		view.cancel_left()
		view.accept_event()
		return
	_row("松开", mb.position, part, "放行")


func _row(kind: String, at: Vector2, part: String, action: String) -> void:
	rows.append({"kind": kind, "at": at, "part": part, "action": action})

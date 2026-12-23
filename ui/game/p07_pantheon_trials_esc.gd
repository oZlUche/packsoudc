class_name P07PantheonTrialsEsc
extends Node
## P07-T17：给从选单打开的日神、蛮神、自然、技巧试题窗（原窗只有返回键与标题栏关闭、只挂一条 on_close）补上分层退出：
## - 返回键 / Esc = 回选单（[member back]）；
## - 标题栏关闭 = 结束整组（[member close_all]）。
## 不改原窗脚本：挂在窗里当子节点，标题栏关闭改由这里先记下原因再关；原窗关时只回调一次。

var win: Window = null
var back := Callable()
var close_all := Callable()
var _why_all := false
var _done := false


## 接到 [param w] 上（原窗要有 close_window() 与 on_close）
static func attach(w: Window, p_back: Callable, p_close_all: Callable) -> P07PantheonTrialsEsc:
	var e := P07PantheonTrialsEsc.new()
	e.name = "TrialsEsc"
	e.win = w
	e.back = p_back
	e.close_all = p_close_all
	w.add_child(e)
	var shut := Callable(w, "close_window")
	if w.close_requested.is_connected(shut):
		w.close_requested.disconnect(shut)
	w.close_requested.connect(e._title_close)
	w.set("on_close", e._closed)
	return e


func _title_close() -> void:
	_why_all = true
	win.call("close_window")


func _closed() -> void:
	if _done:
		return
	_done = true
	(close_all if _why_all else back).call()


func _input(event: InputEvent) -> void:
	if _done or win == null or not win.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		win.call("close_window")
		win.set_input_as_handled()

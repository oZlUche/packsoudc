## 模态窗口的 Tab 环及触发点恢复；每次按键重新查找，支持记录页动态切换。
class_name ModalFocus
extends Node

var _root: Control
var _previous: WeakRef


static func open(root: Control) -> void:
	if not root.is_inside_tree():
		return     # 无场景树的内容检查不读取视口；真正开窗时再接焦点。
	var guard := root.get_node_or_null("ModalFocus") as ModalFocus
	if guard == null:
		guard = ModalFocus.new()
		guard.name = "ModalFocus"
		guard._root = root
		root.add_child(guard)
	guard._previous = weakref(root.get_viewport().gui_get_focus_owner())
	guard.focus_first.call_deferred()


static func close(root: Control) -> void:
	var guard := root.get_node_or_null("ModalFocus") as ModalFocus
	if guard == null or guard._previous == null:
		return
	var previous = guard._previous.get_ref()
	guard._previous = null
	if is_instance_valid(previous) and previous.is_visible_in_tree():
		previous.grab_focus()


func _controls(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree():
				continue
			if c is BaseButton and not (c as BaseButton).disabled:
				c.focus_mode = Control.FOCUS_ALL
				var style := StyleBoxFlat.new()
				style.bg_color = Color.TRANSPARENT
				style.border_color = Color("ffe08a")
				style.shadow_color = Color(0, 0, 0, 0.9)
				style.shadow_size = 2
				style.set_border_width_all(3)
				c.add_theme_stylebox_override("focus", style)
			if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled):
				out.append(c)
		_controls(child, out)


func focus_first() -> void:
	if not _root.is_visible_in_tree():
		return
	var controls: Array[Control] = []
	_controls(_root, controls)
	if not controls.is_empty():
		controls[0].grab_focus()


func _input(event: InputEvent) -> void:
	if not _root.is_visible_in_tree() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.keycode != KEY_TAB:
		return
	# 嵌套设置/百科拥有自己的环，外层菜单让出按键。
	var focused := _root.get_viewport().gui_get_focus_owner()
	if focused != null:
		var p := focused.get_parent()
		while p != null and p != _root:
			if p.has_node("ModalFocus"):
				return
			p = p.get_parent()
	var controls: Array[Control] = []
	_controls(_root, controls)
	if controls.is_empty():
		return
	var i := controls.find(focused)
	controls[posmod(i + (-1 if key.shift_pressed else 1), controls.size())].grab_focus()
	_root.get_viewport().set_input_as_handled()

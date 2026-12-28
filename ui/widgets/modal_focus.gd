## 模态窗口的 Tab 环及触发点恢复；每次按键重新查找，支持记录页动态切换。
class_name ModalFocus
extends Node

const GROUP := &"modal_focus"
## 挂在窗上的回调：Esc 关这扇窗时调它（[method esc]）；没挂的由所在那一屏的 `escape()` 管
const ESC := &"modal_esc"

## 看不见的热区：Tab 不停在上面
const SKIP := &"modal_skip"

var _root: Control
var _previous: WeakRef
var _by_mouse := false     # 开窗前那颗键是鼠标点的：还焦点时不亮框（清单 69）


## [param stop_first] = 一开就停在第一颗键上；false = 先不停（按 Tab 才停），免得回车误选
static func open(root: Control, stop_first: bool = true) -> void:
	if not root.is_inside_tree():
		return     # 无场景树的内容检查不读取视口；真正开窗时再接焦点。
	var guard := root.get_node_or_null("ModalFocus") as ModalFocus
	if guard == null:
		guard = ModalFocus.new()
		guard.name = "ModalFocus"
		guard._root = root
		guard.add_to_group(GROUP)
		root.add_child(guard)
	var was := root.get_viewport().gui_get_focus_owner()
	if was != null or guard._previous == null:     # 同一扇窗接了两遍：头一遍记下的那颗键不丢
		guard._previous = weakref(was)
		guard._by_mouse = was != null and not was.has_focus(true)
	if stop_first:
		guard.focus_first.call_deferred()
	elif was != null:
		was.release_focus()     # 底下那颗键不再收回车（清单 82）


static func close(root: Control) -> void:
	var guard := root.get_node_or_null("ModalFocus") as ModalFocus
	if guard == null or guard._previous == null:
		return
	var previous = guard._previous.get_ref()
	guard._previous = null
	if is_instance_valid(previous) and previous.is_visible_in_tree():
		previous.grab_focus(guard._by_mouse)


## [param screen] 上收键的那扇窗：盖在最上面、看得见的一扇（弹窗遮罩、背包窗、各种小页）；没有就 null
static func top_in(screen: Node) -> Control:
	if screen == null or not screen.is_inside_tree():
		return null
	var top: Control = null
	for guard: ModalFocus in screen.get_tree().get_nodes_in_group(GROUP):
		var root := guard._root
		if not is_instance_valid(root) or root.is_queued_for_deletion() or not root.is_visible_in_tree() \
				or root.get_viewport() != screen.get_viewport() or not (screen is Viewport or screen.is_ancestor_of(root)):
			continue
		if top == null or _height(root) >= _height(top):     # 一样高的，树里靠后的在上面
			top = root
	return top


static func _height(c: Control) -> int:
	var z := 0
	var at: Node = c
	while at is CanvasItem:
		z += (at as CanvasItem).z_index
		if not (at as CanvasItem).z_as_relative:
			break
		at = at.get_parent()
	var layer := c.get_canvas_layer_node()
	return z + (layer.layer * 10000 if layer != null else 0)


## Esc 关 [param root] 时调 [param shut]
static func esc(root: Control, shut: Callable) -> void:
	root.set_meta(ESC, shut)


## 窗被直接删掉、没走 [method close]：这一帧收完再把焦点还回去。这时已经有别的键接着、或又开了别的窗，就不还
func _exit_tree() -> void:
	if _previous == null or not _root.is_queued_for_deletion():
		return
	_give_back.call_deferred(_previous, _by_mouse)
	_previous = null


static func _give_back(to: WeakRef, by_mouse: bool) -> void:
	var c := to.get_ref() as Control
	if c == null or not c.is_visible_in_tree() or c.get_viewport().gui_get_focus_owner() != null:
		return
	var top := top_in(c.get_viewport())
	if top == null or top.is_ancestor_of(c):
		c.grab_focus(by_mouse)


## 键盘正停在 [param root] 里的一颗键上：这一下回车归那颗键，不当整屏的确认。鼠标点过的不算
static func on_key(root: Control) -> bool:
	if not root.is_inside_tree():
		return false
	var at := root.get_viewport().gui_get_focus_owner() as BaseButton
	return at != null and not at.disabled and at.has_focus(true) and root.is_ancestor_of(at)


func _controls(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree():
				continue
			if c.has_meta(SKIP):
				continue
			if c is BaseButton and not (c as BaseButton).disabled:
				c.focus_mode = Control.FOCUS_ALL
				c.add_theme_stylebox_override("focus", focus_style(c as BaseButton))
			if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled):
				out.append(c)
		_controls(child, out)


## 让一颗键能用键盘走到，并描上 [method focus_style] 那圈焦点框（设置页的分页签、模块开关）
static func ring(b: BaseButton) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("focus", focus_style(b))


## 焦点样子：自带贴图键（纸卷键等）亮成它自己的悬停态，和同一列的键还是一套图；
## 别的键描一圈金边。作者 2026-12-03：旧金边带 0.9 黑影，StyleBoxFlat 的影子是整块实心铺在框下面的，
## 透明底一透就把整颗纸卷盖成黑块（系统菜单开窗第一颗「返回主菜单」就是这样）—— 所以这里不画影子、不填底。
static func focus_style(b: BaseButton) -> StyleBox:
	if b.has_theme_stylebox_override("hover") and b.get_theme_stylebox("hover") is StyleBoxTexture:
		return b.get_theme_stylebox("hover")
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color("ffe08a")
	style.set_border_width_all(3)
	return style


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
	if not key.pressed or key.keycode != KEY_TAB or top_in(get_viewport()) != _root:
		return
	var focused := _root.get_viewport().gui_get_focus_owner()
	var controls: Array[Control] = []
	_controls(_root, controls)
	if controls.is_empty():
		return
	var i := controls.find(focused)
	controls[posmod(i + (-1 if key.shift_pressed else 1), controls.size())].grab_focus()
	_root.get_viewport().set_input_as_handled()

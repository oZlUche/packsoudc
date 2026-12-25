## 导航稿（作者 12-21）：基地每页顶上一条 —— 左边【基地】（回总览，总览上不摆）与【快捷导航】，右边金币、【系统】、页名；
## 页自己的读数（仓库的「全部分页剩余」、券夹）放进 [member extras]
class_name CampBar
extends HBoxContainer

const HEIGHT := 56.0
const KEY_FONT := 19
const TITLE_FONT := 26
const ROPE := Color("2b1e14")

var back_btn: Button = null
var nav_btn: Button = null
var system_btn: Button = null
var funds: CoinLabel = null
## 页自己的读数，摆在金币左边
var extras: HBoxContainer = null
## 图书馆子页的页签（总览和别的页上藏着）：键 → 按钮
var tabs: HBoxContainer = null
var tab_keys: Dictionary = {}
var _title: Label = null
var _keys: Array[Button] = []
var _camp: Callable
var _up: Callable


func setup(on_back: Callable, on_nav: Callable, on_system: Callable) -> CampBar:
	name = "CampBar"
	custom_minimum_size.y = HEIGHT
	add_theme_constant_override("separation", 14)
	_camp = on_back
	back_btn = _key("◂ " + UiText.t("meta.camp"), func(): (_up if _up.is_valid() else _camp).call())
	back_btn.name = "Back"
	add_child(back_btn)
	nav_btn = _key(UiText.t("meta.quick_nav") + " ▼", on_nav)
	nav_btn.name = "QuickNav"
	add_child(nav_btn)
	tabs = UiTheme.hbox(6)
	tabs.visible = false
	add_child(tabs)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)
	extras = UiTheme.hbox(14)
	add_child(extras)
	var purse := _sign()
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	purse.tooltip_text = UiText.t("hud.wallet")
	add_child(purse)
	funds = CoinLabel.make(0, UiTheme.sz(22), UiKit.LIGHT)
	purse.add_child(funds)
	system_btn = _key(UiText.t("meta.system_title"), on_system)
	system_btn.name = "System"
	add_child(system_btn)
	var plate := UiKit.plate("", UiKit.WOOD)     # 界面统一（作者 12-25）：营地顶栏是一排木挂牌
	plate.name = "Title"
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(plate)
	_title = plate.get_child(0)
	_title.name = "Text"
	_title.theme_type_variation = UiKit.LABEL_SUBTITLE
	sort_children.connect(queue_redraw)
	ready.connect(func() -> void: get_viewport().size_changed.connect(fit))
	return self


## CHK-1225-31：一排牌比屏宽（英文、图书馆五个页签、大字号）就一起缩字，先缩键再缩页名，缩到放得下或最小 12 号
func fit() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport_rect().size.x - 2.0 * maxf(global_position.x, 16.0)
	var base := UiTheme.sz(UiKit.SIZE_KEY)
	_title.theme_type_variation = UiKit.LABEL_SUBTITLE
	for fs in range(base, 11, -1):
		for b: Button in _keys:
			b.add_theme_font_size_override("font_size", fs)
		if fs <= base - 3:
			_title.theme_type_variation = UiKit.LABEL_NAME
		if get_combined_minimum_size().x <= room:
			return


## 一块木挂牌（读数、钱袋）
func _sign() -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = UiKit.PLATE_WOOD
	UiTheme.set_tone(p, UiTheme.TONE_DARK)
	return p


## 每块牌上面两根挂绳，从屏幕顶上垂下来
func _draw() -> void:
	for c in get_children():
		var one := c as Control
		if one == null or not one.visible or not (one is Button or one is PanelContainer):
			continue
		_ropes(one.get_rect())
	for box: HBoxContainer in [tabs, extras]:
		if box == null or not box.visible:
			continue
		for c in box.get_children():
			if c is Control and (c as Control).visible:
				_ropes(Rect2(box.position + (c as Control).position, (c as Control).size))


func _ropes(r: Rect2) -> void:
	var inset := minf(14.0, r.size.x * 0.25)
	for x: float in [r.position.x + inset, r.end.x - inset]:
		draw_line(Vector2(x, -40.0), Vector2(x, r.position.y), ROPE, 3.0)


func _key(text: String, handler: Callable) -> Button:
	var b := UiKit.secondary(text, handler, UiKit.WOOD)
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", UiTheme.sz(UiKit.SIZE_KEY))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_keys.append(b)
	return b


## 换页：页名、【基地】摆不摆
func show_page(p_title: String, at_camp: bool) -> void:
	_title.text = p_title
	back_btn.visible = not at_camp
	fit.call_deferred()


func title() -> String:
	return _title.text


## 一块读数牌：左边小字、右边数，摆进 [member extras]；返回写数的标签
func add_reading(label_text: String) -> Label:
	var plate := _sign()
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	extras.add_child(plate)
	var row := UiTheme.hbox(10)
	plate.add_child(row)
	row.add_child(UiTheme.make_label(label_text, UiKit.SIZE_NOTE, UiKit.LIGHT))
	var value := UiTheme.make_label("", UiKit.SIZE_BODY, UiKit.LIGHT)
	row.add_child(value)
	return value


func add_tab(key: String, text: String, handler: Callable) -> void:
	var b := _key(text, handler)
	b.name = "Tab_" + key
	b.toggle_mode = true
	tabs.add_child(b)
	tab_keys[key] = b


## 进了子页 [param key]：页签露出来，左上那颗键改成回 [param up_name]
func show_tabs(key: String, up: Callable, up_name: String) -> void:
	_up = up
	back_btn.text = "◂ " + up_name
	tabs.visible = true
	for k: String in tab_keys:
		(tab_keys[k] as Button).set_pressed_no_signal(k == key)
	fit.call_deferred()


func hide_tabs() -> void:
	_up = Callable()
	back_btn.text = "◂ " + UiText.t("meta.camp")
	tabs.visible = false
	fit.call_deferred()

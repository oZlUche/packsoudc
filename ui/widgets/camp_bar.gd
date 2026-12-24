## 导航稿（作者 12-21）：基地每页顶上一条 —— 左边【基地】（回总览，总览上不摆）与【快捷导航】，右边金币、【系统】、页名；
## 页自己的读数（仓库的「全部分页剩余」、券夹）放进 [member extras]
class_name CampBar
extends HBoxContainer

const HEIGHT := 56.0
const KEY_FONT := 19
const TITLE_FONT := 26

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
	var purse := StoneKit.strip([16, 6, 18, 6])
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	purse.tooltip_text = UiText.t("hud.wallet")
	add_child(purse)
	funds = CoinLabel.make(0, UiTheme.sz(22), UiTheme.STONE_INK)
	purse.add_child(funds)
	system_btn = _key(UiText.t("meta.system_title"), on_system)
	system_btn.name = "System"
	add_child(system_btn)
	var plate := StoneKit.tag("", TITLE_FONT)
	plate.name = "Title"
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(plate)
	_title = plate.get_node("Text")
	return self


func _key(text: String, handler: Callable) -> Button:
	var b := UiTheme.make_stone_button(text, handler, false, Vector2(0, 50), KEY_FONT)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## 换页：页名、【基地】摆不摆
func show_page(p_title: String, at_camp: bool) -> void:
	_title.text = p_title
	back_btn.visible = not at_camp


func title() -> String:
	return _title.text


## 一块读数牌：左边小字、右边数，摆进 [member extras]；返回写数的标签
func add_reading(label_text: String) -> Label:
	var plate := StoneKit.strip([16, 8, 18, 8])
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	extras.add_child(plate)
	var row := UiTheme.hbox(10)
	plate.add_child(row)
	row.add_child(UiTheme.make_label(label_text, 17, UiTheme.STONE_INK))
	var value := UiTheme.make_label("", 20, UiTheme.STONE_INK)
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


func hide_tabs() -> void:
	_up = Callable()
	back_btn.text = "◂ " + UiText.t("meta.camp")
	tabs.visible = false

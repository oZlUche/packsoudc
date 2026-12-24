## 导航稿（docs/plans/2026-12-21-navigation，作者 12-21）：基地各页顶栏【快捷导航】点开的下拉 —— 盖在页面上，不挤内容。
## 两组竖排：设施（集市 / 铁匠铺 / 苗圃 / 炼金 / 食堂 / 万神院）、管理（科技 / 委托 / 书架 / 仓库）。
## 正在看的那颗按着，再点它 = 收起；没列出来的（阵营还没到营地）不摆；点外面、Esc 收起
class_name CampNav
extends Control

## 选了一页（[param key] 是 [method MetaScreen.show_tab] 认的名字）
signal picked(key: String)

const FACILITIES := [["market", "market.title"], ["smithy", "smithy.title"], ["nursery", "nursery.title"], ["alchemy", "alchemy.title"], ["canteen", "canteen.title"], ["pantheon", "pantheon.title"]]
const MANAGE := [["tech", "meta.tab_tech"], ["commissions", "meta.tab_commissions"], ["shelf", "meta.tab_shelf"], ["warehouse", "meta.tab_warehouse"]]
const ICON_ART := "home/tabs/tab_"
const KEY_SIZE := Vector2(176, 50)
const KEY_FONT := 19

var _panel: StonePanel = null
var _buttons: Dictionary = {}
var _cols: Dictionary = {}


static func text_key(key: String) -> String:
	for pair in FACILITIES + MANAGE:
		if pair[0] == key:
			return pair[1]
	return "meta.camp"


static func is_facility(key: String) -> bool:
	return FACILITIES.any(func(p: Array) -> bool: return p[0] == key)


func _init() -> void:
	name = "CampNav"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP     # 点外面 = 收起，不漏给下面的页
	_panel = StoneKit.frame(22)
	add_child(_panel)
	var row := UiTheme.hbox(20)
	_panel.add_child(row)
	for pair in [["facility", "meta.nav_facility"], ["manage", "meta.nav_manage"]]:
		var col := UiTheme.vbox(6)
		row.add_child(col)
		col.add_child(HeaderTag.new(UiText.t(pair[1])))
		_cols[pair[0]] = col


## 按 [param listed]（`func(key) -> bool`）补上现在列得出来的键；已有的不动
func sync(listed: Callable) -> void:
	for group in [["facility", FACILITIES], ["manage", MANAGE]]:
		var at := 1     # 第 0 个是段头
		for pair in group[1]:
			var key: String = pair[0]
			if not _buttons.has(key) and bool(listed.call(key)):
				var b := _make(key, pair[1])
				(_cols[group[0]] as Control).add_child(b)
				(_cols[group[0]] as Control).move_child(b, at)
				_buttons[key] = b
			if _buttons.has(key):
				at += 1


func _make(key: String, label_key: String) -> Button:
	var b := UiTheme.make_stone_button(UiText.t(label_key), func(): _press(key), false, KEY_SIZE, KEY_FONT)
	b.name = "Nav_" + key
	b.toggle_mode = true
	var icon := UiTheme.art_cached(ICON_ART + key)
	if icon != null:
		b.icon = icon
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var lit := UiTheme.art_cached(ICON_ART + key + "_on")
		b.toggled.connect(func(on: bool): b.icon = lit if on and lit != null else icon)
	return b


func _press(key: String) -> void:
	close()
	picked.emit(key)


func buttons() -> Dictionary:
	return _buttons


## 按下态跟到 [param current]（基地总览 = 都不按）
func mark(current: String) -> void:
	for key in _buttons:
		var b := _buttons[key] as Button
		if b.button_pressed != (key == current):
			b.button_pressed = key == current


## 在 [param anchor]（全局矩形，顶栏那颗键）下面打开；开着再点就收
func toggle(anchor: Rect2) -> void:
	if visible:
		close()
		return
	visible = true
	_panel.reset_size()
	_panel.position = Vector2(anchor.position.x, anchor.end.y + 8.0) - global_position


func close() -> void:
	visible = false


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		accept_event()
		close()

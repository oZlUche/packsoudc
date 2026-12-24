## 导航稿（docs/plans/2026-12-21-navigation，作者 12-21）：基地各页顶栏【快捷导航】点开的下拉 —— 盖在页面上，不挤内容。
## 四组竖排：买卖、动手、练习和协会（设施，分法和次序看 [constant CampPages.PLACES]）、管理（科技 / 委托 / 书架 / 仓库）；一处都没列的组不露。
## 正在看的那颗按着，再点它 = 收起；没列出来的（阵营还没到营地）不摆；点外面、Esc 收起
class_name CampNav
extends Control

## 选了一页（[param key] 是 [method MetaScreen.show_tab] 认的名字）
signal picked(key: String)

const FACILITY_TEXT := {"market": "market.title", "vault": "vault.title", "gallery": "gallery.title", "stall": "stall.title", "fair": "fair.title",
	"smithy": "smithy.title", "alchemy": "alchemy.title", "nursery": "nursery.title", "canteen": "canteen.title",
	"bench": "bench.title", "puzzles": "puzzle.title", "pantheon": "pantheon.title"}
const PLACE_TEXT := {CampPages.TRADE: "meta.sub_trade", CampPages.CRAFT: "meta.sub_craft", CampPages.HALL: "meta.sub_hall"}
const MANAGE := [["tech", "meta.tab_tech"], ["commissions", "meta.tab_commissions"], ["shelf", "meta.tab_shelf"], ["warehouse", "meta.tab_warehouse"]]
const ICON_ART := "home/tabs/tab_"
const KEY_SIZE := Vector2(176, 50)
const KEY_FONT := 19
const GLYPH_W := 56.0

var _panel: StonePanel = null
var _buttons: Dictionary = {}
var _cols: Dictionary = {}


static func text_key(key: String) -> String:
	for pair in MANAGE:
		if pair[0] == key:
			return pair[1]
	return FACILITY_TEXT.get(key, "meta.camp")


static func is_facility(key: String) -> bool:
	return FACILITY_TEXT.has(key)


## 每一列：[列名, 段头字, 里面的页（次序）]
static func columns() -> Array:
	var out: Array = []
	for place: String in CampPages.PLACES:
		out.append([place, PLACE_TEXT[place], CampPages.PLACES[place]])
	out.append(["manage", "meta.nav_manage", MANAGE.map(func(p: Array) -> String: return p[0])])
	return out


## 现在列着的键，照看见的次序（按键翻页用）
func order() -> Array:
	var out: Array = []
	for c in columns():
		out.append_array((c[2] as Array).filter(func(key: String) -> bool: return _buttons.has(key)))
	return out


func _init() -> void:
	name = "CampNav"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP     # 点外面 = 收起，不漏给下面的页
	_panel = StoneKit.frame(22)
	add_child(_panel)
	var row := UiTheme.hbox(20)
	_panel.add_child(row)
	for pair in columns():
		var col := UiTheme.vbox(6)
		row.add_child(col)
		col.add_child(HeaderTag.new(UiText.t(pair[1])))
		_cols[pair[0]] = col


## 按 [param listed]（`func(key) -> bool`）补上现在列得出来的键；已有的不动
func sync(listed: Callable) -> void:
	for c in columns():
		var col := _cols[c[0]] as Control
		var at := 1     # 第 0 个是段头
		for key: String in c[2]:
			if not _buttons.has(key) and bool(listed.call(key)):
				var b := _make(key, text_key(key))
				col.add_child(b)
				col.move_child(b, at)
				_buttons[key] = b
			if _buttons.has(key):
				at += 1
		col.visible = at > 1
		var shown: Array = (c[2] as Array).filter(func(key: String) -> bool: return _buttons.has(key))
		for i in range(1, shown.size()):     # 上下键在一列里走
			var up := _buttons[shown[i - 1]] as Button
			var down := _buttons[shown[i]] as Button
			up.focus_neighbor_bottom = NodePath("../" + down.name)
			down.focus_neighbor_top = NodePath("../" + up.name)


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
	elif is_facility(key):     # 设施还没有正式图标：空图占位，程序画的那枚盖在上面
		b.icon = _blank()
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var g := CampGlyph.on(b, key)
		g.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		g.offset_right = GLYPH_W
	return b


static var _blank_icon: Texture2D = null


static func _blank() -> Texture2D:
	if _blank_icon == null:
		_blank_icon = ImageTexture.create_from_image(Image.create_empty(int(CampGlyph.SIDE), int(CampGlyph.SIDE), false, Image.FORMAT_RGBA8))
	return _blank_icon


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

## 界面统一（作者 2026-12-25 看过样张「基本可以」；规范见 docs/plans/2026-12-25-ui-unify/README.md）。
## 全游戏共用的一套：颜色、字号阶梯、四种按钮、标题牌。新界面和改材质的界面从这里取，不再各写各的色块。
## 样子都是平的（作者「按钮的样式我要平的」）：一块色加一条墨线，悬停黄铜亮边，按下变暗下沉 1 像素，不可用褪色。
class_name UiKit
extends RefCounted

#region 颜色
const INK := Color("2e2219")          ## 浅底上的字
const INK_SOFT := Color("5a4433")
const LIGHT := Color("f3ead6")        ## 深底上的字
const LINE := Color("3b2f25")         ## 墨线
const BRONZE := Color("94611e")       ## 强调只用它
const BRONZE_DARK := Color("6e4a1c")
const BRASS := Color("d4a84f")        ## 悬停和选中
const VERMILION := Color("a8322a")    ## 危险和亏损
const VERMILION_DARK := Color("6e1c16")
const GREEN := Color("4f7a3a")        ## 增益和完成
const COIN := Color("e2a92c")         ## 只跟着金币图标出现
const PRESS_SHADE := 0.22
const FADED := Color("cfc8b8")        ## 不可用的底
const FADED_INK := Color("594f42")
const FADED_LINE := Color("a59c8a")
const ON_BRONZE := Color("fff6dc")
const ON_VERMILION := Color("ffe9dc")
const PRESSED_INK := Color("f0d58a")
const NICHE := Color("4a2f1b")
const PRIMARY_OFF := Color("b99d68")
const PRIMARY_OFF_INK := Color("453115")
#endregion

#region 字号（「小」档的基准，设置里的三档照旧按倍率放大）
const SIZE_TITLE := 40
const SIZE_SUBTITLE := 30
const SIZE_NAME := 24        ## 名字和主键、次键
const SIZE_KEY := 20         ## 小键
const SIZE_BODY := 20
const SIZE_NOTE := 16        ## 13 到 17 都并到这一档
const SIZE_BIG := 56
const SIZE_READOUT := 28
#endregion

#region 材质
const STONE := &"stone"
const WOOD := &"wood"
const LEATHER := &"leather"
const PAPER := &"paper"
const BRONZE_PLATE := &"bronze"
const DARK := &"dark"
## 每种材质的 [底色, 字色]
const MATERIALS := {
	STONE: [Color("ebe8e1"), INK],
	WOOD: [Color("89572f"), LIGHT],
	LEATHER: [Color("9c4d38"), LIGHT],
	PAPER: [Color("efe3c2"), INK],
	BRONZE_PLATE: [BRONZE, ON_BRONZE],
	DARK: [Color("4a433b"), LIGHT],
}
#endregion

#region 变体名
const BUTTON_PRIMARY := &"ButtonKitPrimary"      ## 主键：青铜牌，一屏最多一个
const BUTTON_DANGER := &"ButtonKitDanger"        ## 危险的主键：朱红
const BUTTON_STONE := &"ButtonKitStone"          ## 次键，跟所在界面的材质走
const BUTTON_WOOD := &"ButtonKitWood"
const BUTTON_LEATHER := &"ButtonKitLeather"
const BUTTON_PAPER := &"ButtonKitPaper"
const BUTTON_SMALL := &"ButtonKitSmall"          ## 小键：浅底上用
const BUTTON_SMALL_DARK := &"ButtonKitSmallDark" ## 小键：深底上用
const BUTTON_NICHE := &"ButtonKitNiche"          ## 空位：凹进去的深木格（陈列柜的空格）
const BUTTON_KNOB := &"ButtonKitKnob"            ## 图标键：圆铜钮
const PLATE_WOOD := &"PanelKitPlateWood"         ## 标题牌：木挂牌、皮签、纸签（石刻题额用 StoneKit.tag，铜名牌用 UiTheme.PANEL_NAMEPLATE）
const PLATE_LEATHER := &"PanelKitPlateLeather"
const PLATE_PAPER := &"PanelKitPlatePaper"
const LABEL_TITLE := &"LabelKitTitle"
const LABEL_SUBTITLE := &"LabelKitSubtitle"
const LABEL_NAME := &"LabelKitName"
const LABEL_BODY := &"LabelKitBody"
const LABEL_NOTE := &"LabelKitNote"
const LABEL_BIG := &"LabelKitBig"
const LABEL_READOUT := &"LabelKitReadout"
const VARIATIONS := [BUTTON_PRIMARY, BUTTON_DANGER, BUTTON_STONE, BUTTON_WOOD, BUTTON_LEATHER, BUTTON_PAPER, BUTTON_SMALL, BUTTON_SMALL_DARK, BUTTON_KNOB, BUTTON_NICHE,
	PLATE_WOOD, PLATE_LEATHER, PLATE_PAPER, LABEL_TITLE, LABEL_SUBTITLE, LABEL_NAME, LABEL_BODY, LABEL_NOTE, LABEL_BIG, LABEL_READOUT]
const SECONDARY := {STONE: BUTTON_STONE, WOOD: BUTTON_WOOD, LEATHER: BUTTON_LEATHER, PAPER: BUTTON_PAPER}
const PLATES := {WOOD: PLATE_WOOD, LEATHER: PLATE_LEATHER, PAPER: PLATE_PAPER, BRONZE_PLATE: UiTheme.PANEL_NAMEPLATE}
const KNOB_SIDE := 40.0
#endregion


## 只在墨线内铺材质的中段，不把原图的框、倒角也带进来。共用主题里的纹理，仍由底色控制明暗。
class MaterialFace extends StyleBox:
	@export_storage var base: StyleBoxFlat
	@export_storage var grain: Texture2D
	@export_storage var tint: Color

	func _draw(to: RID, rect: Rect2) -> void:
		base.draw(to, rect)
		var area := rect.grow(-maxi(2, base.border_width_left))
		if not area.has_area():
			return
		var span := grain.get_size() * 0.6
		var sample := area.size * minf(2.0, minf(span.x / area.size.x, span.y / area.size.y))
		var src := Rect2((grain.get_size() - sample) * 0.5, sample)
		RenderingServer.canvas_item_add_texture_rect_region(to, area, grain.get_rid(), src, tint)


static func _surface(base: StyleBoxFlat, variation: StringName, down: bool = false) -> StyleBox:
	var art: String
	var strength: float
	match variation:
		BUTTON_WOOD, PLATE_WOOD:
			art = "kit/unify/wood_board"
			strength = 0.42
		BUTTON_PAPER, PLATE_PAPER:
			art = "kit/parchment/body"
			strength = 0.54
		BUTTON_STONE:
			art = UiTheme.ART_STONE_TAB
			strength = 0.32
		_:
			return base
	var tex := UiTheme.art_cached(art)
	if tex == null:
		return base
	var face := MaterialFace.new()
	face.base = base
	face.grain = tex
	face.tint = Color(Color.WHITE.darkened(PRESS_SHADE) if down else Color.WHITE, strength)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		face.set_content_margin(side, base.get_margin(side))
	return face


#region 登记进主题（[method UiTheme._fill] 调）
static func fill(t: Theme) -> void:
	var bold := UiPalette.cjk_font_bold()
	_key(t, BUTTON_PRIMARY, BRONZE, BRONZE_DARK, ON_BRONZE, SIZE_NAME, 2, 3, bold)
	_key(t, BUTTON_DANGER, VERMILION, VERMILION_DARK, ON_VERMILION, SIZE_NAME, 2, 3, bold)
	for m in SECONDARY:
		_key(t, SECONDARY[m], MATERIALS[m][0], LINE, MATERIALS[m][1], SIZE_NAME, 2, 3, bold)
	_key(t, BUTTON_SMALL, Color("e4d9bd"), LINE, INK, SIZE_KEY, 1, 3, bold)
	_key(t, BUTTON_SMALL_DARK, MATERIALS[DARK][0], Color("211c17"), LIGHT, SIZE_KEY, 1, 3, bold)
	_key(t, BUTTON_NICHE, NICHE, LINE, PRESSED_INK, SIZE_NAME, 3, 3, bold)
	_key(t, BUTTON_KNOB, BRONZE, BRONZE_DARK, ON_BRONZE, SIZE_KEY, 2, int(KNOB_SIDE), bold, 0)
	for m in [WOOD, LEATHER, PAPER]:
		t.set_type_variation(PLATES[m], "PanelContainer")
		var box := _flat(MATERIALS[m][0], LINE, 2, 3)
		_pad(box, 22, 6)
		t.set_stylebox("panel", PLATES[m], _surface(box, PLATES[m]))
	for row in [[LABEL_TITLE, SIZE_TITLE, UiPalette.display_font()], [LABEL_SUBTITLE, SIZE_SUBTITLE, UiPalette.display_font()],
			[LABEL_NAME, SIZE_NAME, bold], [LABEL_BODY, SIZE_BODY, null], [LABEL_NOTE, SIZE_NOTE, null],
			[LABEL_BIG, SIZE_BIG, bold], [LABEL_READOUT, SIZE_READOUT, bold]]:
		t.set_type_variation(row[0], "Label")
		t.set_font_size("font_size", row[0], row[1])
		if row[2] != null:
			t.set_font("font", row[0], row[2])


## 一种键的全部状态。[param pad_x] < 0 = 按字号算
static func _key(t: Theme, name: StringName, fill_color: Color, line: Color, ink: Color, font_px: int, border: int, radius: int, font: Font, pad_x: int = -1) -> void:
	t.set_type_variation(name, "Button")
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, font_px)
	var px := int(round(font_px * 0.9)) if pad_x < 0 else pad_x
	var py := int(round(font_px * 0.3)) if pad_x < 0 else 0
	var normal := _flat(fill_color, line, border, radius)
	_pad(normal, px, py)
	var hover := _flat(fill_color, BRASS, border + 1, radius)     # 悬停：黄铜亮边
	_pad(hover, px, py)
	var pressed := _flat(fill_color.darkened(PRESS_SHADE), line, border, radius)
	key_padding(pressed, Vector2i(px, py), true)
	var hover_pressed := pressed.duplicate() as StyleBoxFlat
	hover_pressed.border_color = BRASS
	hover_pressed.set_border_width_all(border + 1)
	# CHK-1225-34：主键不可用时留一点青铜底色，和褪色的次键分得开（科技页「正在用的做法」就是一颗不可用的主键）
	var is_primary := name == BUTTON_PRIMARY
	var off := _flat(PRIMARY_OFF if is_primary else FADED, BRONZE_DARK if is_primary else FADED_LINE, border, radius)
	_pad(off, px, py)
	t.set_stylebox("normal", name, _surface(normal, name))
	t.set_stylebox("hover", name, _surface(hover, name))
	t.set_stylebox("pressed", name, _surface(pressed, name, true))
	t.set_stylebox("hover_pressed", name, _surface(hover_pressed, name, true))
	t.set_stylebox("disabled", name, off)
	t.set_stylebox("focus", name, focus_ring(radius))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, name, ink)
	t.set_color("font_disabled_color", name, PRIMARY_OFF_INK if is_primary else FADED_INK)
	t.set_constant("h_separation", name, 6)


## 原生焦点与手柄导航同色。只画边，不盖键面或图标。
static func focus_ring(radius: int = 3) -> StyleBoxFlat:
	var ring := _flat(Color.TRANSPARENT, KeyWalk.RING, 3, radius)
	ring.draw_center = false
	ring.set_content_margin_all(0)
	return ring


## 按下后把下沿的一个像素让给上沿，按钮总高度不变。圆钮没有内边距。
static func key_padding(box: StyleBox, pad: Vector2i, down: bool) -> void:
	_pad(box, pad.x, pad.y)
	if down and pad.y > 0:
		box.content_margin_top += 1
		box.content_margin_bottom -= 1


static func _flat(bg: Color, line: Color, border: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = line
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = radius > 4
	return s


static func _pad(s: StyleBox, x: int, y: int) -> void:
	s.content_margin_left = x
	s.content_margin_right = x
	s.content_margin_top = y
	s.content_margin_bottom = y
#endregion


#region 营地的小主题
static var _camp_theme: Theme = null


## 挂在营地根上的一份小主题：营地里现成的石键（[constant UiTheme.BUTTON_STONE] 和主档）在这棵树下画成木键和青铜主键。
## 变体名不变，各页不用逐个改；局内的石键不在这棵树下，照旧是石的。字号沿用石键原来登记的
static func camp_theme() -> Theme:
	if _camp_theme != null:
		return _camp_theme
	var base := UiTheme.current()
	var t := Theme.new()
	for pair in [[UiTheme.BUTTON_STONE, BUTTON_WOOD], [UiTheme.BUTTON_STONE_PRIMARY, BUTTON_PRIMARY]]:
		var to: StringName = pair[0]
		var from: StringName = pair[1]
		t.set_type_variation(to, "Button")
		for state in base.get_stylebox_list(from):
			t.set_stylebox(state, to, base.get_stylebox(state, from))
		for key in base.get_color_list(from):
			t.set_color(key, to, base.get_color(key, from))
		t.set_font("font", to, base.get_font("font", from))
		for key in ["font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(key, to, PRESSED_INK)     # 按着的页签、选中的筛选键：亮黄铜字
	_camp_theme = t
	return t
#endregion


#region 取用
## 主键（[param danger] = 朱红）
static func primary(text: String, handler: Callable, danger: bool = false) -> Button:
	return _button(text, handler, BUTTON_DANGER if danger else BUTTON_PRIMARY)


## 次键：[param material] 传所在界面的材质
static func secondary(text: String, handler: Callable, material: StringName) -> Button:
	return _button(text, handler, SECONDARY.get(material, BUTTON_STONE))


## 小键：[param on_dark] = 摆在深底上
static func small(text: String, handler: Callable, on_dark: bool = false) -> Button:
	return _button(text, handler, BUTTON_SMALL_DARK if on_dark else BUTTON_SMALL)


## 圆铜钮：一个字或一张图标
static func knob(text: String, handler: Callable, icon: Texture2D = null) -> Button:
	var b := _button(text, handler, BUTTON_KNOB)
	b.icon = icon
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(KNOB_SIDE, KNOB_SIDE)
	return b


## 标题牌：木挂牌、皮签、纸签、铜名牌；石刻题额仍用 StoneKit.tag
static func plate(text: String, material: StringName) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = PLATES.get(material, PLATE_PAPER)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.set_tone(p, UiTheme.TONE_LIGHT if (MATERIALS[material][1] as Color) == INK else UiTheme.TONE_DARK)
	var l := label(text, LABEL_NAME)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## 一行字，按用途取字号和字体；字色跟所在的底走
static func label(text: String, role: StringName = LABEL_BODY) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l


static func _button(text: String, handler: Callable, variation: StringName) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	if handler.is_valid():
		b.pressed.connect(handler)
	return b
#endregion

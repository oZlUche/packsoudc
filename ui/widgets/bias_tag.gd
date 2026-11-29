## 出征第三屏「材料倾向」那一块的小签（作者 2026-11-28 选 A，规格 art/ui/s-material-lean）：浅羊皮底、细描边、圆角；
## 左边一枚材料标签图（无倾向 = 虚线空圈），右边名字；选中描黄铜、外圈淡金光、右边打红勾。一组里只按下一张（[ButtonGroup]）
class_name BiasTag
extends Button

const SIZE := Vector2(122, 46)
const ICON := 32.0
const FONT := 18
const INK := Color("3a2c1e")
const BG := Color("efe4c8")
const BG_ON := Color("f6e7bd")
const EDGE := Color("b9a37a")
const BRASS := Color("c9a04e")
const GLOW := Color("ffd776")
const TICK := Color("a8322a")
## 方向 → 现成的材料标签图（assets/ui/tags/）；无倾向 = 空串（画虚线空圈）
const TAG_ART := {&"mineral": "stone", &"plant": "herb", &"crafted": "crafted", &"beast": "beast_part", &"magic": "crystal"}

## 这张签是哪个方向（[constant MaterialBias.NONE] = 无倾向）
var dir: StringName = &""
var _icon_tex: Texture2D = null


func _init(p_dir: StringName = &"", p_text: String = "") -> void:
	dir = p_dir
	name = "BiasTag_" + (String(p_dir) if p_dir != &"" else "none")
	text = p_text
	toggle_mode = true
	custom_minimum_size = SIZE
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size", FONT)
	add_theme_font_override("font", UiPalette.cjk_font_bold())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		add_theme_color_override(k, INK)
	var off := _box(BG, EDGE, false)
	var on := _box(BG_ON, BRASS, true)
	add_theme_stylebox_override("normal", off)
	add_theme_stylebox_override("hover", off)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_theme_stylebox_override("pressed", on)
	add_theme_stylebox_override("hover_pressed", on)
	if TAG_ART.has(p_dir):
		_icon_tex = UiTheme.art_cached("tags/" + String(TAG_ART[p_dir]))


## 四张签排成 2×2（横隔 14、竖隔 12）
static func grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 12)
	return g


## 签的底：圆角 6、描边 2、左边让出图标的位置；选中的外加一圈淡金光（投影当光）
static func _box(bg: Color, edge: Color, glow: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0 + ICON + 8.0
	sb.content_margin_right = 26.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	if glow:
		sb.shadow_color = Color(GLOW, 0.55)
		sb.shadow_size = 5
	else:
		sb.shadow_color = Color(0, 0, 0, 0.18)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(0, 2)
	return sb


## 选中时外面那一圈黄铜（圆角跟着签）
static func _ring() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(BRASS, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(9)
	return sb


func _draw() -> void:
	var c := Vector2(10.0 + ICON * 0.5, size.y * 0.5)
	if button_pressed:
		draw_style_box(_ring(), Rect2(Vector2(-4, -4), size + Vector2(8, 8)))     # 外圈黄铜
	if _icon_tex != null:
		draw_circle(c, ICON * 0.5, Color(EDGE, 0.35))
		var h := Vector2(ICON, ICON) * 0.42
		draw_texture_rect(_icon_tex, Rect2(c - h, h * 2.0), false)
	else:
		var r := ICON * 0.45     # 无倾向：虚线空圈
		var n := 16
		for i in n:
			if i % 2 == 0:
				draw_arc(c, r, TAU * i / n, TAU * (i + 1) / n, 4, EDGE, 1.5, true)
	if button_pressed:
		var x := size.x - 20.0
		var y := size.y * 0.5
		draw_polyline(PackedVector2Array([Vector2(x - 6, y - 1), Vector2(x - 1, y + 6), Vector2(x + 8, y - 9)]), TICK, 2.5, true)     # 红勾


func _toggled(_on: bool) -> void:
	queue_redraw()

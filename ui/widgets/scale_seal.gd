## 出征第三屏选中的地图名牌下面的规模章（作者 2026-11-29 选 B，规格 art/ui/s-map-list）：浅羊皮、细描边、圆角；
## 从上到下：按规模画 1 / 2 / 3 圈的同心圆（正中实心点）、规模名、沙漏小图 + 倒计时。选中描黄铜、外加淡金光、右上红勾。
## 环数不写在章上，停上去由开局屏出悬浮窗
class_name ScaleSeal
extends Button

const SIZE := Vector2(84, 104)
const BG := Color("efe4c8")
const BG_ON := Color("f6e7bd")
const EDGE := Color("b9a37a")
const BRASS := Color("c9a04e")
const GLOW := Color("ffd776")
const LINE := Color("8f7a55")
const INK := Color("3a2c1e")
const DIM := Color("7a6548")
const TICK := Color("a8322a")
const NAME_FONT := 17
const COUNT_FONT := 13
const ICON := 40.0

## 几圈（小型 1、中型 2、大型 3）与倒计时步数（0 = 不写）
var rings: int = 1
var countdown: int = 0


func _init(p_text: String = "", p_rings: int = 1, p_countdown: int = 0) -> void:
	text = p_text
	rings = clampi(p_rings, 1, 3)
	countdown = p_countdown
	toggle_mode = true
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		add_theme_color_override(k, Color(0, 0, 0, 0))     # 字在 _draw 里自己排
	add_theme_stylebox_override("normal", _box(BG, EDGE, false))
	add_theme_stylebox_override("hover", _box(BG, EDGE, false))
	add_theme_stylebox_override("pressed", _box(BG_ON, BRASS, true))
	add_theme_stylebox_override("hover_pressed", _box(BG_ON, BRASS, true))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func _box(bg: Color, edge: Color, glow: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	if glow:
		sb.shadow_color = Color(GLOW, 0.55)
		sb.shadow_size = 5
	else:
		sb.shadow_color = Color(0, 0, 0, 0.18)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(0, 2)
	return sb


func _draw() -> void:
	var on := button_pressed
	var col := BRASS if on else LINE
	var c := Vector2(size.x * 0.5, 8.0 + ICON * 0.5)
	for i in rings:
		draw_arc(c, ICON * 0.5 * float(i + 1) / 3.0, 0.0, TAU, 40, col, 2.0, true)
	draw_circle(c, 3.0, col)
	var font := UiPalette.cjk_font_bold()
	if font != null:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT).x
		draw_string(font, Vector2((size.x - w) * 0.5, 8.0 + ICON + 6.0 + NAME_FONT * 0.85), text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT, INK)
		if countdown > 0:
			var num := str(countdown)
			var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_FONT).x
			var total := 10.0 + 4.0 + nw
			var x0 := (size.x - total) * 0.5
			var y := size.y - 8.0
			_hourglass(Vector2(x0 + 5.0, y - 5.0))
			draw_string(font, Vector2(x0 + 14.0, y), num, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_FONT, DIM)
	if on:
		var x := size.x - 14.0
		draw_polyline(PackedVector2Array([Vector2(x - 6, 12), Vector2(x - 1, 18), Vector2(x + 7, 5)]), TICK, 2.5, true)     # 右上红勾


## 沙漏小图（10 × 12）
func _hourglass(c: Vector2) -> void:
	var a := PackedVector2Array([c + Vector2(-4, -6), c + Vector2(4, -6), c + Vector2(-4, 6), c + Vector2(4, 6), c + Vector2(-4, -6)])
	draw_polyline(a, DIM, 1.4, true)


func _toggled(_on: bool) -> void:
	queue_redraw()

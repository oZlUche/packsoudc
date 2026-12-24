## 出征第三屏左栏的地图名牌（作者 2026-11-29 选 B，规格 art/ui/s-map-list）：深木竖向渐变、深棕外边 + 浅木内描、四角黄铜铜钉；
## 左边没选中是空心黄铜小圈，选中压一枚红蜡封（印浅色勾）、描边换黄铜、外加淡金光；停上去 / 焦点木头稍提亮
class_name MapPlaque
extends Button

const SIZE := Vector2(272, 56)
const FONT := 24
const WOOD_TOP := Color("6b4a30")
const WOOD_BOTTOM := Color("4f3522")
const EDGE := Color("2e1f14")
const INNER := Color("8a6a45")
const BRASS := Color("c9a04e")
const GLOW := Color("ffd776")
const INK := Color("ecdcb6")
const WAX_HI := Color("c4473b")
const WAX_LO := Color("8e2a22")
const TEXT_X := 62.0
const NAIL := 7.0
const RADIUS := 6

var cleared := false

## 报告 428 第 1 条（作者 12-03 选 A）：这一章不许带入（只带固定补给）—— 名牌右头刻一只上锁的小箱子，悬浮由屏列出补给
const LOCK_W := 22.0
var locked := false:
	set(v):
		locked = v
		queue_redraw()

## WEATHER-01：名牌右头的天候小图标（晴天没有）
var weather: WeatherMark = null

## ENDS-01：指着【手头的事】里去这张图的那一行时亮着
var pointed := false:
	set(v):
		pointed = v
		queue_redraw()

static var _wood: GradientTexture2D = null


func _init(p_text: String = "") -> void:
	text = p_text
	toggle_mode = true
	custom_minimum_size = SIZE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size", FONT)
	add_theme_font_override("font", UiPalette.cjk_font_bold())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		add_theme_color_override(k, Color(0, 0, 0, 0))     # 字在 _draw 里写在木头上面（按钮自己画的字会被木头盖住）
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = TEXT_X
	empty.content_margin_right = 16.0
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(k, empty)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## 挂上天候小图标；字给它让出位置
func hang_weather(kind: StringName) -> WeatherMark:
	weather = WeatherMark.new(kind)
	add_child(weather)
	weather.anchor_left = 1.0     # 靠右头：英文名长的牌子会变宽
	weather.anchor_right = 1.0
	weather.offset_left = -16.0 - WeatherMark.SIDE
	weather.offset_right = -16.0
	weather.offset_top = (SIZE.y - WeatherMark.SIDE) * 0.5
	weather.offset_bottom = weather.offset_top + WeatherMark.SIDE
	return weather


static func wood() -> GradientTexture2D:
	if _wood == null:
		var g := Gradient.new()
		g.set_color(0, WOOD_TOP)
		g.set_color(1, WOOD_BOTTOM)
		_wood = GradientTexture2D.new()
		_wood.gradient = g
		_wood.fill_from = Vector2(0, 0)
		_wood.fill_to = Vector2(0, 1)
		_wood.width = 4
		_wood.height = 64
	return _wood


func lit() -> bool:
	return is_hovered() or has_focus() or pointed


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if button_pressed or pointed:     # 外面一圈淡金光
		for i in 3:
			var g := StyleBoxFlat.new()
			g.draw_center = false
			g.border_color = Color(GLOW, 0.28 - 0.08 * i)
			g.set_border_width_all(2)
			g.set_corner_radius_all(RADIUS + 2 + i * 2)
			draw_style_box(g, r.grow(2.0 + i * 2.0))
	# 木头：圆角底 + 竖向渐变（四角让圆角盖住）
	var base := StyleBoxFlat.new()
	base.bg_color = WOOD_BOTTOM
	base.set_corner_radius_all(RADIUS)
	draw_style_box(base, r)
	draw_texture_rect(wood(), r.grow(-2.0), false, Color(1.5, 1.45, 1.3) if pointed else (Color(1.12, 1.12, 1.12) if lit() else Color.WHITE))
	var outer := StyleBoxFlat.new()
	outer.draw_center = false
	outer.border_color = BRASS if button_pressed or pointed else EDGE
	outer.set_border_width_all(2)
	outer.set_corner_radius_all(RADIUS)
	draw_style_box(outer, r)
	var inner := StyleBoxFlat.new()
	inner.draw_center = false
	inner.border_color = INNER
	inner.set_border_width_all(2)
	inner.set_corner_radius_all(maxi(RADIUS - 2, 0))
	draw_style_box(inner, r.grow(-2.0))
	for p in [Vector2(9, 9), Vector2(size.x - 9, 9), Vector2(9, size.y - 9), Vector2(size.x - 9, size.y - 9)]:
		draw_circle(p, NAIL * 0.5, BRASS)
		draw_circle(p + Vector2(-1, -1), NAIL * 0.18, Color(1, 1, 1, 0.45))
	var c := Vector2(32, size.y * 0.5)
	if button_pressed:     # 红蜡封：由亮到暗的几圈叠出径向渐变，印浅色勾
		var n := 8
		for i in n:
			var t := float(i) / float(n - 1)
			draw_circle(c, 20.0 * (1.0 - t * 0.85), WAX_LO.lerp(WAX_HI, t))
		draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 7), c + Vector2(9, -8)]), INK, 3.0, true)
	else:
		draw_arc(c, 7.0, 0.0, TAU, 32, BRASS, 2.0, true)
	if cleared:     # 名牌下缘的金色菱章独立于选中态，长地图名也不用缩字
		var mark := Vector2(size.x * 0.5, size.y - 6.0)
		draw_colored_polygon(PackedVector2Array([mark + Vector2(-12, 0), mark + Vector2(0, -6), mark + Vector2(12, 0), mark + Vector2(0, 6)]), GLOW)
		draw_polyline(PackedVector2Array([mark + Vector2(-4, 0), mark + Vector2(-1, 3), mark + Vector2(4, -3)]), EDGE, 2.0, true)
	var font := get_theme_font("font")
	var fs := get_theme_font_size("font_size")
	if font != null and text != "":
		var room := size.x - TEXT_X - 16.0 - (LOCK_W + 8.0 if locked else 0.0) - (WeatherMark.SIDE + 6.0 if weather != null else 0.0)
		while weather != null and fs > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 1
		var asc := font.get_ascent(fs)
		var h := font.get_height(fs)
		draw_string(font, Vector2(TEXT_X, (size.y - h) * 0.5 + asc), text, HORIZONTAL_ALIGNMENT_LEFT, room, fs, INK)
	if locked:
		_draw_lock_box(Vector2(size.x - 18.0 - LOCK_W, size.y * 0.5 - 6.0))


## 上锁的小箱子（黄铜线描）：箱身 + 箱盖一道线 + 正面一把挂锁。[param at] 是箱身左上角
func _draw_lock_box(at: Vector2) -> void:
	var body := Rect2(at, Vector2(LOCK_W, 15.0))
	draw_rect(body, BRASS, false, 2.0)
	draw_line(at + Vector2(0, 5), at + Vector2(LOCK_W, 5), BRASS, 2.0)
	var lc := at + Vector2(LOCK_W * 0.5, 9.0)
	draw_arc(lc + Vector2(0, -3), 3.0, PI, TAU, 10, INK, 1.5, true)
	draw_rect(Rect2(lc + Vector2(-4, -2), Vector2(8, 7)), INK)


func _toggled(_on: bool) -> void:
	queue_redraw()

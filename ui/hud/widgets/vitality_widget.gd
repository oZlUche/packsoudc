## 顶栏固定宽度，按上限切换单排、双排、数字。栏外保留自由排版。
extends HudWidget

const BAR_SIZE := Vector2(130, 42)
const BAR_COLS := 6
const BAR_GAP := 2.0

## 栏外一行最多几颗
const PER_ROW := 10
## 一颗心多大（小档 / 大档）与心之间的空
const HEART_SMALL := 14.0
const HEART_LARGE := 28.0
const HEART_GAP := 3.0
## 照原大能叠几行；再多就把心缩到叠起来不高过这几行
const FULL_ROWS := 2


func _init() -> void:
	super()
	_text.visible = false     # 字只用来做提示与测试，画的是心


func title() -> String:
	return "体力"


func watch() -> Array[Signal]:
	return [run.vitality.changed] as Array[Signal]


func text_of() -> String:
	return UiText.t("hud.vitality") % [run.vitality.current, run.vitality.maximum]


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP     # 停上去看提示


## 这一刻画几颗、几颗是红的（上次刷时记下的 —— 231 补充二：顶栏按住时不跟着变）
func hearts() -> Vector2i:
	return _hearts


var _hearts := Vector2i.ZERO


func heart_size() -> float:
	match tier:
		Tier.LARGE:
			return HEART_LARGE
		Tier.DOUBLE:
			return HEART_SMALL * 2.0
	return HEART_SMALL


func _bar_changed() -> void:
	_update_size()
	queue_redraw()


func _numeric() -> bool:
	return in_bar and _hearts.x > BAR_COLS * 2


## 栏外每颗心的尺寸：[constant FULL_ROWS] 行以内照档位的大小，再多就缩到总高不变
func cell_size() -> float:
	if in_bar:
		if _numeric() or _hearts.x <= 4:
			return HEART_LARGE
		return 20.0 if _hearts.x <= BAR_COLS else 19.0
	var s := heart_size()
	var rows := grid().y
	if rows <= FULL_ROWS:
		return s
	return (FULL_ROWS * s - (rows - FULL_ROWS) * HEART_GAP) / rows


## 心排成几行几列
func grid() -> Vector2i:
	var n := hearts().x
	if _numeric():
		return Vector2i.ONE
	var cols := BAR_COLS if in_bar else PER_ROW
	return Vector2i(mini(n, cols), ceili(float(n) / cols)) if n > 0 else Vector2i.ZERO


func _paint() -> void:
	# 作者 11-12：打输扣的那几颗等劈心动画落下来才变黑（[member HeartBreak.owed]）
	_hearts = Vector2i(run.vitality.maximum, mini(run.vitality.maximum, run.vitality.current + HeartBreak.owed)) if run != null else Vector2i.ZERO
	tooltip_text = _text.text
	_update_size()


func _update_size() -> void:
	if in_bar:
		custom_minimum_size = BAR_SIZE
		return
	var g := grid()
	var s := cell_size()
	var box := get_theme_stylebox("panel") if has_theme_stylebox("panel") else null
	custom_minimum_size = Vector2(g.x * s + maxi(0, g.x - 1) * HEART_GAP, g.y * s + maxi(0, g.y - 1) * HEART_GAP) \
		+ (box.get_minimum_size() if box != null else Vector2.ZERO)     # 自定最小尺寸是连底框边距在内的


## 第 [param i] 颗心的框（屏幕坐标；劈心动画落在这儿）
func heart_rect(i: int) -> Rect2:
	var s := cell_size()
	var xf := get_global_transform()
	return Rect2(xf * _heart_at(i), xf.basis_xform(Vector2(s, s)))


func _heart_at(i: int) -> Vector2:
	if in_bar:
		var s := cell_size()
		if _numeric():
			return Vector2(0, (size.y - s) * 0.5)
		var g := grid()
		var step := s + BAR_GAP
		var extent := Vector2(g) * step - Vector2.ONE * BAR_GAP
		return ((size - extent) * 0.5).round() + Vector2(i % BAR_COLS, floori(float(i) / BAR_COLS)) * step
	var margin := get_theme_stylebox("panel").get_offset() if has_theme_stylebox("panel") else Vector2.ZERO
	return margin + Vector2(i % PER_ROW, floori(float(i) / PER_ROW)) * (cell_size() + HEART_GAP)


func _draw_cell(at: Vector2, side: float, full: bool) -> void:
	if in_bar:
		var texture := UiTheme.art_cached("hud/topbar2/heart_full" if full else "hud/topbar2/heart_empty")
		if texture != null:
			draw_texture_rect(texture, Rect2(at, Vector2.ONE * side), false)
			if full:
				# 切面落在心形内部，空心保留原本的深色。
				draw_colored_polygon(PackedVector2Array([at + Vector2(0.5, 0.35) * side,
					at + Vector2(0.87, 0.40) * side, at + Vector2(0.5, 0.84) * side]), Color("82251eb0"))
				draw_arc(at + Vector2(0.30, 0.35) * side, side * 0.13, PI, 1.65 * PI, 8, Color("ffbe89"), 1.2, true)
			return
	UiPalette.draw_heart(self, at, side, UiPalette.HP if full else UiPalette.HEART_LOST)


func _draw() -> void:
	super()
	var h := hearts()
	var s := cell_size()
	if _numeric():
		# 与劈心动画共用缓存读数，所有落点都指向唯一的心。
		_draw_cell(_heart_at(0), s, h.y > 0)
		var label := "%d/%d" % [h.y, h.x]
		var font := UiPalette.cjk_font()
		var x := s + 6.0
		var width := size.x - x
		var px := 26
		while px > 10 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			px -= 1
		var baseline := (size.y + font.get_ascent(px) - font.get_descent(px)) * 0.5
		draw_string(font, Vector2(x, roundf(baseline)), label, HORIZONTAL_ALIGNMENT_LEFT, width, px, _text.get_theme_color("font_color"))
		return
	for i in h.x:
		_draw_cell(_heart_at(i), s, i < h.y)

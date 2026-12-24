## CAMP-TIDY-01：后勤图标排上各页的墨色小图（程序画，等正式图）。画在键的正中；按下去换金色，和左列页签的图标一样
class_name CampGlyph
extends Control

const SIDE := 36.0
const LINE := 2.6

var page := ""
## 不挂在键上的那几颗自己定颜色（USE-01 悬浮窗的图标行）；透明 = 看键按没按下
var tint := Color.TRANSPARENT


## 单独一颗，边长 [param side]
static func alone(p_page: String, side: float, ink: Color) -> CampGlyph:
	var g := CampGlyph.new()
	g.page = p_page
	g.tint = ink
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.custom_minimum_size = Vector2(side, side)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


static func on(b: Button, p_page: String) -> CampGlyph:
	var g := CampGlyph.new()
	g.name = "Glyph"
	g.page = p_page
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.toggled.connect(func(_on: bool): g.queue_redraw())
	return g


func _draw() -> void:
	var b := get_parent() as Button
	var ink := UiTheme.STONE_GOLD if b != null and b.button_pressed else UiTheme.INK
	var k := 1.0
	if tint.a > 0.0:
		ink = tint
		k = minf(size.x, size.y) / SIDE
	draw_set_transform((size - Vector2(SIDE, SIDE) * k) * 0.5, 0.0, Vector2(k, k))
	match page:
		"market":     # 棚子
			_fill([4, 6, 32, 6, 35, 15, 1, 15], ink)
			for x in [6.0, 14.0, 22.0, 30.0]:
				draw_circle(Vector2(x, 15.5), 4.2, ink)
			_path([5, 19, 5, 33], ink)
			_path([31, 19, 31, 33], ink)
			_path([5, 26, 31, 26], ink)
		"any":     # 两支来回的箭头：换一种也行（TECH-PAY-01）
			_path([5, 12, 30, 12], ink)
			_path([23, 5, 30, 12, 23, 19], ink)
			_path([31, 25, 6, 25], ink)
			_path([13, 18, 6, 25, 13, 32], ink)
		"vault":     # 带锁的箱子
			_fill([4, 15, 7, 7, 29, 7, 32, 15], ink)
			draw_rect(Rect2(4, 18, 28, 14), ink, false, LINE)
			draw_circle(Vector2(18, 23), 2.8, ink)
			_path([18, 23, 18, 28], ink)
		"gallery":     # 底座上的胸像
			draw_circle(Vector2(18, 8), 5.2, ink)
			_fill([9, 22, 12, 15, 24, 15, 27, 22], ink)
			_fill([13, 24, 23, 24, 23, 30, 13, 30], ink)
			_path([8, 32, 28, 32], ink)
		"stall":     # 小桌上摆着两件
			_path([2, 20, 34, 20], ink, 3.6)
			_path([7, 21, 7, 33], ink)
			_path([29, 21, 29, 33], ink)
			draw_rect(Rect2(7, 9, 9, 9), ink)
			draw_circle(Vector2(25, 13), 4.8, ink)
		"fair":     # 一串小旗
			_path([2, 6, 10, 10, 18, 11, 26, 10, 34, 6], ink)
			_fill([4, 8, 12, 11, 7, 20], ink)
			_fill([14, 11, 22, 11, 18, 22], ink)
			_fill([24, 11, 32, 8, 29, 20], ink)
			_path([2, 6, 2, 33], ink)
			_path([34, 6, 34, 33], ink)
		"smithy":     # 铁砧
			_fill([2, 10, 34, 10, 34, 15, 25, 19, 22, 19, 22, 25, 28, 31, 8, 31, 14, 25, 14, 19, 8, 17], ink)
		"alchemy":     # 烧瓶
			_path([14, 4, 14, 14, 5, 30, 31, 30, 22, 14, 22, 4], ink)
			_path([11, 4, 25, 4], ink)
			_fill([11, 22, 25, 22, 29, 29, 7, 29], ink)
		"nursery":     # 两片叶的苗
			_path([18, 32, 18, 15], ink)
			_leaf(Vector2(18, 18), Vector2(4, 9), ink)
			_leaf(Vector2(18, 15), Vector2(32, 5), ink)
			_path([8, 32, 28, 32], ink)
		"canteen":     # 锅和热气
			_fill([5, 17, 31, 17, 29, 29, 25, 32, 11, 32, 7, 29], ink)
			_path([2, 17, 34, 17], ink)
			for x in [12.0, 18.0, 24.0]:
				_path([x, 13, x + 2, 10, x - 2, 7, x, 4], ink)
		"bench":     # 棋盘上摆着两件
			for i in 4:
				_path([4 + i * 28.0 / 3.0, 4, 4 + i * 28.0 / 3.0, 32], ink, 1.8)
				_path([4, 4 + i * 28.0 / 3.0, 32, 4 + i * 28.0 / 3.0], ink, 1.8)
			draw_rect(Rect2(4, 4, 28.0 / 3.0, 56.0 / 3.0), ink)
			draw_rect(Rect2(4 + 28.0 / 3.0, 4 + 56.0 / 3.0, 56.0 / 3.0, 28.0 / 3.0), ink)
		"puzzles":     # 翻开的册子，一页缺一块
			_path([18, 9, 12, 6, 3, 6, 3, 28, 12, 28, 18, 31, 24, 28, 33, 28, 33, 6, 24, 6, 18, 9, 18, 31], ink)
			draw_rect(Rect2(7, 12, 7, 7), ink)
			draw_rect(Rect2(22, 12, 7, 7), ink, false, 1.8)
		"pantheon":     # 神殿
			_fill([18, 3, 34, 12, 2, 12], ink)
			for x in [7.0, 15.0, 21.0, 29.0]:
				_path([x, 15, x, 28], ink, 3.0)
			_path([3, 31, 33, 31], ink, 3.0)
		"tech":     # 三个点连成的枝
			_path([18, 31, 18, 19, 7, 8], ink)
			_path([18, 19, 29, 8], ink)
			for at in [Vector2(18, 30), Vector2(7, 8), Vector2(29, 8), Vector2(18, 19)]:
				draw_circle(at, 4.4, ink)
		"commission":     # 钉着的纸条
			_path([7, 9, 29, 9, 29, 32, 7, 32, 7, 8], ink)
			draw_circle(Vector2(18, 7), 3.6, ink)
			for y in [17.0, 22.0, 27.0]:
				_path([12, y, 24, y], ink, 2.0)
		"cargo":     # 捆着绳的货箱
			draw_rect(Rect2(4, 10, 28, 21), ink, false, LINE)
			_path([18, 10, 18, 31], ink)
			_path([4, 20, 32, 20], ink)
			_path([12, 9, 14, 4, 22, 4, 24, 9], ink)
		"brew":     # 横箍的木桶
			_path([10, 4, 26, 4, 31, 18, 26, 32, 10, 32, 5, 18, 10, 4], ink)
			_path([7, 12, 29, 12], ink)
			_path([7, 24, 29, 24], ink)
			_fill([16, 15, 20, 15, 20, 21, 16, 21], ink)
		"charm":     # 一张符
			_path([11, 3, 25, 3, 25, 33, 11, 33, 11, 3], ink)
			_path([18, 8, 14, 14, 22, 18, 14, 23, 18, 28], ink)


func _points(xy: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		out.append(Vector2(xy[i], xy[i + 1]))
	return out


func _path(xy: Array, ink: Color, w: float = LINE) -> void:
	draw_polyline(_points(xy), ink, w, true)


func _fill(xy: Array, ink: Color) -> void:
	draw_colored_polygon(_points(xy), ink)


func _leaf(from: Vector2, to: Vector2, ink: Color) -> void:
	var side := (to - from).orthogonal() * 0.32
	draw_colored_polygon(PackedVector2Array([from, from.lerp(to, 0.35) + side, to, from.lerp(to, 0.55) - side]), ink)

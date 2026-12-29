## 普通牌用象牙纸，信仰质变在金色回纹内铺各自的底纹。
class_name PickCardTrim
extends Control

const PAPER := "level/card_papyrus"
const INK := Color("4a3210")
const BRONZE := Color("a8782f")
const GLOW := Color("ffd678")
const CORNER := 8.0

var _lit := false
var _look: StringName
var _paper := "level/card_ivory"


func _init(look: StringName, god: StringName = &"") -> void:
	name = "Trim"
	_look = look
	if look == PickBackdrop.TEMPLE and god != &"":
		var pattern := "level/temple/" + String(god)
		if UiTheme.has_art(pattern):
			_paper = pattern
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func light(on: bool) -> void:
	_lit = on
	queue_redraw()


func _draw() -> void:
	_edge(self, _lit)
	var rect := Rect2(Vector2.ZERO, size)
	var tex := UiTheme.art_cached(_paper)
	if tex != null:
		draw_texture_rect(tex, rect, false)
	else:
		draw_rect(rect, Color("fff1d6"))
	if _look == &"":
		draw_rect(rect, INK, false, 2.0)
		draw_rect(rect.grow(-6), BRONZE, false, 1.0)
		for p: Vector2 in _corners(6):
			diamond(self, p, 4, Color("dfbb7c"), INK)
		return

	var stars := _look == PickBackdrop.STARS
	var dark := Color("242049") if stars else Color("533116")
	var body := Color("504b91") if stars else Color("b37626")
	var bright := Color("d9e3ff") if stars else Color("ffe296")
	draw_rect(rect.grow(-5), body, false, 12.0)
	draw_rect(rect, dark, false, 2.0)
	draw_rect(rect.grow(-3), bright, false, 1.0)
	draw_rect(rect.grow(-10), dark, false, 2.0)
	for p: Vector2 in _corners(5):
		if stars:
			diamond(self, p, 13, dark, bright)
			var points := PackedVector2Array()
			for i in 8:
				points.append(p + Vector2.UP.rotated(i * PI / 4) * (10 if i % 2 == 0 else 3))
			draw_colored_polygon(points, bright)
			for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
				var inward := axis if p.dot(axis) < size.dot(axis) / 2 else -axis
				draw_circle(p + inward * 22, 2.5, bright)
				draw_circle(p + inward * 32, 1.5, bright)
		else:
			# 转角回纹沿两条金边向内收束。
			var d := (size / 2 - p).sign()
			var path := PackedVector2Array()
			for offset: Vector2 in [Vector2(29, 0), Vector2(0, 0), Vector2(0, 16), Vector2(9, 16), Vector2(9, 8)]:
				path.append(p + d * offset)
			draw_polyline(path, dark, 9.0)
			draw_polyline(path, bright, 4.0)
			diamond(self, p + d * Vector2(0, 32), 5, bright, dark)


func _corners(pad: float) -> Array[Vector2]:
	return [Vector2(pad, pad), Vector2(size.x - pad, pad), size - Vector2.ONE * pad, Vector2(pad, size.y - pad)]


static func _edge(on: Control, lit: bool) -> void:
	for k in 5:
		on.draw_rect(Rect2(Vector2.ZERO, on.size).grow(2.0 + k * 3.0), Color(GLOW, 0.30 - k * 0.055) if lit else Color(0, 0, 0, 0.13 - k * 0.025), true)


## 悬浮说明板保留原草纸
static func paper(on: Control, lit: bool = false) -> void:
	var r := Rect2(Vector2.ZERO, on.size)
	_edge(on, lit)
	var tex := UiTheme.art_cached(PAPER)
	if tex != null:
		on.draw_texture_rect(tex, r, false)
	on.draw_rect(r, INK, false, 2.0)
	on.draw_rect(r.grow(-6.0), BRONZE, false, 2.0)
	on.draw_rect(r.grow(-11.0), Color(BRONZE, 0.55), false, 1.0)
	for at: Vector2 in [r.position, Vector2(r.end.x, 0), Vector2(0, r.end.y), r.end]:
		diamond(on, at, CORNER, BRONZE, INK)


static func diamond(on: CanvasItem, at: Vector2, radius: float, fill: Color, edge: Color) -> void:
	var pts := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0), at + Vector2(0, radius), at + Vector2(-radius, 0)])
	on.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	on.draw_polyline(pts, edge, 1.5, true)


## 质变牌的类别条：神殿铜色，星空靛蓝
static func ribbon_box(look: StringName) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("7a5520") if look == PickBackdrop.TEMPLE else Color("3a3672")
	box.border_color = Color("2c1a08")
	box.set_border_width_all(2)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	return box


## 牌名下面那道线，正中一颗小菱形
class Rule extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size.x * 0.5
		for end: float in [0.0, size.x]:
			draw_polyline_colors([Vector2(end, 0), Vector2(mid, 0)], [Color(BRONZE, 0.0), BRONZE], 2.0)
		PickCardTrim.diamond(self, Vector2(mid, 0), 5.0, Color("efe3c2"), BRONZE)

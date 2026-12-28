## 选牌的纸面和镶边（作者 12-27 看样图定）：质变牌是草纸、铜边、四角菱形，平时的牌只有四周的影子；指着的那张四周发亮
class_name PickCardTrim
extends Control

const PAPER := "level/card_papyrus"
const INK := Color("4a3210")
const BRONZE := Color("a8782f")
const GLOW := Color("ffd678")
const CORNER := 8.0

var _lit := false
var _papered := true


func _init(papered: bool) -> void:
	name = "Trim"
	_papered = papered
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func light(on: bool) -> void:
	_lit = on
	queue_redraw()


func _draw() -> void:
	if _papered:
		paper(self, _lit)
	else:
		_edge(self, _lit)


static func _edge(on: Control, lit: bool) -> void:
	for k in 5:
		on.draw_rect(Rect2(Vector2.ZERO, on.size).grow(2.0 + k * 3.0), Color(GLOW, 0.30 - k * 0.055) if lit else Color(0, 0, 0, 0.13 - k * 0.025), true)


## 一块草纸：牌和右边的说明板都用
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

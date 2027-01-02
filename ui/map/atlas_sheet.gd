## 局内底图跟路网一起移动，木桌保持在屏幕坐标，折痕随纸面移动。
extends RefCounted

const WOOD := preload("res://ui/map/atlas/wood.svg")
const RUINS := preload("res://ui/map/atlas/ruins.png")


static func draw(ci: CanvasItem, size: Vector2, page: Rect2, zoom: float) -> void:
	ci.draw_texture_rect(WOOD, Rect2(Vector2.ZERO, size), false)
	ci.draw_rect(Rect2(Vector2.ZERO, size), Color("31242477"))
	for t in range(22, 0, -1):
		ci.draw_rect(Rect2(page.position + Vector2(5, 12), page.size).grow(t), Color("10080512"))
	ci.draw_rect(page.grow(3), Color("94623c"))
	ci.draw_rect(page.grow(1), Color("f7da99"))
	ci.draw_rect(page, Color("e4d3b1"))
	ci.draw_texture_rect(RUINS, page, false, Color("f6f8ffae"))
	for i in range(26):
		ci.draw_rect(page.grow(-i), Color(0.35, 0.18, 0.06, 0.32 * exp(-i / 6.0)), false, 1)
	for j in range(1, 5):
		var vert := j < 4
		var axis := Vector2.RIGHT if vert else Vector2.DOWN
		var dir := Vector2(0, page.size.y) if vert else Vector2(page.size.x, 0)
		var at := page.position + axis * (page.size.x * j / 4 if vert else page.size.y / 2)
		for i in range(-28, 29):
			var col := Color("663a18") if (i < 0) == (j % 2 == 0) else Color("ffffee")
			var off := at + axis * i
			ci.draw_line(off, off + dir, Color(col, 0.173 * exp(-absf(i) / 6.7)), 1.0)
	var frame := page.grow(-32 * zoom)
	var walnut := Color("754721b9")
	ci.draw_rect(frame, walnut, false, 2, true)
	ci.draw_rect(frame.grow(-5), walnut, false, 0.9, true)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var c := frame.get_center() + frame.size * Vector2(x, y) * 0.5
			ci.draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), Color("ead19c"))
			ci.draw_circle(c, 6, walnut, false, 1.5, true)
			ci.draw_circle(c, 3, walnut, true, -1, true)
			for k in [Vector2(x, 0), Vector2(0, y)]:
				ci.draw_line(c - k * 9, c - k * 51, walnut, 4, true)
				ci.draw_circle(c - k * 55, 3, walnut)


static func pedestal(ci: CanvasItem, p: Vector2, k: float, highlight: bool) -> void:
	var ink := Color("39261c")
	var brass := Color("eab665")
	var b := p + Vector2(0, 2) * k
	if highlight:
		ci.draw_circle(b, 34 * k, Color("ffcb52"), false, 4.0, true)
	ci.draw_circle(b + Vector2(3, 5) * k, 29 * k, Color("41241166"), true, -1, true)
	ci.draw_circle(b, 29 * k, ink, true, -1, true)
	ci.draw_circle(b, 26 * k, brass, true, -1, true)
	ci.draw_circle(b, 22 * k, Color("493329"), true, -1, true)
	var q := p - Vector2(0, 65) * k
	ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-10, -9), q + Vector2(10, -9), q]), ink)
	ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-6, -8), q + Vector2(6, -8), q - Vector2(0, 2)]), brass)

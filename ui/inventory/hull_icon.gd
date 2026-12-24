## MAP07-A：一艘小船画出船身歪哪边（−1 左倾、0 放平、1 右倾）。顶栏读数和背包的切换共用
class_name HullIcon
extends Control

const INK := Color("3b2a1c")
const WATER := Color("2f86b8")
const TILT := 18.0

var low := 0:
	set(v):
		low = v
		queue_redraw()
var ink := INK:
	set(v):
		ink = v
		queue_redraw()


static func make(side: float, p_low: int = 0) -> HullIcon:
	var c := HullIcon.new()
	c.custom_minimum_size = Vector2.ONE * side
	c.size = c.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.low = p_low
	return c


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	var at := func(p: Vector2) -> Vector2: return c + (p * s).rotated(deg_to_rad(TILT * low))
	draw_colored_polygon(PackedVector2Array([at.call(Vector2(-0.44, 0.04)), at.call(Vector2(0.44, 0.04)),
		at.call(Vector2(0.28, 0.32)), at.call(Vector2(-0.28, 0.32))]), ink)
	var w := maxf(1.5, s * 0.07)
	draw_line(at.call(Vector2(0.0, 0.06)), at.call(Vector2(0.0, -0.44)), ink, w, true)
	draw_colored_polygon(PackedVector2Array([at.call(Vector2(0.07, -0.4)), at.call(Vector2(0.32, -0.06)), at.call(Vector2(0.07, -0.06))]), ink)
	draw_line(c + Vector2(-0.48, 0.42) * s, c + Vector2(0.48, 0.42) * s, WATER, w, true)

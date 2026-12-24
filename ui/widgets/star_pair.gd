## PUZZLE-01：小题的两颗星。亮的实心，没拿到的只有边
class_name StarPair
extends Control

const R := 7.0
const GAP := 18.0

var lit := 0:
	set(v):
		lit = v
		queue_redraw()


static func make(p_lit: int) -> StarPair:
	var out := StarPair.new()
	out.name = "Stars"
	out.lit = p_lit
	out.custom_minimum_size = Vector2(GAP + R * 2.0 + 4.0, R * 2.0 + 4.0)
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


func _draw() -> void:
	for i in 2:
		var points := PackedVector2Array()
		for k in 10:
			points.append(Vector2(R + 2.0 + GAP * i, R + 2.0) + Vector2.UP.rotated(TAU * k / 10.0) * (R if k % 2 == 0 else R * 0.45))
		if i < lit:
			draw_colored_polygon(points, StoneKit.GOLD)
		points.append(points[0])
		draw_polyline(points, StoneKit.GOLD if i < lit else StoneKit.DIM, 1.2, true)

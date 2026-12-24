## 少掉的一小时的钟面（HOUR-BOSS-03）：一圈 20 秒，少掉的那 5 秒是钟面上缺着的一块；打起来有一根针跟着走
class_name MissingDial
extends Control

const RADIUS := 56.0
const FACE := Color("e9dcc0")
const RIM := Color("8a6a35")
const HOLE := Color(0.10, 0.08, 0.07, 0.92)
const HAND := Color("7d2a22")

var from := -1


func _init() -> void:
	custom_minimum_size = Vector2.ONE * (RADIUS * 2.0 + 8.0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## [param p_from] = 从第几秒起少掉；负数 = 不画
func show_from(p_from: int) -> void:
	from = p_from
	visible = from >= 0
	queue_redraw()


func _draw() -> void:
	if from >= 0:
		paint(self, size * 0.5, RADIUS, from, -1.0)


## [param now] = 打到第几秒（负数 = 还没打，没有针）
static func paint(on: CanvasItem, center: Vector2, r: float, p_from: int, now: float) -> void:
	var whole := StatMath.to_float(MissingHour.ROUND)
	var gap := StatMath.to_float(MissingHour.GAP)
	on.draw_circle(center, r, RIM)
	on.draw_circle(center, r * 0.92, FACE)
	on.draw_colored_polygon(_wedge(center, r * 0.92, p_from / whole, (p_from + gap) / whole), HOLE)
	for s in int(whole):
		var d := _dir(s / whole)
		on.draw_line(center + d * r * (0.74 if s % 5 == 0 else 0.84), center + d * r * 0.92, RIM, 2.0 if s % 5 == 0 else 1.0, true)
	if now >= 0.0:
		on.draw_line(center, center + _dir(fposmod(now, whole) / whole) * r * 0.80, HAND, maxf(2.0, r * 0.05), true)
	on.draw_circle(center, r * 0.07, RIM)


static func _dir(part: float) -> Vector2:
	return Vector2.UP.rotated(TAU * part)


static func _wedge(center: Vector2, r: float, a: float, b: float) -> PackedVector2Array:
	var out := PackedVector2Array([center])
	for i in 13:
		out.append(center + _dir(lerpf(a, b, i / 12.0)) * r)
	return out

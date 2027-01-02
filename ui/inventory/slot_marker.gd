## ART-SLOT-01：每个槽独立过渡。进度线性推进，绘制时平滑，途中反向沿原路返回。
extends RefCounted

const SEC := 10.0 / 30.0
const EDGE := Color("18151e")
const INK := {"grant": Color("75ceff"), "receive": Color("ffbf5b"), "load": Color("ce9aff")}

var progress := 0.0
var active := false
var motion: Tween


func stop() -> void:
	if motion != null:
		motion.kill()
		motion = null


func update(view: Control, lit: bool) -> void:
	if active == lit and motion == null:
		return
	var host := view.get_parent()
	while host != null and not host is GameScreen:
		host = host.get_parent()
	var screen := host as GameScreen
	var settings := screen.flow.settings if screen != null and screen.flow != null else null
	var end := 1.0 if lit else 0.0
	if not UiMotion.enabled(settings):
		stop()
		progress = end
	elif active != lit:
		stop()
		if progress != end:
			motion = view.create_tween()
			motion.tween_method(_advance.bind(view), progress, end, SEC * absf(end - progress))
			motion.tween_callback(_finish)
	active = lit


func _advance(value: float, view: Control) -> void:
	progress = value
	view.queue_redraw()


func _finish() -> void:
	motion = null


## 单槽按百像素格的定稿等比缩放。同格多槽沿对角线错开，画完恢复画布。
static func paint(canvas: CanvasItem, origin: Vector2, cell: float, kind: String, phase: float, index: int, count: int) -> void:
	var side := cell if count == 1 else minf(InventoryView.marker_side(cell), cell / count)
	var offset := 0.5 if count == 1 else float(index) / (count - 1)
	var center := origin + Vector2.ONE * (side * 0.5 + (cell - side) * offset)
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * side / 100.0)
	var t := smoothstep(0.0, 1.0, phase)
	var col: Color = INK[kind]
	if kind == "load":
		_socket(canvas, t, col)
	else:
		_ring(canvas, t, col, kind == "grant")
	canvas.draw_set_transform(Vector2.ZERO)


static func _ring(canvas: CanvasItem, t: float, col: Color, outward: bool) -> void:
	# 受益收至 29，三角尖端（含描边）离外圈始终留有 4 像素以上的空隙。
	var gap := lerpf(29, 39, t) if outward else lerpf(39, 29, t)
	var face := Color("242027").lerp(col, t)
	canvas.draw_circle(Vector2.ZERO, 11.6, Color(face, 1.0 - 0.25 * t), true, -1, true)
	canvas.draw_arc(Vector2.ZERO, 13.25, 0, TAU, 64, col, 3.5, true)
	canvas.draw_arc(Vector2.ZERO, 16, 0, TAU, 64, EDGE, 2.0, true)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var mid := d * gap
		var v := d if outward else -d
		var s := d.orthogonal() * 7.2
		var tri := PackedVector2Array([mid + v * 5.7, mid - v * 4.6 + s, mid - v * 4.6 - s, mid + v * 5.7])
		canvas.draw_colored_polygon(tri.slice(0, 3), face)
		canvas.draw_polyline(tri, EDGE, 4, true)
		canvas.draw_polyline(tri, col, 1.9, true)


static func _diamond(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2.UP * r, c + Vector2.RIGHT * r, c + Vector2.DOWN * r, c + Vector2.LEFT * r, c + Vector2.UP * r])


static func _socket(canvas: CanvasItem, t: float, col: Color) -> void:
	var close := smoothstep(0.44, 1.0, t)
	var fall := smoothstep(0.0, 0.78, t)
	var seat := Vector2.UP * 20 * (1.0 - fall)
	var key := _diamond(seat, lerpf(10, 9, fall))
	canvas.draw_rect(Rect2(-15, -15, 30, 30), EDGE)
	canvas.draw_rect(Rect2(-13, -13, 26, 26), col, false, 2)
	canvas.draw_polyline(_diamond(Vector2.ZERO, 9.5), Color("71588a"), 1.7, true)
	canvas.draw_colored_polygon(key.slice(0, 4), EDGE)
	canvas.draw_polyline(key, EDGE, 4, true)
	canvas.draw_colored_polygon(key.slice(0, 4), Color("604476").lerp(col, fall))
	canvas.draw_colored_polygon(PackedVector2Array([key[3], key[0], key[1], seat]), Color("b585de").lerp(Color("f6e5ff"), fall))
	canvas.draw_polyline(key, col, 1.6, true)
	for u: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var a := u * lerpf(28, 18, close)
		var path := PackedVector2Array([a - Vector2(u.x * 9, 0), a, a - Vector2(0, u.y * 9)])
		canvas.draw_polyline(path, EDGE, 7, true)
		canvas.draw_polyline(path, col, 4, true)

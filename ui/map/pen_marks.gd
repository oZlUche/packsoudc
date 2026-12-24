## MARK-01：把小旗和打算走的路画在 [MapView] 上（屏幕坐标）。美术没到，先用色块画
class_name PenMarks
extends RefCounted

const INK := Color("2f5f9e")
const RIM := Color("f5ead0")
const WIDTH := 5.0
const DASH := 9.0
const GAP := 8.0
const POLE := Color("4a3320")
const CLOTHS: Array[Color] = [Color("c23b2e"), Color("2f6f4f"), Color("d9a02f")]
const FLAG_H := 30.0


static func draw(view: MapView, pos: Dictionary, rect: Rect2) -> void:
	var pen := view.pen
	if pen == null:
		return
	_route(view, pen, pos, rect)
	for id: int in pen.flags:
		if pos.has(id):
			flag(view, view.to_screen(pos[id]) + Vector2(-0.75, -0.6) * MapView.NODE_RADIUS, int(pen.flags[id]))


static func _route(view: MapView, pen: MapPen, pos: Dictionary, rect: Rect2) -> void:
	if pen.steps() < 1 or pen.route.any(func(id: int) -> bool: return not pos.has(id)):
		return
	var dash := int(view.pen_bill.get("dash", pen.steps()))
	for i in range(1, pen.route.size()):
		var pts := PackedVector2Array()
		for q in view.trail_step_points(pen.route[i - 1], pen.route[i], pos, rect):
			pts.append(view.to_screen(q))
		pts = MapView._trim(pts, MapView.NODE_RADIUS + 3.0, MapView.NODE_RADIUS + 3.0)
		if pts.size() < 2:
			continue
		if i <= dash:
			view.draw_polyline(pts, RIM, WIDTH + 3.0, true)
			view.draw_polyline(pts, INK, WIDTH, true)
			continue
		var d := 0.0
		var total := MapView._length(pts)
		while d < total:
			var a := MapView._point_at(pts, d)
			var b := MapView._point_at(pts, minf(d + DASH, total))
			view.draw_line(a, b, RIM, WIDTH + 3.0, true)
			view.draw_line(a, b, INK, WIDTH, true)
			d += DASH + GAP
	var goal := view.to_screen(pos[pen.route[-1]])
	view.draw_arc(goal, MapView.NODE_RADIUS + 5.0, 0.0, TAU, 48, RIM, 5.0, true)
	view.draw_arc(goal, MapView.NODE_RADIUS + 5.0, 0.0, TAU, 48, INK, 3.0, true)
	for id: int in view.pen_bill.get("locks", []):
		lock(view, view.to_screen(pos[id]) + Vector2(0.85, 0.7) * MapView.NODE_RADIUS)
	var clock: Array = view.pen_bill.get("clock", [])
	if clock.size() == pen.steps():
		view._tag_queue.append([UiText.t("pen.about" if view.pen_bill.get("timed", false) else "pen.about_free") % int(clock[-1]), goal + Vector2(0.0, MapView.NODE_RADIUS + 10.0 + MapView.TAG_H * 0.5), INK.darkened(0.25)])


## 旗杆脚在 [param foot]。三种样子：尖的、燕尾的、方的
static func flag(on: CanvasItem, foot: Vector2, kind: int, h: float = FLAG_H) -> void:
	var top := foot - Vector2(0.0, h)
	var w := h * 0.72
	var drop := h * 0.5
	var cloth: PackedVector2Array
	match kind:
		0:
			cloth = PackedVector2Array([top, top + Vector2(w, drop * 0.5), top + Vector2(0.0, drop)])
		1:
			cloth = PackedVector2Array([top, top + Vector2(w, 0.0), top + Vector2(w * 0.6, drop * 0.5), top + Vector2(w, drop), top + Vector2(0.0, drop)])
		_:
			cloth = PackedVector2Array([top, top + Vector2(w * 0.85, 0.0), top + Vector2(w * 0.85, drop), top + Vector2(0.0, drop)])
	on.draw_line(foot, top, RIM, 5.0, true)
	on.draw_colored_polygon(cloth, CLOTHS[clampi(kind, 0, CLOTHS.size() - 1)])
	cloth.append(top)
	on.draw_polyline(cloth, POLE, 1.5, true)
	on.draw_line(foot, top, POLE, 2.5, true)


static func lock(on: CanvasItem, at: Vector2) -> void:
	on.draw_circle(at, 13.0, RIM)
	on.draw_arc(at, 13.0, 0.0, TAU, 32, POLE, 1.5, true)
	on.draw_arc(at + Vector2(0.0, -2.0), 4.5, PI, TAU, 16, POLE, 2.5, true)
	on.draw_rect(Rect2(at + Vector2(-6.5, -2.0), Vector2(13.0, 9.0)), POLE)

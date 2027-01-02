## 地图和图例共用印章。半径由地图布局给出，近邻圈在印章外侧。
extends RefCounted

const INK := Color("39261c")
const PAPER := Color("f2ddaf")
const COLORS := {
	&"shop": Color("1a716c"), &"rest": Color("457341"), &"search": Color("9d671d"),
	&"search_resource": Color("754421"), &"extract": Color("475465"), &"battle": Color("a83f32"),
	&"elite": Color("9e2b55"), &"core": Color("ae241b"), &"event": Color("365e93"),
}


static func draw(ci: CanvasItem, p: Vector2, key: StringName, r: float, detail: float, visited: bool, near: bool, hover: bool) -> void:
	var style := MapNodeStyle.of(key)
	var tint: Color = style["color"]
	var fill: Color = COLORS.get(key, tint.darkened(0.38))
	var paper := PAPER
	if visited and not near and not hover:
		fill = fill.lerp(Color("756453"), 0.6)
		paper = Color("ceb990")
	var points := _shape(key)
	if near:
		var outer := r + lerpf(7.5, 9.0, detail)
		_layer(ci, p, outer, points, INK)
		_layer(ci, p, outer - 2, points, Color("ffefcb"))
		r += 2
	_layer(ci, p, r, points, fill)
	_layer(ci, p, r - 1.6, points, paper)
	if detail > 0.0:
		_layer(ci, p, r - 3.1, points, paper.lerp(fill, detail))
		_layer(ci, p, r - 4.1, points, paper)
	var tex := MapNodeStyle.icon(key)
	var glyph := fill.darkened(0.22)
	if tex != null:
		var w := r * lerpf(1.38, 1.22, detail)
		ci.draw_texture_rect(tex, Rect2(p - Vector2.ONE * w * 0.5, Vector2.ONE * w), false, glyph)
	elif ci is Control:
		var font := (ci as Control).get_theme_default_font()
		ci.draw_string(font, p + Vector2(-r, r * 0.4), String(style["glyph"]), HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r), glyph)
	if hover:
		for j in 4:
			var a := PI * 0.5 * j
			ci.draw_arc(p, r + 13, a - 0.42, a + 0.42, 16, INK, 6, true)
			ci.draw_arc(p, r + 13, a - 0.4, a + 0.4, 16, Color("ffcb52"), 3, true)


static func _shape(key: StringName) -> PackedVector2Array:
	var points := PackedVector2Array()
	match key:
		&"core":
			points = PackedVector2Array([Vector2(0,-1.23), Vector2(1.03,0), Vector2(0,1.23), Vector2(-1.03,0)])
		&"elite":
			points = PackedVector2Array([Vector2(-1,-0.75), Vector2(0,-1.09), Vector2(1,-0.75), Vector2(0.86,0.42), Vector2(0,1.17), Vector2(-0.86,0.42)])
		&"extract":
			for j in 21:
				points.append(Vector2.from_angle(PI + PI * j / 20.0))
			points.append(Vector2(1,0.95))
			points.append(Vector2(-1,0.95))
		_:
			for j in 52:
				points.append(Vector2.from_angle(TAU * j / 52.0) * (1.0 + 0.026 * sin(j * 12.73 + 0.9)))
	return points


static func _layer(ci: CanvasItem, p: Vector2, radius: float, shape: PackedVector2Array, color: Color) -> void:
	var points := Transform2D(0.0, Vector2.ONE * radius, 0.0, p) * shape
	ci.draw_colored_polygon(points, color)
	points.append(points[0])
	ci.draw_polyline(points, color, 1, true)

extends "res://docs/plans/ordinary-pick/study.gd"

var botanical := false
const QUILL = Color("704226a8")
const RED = Color("a13d29cf")
const MOSS = Color("53633d9a")


func _draw():
	parchment(0, 0, 1119, 539)
	for x in [41, 46]:
		line(x, 0, x, 539, Color("af6549a0"), 1.4)
	for y in [34, 502]:
		line(56, y, 1101, y, sepia, 1.5)
		for x in [59, 1095]:
			diamond(x, y, 6, sepia)
	if botanical:
		herbarium()
		draw_set_transform(Vector2(570, 269))
	else:
		trail()
		draw_set_transform(Vector2(949, 128), 0, Vector2(.46, .46))
	var mark = Color("995a2620") if botanical else QUILL
	for r in [102, 108, 134]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 144, mark, 2, true)
	for i in 48:
		var v = Vector2.UP.rotated(TAU * i / 48)
		draw_line(v * 113, v * (132 if i % 3 == 0 else 121), mark, 2, true)
		if i % 6 == 0:
			var tip = v * (90 if i % 12 else 157)
			var edge = v * 30 + v.orthogonal() * 20
			draw_colored_polygon([Vector2.ZERO, tip, edge], mark)
			draw_polyline(
				[Vector2.ZERO, tip, v * 30 - v.orthogonal() * 20, Vector2.ZERO], mark, 2, true
			)


func stroke(coords, c = QUILL, weight = 2.2):
	var pts = PackedVector2Array()
	for i in range(0, coords.size(), 2):
		pts.append(Vector2(coords[i], coords[i + 1]))
	draw_polyline(pts, c, weight, true)


func trail():
	var river = PackedVector2Array()
	for i in 145:
		var y = 36 + i * 3.2
		river.append(Vector2(600 + sin(y * .019) * 57 + sin(y * .047) * 16, y))
	draw_polyline(river, Color("52696377"), 12, true)
	draw_polyline(river, Color("fff0bb8f"), 6, true)
	for peak in [
		Vector3(175, 193, 82),
		Vector3(261, 203, 137),
		Vector3(352, 195, 95),
		Vector3(424, 181, 64),
		Vector3(871, 441, 71),
		Vector3(957, 446, 109)
	]:
		var h = peak.z
		draw_set_transform(Vector2(peak.x, peak.y), 0, Vector2.ONE * h / 100)
		draw_colored_polygon([Vector2(-87, 0), Vector2(0, -100), Vector2(86, 0)], Color("f1d29d"))
		draw_colored_polygon(
			[Vector2(0, -100), Vector2(86, 0), Vector2(5, -16), Vector2(-8, -43)], Color("94634659")
		)
		stroke([-87, 0, -40, -49, -31, -51, 0, -100, 24, -65, 38, -60, 86, 0])
		stroke([-33, -55, -12, -67, 0, -55, 9, -72, 29, -59])
		for j in 6:
			line(10 + j * 5, -47 + j * 6, 28 + j * 6, -23 + j * 4, QUILL, 1.3)
	draw_set_transform(Vector2.ZERO)
	for pos in [Vector2(272, 367), Vector2(740, 95), Vector2(465, 229), Vector2(693, 365)]:
		for j in 7:
			var x = pos.x + j % 4 * 29 + (j / 4) * 12
			var y = pos.y + sin(j * 3.8) * 10 + (j / 4) * 37
			draw_colored_polygon([Vector2(x - 14, y), Vector2(x, y - 38), Vector2(x + 14, y)], MOSS)
			line(x, y - 30, x, y + 8, QUILL, 2)
			for k in 3:
				stroke(
					[
						x - 9 - k * 2,
						y - 14 + k * 7,
						x,
						y - 27 + k * 7,
						x + 9 + k * 2,
						y - 14 + k * 7
					],
					MOSS
				)
	var road = Curve2D.new()
	for pt in [
		Vector2(147, 418),
		Vector2(242, 284),
		Vector2(470, 351),
		Vector2(727, 242),
		Vector2(957, 293)
	]:
		road.add_point(pt, Vector2(-78, 0), Vector2(78, 0))
		draw_circle(pt, 10, RED)
		draw_circle(pt, 5, Color("ffdfaa"))
	for d in range(0, int(road.get_baked_length()) - 9, 19):
		draw_line(road.sample_baked(d), road.sample_baked(d + 10), RED, 3.8, true)
	draw_arc(Vector2(957, 293), 25, 0, TAU, 48, RED, 2, true)
	stroke([957, 275, 957, 215, 1002, 225, 968, 241, 957, 239], RED, 4)
	draw_colored_polygon([Vector2(957, 215), Vector2(1002, 225), Vector2(957, 241)], RED)


func leaflet(base, tip, w):
	var normal = (tip - base).normalized().orthogonal()
	var edge = PackedVector2Array()
	for side in [1, -1]:
		for i in 24:
			var u = i / 24.0 if side == 1 else 1 - i / 24.0
			edge.append(base.lerp(tip, u) + normal * (sin(u * PI) * w * (side + .25 * u)))
	edge.append(base)
	draw_colored_polygon(edge, Color("65734361"))
	draw_polyline(edge, MOSS, 2.4, true)
	draw_line(base, tip, MOSS, 2, true)
	for i in range(1, 7):
		var u = i * .11
		for side in [-1, 1]:
			draw_line(
				base.lerp(tip, u),
				base.lerp(tip, u + .14) + normal * w * sin((u + .14) * PI) * side * .83,
				MOSS,
				1.3,
				true
			)


func herbarium():
	for row in range(7):
		var y = 120 + row * 48
		var left = 673 if row < 4 else 728
		line(left, y, 910 if row == 6 else 1032, y, Color("9e68394a"), 1.4)
		var x = left + 6
		while x < (852 if row == 6 else 995 - row % 3 * 49):
			var run = 31 + int(21 * sin(x * .73))
			var scribble = PackedVector2Array()
			for k in run:
				var h = sin(k * .58 + row) * 4 + sin(x + k * .93) * 3
				scribble.append(Vector2(x + k + h * .45, y - 8 - h))
			draw_polyline(scribble, QUILL, 1.9, true)
			x += run + 13
	stroke([218, 459, 300, 352, 337, 283, 359, 209, 408, 106], MOSS, 5)
	for b in [Vector2(300, 352), Vector2(337, 283), Vector2(359, 209)]:
		leaflet(b, b + Vector2(-149, -117), 32)
		leaflet(b, b + Vector2(166, -56), 31)
	leaflet(Vector2(377, 171), Vector2(448, 61), 24)
	leaflet(Vector2(132, 431), Vector2(174, 328), 24)
	stroke([472, 129, 549, 92, 615, 92], QUILL, 1.5)
	stroke([411, 332, 489, 406, 617, 406], QUILL, 1.5)
	for p in [Vector2(472, 129), Vector2(411, 332)]:
		draw_circle(p, 4, QUILL)
	draw_set_transform(Vector2(973, 435), -.23)
	for r in [32, 38]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 64, RED, 2.5, true)
	stroke([-20, 12, -4, -16, 3, -4, 9, -11, 22, 12, -20, 12], RED, 3)

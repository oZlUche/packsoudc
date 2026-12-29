extends "res://docs/plans/ordinary-pick/study.gd"


func _draw():
	parchment(0, 0, 1119, 539)
	for x in [41, 46]:
		line(x, 0, x, 539, Color("af6549a0"), 1.4)
	for y in [34, 502]:
		line(56, y, 1101, y, sepia, 1.5)
		for x in [59, 1095]:
			diamond(x, y, 6, sepia)
	draw_set_transform(Vector2(575, 269))
	var mark = Color("995a262d")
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

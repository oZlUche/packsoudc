extends "res://docs/plans/ordinary-pick/study.gd"


func _draw():
	tex("board/journal_cover", 0, 0, 1242, 614)
	for inset in [46, 51]:
		box(
			inset,
			inset,
			1242 - inset * 2,
			614 - inset * 2,
			Color.TRANSPARENT,
			6,
			2 if inset == 46 else 1,
			brass
		)
	for x in [46, 1196]:
		for y in [46, 568]:
			diamond(x, y, 13, ink)
			diamond(x, y, 10, brass)
			diamond(x, y, 6, ink)
	for y in [126, 207, 288, 369, 450, 531]:
		pin(31, y - 31, 7)
	draw_set_transform(Vector2(621, 307))
	for s in [-1, 1]:
		line(s * 149, 0, s * 400, 0, brass, 2)
		diamond(s * 405, 0, 6, brass)
		diamond(s * 164, 0, 5, light)
	for r in [107, 112, 130, 134]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 160, brass, 2 if r == 130 else 1, true)
	for i in 48:
		var v = Vector2.RIGHT.rotated(TAU * i / 48)
		draw_line(v * 116, v * (128 if i % 3 == 0 else 122), brass, 2, true)
	for i in [1, 3, 5, 7, 0, 2, 4, 6]:
		var v = Vector2.UP.rotated(TAU * i / 8)
		var tip = v * (90 if i % 2 else 148)
		for s in [-1, 1]:
			var edge = v * 30 + v.orthogonal() * s * 20
			draw_colored_polygon([Vector2.ZERO, tip, edge], light if s == 1 else sepia)
			draw_polyline([Vector2.ZERO, tip, edge, Vector2.ZERO], ink, 1.6, true)
	for r in [21, 18, 14, 7]:
		draw_circle(Vector2.ZERO, r, ink if r == 21 or r == 14 else brass, true, -1, true)

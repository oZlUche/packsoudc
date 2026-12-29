extends Node2D
# 当前试样取普通三选一的两字分类，在原牌框上沿居中。
var caption: String
var style: String
var ink := Color("472819")
var gold := Color("d9a955")
var bright := Color("fff0b4")
var paper := Color("fff2ce")
var dye: Color
var deep: Color


func facet(w, h, cut, color, y = 0):
	var pts = PackedVector2Array(
		[
			Vector2(-w + cut, -h),
			Vector2(w - cut, -h),
			Vector2(w, -h + cut),
			Vector2(w, h - cut),
			Vector2(w - cut, h),
			Vector2(-w + cut, h),
			Vector2(-w, h - cut),
			Vector2(-w, -h + cut)
		]
	)
	for i in pts.size():
		pts[i].y += y
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, color, 1, true)


func stud(x):
	var at = Vector2(x, 0)
	draw_circle(at + Vector2.DOWN, 5, ink, true, -1, true)
	draw_circle(at, 4.2, gold, true, -1, true)
	draw_circle(at - Vector2(1, 1), 2.2, bright, true, -1, true)


func leather():
	facet(68, 23, 9, ink, 2)
	facet(67, 22, 9, dye.lightened(.18))
	facet(66, 21, 9, deep, 1)
	facet(65, 20, 8, dye)
	var rng = RandomNumberGenerator.new()
	rng.seed = 42
	for i in 950:
		var at = Vector2(rng.randf_range(-60, 60), rng.randf_range(-17, 17))
		draw_line(
			at,
			at + Vector2(1.6, -.6),
			Color(1, .93, .72, .075) if i % 2 else Color(0, 0, 0, .08),
			1.0,
			true
		)
	for side in [-1, 1]:
		var y = side * 16
		draw_dashed_line(Vector2(-54, y), Vector2(54, y), Color("eac581"), 1.2, 4, true, true)
		stud(side * 53)


func plate():
	facet(83, 7, 7, ink, 1)
	facet(81, 6, 6, gold)
	facet(78, 3, 3, deep)
	facet(70, 23, 16, ink, 1)
	facet(68, 22, 16, gold)
	facet(66, 20, 15, bright)
	facet(64, 19, 14, ink, 1)
	facet(62, 17, 13, paper)
	for side in [-1, 1]:
		var at = Vector2(side * 47, 0)
		for r in [9, 7, 5]:
			draw_colored_polygon(
				[
					at + Vector2.UP * r,
					at + Vector2.RIGHT * r,
					at + Vector2.DOWN * r,
					at + Vector2.LEFT * r
				],
				ink if r == 9 else gold if r == 7 else dye
			)


func silk():
	for s in [-1, 1]:
		draw_colored_polygon(
			[
				Vector2(49 * s, -8),
				Vector2(89 * s, -8),
				Vector2(78 * s, 7),
				Vector2(89 * s, 22),
				Vector2(49 * s, 22)
			],
			deep
		)
		for y in [-4, 18]:
			draw_line(Vector2(57 * s, y), Vector2(83 * s, y), gold, 1.5, true)
		draw_colored_polygon([Vector2(49 * s, 12), Vector2(62 * s, 15), Vector2(49 * s, 22)], ink)
	facet(62, 20, 2, deep, -3)
	for x in range(-60, 61):
		var fold = cos(PI * x / 60.)
		draw_line(
			Vector2(x, -23),
			Vector2(x, 15),
			dye.lightened(maxf(0, fold) * .09).darkened(maxf(0, -fold) * .18),
			1.3
		)
	for y in [-20, 12]:
		draw_line(Vector2(-61, y), Vector2(61, y), gold, 1.6, true)


func band_edge(y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for x in range(-60, 61, 3):
		pts.append(Vector2(x, y + 4.0 * pow(x / 60.0, 2)))
	return pts


func woven():
	for s in [-1, 1]:
		var tail := PackedVector2Array(
			[
				Vector2(45 * s, -7),
				Vector2(94 * s, -4),
				Vector2(82 * s, 11),
				Vector2(91 * s, 29),
				Vector2(45 * s, 25),
				Vector2(45 * s, -7)
			]
		)
		draw_colored_polygon(tail, dye.darkened(.18))
		draw_polyline(tail, deep.darkened(.35), 1.4, true)
		for y in [-3, 22]:
			draw_line(Vector2(51 * s, y), Vector2(88 * s, y + 2.5), gold, 1.3, true)
		draw_colored_polygon(
			[Vector2(45 * s, 10), Vector2(60 * s, 17), Vector2(45 * s, 25)], deep.darkened(.55)
		)
		draw_line(Vector2(45 * s, 25), Vector2(60 * s, 17), ink, 1.2, true)

	var band := band_edge(-26)
	var lower := band_edge(14)
	lower.reverse()
	band.append_array(lower)
	band.append(band[0])
	draw_colored_polygon(band, dye)
	for x in range(-59, 60):
		var u := absf(x / 60.0)
		var offset := 4 * u * u
		var shade := .13 * exp(-pow((u - .71) / .19, 2)) - .32 * pow(u, 9)
		var tint := Color(1, .86, .54, shade) if shade > 0 else Color(0, 0, 0, -shade)
		draw_line(Vector2(x, -26 + offset), Vector2(x, 14 + offset), tint, 1)
	for y in range(-21, 10, 2):
		draw_polyline(band_edge(y), Color("ffdfa009"), 1, true)
	draw_polyline(band, deep.darkened(.25), 1.6, true)
	for y in [-22, 10]:
		draw_polyline(band_edge(y + 1), ink, .9, true)
		draw_polyline(band_edge(y), gold, 1.6, true)
		draw_polyline(band_edge(y - .6), bright, .55, true)
	for s in [-1, 1]:
		var at := Vector2(s * 40, -5)
		for r in [6, 4, 2]:
			var diamond := PackedVector2Array(
				[
					at + Vector2.UP * r,
					at + Vector2.RIGHT * r * .8,
					at + Vector2.DOWN * r,
					at + Vector2.LEFT * r * .8,
					at + Vector2.UP * r
				]
			)
			var color := gold if r == 6 else deep if r == 4 else bright
			draw_colored_polygon(diamond, color)
			draw_polyline(diamond, color, .75, true)
		draw_line(Vector2(47 * s, -5), Vector2(54 * s, -4), gold, 1, true)


func _draw():
	dye = Color("416344") if caption == "探索" else Color("973f2b")
	deep = dye.darkened(.38)
	facet(64, 22, 9, Color("31190445"), 5)
	match style:
		"leather":
			leather()
		"plate":
			plate()
		"silk":
			silk()
		"woven":
			woven()
	var font = UiPalette.cjk_font_bold()
	var at = Vector2(-48, 2 if style == "woven" else (4 if style == "silk" else 8))
	draw_string(
		font,
		at + Vector2.DOWN,
		caption,
		HORIZONTAL_ALIGNMENT_CENTER,
		96,
		23,
		Color("ffffff90") if style == "plate" else ink
	)
	draw_string(
		font, at, caption, HORIZONTAL_ALIGNMENT_CENTER, 96, 23, deep if style == "plate" else paper
	)

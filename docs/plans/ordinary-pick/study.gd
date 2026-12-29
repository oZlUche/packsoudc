extends Node2D
# Static material studies. Origin is the top left of the 1176 x 704 frame.
var mode
var slots = []
var textures = []
var ink = Color("694022")
var brass = Color("d8a85c")
var light = Color("ffe7a2")
var sepia = Color("ac7c42")


func setup(frame, p, kind):
	mode = kind
	p.steps.hide()
	var old = frame.get_theme_stylebox("panel")
	var empty = StyleBoxEmpty.new()
	for i in 4:
		empty.set_content_margin(i, old.get_content_margin(i))
	frame.add_theme_stylebox_override("panel", empty)
	p._middle.clip_contents = false
	for i in 3:
		var b = p._cards.get_child(i)
		b.top_level = true
		var pt = Vector2(56 + 366 * i, 121)
		if kind == "B":
			pt = Vector2(52 + 370 * i, 139)
		if kind in ["C", "CA"]:
			pt = Vector2(90 + 361 * i, 131)
		slots.append(pt)
		b.global_position = frame.global_position + pt
	queue_redraw()


func box(x, y, w, h, c, r = 0, border = 0, edge = Color.BLACK):
	var style = StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(r)
	style.border_color = edge
	style.set_border_width_all(border)
	draw_style_box(style, Rect2(x, y, w, h))


func shadow(rect, r = 7):
	var st = StyleBoxFlat.new()
	st.set_corner_radius_all(r)
	st.shadow_color = Color("160e0ca8")
	st.shadow_size = 20
	st.shadow_offset = Vector2(1, 11)
	st.bg_color = Color("392313")
	draw_style_box(st, rect)


func tex(path, x, y, w, h, tint = Color.WHITE):
	var art = load("res://assets/ui/" + path + ".png")
	textures.append(art)
	draw_texture_rect(art, Rect2(x, y, w, h), false, tint)


func line(x, y, a, b, c, w = 2):
	draw_line(Vector2(x, y), Vector2(a, b), c, w, true)


func diamond(x, y, r, c):
	draw_colored_polygon(
		[Vector2(x - r, y), Vector2(x, y - r), Vector2(x + r, y), Vector2(x, y + r)], c
	)


func pin(x, y, r):
	draw_circle(Vector2(x, y + 2), r + 1, Color("3b241b"), true, -1, true)
	draw_circle(Vector2(x, y), r, brass, true, -1, true)
	draw_circle(Vector2(x - 1, y - 2), r * .6, light, true, -1, true)
	line(x - r * .5, y + r * .5, x + r * .5, y - r * .5, ink, 1.5)


func parchment(x, y, w, h):
	tex("kit/parchment/body", x, y, w, h, Color("fff1d2"))
	for i in 30:
		var a = Color(0.44, 0.22, 0.05, .26 * pow(1. - i / 30., 2))
		line(x + 2, y + i, x + w - 2, y + i, a, 1)
		line(x + 2, y + h - i, x + w - 2, y + h - i, a, 1)


func scroll():
	draw_set_transform(Vector2(0, 51))
	shadow(Rect2(10, 12, 1156, 545))
	parchment(10, 10, 1156, 546)
	for y in [34, 531]:
		line(32, y, 1144, y, sepia, 1.5)
		diamond(588, y, 9, sepia)
		diamond(588, y, 5, light)
	for side in [-1, 1]:
		var x = 588 + side * 579
		for i in 40:
			line(
				x - side * (18 + i),
				11,
				x - side * (18 + i),
				555,
				Color(.25, .09, .02, .4 * pow(1. - i / 40., 2)),
				1
			)
		box(x - 14, -13, 28, 596, ink, 9)
		for y in [-22, 563]:
			box(x - 19, y, 38, 25, Color("986039"), 7, 3, ink)
			box(x - 13, y + 4, 26, 4, brass, 2)
		box(x - 26, 1, 52, 562, Color("af7944"), 7, 2, ink)
		for i in 46:
			line(
				x - 23 + i,
				6,
				x - 23 + i,
				558,
				Color("bc8851").lerp(Color("fff1c8"), sin(PI * i / 46.) * .98),
				1.6
			)
		for y in [2, 547]:
			box(x - 28, y, 56, 16, brass, 4, 2, ink)
			line(x - 24, y + 4, x + 24, y + 4, light)


func tray():
	draw_set_transform(Vector2(0, 59))
	shadow(Rect2(-4, 19, 1184, 549), 18)
	tex("kit/unify/wood_frame", -4, 12, 1184, 546)
	box(20, 36, 1136, 498, Color("914f262c"), 2, 3, Color("6b4124"))
	box(27, 43, 1122, 484, Color.TRANSPARENT, 2, 2, Color("ffdc91"))
	for x in [18, 1158]:
		for y in [31, 539]:
			box(x - 19, y - 17, 38, 34, brass, 4, 2, ink)
			pin(x, y, 7)
	for x in [340, 780]:
		box(x, -6, 56, 35, Color("976135"), 4, 2, ink)
		for j in range(3):
			box(x + 18 * j, -4, 18, 24, brass, 3, 2, ink)
			line(x + 4 + 18 * j, 2, x + 14 + 18 * j, 2, light, 4)
	for slot in slots:
		var p = slot - Vector2(0, 59)
		box(p.x - 13, p.y - 22, 358, 478, Color("ffe09c"), 10)
		box(p.x - 13, p.y - 24, 358, 477, Color("482916"), 10)
		box(p.x - 9, p.y - 17, 350, 466, Color("755038"), 6)
		box(p.x - 6, p.y - 13, 344, 459, Color("3d2c23"), 5)
		for x in [p.x + 12, p.x + 320]:
			pin(x, p.y - 9, 5)
	box(532, 535, 112, 38, Color("a96e33"), 6, 2, ink)
	box(551, 541, 74, 25, brass, 4, 2, ink)
	box(584, 548, 8, 12, ink, 4)


func book():
	draw_set_transform(Vector2(48, 0))
	shadow(Rect2(-72, 38, 1228, 602), 21)
	tex("board/journal_cover", -78, 31, 1242, 614)
	box(-61, 48, 1206, 580, Color.TRANSPARENT, 10, 2, brass)
	for i in range(5, 0, -1):
		box(-16 + i * 4, 61 + i * 4, 1118, 535, Color("cfad76"), 6, 2, ink)
	if mode == "CA":
		parchment(-17, 59, 1119, 539)
		for i in 24:
			line(1101 - i, 60, 1101 - i, 597, Color(.44, .22, .05, .19 * pow(1. - i / 24., 2)), 1)
	else:
		tex("kit/parchment/body", -17, 59, 1119, 539)
	for x in [24, 29]:
		line(x, 61, x, 598, Color("af6549"), 1.4)
	for y in [93, 561]:
		line(39, y, 1084, y, sepia, 1.5)
		diamond(1078, y, 6, sepia)
		diamond(42, y, 6, sepia)
	for i in 24:
		line(-17 + i, 60, -17 + i, 597, Color(.2, .08, .01, .34 * pow(1. - i / 24., 2)), 1.5)
	for y in [126, 207, 288, 369, 450, 531]:
		for x in [-42, 4]:
			draw_circle(Vector2(x, y), 10, ink)
		box(-48, y - 6, 58, 14, brass, 7, 2, ink)
		line(-44, y - 2, 5, y - 2, light, 3)
	for x in [980]:
		draw_colored_polygon(
			[
				Vector2(x, 584),
				Vector2(x + 52, 584),
				Vector2(x + 52, 686),
				Vector2(x + 26, 666),
				Vector2(x, 686)
			],
			Color("912f25")
		)
		for a in [x + 6, x + 46]:
			line(a, 591, a, 674, brass, 2)
		diamond(x + 26, 637, 13, brass)
		diamond(x + 26, 637, 8, Color("943220"))


func _draw():
	if mode == "A":
		scroll()
	if mode == "B":
		tray()
	if mode in ["C", "CA"]:
		book()

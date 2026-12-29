## 记录册的装订便笺。装订孔和折角跟随纸边，长说明只延长纸身。
extends RefCounted

static func paper(on: Control) -> void:
	var r := Rect2(Vector2.ZERO, on.size)
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("f7edd6")
	sheet.border_color = Color("684125")
	sheet.set_border_width_all(1)
	sheet.shadow_size = 8
	sheet.shadow_offset = Vector2(1, 4)
	sheet.shadow_color = Color(0, 0, 0, 0.42)
	on.draw_style_box(sheet, r)
	var grain := RandomNumberGenerator.new()
	grain.seed = 1234
	for i in int(r.get_area() / 54.0):
		var pos := Vector2(grain.randf_range(3, on.size.x - 3), grain.randf_range(3, on.size.y - 3))
		on.draw_circle(pos, grain.randf_range(0.35, 1.35), Color(0.37, 0.17, 0.03, grain.randf_range(0.015, 0.075)))
	for i in 16:
		on.draw_rect(r.grow(-i-1), Color(0.42, 0.21, 0.03, 0.05 * (1.0 - i / 16.0)), false)
	for x in [11, 15]:
		on.draw_line(Vector2(x, 0), Vector2(x, on.size.y), Color("bb7864"), 1.4)
	for y in [31, on.size.y - 31]:
		on.draw_circle(Vector2(12, y), 6, Color("986332"))
		on.draw_circle(Vector2(12, y - 1), 4.6, Color("e5c483"))
		on.draw_circle(Vector2(12, y), 2.8, Color("4a3120"))
	var a := r.end - Vector2(23, 0)
	var b := r.end - Vector2(0, 23)
	on.draw_colored_polygon(PackedVector2Array([a, r.end - Vector2(23, 23), b]), Color("d9bc8b"))
	on.draw_colored_polygon(PackedVector2Array([a, r.end, b]), Color("815530"))

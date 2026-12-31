## 记录册的装订便签。装订孔和折角跟随纸边，长说明只延长纸身。
extends RefCounted

static func paper(on: Control) -> void:
	var r := Rect2(Vector2.ZERO, on.size)
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("49372b")
	sheet.border_color = Color("bb8752")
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
		on.draw_line(Vector2(x, 0), Vector2(x, on.size.y), Color("bb8752a3"), 1.4)
	for y in [31, on.size.y - 31]:
		on.draw_circle(Vector2(12, y), 6, Color("986332"))
		on.draw_circle(Vector2(12, y - 1), 4.6, Color("e5c483"))
		on.draw_circle(Vector2(12, y), 2.8, Color("4a3120"))
	var a := r.end - Vector2(23, 0)
	var b := r.end - Vector2(0, 23)
	on.draw_colored_polygon(PackedVector2Array([a, r.end - Vector2(23, 23), b]), Color("d9bc8b"))
	on.draw_colored_polygon(PackedVector2Array([a, r.end, b]), Color("815530"))


## 数值和正文同字号。分档保留全部比例，只加粗本层。前面的加减号跟着数走，不留在上一行（CHK-1225-105）。
static var _tiers := RegEx.create_from_string(r"(?:(?<!\d)[+\-−] ?)?\d+(?:\.\d+)?%?(?: / \d+(?:\.\d+)?%?)+")
static var _number := RegEx.create_from_string("[0-9]")


static func paragraph(raw: String, terms: Array, step: int, most: int, fold: Callable, px: int) -> String:
	var out: PackedStringArray = []
	for line in raw.replace("。", "。\n").replace(". ", ".\n").split("\n", false):
		var text := line.strip_edges()
		if text.is_empty():
			continue
		var tiers := _tiers.search(text)
		var marked: String
		if tiers != null and tiers.get_end() == text.trim_suffix("。").trim_suffix(".").length():
			var values := tiers.get_string().split(" / ")
			if values.size() == most and step >= 1 and step <= most:
				values[step - 1] = "[b]%s[/b]" % values[step - 1]
			var prefix := text.left(tiers.get_start()).strip_edges()
			marked = Glossary.mark_rich(fold.call(prefix, px), terms) + "\n" if prefix != "" else ""
			marked += " / ".join(values) + text.substr(tiers.get_end())
		else:
			marked = Glossary.mark_rich(fold.call(text, px), terms)
		if _number.search(text) != null:
			marked = "[color=#ffce80]%s[/color]" % marked
		out.append(marked)
	return "\n".join(out)

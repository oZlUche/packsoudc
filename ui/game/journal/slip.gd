## 记录册便签与牌面飘带同色，关键词沿用本张牌的配色。
extends RefCounted

const FONT_SIZE := 24

static func paper(on: Control, ribbon: String, term := false) -> void:
	var r := Rect2(Vector2.ZERO, on.size)
	var sheet := StyleBoxFlat.new()
	match ribbon:
		"weapon":
			sheet.bg_color = Color("253747")
			sheet.border_color = Color("7999b0")
		"explore":
			sheet.bg_color = Color("253d32")
			sheet.border_color = Color("799d80")
		_:
			sheet.bg_color = Color("4b2d2b")
			sheet.border_color = Color("be8470")
	if term:
		sheet.bg_color = sheet.bg_color.darkened(0.13)
	on.draw_rect(r.grow(1.6), Color("181417"))
	sheet.set_border_width_all(2)
	sheet.shadow_size = 5
	sheet.shadow_offset = Vector2(1, 4)
	sheet.shadow_color = Color(0, 0, 0, 0.42)
	on.draw_style_box(sheet, r)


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

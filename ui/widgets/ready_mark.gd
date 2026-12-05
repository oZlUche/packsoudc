## 342 B3 起：键上挂（或摘掉）一枚「可以收了」小图 —— 贴在字后面、竖直居中；带图标的页签挂在键的右沿里。
## 苗圃熟了（nursery/ripe_mark，芽加金星）和委托能【完成】（commission/done_mark，纸条打勾加金星，作者 2026-12-05）共用
class_name ReadyMark
extends RefCounted

const DONE_ART := "commission/done_mark"


static func attach(b: Button, on: bool, side: float, art: String, tip: String, node_name: String = "ReadyMark") -> TextureRect:
	var m := b.get_node_or_null(node_name) as TextureRect
	if m == null:
		m = TextureRect.new()
		m.name = node_name
		m.texture = UiTheme.art(art)
		m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		m.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(m)
	m.visible = on
	b.tooltip_text = tip if on else ""
	var place := func() -> void:
		var bf := b.get_theme_font("font")
		var fs := b.get_theme_font_size("font_size")
		var tw := bf.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if bf != null else 0.0
		var x := minf(b.size.x * 0.5 + tw * 0.5 + 6.0, b.size.x - side - 2.0)
		if b.icon != null:
			x = b.size.x - side - 10.0
		m.position = Vector2(x, (b.size.y - side) * 0.5)
		m.size = Vector2(side, side)
	var hook := StringName("ready_mark_hooked_" + node_name)
	if not b.has_meta(hook):
		b.set_meta(hook, true)
		b.resized.connect(place)
	place.call()
	return m

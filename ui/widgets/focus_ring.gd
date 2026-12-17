## 只给一枚平键加键盘焦点外圈（QA-Action-Ledger#probe-focus）：框同 [PickKey] 的焦点框（签外一圈暗金），底色、字色、悬停都不动。
## 能按才进键盘顺序，灰着的跳过（[method sync]）。不改全局 [method UiTheme.flat_key]
class_name FocusRing
extends RefCounted


static func add(b: Button) -> Button:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = PickKey.RING
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(5)
	ring.set_expand_margin_all(PickKey.RING_GAP)
	b.add_theme_stylebox_override("focus", ring)
	b.add_theme_color_override("font_focus_color", b.get_theme_color("font_color"))
	sync(b)
	return b


## 能按 = 进键盘顺序；灰着 = 跳过（焦点正在它上面就放掉）
static func sync(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
	if b.disabled and b.has_focus():
		b.release_focus()

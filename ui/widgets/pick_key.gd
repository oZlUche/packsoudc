## 选择块里的一枚选项签（QA-Faithless-Scout，acceptance.md#star-window-pick 方案 A）。抢先选武器、借明选武器、狩猎分标共用。
## - 已选 = 深底浅字（实心）。锁定（禁用）后已选的那枚仍实心，好认出定的是哪件
## - 悬停只换边线，不填底；没选的禁用件照原来的禁用样子，失效项不显示成实心
## - 键盘焦点 = 签外一圈独立的框，和已选、悬停都不混；选择块重建后焦点回到同名的签上
## 平签本身仍是 [method UiTheme.flat_key]，这里只换已选的底和字色、加焦点框
class_name PickKey
extends RefCounted

const RING := Color("b07c12")     # 焦点框：纸面上的暗金，和已选的深棕底、悬停的深棕线都分得开
const RING_GAP := 3.0
const META_ON := &"pick_on"


## [param on] 只在「这一件是当前选的、而且现在能选」时为真（失效项传假）
static func make(text: String, on: bool, key_size: Vector2, font_size: int) -> Button:
	var ink := UiTheme.PAPER if on else UiTheme.INK_SOFT
	var b := UiTheme.flat_key(text, UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, ink, key_size, font_size)
	b.focus_mode = Control.FOCUS_ALL
	b.set_meta(META_ON, on)
	if on:
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(st, _box(LevelPickPanel.KEY_HOVER, UiTheme.INK if st.begins_with("hover") else LevelPickPanel.KEY_HOVER))
		b.add_theme_color_override("font_disabled_color", ink)
	b.add_theme_color_override("font_focus_color", ink)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = RING
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(5)
	ring.set_expand_margin_all(RING_GAP)
	b.add_theme_stylebox_override("focus", ring)
	return b


static func is_on(b: Button) -> bool:
	return b != null and bool(b.get_meta(META_ON, false))


## 重建前：焦点在 [param body] 里哪枚签上（名字；不在 = 空）
static func focused_name(body: Node) -> String:
	if body == null or not body.is_inside_tree():
		return ""
	var f := body.get_viewport().gui_get_focus_owner()
	return String(f.name) if f != null and body.is_ancestor_of(f) else ""


## 重建后：焦点放回同名的签（禁用了就不放）
static func refocus(body: Node, key_name: String) -> void:
	if key_name == "" or body == null or not body.is_inside_tree():
		return
	var k := body.find_child(key_name, true, false) as Control
	if k == null or k.focus_mode == Control.FOCUS_NONE or (k is BaseButton and (k as BaseButton).disabled):
		return
	k.grab_focus()


static func _box(fill: Color, line: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	return s

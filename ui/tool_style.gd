## 开发工具（地图制作器、试用台）共用的两边栏样式
class_name ToolStyle
extends RefCounted


## 两边栏的样式：按键和下拉有底有边，没勾的框也看得见（游戏主题的这几样是给浅色羊皮纸配的）
static func theme() -> Theme:
	var t := Theme.new()
	var looks := {"normal": [UiPalette.LINE.darkened(0.35), UiPalette.LINE], "hover": [UiPalette.LINE, UiPalette.DIM],
		"pressed": [UiPalette.LINE.lightened(0.1), UiPalette.FG], "hover_pressed": [UiPalette.LINE.lightened(0.1), UiPalette.FG],
		"disabled": [UiPalette.PANEL, UiPalette.LINE.darkened(0.35)]}
	for state: String in looks:
		var box := StyleBoxFlat.new()
		box.bg_color = looks[state][0]
		box.border_color = looks[state][1]
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		t.set_stylebox(state, "Button", box)
		t.set_stylebox(state, "OptionButton", box)
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(UiPalette.DIM)
	img.fill_rect(Rect2i(1, 1, 14, 14), UiPalette.BG)
	t.set_constant("icon_max_width", "Button", 18)
	t.set_icon("unchecked", "CheckBox", ImageTexture.create_from_image(img))
	return t


static func panel(width: int) -> PanelContainer:
	var out := PanelContainer.new()
	out.custom_minimum_size.x = width
	out.theme = theme()
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL
	style.set_content_margin_all(12)
	out.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	UiTheme.spacing(col, 8)
	out.add_child(col)
	return out

## 出生点悬浮窗（作者 2026-11-28，规格 art/ui/s-spawn-hover）：开局第三页停到一面旗上，旗右边出的小纸签（羊皮纸底，同 [NodeHintCard]）。
## 写三行：标题（「出生点·战斗」/「出生点 · 偏矿物」）、偏向那句（深黄铜粗体，没有偏向不写）、路线特点。
## 靠右放不下就放左边；移开就收。不挡鼠标（只是看）
class_name SpawnTip
extends PanelContainer

const WIDTH := 300.0
const TITLE_SIZE := 19
const BIAS_SIZE := 16
const BODY_SIZE := 16
const BIAS_COLOR := Color("8a5a1c")

## 现在说的是哪个入口（-1 = 收着）
var node_id: int = -1
var _title: Label = null
var _bias: Label = null
var _body: Label = null


func _init() -> void:
	name = "SpawnTip"
	theme_type_variation = UiTheme.PANEL_NODE_HINT
	UiTheme.set_tone(self, UiTheme.tone_of(UiTheme.PANEL_NODE_HINT))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	z_index = 20
	var col := UiTheme.vbox(4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_title = UiTheme.make_label("", TITLE_SIZE)
	_title.add_theme_font_override("font", UiPalette.cjk_font_bold())
	col.add_child(_title)
	_bias = UiTheme.make_wrapped("", BIAS_SIZE, BIAS_COLOR, WIDTH - 48.0)
	_bias.add_theme_font_override("font", UiPalette.cjk_font_bold())
	col.add_child(_bias)
	_body = UiTheme.make_wrapped("", BODY_SIZE, UiPalette.FG, WIDTH - 48.0)
	col.add_child(_body)
	for c in [_title, _bias, _body]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	visible = false


## 说入口 [param id]：旗在 [param flag]（全局坐标），旗半径 + 间隙 [param gap]；窗摆在旗右边，[param bounds] 里放不下就摆左边
func show_for(id: int, title: String, bias: String, route: String, flag: Vector2, gap: float, bounds: Rect2) -> void:
	node_id = id
	_title.text = title
	_bias.text = bias
	_bias.visible = bias != ""
	_body.text = route
	_body.visible = route != ""
	visible = true
	reset_size()
	var s := get_combined_minimum_size()
	size = s
	var x := flag.x + gap
	if x + s.x > bounds.end.x:
		x = flag.x - gap - s.x
	var y := clampf(flag.y - s.y * 0.5, bounds.position.y, maxf(bounds.position.y, bounds.end.y - s.y))
	global_position = Vector2(x, y).round()


func close() -> void:
	node_id = -1
	visible = false


func is_open() -> bool:
	return node_id >= 0 and visible


## 窗里的字（测试看）
func texts() -> Array[String]:
	var out: Array[String] = []
	for l in [_title, _bias, _body]:
		if (l as Label).visible and (l as Label).text != "":
			out.append((l as Label).text)
	return out

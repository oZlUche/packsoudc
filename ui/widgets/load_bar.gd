## 出征第二屏的分段负重条（作者 2026-11-28 选 B，规格 art/ui/s-kit-load/规格.md）：替掉棋盘下那行「负重 0 / 48　轻装」。
## 上面一行「负重 12 / 48」+ 档名（颜色同灌入色）；下面一根槽：整条 = 0 到最后一档倍数（标准 2.2 倍），按 [EncumbranceRules] 的档分段，
## 段间黄铜刻线、底色由暗往红；按「重量 ÷（末档倍数 × 上限）」从左灌，颜色跟当前档；条下每段正中写档名。
## 吃力及以上，停在条上出悬浮窗写后果（[method EncumbranceRules.effect_text]）。只管画，数由开局屏给（[method show_load]）
class_name LoadBar
extends VBoxContainer

const BAR := Vector2(330, 22)
const SLOT := Color("2c1f15")
const EDGE := Color("c9a04e")
## 段底色：从左到右逐渐变红（档多于三段时用最后一个）
const SEG_COLORS := [Color("3d2c1f"), Color("4a3018"), Color("4d2219")]
## 灌入色：轻装、吃力、超重及以上
const FILL_COLORS := [Color("d8c79c"), Color("e0a43a"), Color("c0392b")]
const HEAD_COLOR := Color("efe3c6")
const NAME_COLOR := Color("cdbb96")
const HEAD_SIZE := 16
const LEVEL_SIZE := 14
const NAME_SIZE := 11
const NAMES_H := 18.0

var _head: Label = null
var _level: Label = null
var _bar: Control = null
## 段边界（占整条的几成，含 0 与 1）、段名、灌了几成、灌入色
var _bounds: Array[float] = [0.0, 1.0]
var _names: Array[String] = []
var _fill: float = 0.0
var _fill_color: Color = FILL_COLORS[0]
## 现在是第几档（测试看）
var level: int = 0


func _init() -> void:
	name = "LoadBar"
	add_theme_constant_override("separation", 4)
	set_meta(&"exempt_bare_text", "ink")     # 226 守门：规格就是字直接写在棋盘那块皮面上（作者 11-28 选 B）
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_head = UiTheme.make_label("", HEAD_SIZE, HEAD_COLOR)
	_head.theme_type_variation = UiTheme.LABEL_BOLD
	row.add_child(_head)
	_level = UiTheme.make_label("", LEVEL_SIZE, FILL_COLORS[0])
	_level.theme_type_variation = UiTheme.LABEL_BOLD
	_level.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_level)
	_bar = Control.new()
	_bar.name = "Bar"
	_bar.custom_minimum_size = Vector2(BAR.x, BAR.y + NAMES_H)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.draw.connect(_draw_bar)
	add_child(_bar)


## 重量 [param weight]、上限 [param cap]、规则 [param rules] → 画出来
func show_load(weight: int, cap: int, rules: EncumbranceRules) -> void:
	level = rules.level_of(weight, cap)
	var top := rules.levels[-1].over if not rules.levels.is_empty() else 1.0
	_bounds = [0.0]
	_names = [rules.name_of(0)]
	for i in rules.levels.size():
		var r := rules.levels[i]
		if r.over >= top:
			break     # 最后一档（寸步难行）是整条的右端，不另画一段
		_bounds.append(r.over / top)
		_names.append(rules.name_of(i + 1))
	_bounds.append(1.0)
	_fill = clampf(float(weight) / (top * float(maxi(cap, 1))), 0.0, 1.0)
	_fill_color = FILL_COLORS[mini(level, FILL_COLORS.size() - 1)]
	_head.text = UiText.t("setup.load_head") % [weight, cap]
	_level.text = rules.name_of(level)
	_level.add_theme_color_override("font_color", _fill_color)
	_bar.tooltip_text = rules.effect_text(level) if level > 0 else ""
	_bar.queue_redraw()


## 条上方那一行（测试看）
func head_text() -> String:
	return "%s %s" % [_head.text, _level.text]


func segment_names() -> Array[String]:
	return _names


func fill_ratio() -> float:
	return _fill


func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, BAR)
	var font := get_theme_font("font", "Label")
	for i in _bounds.size() - 1:
		var seg := Rect2(r.position.x + r.size.x * _bounds[i], r.position.y, r.size.x * (_bounds[i + 1] - _bounds[i]), r.size.y)
		_bar.draw_rect(seg, SEG_COLORS[mini(i, SEG_COLORS.size() - 1)])
		if font != null and i < _names.size():
			var fs := UiTheme.sz(NAME_SIZE)
			var w := font.get_string_size(_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_bar.draw_string(font, Vector2(seg.get_center().x - w * 0.5, r.end.y + 4.0 + float(fs)), _names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, NAME_COLOR)
	if _fill > 0.0:
		_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * _fill, r.size.y)), _fill_color)
	for i in range(1, _bounds.size() - 1):
		var x := r.size.x * _bounds[i]
		_bar.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), EDGE, 2.0)
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = EDGE
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.anti_aliasing = true
	_bar.draw_style_box(box, r)

## 433（作者 12-05 选 C1）：羊皮纸上的一条墨线条目 —— 事件屏的选项。
## 左边一个墨线圆圈写编号（= 按数字键选它的那个数；没有编号画一枚小墨菱形），字下面一道手绘的墨线；
## 悬停 / 焦点 / 按下时圈、字、线一起变朱红，线也加粗；不能选的整条淡下去。
## 字色、留白在主题变体 [constant UiTheme.BUTTON_INK_OPTION] 里，这里只画圈和线。宽度随容器，线按宽画、不拉伸贴图
class_name InkOption
extends Button

const RING_R := 14.0
const RING_X := 18.0
const MARK_SIZE := 17
const RULE_GAP := 4.0

## 圈里写的字（"1"…"9"）；空 = 画小菱形
var mark := ""
## SEEN-01：上回选的是这一条，右边画一个小脚印
var stepped := false
const STEP_W := 30.0


static func make(p_text: String, handler: Callable, p_mark: String = "") -> InkOption:
	var b := InkOption.new()
	b.text = p_text
	b.mark = p_mark
	b.theme_type_variation = UiTheme.BUTTON_INK_OPTION
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(handler)
	return b


const GAIN_INK := Color("4a6a24")
const DEAL_PX := 18
const DEAL_ICON := 22
const DEAL_GAP := 14.0

## 行尾那一段（付出 → 得到）占多宽，没有是 0
var deal_w := 0.0


## 作者 12-25：付出（朱红）→ 得到（绿）写在这一行的末尾，靠右；[param lack] = 缺的那样东西，写在付出的位置
func set_deal(pay: Array[Dictionary], gain: Array[Dictionary], lack: String = "") -> void:
	var line := UiTheme.hbox(10)
	line.name = "Deal"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_END
	if lack != "":
		line.add_child(deal_bit({"icon": "", "text": lack}, UiTheme.INK_SOFT, DEAL_PX))
	else:
		for row in pay:
			line.add_child(deal_bit(row, UiTheme.INK_CRIMSON, DEAL_PX))
	if not gain.is_empty():
		if line.get_child_count() > 0:
			line.add_child(deal_bit({"icon": "", "text": "→"}, UiTheme.INK_SOFT, DEAL_PX))
		for row in gain:
			line.add_child(deal_bit(row, GAIN_INK, DEAL_PX))
	add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_right = -6.0
	line.offset_bottom = -RULE_GAP
	deal_w = line.get_combined_minimum_size().x + DEAL_GAP


const NAME_MIN := 17
## 名字缩到原来的几成以下，就和别的选项明显不一样大了
const NAME_KEEP := 0.9


## 名字放不下 [param room] 先缩字号，缩到 [constant NAME_MIN] 还不够就折成两行，不裁字
func fit_name(room: float) -> void:
	TextFit.shrink_button_to(self, room, NAME_MIN)
	var face := get_theme_font("font")
	if face == null or face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x <= room:
		clip_text = true
		return
	if room < deal_w:     # 行尾那段比名字还占地方：挪到下一行，名字照样写一整行
		give_line(room)
		return
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kept = deal_w
	var box := get_theme_stylebox("normal").duplicate() as StyleBox
	box.content_margin_right = box.content_margin_right + deal_w
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, box)


## 名字给行尾那段让得太多时，挪下去要多占几高；不用挪是 0（CHK-1225-67）
func cramped() -> float:
	var full := int(get_meta(TextFit.BASE_META, 0))
	var now := get_theme_font_size("font_size")
	if deal_w <= 0.0 or now >= full * NAME_KEEP:
		return 0.0
	var face := get_theme_font("font")
	var taller := face.get_height(full) - face.get_height(now) if face != null else 0.0     # 字也跟着变高
	return (get_node("Deal") as Control).get_combined_minimum_size().y + taller


## 行尾那段挪到下一行，名字独占一整行。[param room] = 原先留给名字的宽
func give_line(room: float) -> void:
	_drop_deal()
	autowrap_mode = TextServer.AUTOWRAP_OFF
	fit_name(room + _dropped)


var _dropped := 0.0
## 挪下去的那一行多高：脚印跟着名字那一行，不压在它上面
var _line_h := 0.0
## 折成两行时给行尾那段空出的右边距，挪走时要还回来
var _kept := 0.0


func _drop_deal() -> void:
	_dropped = deal_w
	deal_w = 0.0
	var line := get_node("Deal") as Control
	var tall := line.get_combined_minimum_size().y
	_line_h = tall
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_right = -6.0
	line.offset_bottom = -RULE_GAP - 4.0
	line.offset_top = line.offset_bottom - tall
	var box := get_theme_stylebox("normal").duplicate() as StyleBox
	box.content_margin_bottom = box.content_margin_bottom + tall
	box.content_margin_right -= _kept
	_kept = 0.0
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, box)
	remove_theme_font_size_override("font_size")


## 付出或得到的一样：图标 + 字
static func deal_bit(row: Dictionary, ink: Color, px: int) -> Control:
	var line := UiTheme.hbox(5)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = null
	var art := String(row["icon"])
	if art != "":
		tex = MapNodeStyle.icon(StringName(art.trim_prefix("@"))) if art.begins_with("@") else UiTheme.art_cached(art)
	if tex != null:
		var pic := UiTheme.picture(tex, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		pic.custom_minimum_size = Vector2.ONE * DEAL_ICON
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if art.begins_with("@"):
			pic.modulate = ink
		line.add_child(pic)
	var words := UiTheme.make_label(String(row["text"]), px, ink)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(words)
	return line


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func lit() -> bool:
	var m := get_draw_mode()
	return not disabled and (m == DRAW_HOVER or m == DRAW_PRESSED or m == DRAW_HOVER_PRESSED or has_focus())


func _ink() -> Color:
	if disabled:
		return Color(UiTheme.INK, 0.4)
	return UiTheme.INK_CRIMSON if lit() else UiTheme.INK


func _draw() -> void:
	var col := _ink()
	var mid := Vector2(RING_X, size.y * 0.5 - 1.0)
	if mark != "":
		draw_arc(mid, RING_R, 0.0, TAU, 40, col, 1.6, true)
		var f := UiPalette.cjk_font()
		var fs := UiTheme.sz(MARK_SIZE)
		var w := f.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(mid.x - w * 0.5, mid.y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	else:
		var r := 5.0
		draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -r), mid + Vector2(r, 0), mid + Vector2(0, r), mid + Vector2(-r, 0)]), col)
	if stepped:
		_step(Vector2(size.x - STEP_W * 0.5 - deal_w, mid.y - _line_h * 0.5), Color(col, col.a * 0.75))
	var x0 := float(UiTheme.INK_OPTION_INDENT)
	var y := size.y - RULE_GAP
	var line_col := col if lit() else Color(col, 0.35 if not disabled else 0.2)
	_rule(Vector2(x0, y), Vector2(size.x - 6.0, y), line_col, 2.0 if lit() else 1.2)


## 一只斜着的脚印：前掌、后跟、五个趾头
func _step(at: Vector2, col: Color) -> void:
	draw_set_transform(at, 0.35, Vector2.ONE * 1.35)
	for part: Array in [[Vector2(0, -2), Vector2(4.2, 5.0)], [Vector2(0.6, 7), Vector2(3.0, 3.6)]]:
		var pts := PackedVector2Array()
		for i in 16:
			pts.append(part[0] + (part[1] as Vector2) * Vector2.from_angle(TAU * i / 16.0))
		draw_colored_polygon(pts, col)
	for i in 5:
		draw_circle(Vector2(-4.4 + 2.1 * i, -8.0 - [0.4, 1.4, 1.6, 1.0, -0.4][i]), [1.5, 1.25, 1.15, 1.05, 0.95][i], col, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


## 一道手绘墨线：沿线轻轻起伏（按条目的位置取相位，几条线不一样），宽度变了只是多画几段，不拉伸
func _rule(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var length := b.x - a.x
	if length <= 0.0:
		return
	var seed_ := float(get_index()) * 1.7 + 0.4
	var steps := maxi(8, int(length / 12.0))
	var pts := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var x := a.x + length * t
		pts.append(Vector2(x, a.y + 0.8 * sin(x * 0.045 + seed_) + 0.5 * sin(x * 0.11 + seed_ * 2.0)))
	draw_polyline(pts, col, w, true)

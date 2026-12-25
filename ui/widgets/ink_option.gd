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


## 作者 12-25（草图 event.html）：右边两栏小牌，先付出后得到；没有的那一栏空着，几条选项上下对齐
const PAY_W := 128.0
const GAIN_W := 152.0
const CHIP_FONT := 16
const CHIP_ICON := 18
const CHIP_PAY := [Color("eed3b4"), Color("b98a5c")]
const CHIP_GAIN := [Color("dfe3c0"), Color("9aa877")]


## [param pay] / [param gain]：[EventDeal] 的两栏；[param lack] = 缺的那样东西（写在付出那一栏，虚着）
func set_deal(pay: Array[Dictionary], gain: Array[Dictionary], lack: String = "") -> void:
	var tall := 0.0
	for col in 2:
		var rows := pay if col == 0 else gain
		var box := UiTheme.vbox(3)
		box.name = "Pay" if col == 0 else "Gain"
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		if col == 0 and lack != "":
			box.add_child(_chip({"icon": "", "text": lack}, [Color(CHIP_PAY[0], 0.0), CHIP_PAY[1]], PAY_W))
		else:
			for row in rows:
				box.add_child(_chip(row, CHIP_PAY if col == 0 else CHIP_GAIN, PAY_W if col == 0 else GAIN_W))
		add_child(box)
		box.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		box.offset_left = -GAIN_W - (PAY_W if col == 0 else 0.0)
		box.offset_right = -GAIN_W if col == 0 else 0.0
		box.offset_bottom = -RULE_GAP
		tall = maxf(tall, box.get_combined_minimum_size().y)
	custom_minimum_size.y = maxf(custom_minimum_size.y, tall + 12.0)


const NAME_MIN := 17


## 名字放不下 [param room] 先缩字号，缩到 [constant NAME_MIN] 还不够就折成两行，不裁字
func fit_name(room: float) -> void:
	TextFit.shrink_button_to(self, room, NAME_MIN)
	var face := get_theme_font("font")
	if face == null or face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x <= room:
		clip_text = true
		return
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var box := get_theme_stylebox("normal").duplicate() as StyleBox
	box.content_margin_right = box.content_margin_right + (PAY_W + GAIN_W if has_node(^"Pay") else 0.0)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, box)


static func _chip(row: Dictionary, look: Array, width: float) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var skin := StyleBoxFlat.new()
	skin.bg_color = look[0]
	skin.border_color = look[1]
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(3)
	skin.content_margin_left = 6
	skin.content_margin_right = 6
	UiTheme.box_panel(p, skin)
	var line := UiTheme.hbox(4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(line)
	var tex: Texture2D = null
	var icon := String(row["icon"])
	if icon != "":
		tex = MapNodeStyle.icon(StringName(icon.trim_prefix("@"))) if icon.begins_with("@") else UiTheme.art_cached(icon)
	if tex != null:
		var pic := UiTheme.picture(tex, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		pic.custom_minimum_size = Vector2.ONE * CHIP_ICON
		if icon.begins_with("@"):
			pic.modulate = UiTheme.INK
		line.add_child(pic)
	var text := UiTheme.make_label(String(row["text"]), CHIP_FONT, UiTheme.INK)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TextFit.shrink_label(text, width - 20.0 - (CHIP_ICON + 4.0 if tex != null else 0.0), UiTheme.sz(CHIP_FONT), 12)
	line.add_child(text)
	return p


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
		_step(Vector2(size.x - STEP_W * 0.5 - (PAY_W + GAIN_W if has_node(^"Pay") else 0.0), mid.y), Color(col, col.a * 0.75))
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

## 乙 石刻小签（UI替换美术 kit，作者 18:27 选乙）：刻进石板的签，选中凹下去再加一道红线（`kit/chip_*`）。设置屏用：
## - 选项签（窗口 / 分辨率 / 底色 / 光标）：toggle_mode，一组里只有一个 on；宽 = 粗体字宽 + 38，底色签左边多 24 放色样（[member swatch]）；
## - 开关行（[member check] = true）：chip_normal 拉满整行，左头印 `kit/check_on` / `check_off`，字左对齐从 48 起；
## - 目录条（[method entry]，百科左栏）：`kit/entry_*` 高 36、字 17 左对齐从 14 起，正在看的那页 = entry_on（书签）。
## 字由这里画（普通态宋体、选中态粗体，按两态里宽的那个留宽）
class_name StoneChip
extends Button

const ART := "kit/chip_"
const CHECK_ART := "kit/check_"
const LAYOUT := "kit/layout"
const STATES := ["normal", "hover", "pressed", "disabled"]
const HEIGHT := 40.0
const FONT_SIZE := 18
## 底色签：色样 14 × 14，左 14、上 13；字往右让 24
const SWATCH := 14.0
const SWATCH_AT := Vector2(14, 13)
const SWATCH_ROOM := 24.0
const SWATCH_LINE := Color(0.937, 0.902, 0.824, 0.4)
## 开关行：印左 10、竖直居中；字从 48 起
const CHECK_X := 10.0
const CHECK_TEXT_X := 48.0
const PAD_X := 19.0
const ENTRY_ART := "kit/entry_"
const ENTRY_HEIGHT := 36.0
const ENTRY_FONT := 17
const ENTRY_TEXT_X := 14.0

## 开关行（左头印、字左对齐）
var check := false
## 目录条（entry 图、字左对齐）
var is_entry := false
## 底色签的色样（透明 = 没有）
var swatch := Color(0, 0, 0, 0):
	set(v):
		swatch = v
		_fit()
		queue_redraw()

var _colors := {}
var _boxes := {}
## 焦点框的颜色（透明 = 不画，签也不拿键盘焦点：默认如此）
var _ring := Color(0, 0, 0, 0)


## 选项签：[param p_swatch] 给了就是底色签
static func make(p_text: String, handler: Callable, p_swatch: Color = Color(0, 0, 0, 0)) -> Button:
	var b := StoneChip.new()
	b.text = p_text
	b.toggle_mode = true
	b._dress()
	b.swatch = p_swatch
	b.pressed.connect(handler)
	return b


## 开关行：拉满整行，左头印表示开 / 关
static func toggle(p_text: String, handler: Callable) -> Button:
	var b := StoneChip.new()
	b.check = true
	b.text = p_text
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b._dress()
	b.pressed.connect(handler)
	return b


## 目录条：拉满一栏，正在看的那页按下（[method set_pressed_no_signal]）= 书签
static func entry(p_text: String, handler: Callable) -> Button:
	var b := StoneChip.new()
	b.is_entry = true
	b.text = p_text
	b.toggle_mode = true
	b.clip_text = true     # 长标题不撑宽左栏
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b._dress()
	b.pressed.connect(handler)
	return b


## 换某一态的字色（[param state]：normal / hover / pressed / disabled / on）—— 放在深底上的灰签要浅字（神坛石碑）
func set_state_ink(state: String, ink: Color) -> void:
	_colors[state] = ink
	queue_redraw()


## QA-Faithless-Scout：某个窗口自己要键盘焦点时才开 —— 签能拿焦点，拿着时沿边画一道 [param ring] 色的框；
## 透明 = 关（回到默认：不拿焦点、不画框）。不改石片主题
func focus_ring(ring: Color) -> void:
	_ring = ring
	focus_mode = Control.FOCUS_ALL if ring.a > 0.0 else Control.FOCUS_NONE
	if not focus_entered.is_connected(queue_redraw):
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
	queue_redraw()


## 焦点框开着吗
func has_focus_ring() -> bool:
	return _ring.a > 0.0


## 385（作者定局内石刻）：换一套底 —— [param art] 平时 / 悬停 / 停用，[param on_art] 选中（九宫格边距读同名 json）；
## 字色按两张图 json 的 `tone`（浅底墨字、深底浅字）。缺图不动
func restone(art: String, on_art: String) -> void:
	var tex := UiTheme.art_cached(art)
	var on_tex := UiTheme.art_cached(on_art)
	if tex == null or on_tex == null:
		return
	for state in _boxes:
		var name_ := on_art if state == "on" else art
		var m: Array = UiTheme.art_meta(name_).get("margin", [10, 10, 10, 10])
		var box := _boxes[state] as StyleBoxTexture
		box.texture = on_tex if state == "on" else tex
		box.texture_margin_left = float(m[0])
		box.texture_margin_top = float(m[1])
		box.texture_margin_right = float(m[2])
		box.texture_margin_bottom = float(m[3])
		box.set_expand_margin_all(0.0)
		var light := UiTheme.art_tone(name_) == UiTheme.TONE_LIGHT
		_colors[state] = UiTheme.STONE_INK if light else UiTheme.TENT_SIGN_INK
	_colors["hover"] = _colors["normal"]
	_colors["disabled"] = Color(_colors["normal"], 0.64)
	queue_redraw()


## 258：按字号档放大（签高不变，40 高放得下大档 23 号）
func _font_size() -> int:
	return UiTheme.sz(ENTRY_FONT if is_entry else FONT_SIZE)


func _dress() -> void:
	var spec: Dictionary = UiTheme.art_meta(LAYOUT).get("entry" if is_entry else "chip", {})
	var m: Array = spec.get("nine_slice_margin", [32, 18, 14, 18] if is_entry else [18, 18, 24, 18])
	var art_base := ENTRY_ART if is_entry else ART
	var cols: Dictionary = spec.get("label", {}).get("colors", {})
	for state in STATES + ["on"]:
		_colors[state] = Color(String(cols.get(state, "#2e2219")))
	custom_minimum_size.y = ENTRY_HEIGHT if is_entry else HEIGHT
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_NONE
	# 宽按普通、粗体两态里宽的那个留（QA-Trial-Viewport P3：大字「探 1」宋体比粗体宽 1 像素，按粗体留宽就画不下数字）：
	# 主题字体换成这段字量出来更宽的那一款，Button 自己按它量最小宽；字本身由 _draw 画（主题字色全透明）。
	# 改字、改字号都会重量最小宽（minimum_size_changed），这时再挑一次
	add_theme_font_size_override("font_size", _font_size())
	_pick_measure_font()
	if not minimum_size_changed.is_connected(_pick_measure_font):
		minimum_size_changed.connect(_pick_measure_font)
	for state in STATES + ["on"]:
		var name_: String = state
		if check and state == "on":
			name_ = "normal"     # 开关行：开不开看印，底一直是平的
		var tex := UiTheme.art_cached(art_base + name_)
		if tex == null:
			tex = UiTheme.art_cached(art_base + "normal")
		_boxes[state] = UiTheme.nine_box(tex, m, [PAD_X, 0.0, PAD_X, 0.0], 6.0)     # 高由 [constant HEIGHT] 定，不按图边撑
	add_theme_stylebox_override("normal", _boxes["normal"])
	add_theme_stylebox_override("hover", _boxes["hover"])
	add_theme_stylebox_override("pressed", _boxes["on"])
	add_theme_stylebox_override("hover_pressed", _boxes["on"])
	add_theme_stylebox_override("disabled", _boxes["disabled"])
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color", "font_focus_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	_fit()


## 量宽用的字体：这段字普通态（宋体）和选中态（粗体）哪个宽用哪个，一样宽用粗体。已经是它就不动（不再触发重量）
func _pick_measure_font() -> void:
	var fs := get_theme_font_size("font_size")
	var regular := UiPalette.cjk_font()
	var bold_f := UiPalette.cjk_font_bold()
	var want := bold_f
	if regular != null and bold_f != null and regular.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > bold_f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x:
		want = regular
	if not has_theme_font_override("font") or get_theme_font("font") != want:
		add_theme_font_override("font", want)


func _fit() -> void:
	if _boxes.is_empty():
		return
	var left := PAD_X + (SWATCH_ROOM if swatch.a > 0.0 else 0.0)
	if check:
		left = CHECK_TEXT_X
	elif is_entry:
		left = ENTRY_TEXT_X
	for state in _boxes:
		(_boxes[state] as StyleBoxTexture).content_margin_left = left
	update_minimum_size()


func _state() -> String:
	if disabled:
		return "disabled"
	if button_pressed and toggle_mode and not check:
		return "on"
	return UiDraw.button_state(self)


## 当前这一态画字用的字体、起点 x、对齐与限宽（-1 = 不限）。
## 宽按粗体留，平时用常规体画；常规体的数字、空格可能比粗体宽一两像素，签刚好最小宽时放不下：
## 这时选项签整句居中往两边让、开关行不限宽，不让末尾的词被裁掉。目录条照旧限宽（长标题本来就裁）
func text_layout() -> Dictionary:
	var st := _state()
	var f := UiPalette.cjk_font_bold() if st == "on" else UiPalette.cjk_font()
	var left := get_theme_stylebox("normal").get_margin(SIDE_LEFT)
	if is_entry:
		return {"font": f, "x": left, "align": HORIZONTAL_ALIGNMENT_LEFT, "width": size.x - left - 8.0}
	var w := size.x - left - PAD_X
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x
	if check:
		return {"font": f, "x": left, "align": HORIZONTAL_ALIGNMENT_LEFT, "width": w if tw <= w else -1.0}
	if tw <= w:
		return {"font": f, "x": left, "align": HORIZONTAL_ALIGNMENT_CENTER, "width": w}
	return {"font": f, "x": left - ceilf((tw - w) * 0.5), "align": HORIZONTAL_ALIGNMENT_LEFT, "width": -1.0}


func _draw() -> void:
	if _boxes.is_empty():
		return
	if _ring.a > 0.0 and has_focus():
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1.5), _ring, false, 2.0)
	elif not disabled and is_hovered():
		# 选中签保留底图和朱线，鼠标只点亮两端的铜角，不和键盘焦点叠两圈。
		for d in [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1), -Vector2.ONE]:
			var corner: Vector2 = size * 0.5 - (size * 0.5 - Vector2(4, 4)) * d
			draw_line(corner, corner + Vector2(8 * d.x, 0), UiKit.BRASS, 2.0)
			draw_line(corner, corner + Vector2(0, 6 * d.y), UiKit.BRASS, 2.0)
	var st := _state()
	var at := text_layout()
	var f: Font = at["font"]
	var align: HorizontalAlignment = at["align"]
	var fs := _font_size()
	var y := size.y * 0.5 + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
	draw_string(f, Vector2(float(at["x"]), y), text, align, float(at["width"]), fs, _colors[st])
	if is_entry:
		return
	if check:
		var tex := UiTheme.art_cached(CHECK_ART + ("on" if button_pressed else "off"))
		if tex != null:
			draw_texture(tex, Vector2(CHECK_X - 6.0, (size.y - tex.get_size().y) * 0.5))
		return
	if swatch.a > 0.0:
		var r := Rect2(SWATCH_AT, Vector2(SWATCH, SWATCH))
		draw_rect(r, swatch)
		draw_rect(r, Color(_colors["normal"], 0.6), false, 1.0)
		draw_rect(r.grow(-1.5), SWATCH_LINE, false, 1.0)     # 底色都深：里圈一道浅线，看得出是色块不是黑方块

## 466 / PACT-UI（作者 2026-12-08 20:45、12-09 08:26 定稿，12-23 开工）：开局屏第三页右栏的契约难度铜板。
##
## 收起：仍是那颗「开启挑战」铜牌（没解锁时压灰）；点开是 0 点的铜板。
## 展开：铆钉铜板（背包铜框同一张图，缩成一半）里一层浅色内衬，九行选项从上到下：全名 | 小翻页窗里的罗马数字（0 级「—」）| −、＋。
## 总点数用翻页计数器（缩到 132 × 76）压在铜板上沿正中。加了级的名字变红；−、＋ 到底 / 到顶变灰。
## 悬停一行列出每级效果和点数（已选的红字）；悬停计数器写计分倍率（[member counter_tip] 由开局屏给）。
## 点一下加减一级，按住连续加减；右下一颗不起眼的「清空」。
##
## 控件只管显示和加减，不读存档、不算规则：选项从 [method set_options] 来，选择从 [method set_selection] 来，
## 玩家改了就发 [signal selection_changed]。选择 = {选项 id: 级数}，0 级不写。
class_name PactPlate
extends Control

signal selection_changed(selection: Dictionary)
signal open_pressed

## 整块多宽（同旧难度块）
const WIDTH := 400.0
## 收起时多高、「开启挑战」铜牌多大
const CLOSED_H := 104.0
const FACE_SIZE := Vector2(304, 104)
const PLATE_TEXT_FRAC := 0.7     # 铜板看得见的那块只有八成宽，字两边再各留一点
## 计数器：外框按大号翻页牌排好再整块缩小；宽按最长的罗马数字（XXXIII）定（作者 12-24）
const COUNTER_FULL := Vector2(360, 166)
const COUNTER_SIZE := Vector2(190, 88)
## 铜板：背包铜框（`bronze/panel_bronze`，九宫边 83、铆钉边段 TILE_FIT）缩成一半画
const BRONZE_ART := "bronze/panel_bronze"
const BRONZE_SCALE := 0.5
const BRONZE_MARGIN := 83
## 浅色内衬离铜板外沿多远、内衬里的边距
const LINING_INSET := 22.0
const LINING_PAD := Vector2(12, 8)
const LINING_COLOR := Color("e9dcbf")
const LINING_EDGE := Color("6b5640")
## 一行多高、名字字号、翻页窗多大、−／＋ 多大（原图 124 × 56 等比缩）
const ROW_H := 32.0
const NAME_SIZE := 18
const WINDOW_SIZE := Vector2(48, 28)
const NUM_SIZE := 16
const PM_SIZE := Vector2(48, 22)
const PM_GAP := 4.0
## 计数器下沿到第一行之间、最后一行到「清空」之间
const GAP := 6.0
const CLEAR_H := 26.0
## 按住连续加减：多久后开始、之后每隔多久一次
const REPEAT_DELAY := 0.4
const REPEAT_EVERY := 0.09
## 展开 / 收起淡入淡出
const FADE_SEC := 0.25
## 0 级与各级的罗马数字
const ZERO_MARK := "—"

## 收起时的「开启挑战」按钮面
var open_btn: Button = null
## 总点数：外框（缩放用的壳 [member counter_box] 里）与翻页牌
var counter_box: Control = null
var counter: PanelContainer = null
var flipper: FlipCounter = null
## 右下「清空」
var clear_btn: Button = null
## 一行一个 [PactPlate.Row]，按 [member options] 的次序
var rows: Array[Row] = []
## 悬停计数器的说明：给点数返回一句（开局屏接 Pact 的计分倍率）；空 = 不写
var counter_tip: Callable = Callable()
## 累计效果一句（选项 id, 级数）-> 文字：开局屏接 Pact.describe；空 = 用这一级自己的那句
var describe: Callable = Callable()
## 动画开不开（开局屏跟设置里的「换屏淡入」走）
var animate := true

var options: Array = []
var selection: Dictionary = {}
var _open := false
var _tween: Tween = null
var _body: Control = null
var _plate_box: StyleBoxTexture = null
var _lining_box: StyleBoxFlat = null
## 按住连续加减用的计时器与正在按的那颗键
var _repeat: Timer = null
var _held: Array = []

static var _bronze_half: Texture2D = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	_plate_box = _bronze_box()
	_lining_box = StyleBoxFlat.new()
	_lining_box.bg_color = LINING_COLOR
	_lining_box.border_color = Color(LINING_EDGE, 0.55)
	_lining_box.set_border_width_all(1)
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.draw.connect(_draw_body)
	UiTheme.set_tone(_body, UiTheme.TONE_LIGHT)     # 内衬是浅底：字用墨色（翻页窗另挂深）
	_body.set_meta(&"exempt_bare_text", true)     # 字都写在自己画的铜板内衬上（226 裸字守门认这块底）
	add_child(_body)
	counter_box = CounterHost.new()
	(counter_box as CounterHost).plate = self
	counter_box.mouse_filter = Control.MOUSE_FILTER_PASS
	counter_box.size = COUNTER_SIZE
	counter = PanelContainer.new()
	counter.theme_type_variation = UiTheme.PANEL_FLIP_COUNTER
	UiTheme.set_tone(counter, UiTheme.tone_of(UiTheme.PANEL_FLIP_COUNTER))
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter.size = COUNTER_FULL
	counter.scale = Vector2.ONE * (COUNTER_SIZE.x / COUNTER_FULL.x)
	flipper = FlipCounter.new()
	counter.add_child(flipper)
	var frame := UiTheme.current().get_stylebox("panel", UiTheme.PANEL_FLIP_COUNTER)
	flipper.min_size = COUNTER_FULL - frame.get_minimum_size()
	counter_box.add_child(counter)
	_body.add_child(counter_box)
	counter_box.tooltip_text = " "     # 有字才弹提示；内容在 [method counter_tip_text]
	clear_btn = UiTheme.make_button(UiText.t("pact.clear"), clear, UiPalette.Tier.MINOR, 14)
	_body.add_child(clear_btn)
	open_btn = UiTheme.make_difficulty_plate(UiText.t("diff.open"), func(): open_pressed.emit())
	open_btn.set_meta(TextFit.BASE_META, UiTheme.current().get_font_size("font_size", UiTheme.BUTTON_DIFF_PLATE))     # 原字号按变体记（进树前主题缓存还没到）
	add_child(open_btn)
	_repeat = Timer.new()
	_repeat.one_shot = false
	_repeat.timeout.connect(_on_repeat)
	add_child(_repeat)
	_apply_open(false)


## 铜板底：背包铜框缩一半（九宫边、内容边跟着缩），整张图只缩一次
static func _bronze_box() -> StyleBoxTexture:
	if _bronze_half == null:
		var tex := UiTheme.art_cached(BRONZE_ART)
		if tex == null:
			return null
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(int(img.get_width() * BRONZE_SCALE), int(img.get_height() * BRONZE_SCALE), Image.INTERPOLATE_LANCZOS)
		_bronze_half = ImageTexture.create_from_image(img)
	var m := float(BRONZE_MARGIN) * BRONZE_SCALE
	var box := UiTheme.nine_box(_bronze_half, [m, m, m, m])
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return box


#region 选项与选择
## 换一套选项（[PactOptionDef] 或同样字段的字典，已按 order 排好），按现在的选择重摆
func set_options(list: Array) -> void:
	options = list.duplicate()
	for r in rows:
		r.queue_free()
	rows.clear()
	for i in options.size():
		var r := Row.new(self, i)
		_body.add_child(r)
		rows.append(r)
	_sync(0)
	_layout()


## 摆成这份选择（不发信号）；没有的选项、超出级数的都收掉
func set_selection(sel: Dictionary) -> void:
	selection = _clean(sel)
	_sync(0)


## 这份选择里各选项是几级
func rank_of(id: String) -> int:
	return int(selection.get(id, 0))


## 总点数（各选项已选各级的点数相加，和 Pact.points 同一算法）
func points() -> int:
	var n := 0
	for i in options.size():
		var k := rank_of(opt_id(options[i]))
		for r in mini(k, rank_count(options[i])):
			n += rank_points(options[i], r)
	return n


## 第 [param i] 行加减 [param delta] 级（到底 / 到顶不动）；动了发信号
func step(i: int, delta: int) -> void:
	if i < 0 or i >= options.size():
		return
	var o: Variant = options[i]
	var id := opt_id(o)
	var k := clampi(rank_of(id) + delta, 0, rank_count(o))
	if k == rank_of(id):
		return
	if k == 0:
		selection.erase(id)
	else:
		selection[id] = k
	_sync(signi(delta))
	selection_changed.emit(selection.duplicate())


## 全部回 0 级
func clear() -> void:
	if selection.is_empty():
		return
	selection.clear()
	_sync(-1)
	selection_changed.emit({})


func _clean(sel: Dictionary) -> Dictionary:
	var out := {}
	for o: Variant in options:
		var id := opt_id(o)
		var k := clampi(int(sel.get(id, sel.get(StringName(id), 0))), 0, rank_count(o))
		if k > 0:
			out[id] = k
	return out


func _sync(dir: int) -> void:
	flipper.set_value(counter_text(points()), dir, animate and dir != 0)
	for r in rows:
		r.refresh()
	clear_btn.disabled = selection.is_empty()
#endregion


#region 选项字段（[PactOptionDef] 与同字段的字典都认）
static func opt_id(o: Variant) -> String:
	return str(_field(o, "id", ""))


static func opt_name(o: Variant) -> String:
	return Names.pick(_dict(_field(o, "display_names", {})), str(_field(o, "display_name", "")))


static func opt_ranks(o: Variant) -> Array:
	var v: Variant = _field(o, "ranks", [])
	return v if v is Array else []


static func rank_count(o: Variant) -> int:
	return opt_ranks(o).size()


static func rank_points(o: Variant, r: int) -> int:
	return int(_field(opt_ranks(o)[r], "points", 1))


static func rank_text(o: Variant, r: int) -> String:
	var rk: Variant = opt_ranks(o)[r]
	if rk is PactRank:
		return Pact.rank_text(rk)     # 文本里有 {字段} 占位，规则那边填数
	return Names.pick(_dict(_field(rk, "texts", {})), str(_field(rk, "text", "")))


## 级数多（体魄 12 级）：悬停只写现在一句和每级规则，不一级一行
static func is_ladder(o: Variant) -> bool:
	return rank_count(o) > 6


static func _field(o: Variant, key: String, fallback: Variant) -> Variant:
	if o is Dictionary:
		return o.get(key, fallback)
	if o is Object:
		var v: Variant = o.get(key)
		return fallback if v == null else v
	return fallback


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


## 计数器上的总点数（作者 12-24：写罗马数字），0 点同各行写「—」。点数过十二没有现成的合字，一律用字母拼
static func counter_text(n: int) -> String:
	if n <= 0:
		return ZERO_MARK
	var out := ""
	for pair: Array in [[100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= int(pair[0]):
			out += String(pair[1])
			n -= int(pair[0])
	return out


static func numeral(k: int) -> String:
	return ZERO_MARK if k <= 0 else TextTemplate.roman(k)
#endregion


#region 收起 / 展开
func is_open() -> bool:
	return _open


## 没解锁：按钮压灰、悬停提示（同旧难度块）
func set_locked(locked: bool) -> void:
	open_btn.disabled = locked
	open_btn.tooltip_text = UiText.t("diff.locked") if locked else ""


## 展开 / 收起；[param fade] 假或动画关着就一帧到位
func set_open(open: bool, fade: bool = false) -> void:
	if open == _open and _tween == null:
		return
	if _tween != null:
		_tween.kill()
		_tween = null
	if not fade or not animate or not is_inside_tree():
		_apply_open(open)
		return
	_open = open
	_body.visible = true
	open_btn.visible = true
	var fade_in: CanvasItem = _body if open else open_btn
	var fade_out: CanvasItem = open_btn if open else _body
	fade_in.modulate.a = 0.0
	if open:
		update_minimum_size()
	_tween = create_tween().set_parallel()
	_tween.tween_property(fade_in, ^"modulate:a", 1.0, FADE_SEC)
	_tween.tween_property(fade_out, ^"modulate:a", 0.0, FADE_SEC)
	_tween.chain().tween_callback(func():
		_tween = null
		_apply_open(_open))


## 动画直接到终态（测试）
func finish() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
		_apply_open(_open)


func _apply_open(open: bool) -> void:
	_open = open
	_body.visible = open
	_body.modulate.a = 1.0
	open_btn.visible = not open
	open_btn.modulate.a = 1.0
	update_minimum_size()
	_layout()
#endregion


#region 排版
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_layout()


func _get_minimum_size() -> Vector2:
	return Vector2(WIDTH, open_height() if _open else CLOSED_H)


## 铜板上沿在哪（计数器压在上沿正中：一半在板外）
func plate_top() -> float:
	return COUNTER_SIZE.y * 0.5


## 第一行的上沿
func rows_top() -> float:
	return maxf(COUNTER_SIZE.y + GAP, plate_top() + LINING_INSET + LINING_PAD.y)


## 展开时整块多高
func open_height() -> float:
	return rows_top() + rows.size() * ROW_H + GAP + CLEAR_H + LINING_PAD.y + LINING_INSET


func plate_rect() -> Rect2:
	return Rect2(0.0, plate_top(), WIDTH, open_height() - plate_top())


func lining_rect() -> Rect2:
	return plate_rect().grow(-LINING_INSET)


func _layout() -> void:
	if _body == null:
		return
	open_btn.position = Vector2((WIDTH - FACE_SIZE.x) * 0.5, (CLOSED_H - FACE_SIZE.y) * 0.5)
	open_btn.size = FACE_SIZE
	TextFit.shrink_button_to(open_btn, FACE_SIZE.x * PLATE_TEXT_FRAC)
	_body.position = Vector2.ZERO
	_body.size = Vector2(WIDTH, open_height())
	counter_box.position = Vector2((WIDTH - COUNTER_SIZE.x) * 0.5, 0.0)
	counter.size = COUNTER_FULL
	var lining := lining_rect()
	var x := lining.position.x + LINING_PAD.x
	var w := lining.size.x - LINING_PAD.x * 2.0
	var y := rows_top()
	for r in rows:
		r.position = Vector2(x, y)
		r.size = Vector2(w, ROW_H)
		y += ROW_H
	var cm := clear_btn.get_combined_minimum_size()
	clear_btn.size = Vector2(cm.x, CLEAR_H)
	clear_btn.position = Vector2(lining.end.x - LINING_PAD.x - cm.x, y + GAP)
	_body.queue_redraw()


func _draw_body() -> void:
	var plate := plate_rect()
	if _plate_box != null:
		_body.draw_style_box(_plate_box, plate)
	else:
		_body.draw_rect(plate, Color("6e4a2a"))
	_body.draw_style_box(_lining_box, lining_rect())
#endregion


#region 按住连续加减
func _press(i: int, delta: int) -> void:
	step(i, delta)
	_held = [i, delta]
	_repeat.start(REPEAT_DELAY)


func _release() -> void:
	_held = []
	_repeat.stop()


func _on_repeat() -> void:
	if _held.is_empty():
		_repeat.stop()
		return
	_repeat.wait_time = REPEAT_EVERY
	var before := points()
	step(int(_held[0]), int(_held[1]))
	if points() == before:
		_release()
#endregion


## 悬停计数器：计分倍率一句（开局屏给）
func counter_tip_text() -> String:
	return String(counter_tip.call(points())) if counter_tip.is_valid() else ""


## 一行：名字 | 翻页窗 | − ＋；悬停列各级效果
class Row extends Control:
	var plate: PactPlate
	var index := 0
	var name_label: Label
	var window: NinePatchRect
	var num_label: Label
	var minus_btn: TextureButton
	var plus_btn: TextureButton

	func _init(p: PactPlate, i: int) -> void:
		plate = p
		index = i
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = " "
		name_label = UiTheme.make_label("", PactPlate.NAME_SIZE, UiTheme.INK)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(name_label)
		window = UiTheme.nine_rect(UiTheme.art_cached(UiTheme.ART_FLIP_CARD), 8)
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.set_tone(window, UiTheme.TONE_DARK)
		add_child(window)
		num_label = UiTheme.make_label("", PactPlate.NUM_SIZE, Color.WHITE)
		num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		window.add_child(num_label)
		var split := UiTheme.nine_rect(UiTheme.art_cached(UiTheme.ART_FLIP_SPLIT), 8)
		split.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		window.add_child(split)
		minus_btn = _pm(UiTheme.ART_DIFF_MINUS, -1)
		plus_btn = _pm(UiTheme.ART_DIFF_PLUS, 1)

	func _pm(art_base: String, delta: int) -> TextureButton:
		var b := TextureButton.new()
		b.texture_normal = UiTheme.art_cached(art_base + "_normal")
		b.texture_hover = UiTheme.art_cached(art_base + "_hover")
		b.texture_pressed = UiTheme.art_cached(art_base + "_pressed")
		b.texture_disabled = UiTheme.art_cached(art_base + "_disabled")
		b.texture_focused = UiTheme.art_cached(art_base + "_hover")
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = PactPlate.PM_SIZE
		b.size = PactPlate.PM_SIZE
		b.tooltip_text = UiText.t("diff.down") if delta < 0 else UiText.t("diff.up")
		b.button_down.connect(func(): plate._press(index, delta))
		b.button_up.connect(plate._release)
		b.mouse_exited.connect(plate._release)
		b.gui_input.connect(func(e: InputEvent):     # 键盘 / 手柄：确认键每按一下一级（按住由系统连发）
			if e.is_action_pressed("ui_accept", true) and not b.disabled:
				plate.step(index, delta)
				accept_event())
		add_child(b)
		return b

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_place()

	func _place() -> void:
		var h := size.y
		plus_btn.position = Vector2(size.x - PactPlate.PM_SIZE.x, (h - PactPlate.PM_SIZE.y) * 0.5)
		minus_btn.position = plus_btn.position - Vector2(PactPlate.PM_SIZE.x + 2.0, 0.0)
		window.position = Vector2(minus_btn.position.x - PactPlate.PM_GAP - PactPlate.WINDOW_SIZE.x, (h - PactPlate.WINDOW_SIZE.y) * 0.5)
		window.size = PactPlate.WINDOW_SIZE
		name_label.position = Vector2.ZERO
		name_label.size = Vector2(window.position.x - PactPlate.PM_GAP, h)

	func refresh() -> void:
		var o: Variant = plate.options[index]
		var k := plate.rank_of(PactPlate.opt_id(o))
		name_label.text = PactPlate.opt_name(o)
		name_label.modulate = Color.WHITE
		UiTheme.label(name_label, PactPlate.NAME_SIZE, UiTheme.PARCHMENT_RED if k > 0 else UiTheme.INK)
		num_label.text = PactPlate.numeral(k)
		minus_btn.disabled = k <= 0
		plus_btn.disabled = k >= PactPlate.rank_count(o)
		_place()

	## 悬停：每级一行「Ⅰ　效果（N 点）」，已选的红字；级数多的只写现在一句与每级规则
	func _make_custom_tooltip(_for_text: String) -> Object:
		return PactPlate.tip_box(plate.options[index], plate.rank_of(PactPlate.opt_id(plate.options[index])), plate.describe)


## 悬停窗的内容（测试也看）：标题 + 各行 [文字, 已选]
static func tip_lines(o: Variant, k: int, describe_fn: Callable = Callable()) -> Array:
	var out: Array = []
	var n := rank_count(o)
	if is_ladder(o):
		out.append([UiText.t("pact.now") % (_described(o, k, describe_fn) if k > 0 else UiText.t("pact.none")), k > 0])
		out.append([UiText.t("pact.ladder") % [rank_points(o, 0), n], false])
		return out
	for r in n:
		out.append(["%s　%s%s" % [numeral(r + 1), rank_text(o, r), UiText.t("pact.points_tail") % rank_points(o, r)], r < k])
	return out


static func _described(o: Variant, k: int, describe_fn: Callable) -> String:
	var t := String(describe_fn.call(opt_id(o), k)) if describe_fn.is_valid() else ""
	return t if t != "" else rank_text(o, k - 1)


static func tip_box(o: Variant, k: int, describe_fn: Callable = Callable()) -> Control:
	var box := VBoxContainer.new()
	box.add_child(UiTheme.make_label(opt_name(o), UiTheme.TIP_FONT_SIZE, UiPalette.FG))
	for line: Array in tip_lines(o, k, describe_fn):
		box.add_child(UiTheme.make_label(String(line[0]), UiTheme.TIP_FONT_SIZE - 2, UiTheme.PARCHMENT_RED if bool(line[1]) else UiPalette.FG))
	return box


## 计数器的壳：悬停写计分倍率
class CounterHost extends Control:
	var plate: PactPlate

	func _make_custom_tooltip(_for_text: String) -> Object:
		var t := plate.counter_tip_text()
		if t == "":
			return null
		return UiTheme.make_label(t, UiTheme.TIP_FONT_SIZE, UiPalette.FG)

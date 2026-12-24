## 435（作者 12-05）：战斗回放里的伤害统计悬浮窗 —— 半透明深石板（局内石刻），默认展开、拖标题挪位置。
##
## 读 [member BattleView.meter]（我方造成的伤害，跟着回放走）：标题行写合计与每秒伤害；
## 下面三节「道具」「元素反应」「技能效果」，节标题写这一类的合计和占比，每行写名字、绝对值、占总伤害的百分比。
## 某一节没有伤害整节不显示。标题右边一枚圆钮收起（只剩标题行）。位置、收起与否记进设置（[member GameSettings.damage_meter_pos] / [member GameSettings.damage_meter_open]），下一场照旧
class_name DamageMeterWindow
extends PanelContainer

## 拖完了（新的左上角，父控件坐标）
signal moved(pos: Vector2)
## 收起 / 展开了
signal toggled(open: bool)

const WIDTH := 280.0
## 底板的不透明度（半透明：底下的战场还看得见；字不跟着淡）
const BG_ALPHA := 0.78
const KNOB := 22.0
const INK_LIGHT := Color("f4efe4")
const INK_DIM := Color("a89f8a")
const GOLD := Color("ffc928")
const KNOB_FILL := Color("4a4339")
const BRASS := Color("c9a04e")
const ROW_SIZE := 15
const HEAD_SIZE := 17

var view: BattleView = null
var item_names: Dictionary = {}
var buff_defs: Dictionary = {}
var open := true

var _head: HBoxContainer
var _title: Label
var _sum: Label
var _knob: _Knob
var _body: VBoxContainer
var _dirty := true
var _dragging := false
var _grab := Vector2.ZERO


func _init() -> void:
	name = "DamageMeter"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = WIDTH
	set_meta(&"tone", UiTheme.TONE_DARK)
	var style: StyleBox = UiTheme.art_box(UiTheme.ART_STONE_SLATE)
	if style == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color("2b2620")
		flat.border_color = BRASS
		flat.set_border_width_all(2)
		flat.set_corner_radius_all(4)
		flat.set_content_margin_all(12)
		style = flat
	var th := Theme.new()     # 121 ratchet: an own small theme, not per-node overrides
	th.set_stylebox(&"panel", &"PanelContainer", style)
	theme = th
	self_modulate = Color(1, 1, 1, BG_ALPHA)
	var col := UiTheme.vbox(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_head = UiTheme.hbox(8)
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	_head.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_head.tooltip_text = UiText.t("meter.fold")
	_head.gui_input.connect(_on_head_input)
	col.add_child(_head)
	_title = _label(UiText.t("meter.title"), HEAD_SIZE, GOLD)
	_head.add_child(_title)
	_sum = _label("", ROW_SIZE, INK_LIGHT)
	_sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_head.add_child(_sum)
	_knob = _Knob.new()
	_knob.pressed.connect(func() -> void: set_open(not open, true))
	_head.add_child(_knob)
	_body = UiTheme.vbox(4)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_body)


## 接上回放：之后每喂进一条我方伤害就重写（一帧最多一次）
func attach(p_view: BattleView) -> void:
	view = p_view
	if not view.meter_changed.is_connected(_mark):
		view.meter_changed.connect(_mark)
	_mark()


func set_open(v: bool, user: bool = false) -> void:
	open = v
	_mark()
	if user:
		toggled.emit(open)


func _mark() -> void:
	_dirty = true


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		refresh()


## 照 [member view] 的账重写一遍
func refresh() -> void:
	var m := view.meter if view != null else DamageMeter.create(0)
	_knob.open = open
	_knob.queue_redraw()
	_sum.text = "%s · %s" % [_num(m.total), UiText.t("meter.dps") % _fmt(m.dps())]
	UiTheme.clear_children(_body)
	_body.visible = open
	if not open:
		reset_size()
		return
	if m.is_empty():
		_body.add_child(_label(UiText.t("meter.empty"), ROW_SIZE, INK_DIM))
	elif m.total > 0:
		_body.add_child(_legend(m))
	for kind in DamageMeter.KINDS:
		var rows := m.rows(kind)
		if rows.is_empty():
			continue
		var sub := m.kind_total(kind)
		_body.add_child(_row(UiText.t("meter." + String(kind)), _num(sub), _pct(m.percent(sub)), GOLD, HEAD_SIZE - 1))
		for r in rows:
			var amt := int(r["amount"])
			_body.add_child(_row(DamageMeter.label(kind, r["key"], item_names, buff_defs), _num(amt), _pct(m.percent(amt)), INK_LIGHT, ROW_SIZE, m.percent(amt), r["types"]))
	var stars := m.star_rows()     # STAR-READ-01
	if not stars.is_empty():
		_body.add_child(_row(UiText.t("meter.star"), "", "", GOLD, HEAD_SIZE - 1))
		for r in stars:
			var got := int(r["damage"])
			var said := "+" + _num(got) if got > 0 else (UiText.t("meter.star_heal") % _num(r["heal"]) if int(r["heal"]) > 0 else "×%d" % int(r["times"]))
			_body.add_child(_row(StarLines.name_of(r["key"]), said, _pct(m.percent(got)) if got > 0 else "", INK_LIGHT, ROW_SIZE, m.percent(got)))
	var silent := m.silent_reactions()
	if not silent.is_empty():
		_body.add_child(_row(UiText.t("meter.silent"), "", "", GOLD, HEAD_SIZE - 1))
		var flow := UiTheme.hflow(12)
		flow.name = "Silent"
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for r in silent:
			flow.add_child(_label(UiText.t("meter.times") % [DamageMeter.label(DamageMeter.REACTION, r["key"]), int(r["count"])], ROW_SIZE, INK_LIGHT))
		_body.add_child(flow)
	reset_size()
	if is_inside_tree():
		place.call_deferred(position)     # 变高了也别伸出屏幕底下


## 435 补充：图例 —— 这一场出现过的伤害类型，色块 + 名字 + 占比，多的在前
func _legend(m: DamageMeter) -> Control:
	var flow := UiTheme.hflow(10)
	flow.name = "Legend"
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ks := m.by_type.keys()
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return int(m.by_type[a]) > int(m.by_type[b]))
	for ty in ks:
		var h := UiTheme.hbox(4)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := ColorRect.new()
		chip.color = type_color(StringName(str(ty)))
		chip.custom_minimum_size = Vector2(10, 10)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(chip)
		h.add_child(_label("%s %s" % [DamageMeter.type_label(StringName(str(ty))), _pct(m.percent(int(m.by_type[ty])))], ROW_SIZE - 2, INK_DIM))
		flow.add_child(h)
	return flow


## 一种类型的颜色：伤害类型用跳字的伤害色；削掉的护甲用字色模板里护甲的颜色，阻止的治疗用治疗色
static func type_color(dtype: StringName) -> Color:
	if dtype == DamageMeter.ARMOR_TYPE:
		return UiPalette.style_color("armor", &"dark")     # 字色模板里护甲的颜色
	if dtype == DamageMeter.HEAL_CUT_TYPE:
		return UiPalette.HEAL
	return UiPalette.damage_color(dtype)


## 435 补充：细条按伤害类型分段 —— [[占这一行的比例, 跳字的伤害色]…]，多的在前；没有类型的整条黄铜
static func bar_segments(types: Dictionary) -> Array:
	var sum := 0
	for ty in types:
		sum += int(types[ty])
	var out: Array = []
	if sum <= 0:
		return out
	for ty in types:
		out.append([float(types[ty]) / float(sum), type_color(StringName(str(ty)))])
	return out


## 一节标题 / 一行：名字（左，长了截断）| 绝对值 | 百分比；行底下一道细条按占比画
func _row(name_: String, amount: String, pct: String, ink: Color, font_size: int, bar: float = -1.0, types: Dictionary = {}) -> Control:
	var cell := UiTheme.vbox(1)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UiTheme.hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := _label(name_, font_size, ink)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(n)
	var a := _label(amount, font_size, ink)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(a)
	var p := _label(pct, font_size, INK_DIM if bar >= 0.0 else ink)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.custom_minimum_size.x = 58
	h.add_child(p)
	cell.add_child(h)
	if bar >= 0.0:
		var b := _Bar.new()
		b.ratio = clampf(bar / 100.0, 0.0, 1.0)
		b.segments = bar_segments(types)
		cell.add_child(b)
	return cell


static func _label(text: String, font_size: int, ink: Color) -> Label:
	var l := UiTheme.make_label(text, font_size, ink)
	UiTheme.fixed_color(l, ink)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 定点伤害 → 整数（四舍五入）
static func _num(fixed: int) -> String:
	return str(roundi(StatMath.to_float(fixed)))


static func _fmt(v: float) -> String:
	return "%.1f" % v


static func _pct(v: float) -> String:
	return "%.1f%%" % v


#region 拖动
func _on_head_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_dragging = true
			_grab = get_global_mouse_position() - global_position
		elif _dragging:
			_dragging = false
			moved.emit(position)
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _dragging:
		place(get_global_mouse_position() - _grab - (get_parent_control().global_position if get_parent_control() != null else Vector2.ZERO))
		accept_event()


## 摆到 [param p]（父控件坐标），夹在父控件里面（拖不出屏）
func place(p: Vector2) -> void:
	var area := get_parent_control().size if get_parent_control() != null else get_viewport_rect().size
	position = Vector2(clampf(p.x, 0.0, maxf(0.0, area.x - size.x)), clampf(p.y, 0.0, maxf(0.0, area.y - size.y)))
#endregion


## 收起钮（同地图左上石板的圆钮）：展开尖朝下、收起尖朝右
class _Knob:
	extends Control
	signal pressed()
	var open := true

	func _init() -> void:
		custom_minimum_size = Vector2(KNOB, KNOB)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		draw_circle(c, r - 1.0, KNOB_FILL)
		draw_arc(c, r - 1.0, 0.0, TAU, 32, BRASS, 1.5, true)
		var s := r * 0.36
		var tri: PackedVector2Array
		if open:
			tri = PackedVector2Array([c + Vector2(-s, -s * 0.5), c + Vector2(s, -s * 0.5), c + Vector2(0, s * 0.7)])
		else:
			tri = PackedVector2Array([c + Vector2(-s * 0.5, -s), c + Vector2(-s * 0.5, s), c + Vector2(s * 0.7, 0)])
		draw_colored_polygon(tri, BRASS)


## 行底下的占比细条（底是一道暗槽）：长度 = 占总伤害的比例，里面按伤害类型分段上跳字的伤害色（没分段的黄铜）
class _Bar:
	extends Control
	var ratio := 0.0
	var segments: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(0, 4)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
		var full := size.x * ratio
		if segments.is_empty():
			draw_rect(Rect2(Vector2.ZERO, Vector2(full, size.y)), BRASS)
			return
		var x := 0.0
		for seg in segments:
			var w := full * float(seg[0])
			draw_rect(Rect2(Vector2(x, 0), Vector2(w, size.y)), seg[1])
			x += w

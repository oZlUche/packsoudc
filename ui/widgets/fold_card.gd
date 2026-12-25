## 出征第一页并排的竖卡（作者 12-25「开始做」，草图 docs/plans/2026-12-21-navigation/preparation.html 第一页；原先是上下叠的横条）：
## 收着时是窄窄一条 —— 卡头写名目，卡身写现在选了谁（调用方摆进 [member summary]）；点一下变宽，露出下面的详细内容。
## 几张卡同高、先后不变，同一时间只展开一张（由出征页管，见 [signal toggled]）
class_name FoldCard
extends PanelContainer

signal toggled(open: bool)

const FOLDED_W := 144.0
const HEAD_H := 44.0
const ARROW := 22.0
const TITLE_SIZE := 20
## 卡边到内容、卡头到内容
const PAD := 18
const GAP := 10
## 收着时里面有多宽
const INNER_W := FOLDED_W - 2.0 * PAD

var id: StringName = &""
var head: Control = null
## 收着时的卡身（调用方往里摆，换内容前自己清）
var summary: VBoxContainer = null
## 展开以后的内容；太高就在 [member scroll] 里竖着滚
var body: Control = null
var scroll: ScrollContainer = null
var open := false
var _arrow: Chevron = null


func setup(p_id: StringName, title: String, p_body: Control) -> FoldCard:
	id = p_id
	name = "Card_" + String(p_id)
	UiTheme.panel_margins(self, UiTheme.PANEL_HOME_PLAQUE_SMALL, PAD, PAD, PAD, PAD)
	custom_minimum_size.x = FOLDED_W
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(_on_input)
	var col := UiTheme.vbox(GAP)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var row := UiTheme.hbox(4)
	row.name = "Head"
	row.custom_minimum_size.y = HEAD_H
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head = row
	col.add_child(row)
	var name_label := UiTheme.make_label(title, TITLE_SIZE, UiTheme.INK)
	name_label.name = "Title"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	TextFit.shrink_label(name_label, INNER_W - ARROW - 4.0, UiTheme.sz(TITLE_SIZE), 12)
	_arrow = Chevron.new()
	_arrow.custom_minimum_size = Vector2.ONE * ARROW
	_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_arrow)
	summary = UiTheme.vbox(8)
	summary.name = "Summary"
	summary.alignment = BoxContainer.ALIGNMENT_CENTER
	summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(summary)
	scroll = ScrollContainer.new()
	scroll.name = "Body"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.visible = false
	col.add_child(scroll)
	body = p_body
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL     # 内容矮也占满卡高：换内容时卡里的框不跳
	scroll.add_child(body)
	return self


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not open:
		press()
		accept_event()


## 点一下：展开。展开着的再点不收 —— 总有一张是开着的
func press() -> void:
	set_open(true)


func set_open(v: bool) -> void:
	if v == open:
		return
	open = v
	size_flags_horizontal = Control.SIZE_EXPAND_FILL if v else Control.SIZE_FILL
	mouse_default_cursor_shape = Control.CURSOR_ARROW if v else Control.CURSOR_POINTING_HAND
	summary.visible = not v
	scroll.visible = v
	_arrow.visible = _arrow.locked or not v
	toggled.emit(v)


## 383：卡头右端换成一把小锁（只能看、不能改，如食堂开过饭的那一锅）
func set_locked(v: bool) -> void:
	_arrow.locked = v
	_arrow.visible = v or not open
	_arrow.queue_redraw()


## 卡头右端的小三角：折叠朝右、展开朝下（画出来的，不是字）；锁着画一把小锁。选图页的【这趟另外】也用它
class Chevron extends Control:
	var open := false
	var locked := false

	func _draw() -> void:
		var s := size
		var ink := Color("5a4433")
		if locked:
			draw_arc(Vector2(s.x * 0.5, s.y * 0.42), s.x * 0.22, PI, TAU, 12, ink, 2.0)
			draw_rect(Rect2(s.x * 0.2, s.y * 0.42, s.x * 0.6, s.y * 0.45), ink)
			return
		var pts: PackedVector2Array
		if open:
			pts = PackedVector2Array([Vector2(s.x * 0.15, s.y * 0.3), Vector2(s.x * 0.85, s.y * 0.3), Vector2(s.x * 0.5, s.y * 0.75)])
		else:
			pts = PackedVector2Array([Vector2(s.x * 0.3, s.y * 0.15), Vector2(s.x * 0.75, s.y * 0.5), Vector2(s.x * 0.3, s.y * 0.85)])
		draw_colored_polygon(pts, ink)

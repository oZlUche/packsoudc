## 报告 383（作者 2026-11-22 23:49）：出征第一屏的折叠横条 —— 一块木牌头，折叠时只显示大致信息（角色名、这一锅的效果、所奉的神），
## 点一下展开下面的详细内容（可以查看、编辑、切换），再点一下收起。头上的大致信息由调用方摆进 [member summary]。
## 占位排版，等 UI设计 的样张（「只有角色一条」「三条都折叠」「展开其中一条」）。
class_name FoldBar
extends MarginContainer

signal toggled(open: bool)

const HEAD_H := 96.0     # 作者 12-03：折叠横条加高（原 64 → 76）；12-10 再加高到 96，上下多留些地方
const HEAD_H_TIGHT := 80.0     # FACTION-01：第一屏有四条时收矮，展开角色那条才不出屏
const ARROW := 22.0
## 木牌头与展开内容之间
const BODY_GAP := 4

var id: StringName = &""
var head: PanelContainer = null
## 头上的大致信息（调用方往里摆，换内容前自己清）
var summary: HBoxContainer = null
## 展开以后的内容
var body: Control = null
var open := false
var _arrow: Chevron = null


func setup(p_id: StringName, p_body: Control) -> FoldBar:
	id = p_id
	name = "Bar_" + String(p_id)
	var col := UiTheme.vbox(BODY_GAP)
	add_child(col)
	head = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_HOME_PLAQUE_SMALL, 18, 8, 18, 8)
	head.name = "Head"
	head.custom_minimum_size.y = HEAD_H
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	head.gui_input.connect(_on_head_input)
	col.add_child(head)
	var row := UiTheme.hbox(14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(row)
	summary = UiTheme.hbox(14)
	summary.name = "Summary"
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(summary)
	_arrow = Chevron.new()
	_arrow.custom_minimum_size = Vector2.ONE * ARROW
	_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_arrow)
	body = p_body
	body.visible = false
	col.add_child(body)
	return self


func set_head_h(px: float) -> void:
	head.custom_minimum_size.y = px


func _on_head_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		press()
		accept_event()


## 点一下木牌头：折叠 ⇄ 展开
func press() -> void:
	set_open(not open)


func set_open(v: bool) -> void:
	if v == open:
		return
	open = v
	body.visible = v
	_arrow.open = v
	_arrow.queue_redraw()
	toggled.emit(v)


## 383：头右端换成一把小锁（只能看、不能改，如食堂开过饭的那一锅）
func set_locked(v: bool) -> void:
	_arrow.locked = v
	_arrow.queue_redraw()


## 头右端的小三角：折叠朝右、展开朝下（画出来的，不是字）；锁着画一把小锁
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


## 作者 12-10：右端让出 [param px]（落到右下大键那么低时，让开键）；0 = 满宽
func set_right_room(px: float) -> void:
	add_theme_constant_override("margin_right", int(px))


func right_room() -> int:
	return get_theme_constant("margin_right")

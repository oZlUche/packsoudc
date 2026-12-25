## DEPART-TIDY-01：选图页的【这趟另外】。出发前能另选的几样收在一处：平时折成一块小牌，展开一样一行，左边记号和名字，右边选择。
## 只管画和点，有哪几行、选了什么由选图页给（[method show_rows]）；以后多一样出发前的选项，就在那边多给一行。
##
## 一行 = {"id": 记号, "title": 名字, "price": 要花多少（0 = 不花）, "lit": 这趟真用上了, "choices": [
##   {"id": 节点名, "text": 字, "on": 选中, "tip": func() -> String, "pick": func()}, …]}。现在选不了的不给，不画灰的
class_name TripExtras
extends VBoxContainer

## 停在一颗选择上（空 = 移开了）
signal hinted(key: Control, text: String)
signal opened

const MARK := 30.0
const NAME_W := 120.0
const CHOICES_W := 520.0
const GAP := 8

var head: PanelContainer = null
var paper: PanelContainer = null
var open := false
var _marks: HBoxContainer = null
var _arrow: FoldCard.Chevron = null
var _list: VBoxContainer = null
var _rows: Array[Dictionary] = []
## 上次画的是哪几行哪几颗：没变就只改按下态，不重做（正点着的那颗还在）
var _shape := ""


func _init() -> void:
	name = "TripExtras"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	head = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_HOME_PLAQUE_SMALL, 18, 6, 14, 6)
	head.name = "Head"
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	head.custom_minimum_size.y = 52
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	head.gui_input.connect(_on_head_input)
	add_child(head)
	var line := UiTheme.hbox(12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(line)
	_marks = UiTheme.hbox(10)
	_marks.name = "Marks"
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_marks)
	_arrow = FoldCard.Chevron.new()
	_arrow.custom_minimum_size = Vector2.ONE * FoldCard.ARROW
	_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_arrow)
	paper = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 36, 18, 28, 18)
	UiTheme.set_tone(paper, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	paper.name = "Paper"
	paper.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	paper.visible = false
	_list = UiTheme.vbox(10)
	paper.add_child(_list)
	add_child(paper)


func show_rows(rows: Array[Dictionary]) -> void:
	_rows = rows
	visible = not rows.is_empty()
	var shape := "|".join(rows.map(func(r: Dictionary) -> String:
		return "%s:%s:%s" % [r["id"], r["title"], ",".join(r["choices"].map(func(c: Dictionary) -> String: return String(c["id"]) + String(c["text"])))]))
	if shape != _shape:
		_shape = shape
		_rebuild()
	for r in rows:
		for c: Dictionary in r["choices"]:
			var key := find_child(String(c["id"]), true, false) as Button
			key.set_pressed_no_signal(bool(c["on"]))
			key.queue_redraw()
	_sync_head()


func set_open(on: bool) -> void:
	open = on
	paper.visible = on
	_arrow.open = on
	_arrow.queue_redraw()
	hinted.emit(null, "")
	reset_size()
	if on:
		opened.emit()


func row_ids() -> Array:
	return _rows.map(func(r: Dictionary) -> StringName: return r["id"])


## 一样没选：四个字；选了：一排记号，用上的亮着
func _sync_head() -> void:
	UiTheme.clear_children(_marks)
	if _rows.any(func(r: Dictionary) -> bool: return r["lit"]):
		for r in _rows:
			_marks.add_child(Mark.new(r["id"], r["lit"]))
	else:
		var text := UiTheme.make_label(UiText.t("extra.title"), 20, UiTheme.INK)
		text.name = "Title"
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marks.add_child(text)
	reset_size.call_deferred()


func _rebuild() -> void:
	UiTheme.clear_children(_list)
	for r in _rows:
		var line := UiTheme.hbox(12)
		line.name = "Row_" + String(r["id"])
		line.add_child(Mark.new(r["id"], true))
		var title := UiTheme.hbox(6)
		title.custom_minimum_size.x = NAME_W
		title.add_child(UiTheme.make_label(r["title"], 18, UiTheme.INK))
		if int(r["price"]) > 0:
			title.add_child(CoinLabel.make(int(r["price"]), 18))
		line.add_child(title)
		var keys := HFlowContainer.new()
		keys.custom_minimum_size.x = CHOICES_W
		keys.add_theme_constant_override("h_separation", GAP)
		keys.add_theme_constant_override("v_separation", GAP)
		for c: Dictionary in r["choices"]:
			keys.add_child(_key(r["id"], String(c["id"]), String(c["text"])))
		line.add_child(keys)
		_list.add_child(line)


func _key(row: StringName, id: String, text: String) -> Button:
	var key := StoneChip.make(text, func() -> void: _do(row, id, "pick"))
	key.name = id
	key.mouse_entered.connect(func() -> void: hinted.emit(key, String(_do(row, id, "tip"))))
	key.mouse_exited.connect(func() -> void: hinted.emit(null, ""))
	return key


## 点、停的时候现找这一颗：行没重做，内容可能已经换过
func _do(row: StringName, id: String, what: String) -> Variant:
	for r in _rows:
		for c: Dictionary in r["choices"] if r["id"] == row else []:
			if String(c["id"]) == id:
				return (c[what] as Callable).call()
	return ""


func _on_head_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		set_open(not open)
		accept_event()


## 每一样的小记号，画出来的（正式图没到）：底图两张叠纸、拓本一卷、夜里一弯月、闸门和水、规矩三道刻痕
class Mark extends Control:
	const INK := Color("4a3a28")
	var kind: StringName = &""
	var lit := false

	func _init(p_kind: StringName, p_lit: bool) -> void:
		kind = p_kind
		lit = p_lit
		name = "Mark_" + String(kind)
		custom_minimum_size = Vector2.ONE * MARK
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := INK if lit else Color(INK, 0.3)
		var fill := Color("d9a441") if lit else Color(INK, 0.12)
		match kind:
			&"atlas":
				draw_rect(Rect2(4, 4, 16, 18), ink, false, 2.0)
				draw_rect(Rect2(10, 9, 16, 18), fill)
				draw_rect(Rect2(10, 9, 16, 18), ink, false, 2.0)
			&"rub":
				draw_rect(Rect2(7, 6, 16, 18), fill)
				for y: float in [6.0, 24.0]:
					draw_line(Vector2(4, y), Vector2(26, y), ink, 4.0)
				for x: float in [7.0, 23.0]:
					draw_line(Vector2(x, 6), Vector2(x, 24), ink, 2.0)
			&"night":
				var moon := PackedVector2Array()
				for i in 17:
					moon.append(Vector2(14, 15) + Vector2.from_angle(lerpf(-1.05, -TAU + 1.05, i / 16.0)) * 11.0)
				for i in 17:
					moon.append(Vector2(20, 15) + Vector2.from_angle(lerpf(-TAU + 1.53, -1.53, i / 16.0)) * 9.55)
				draw_colored_polygon(moon, fill)
				moon.append(moon[0])
				draw_polyline(moon, ink, 1.6, true)
			&"sluice":
				draw_rect(Rect2(8, 4, 14, 12), fill)
				for x: float in [6.0, 24.0]:
					draw_line(Vector2(x, 3), Vector2(x, 21), ink, 3.0)
				draw_line(Vector2(6, 16), Vector2(24, 16), ink, 2.0)
				for y: float in [21.0, 26.0]:
					var wave := PackedVector2Array()
					for i in 13:
						wave.append(Vector2(3 + i * 2, y + sin(i * PI / 2.0) * 1.6))
					draw_polyline(wave, ink, 1.8, true)
			_:
				draw_rect(Rect2(4, 5, 22, 20), fill)
				for x: float in [9.0, 15.0, 21.0]:
					draw_line(Vector2(x + 2, 8), Vector2(x - 2, 22), ink, 2.4, true)

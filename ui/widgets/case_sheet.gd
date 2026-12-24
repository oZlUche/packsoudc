## ENVOY-01：并排的两份材料，点出对不上的那一处。文字的一条一颗键，两边第几条点哪边都一样；印样是两枚格子印，点格子。
## 只管摆和报点了第几处（[signal picked]），对不对由调用方问 [CaseFile] / [Commissions]
class_name CaseSheet
extends HBoxContainer

signal picked(line: int)

const PAGE_W := 290.0     # 一条最少多宽，字长就跟着宽
const STAMP_CELL := 30.0
const INK := Color("7a2e22")


func _init(params: Dictionary, seed_: int = 0) -> void:
	name = "CaseSheet"
	add_theme_constant_override("separation", 16)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var pair := CaseFile.stamp(seed_) if CaseFile.is_stamp(params) else {}
	for side: String in ["left", "right"]:
		var page := PanelContainer.new()
		page.name = side.capitalize()
		UiTheme.panel_margins(page, UiTheme.PANEL_PARCHMENT, 22, 14, 22, 16)
		add_child(page)
		var col := UiTheme.vbox(6)
		page.add_child(col)
		var head := UiTheme.make_label(Commissions.words(params.get(side, {})), 18, UiPalette.FG)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(head)
		if pair.is_empty():
			_fill_lines(col, CaseFile.lines(params, side))
		else:
			var seal := Stamp.new(pair[side])
			seal.pressed_at.connect(func(at: int): picked.emit(at))
			col.add_child(seal)


func _fill_lines(col: Control, lines: PackedStringArray) -> void:
	for i in lines.size():
		var b := StoneChip.make(lines[i], func(): picked.emit(i))
		b.name = "Line_%d" % i
		b.custom_minimum_size.x = PAGE_W
		b.toggle_mode = false
		col.add_child(b)


## 一枚格子印
class Stamp extends Control:
	signal pressed_at(at: int)
	var cells: Array = []
	var _over := -1

	func _init(p_cells: Array) -> void:
		name = "Stamp"
		cells = p_cells
		custom_minimum_size = Vector2.ONE * STAMP_CELL * CaseFile.SIDE
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_exited.connect(func():
			_over = -1
			queue_redraw())

	func _at(p: Vector2) -> int:
		var c := Vector2i((p / STAMP_CELL).floor())
		return c.y * CaseFile.SIDE + c.x if Rect2i(0, 0, CaseFile.SIDE, CaseFile.SIDE).has_point(c) else -1

	func key_spots() -> Array[Rect2]:
		var out: Array[Rect2] = []
		for i in cells.size():
			@warning_ignore("integer_division")
			out.append(Rect2(Vector2(i % CaseFile.SIDE, i / CaseFile.SIDE) * STAMP_CELL, Vector2.ONE * STAMP_CELL))
		return out

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_over = _at((event as InputEventMouseMotion).position)
			queue_redraw()
		elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var at := _at((event as InputEventMouseButton).position)
			if at >= 0:
				accept_event()
				pressed_at.emit(at)

	func _draw() -> void:
		for i in cells.size():
			@warning_ignore("integer_division")
			var r := Rect2(Vector2(i % CaseFile.SIDE, i / CaseFile.SIDE) * STAMP_CELL, Vector2.ONE * STAMP_CELL)
			if cells[i]:
				draw_rect(r.grow(-1.0), INK)
			draw_rect(r, Color(INK, 0.25), false, 1.0)
			if i == _over:
				draw_rect(r.grow(-1.0), UiPalette.FG, false, 2.0)

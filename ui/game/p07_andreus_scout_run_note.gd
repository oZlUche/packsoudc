## P07-L1-07：战前屏自己那列底下的一行【藏身】（[P07AndreusScoutRun]）。只有这一趟选了藏身才建；整包时跟着棋盘变：
## 开战这样摆就生效 / 没有哪只包留着 2×2 / 两只包拼的不算 / 改信暂停
##
## QA-Faithless-Scout (L1-07 display, acceptance skill-yield-core): the "works" line reads in normal body ink, the other
## states name their reason in warn ink. Pointing at the line or giving it focus marks ONE qualifying 2x2 on the board
## (the block the fight would use: first by the judge order) with thin corner marks, and they go when it is left. With
## more than one block a second line says any one will do, once per fight. While an item is dragged the marks give way
## to the placement feedback and are worked out again on drop. No qualifying block, no marks. The marks layer ignores
## the mouse, is never saved and never decides anything: the fight still judges the board as it is at the start
class_name P07AndreusScoutRunNote
extends VBoxContainer

const WIDTH := 420.0
## Focus frame round the note
const FOCUS_INK := Color("e8c46a")

var run: RunState = null
var line: Label = null
## The "any one will do" line (only while the marks show and more than one block qualifies)
var many: Label = null

var _view: InventoryView = null
var _drag: DragLayer = null
var _marks: Marks = null
var _hovered := false
var _dragging := false
var _shown := {}


## The marks drawn over the board (child of the board view; ignores the mouse)
class Marks extends Control:
	## Corner marks: the length of each arm as a part of a cell, the line width and the ink (with a dark rim under it)
	const MARK_ARM := 0.32
	const MARK_W := 3.0
	const MARK_INK := Color("ffc928")
	const MARK_RIM := Color(0.08, 0.06, 0.04, 0.85)

	var rect := Rect2()     # in the view's local pixels; empty = nothing to mark

	func _init() -> void:
		name = "HideMarks"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func put(r: Rect2) -> void:
		rect = r
		visible = r.size != Vector2.ZERO
		queue_redraw()

	func _draw() -> void:
		if rect.size == Vector2.ZERO:
			return
		var arm := rect.size.x * 0.5 * MARK_ARM
		for pass_i in 2:
			var w := MARK_W + (2.0 if pass_i == 0 else 0.0)
			var ink := MARK_RIM if pass_i == 0 else MARK_INK
			for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
				var c: Vector2 = corner
				var sx := 1.0 if c.x <= rect.position.x else -1.0
				var sy := 1.0 if c.y <= rect.position.y else -1.0
				var inset := Vector2(sx, sy) * (MARK_W * 0.5)
				draw_line(c + inset, c + inset + Vector2(arm * sx, 0.0), ink, w)
				draw_line(c + inset, c + inset + Vector2(0.0, arm * sy), ink, w)


## 这一趟没选藏身 = null
static func make(p_run: RunState) -> P07AndreusScoutRunNote:
	if p_run == null or not P07FaithlessRun.chosen(p_run).has(P07AndreusScoutRun.HIDE):
		return null
	return P07AndreusScoutRunNote.new(p_run)


func _init(p_run: RunState) -> void:
	run = p_run
	name = "HideNote"
	alignment = BoxContainer.ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	line = UiTheme.make_wrapped("", 14, UiPalette.DIM, WIDTH)
	line.name = "HideLine"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(line)
	many = UiTheme.make_wrapped(P07AndreusScoutRun.tx("w_many"), 14, UiPalette.FG, WIDTH)
	many.name = "HideMany"
	many.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	many.visible = false
	add_child(many)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(_on_focus)
	focus_exited.connect(_on_focus)
	refresh()


## Hang the marks on [param view] (the player's board) and give way while [param drag] carries something
func attach(view: InventoryView, drag: DragLayer) -> void:
	_view = view
	_drag = drag
	if _view != null and _marks == null:
		_marks = Marks.new()
		_marks.visible = false
		_view.add_child(_marks)
		_view.cell_px_changed.connect(_sync)
	if _drag != null:
		_drag.drag_started.connect(_on_drag_started)
		_drag.drag_finished.connect(_on_drag_finished)


func _on_hover(on: bool) -> void:
	_hovered = on
	_sync()


func _on_focus() -> void:
	_sync()
	queue_redraw()


func _on_drag_started(_uid: int) -> void:
	_dragging = true
	_sync()


func _on_drag_finished(_uid: int, _dropped: bool) -> void:
	_dragging = false
	_sync()     # dropped: work the block out again from where things now lie


## 现在的原因（"" = 生效）
func why() -> String:
	return P07AndreusScoutRun.why(run)


func refresh() -> void:
	var w := why()
	line.text = P07AndreusScoutRun.tx("w_ready" if w == "" else "w_" + w)
	line.theme_type_variation = &"" if w == "" else UiTheme.LABEL_WARN     # works: body ink; does not: warn ink + its reason
	_sync()


## Pointed at or focused, and nothing is being dragged
func asking() -> bool:
	return (_hovered or has_focus()) and not _dragging and not _drag_live()


## The block the marks show now ({bag, at}; {} = none)
func marked() -> Dictionary:
	if _marks == null or not _marks.visible:
		return {}
	return _shown


## The marks layer over the board (null before [method attach])
func marks() -> Control:
	return _marks



func _drag_live() -> bool:
	return _drag != null and is_instance_valid(_drag) and _drag.is_dragging()


## Work the marks out again from the board as it is now
func _sync() -> void:
	_shown = {}
	var spots: Array[Dictionary] = []
	if asking() and why() == "":
		spots = P07AndreusScoutRun.spots(run.board)
	if not spots.is_empty():
		_shown = spots[0]     # the block the fight would note first (judge order: bag, then row, then column)
	many.visible = spots.size() > 1
	if _marks != null and is_instance_valid(_marks):
		if _shown.is_empty() or _view == null:
			_marks.put(Rect2())
		else:
			_marks.put(Rect2(_view.cell_origin_px(_shown["at"] as Vector2i), Vector2.ONE * 2.0 * _view.cell_px))


func _draw() -> void:
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size).grow(2.0), FOCUS_INK, false, 2.0)

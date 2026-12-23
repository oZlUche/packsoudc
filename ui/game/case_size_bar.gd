## COLLECTOR-07 背包里展示柜下面那一条：调宽、调高，先在棋盘上看新柜子占哪儿、哪些东西会移到地上，再确认或取消。
## 没拿【扩建展馆】、或者这个界面不许往地上放东西（战前）时整条不出现。
extends HFlowContainer

const Case := preload("res://core/run/roles/collector_case.gd")
const Geometry := preload("res://core/inventory/case_geometry.gd")
const AREA := Color(0.25, 0.53, 0.68, 0.45)
const LEAVING := Color(0.93, 0.53, 0.26, 0.6)

var _run: RunState
var _view: InventoryView
## 现在让不让动背包
var _allowed: Callable
var _want := Vector2i.ZERO
var _open := false
var _veil: Control
var _note: Label


func setup(run: RunState, view: InventoryView, allowed: Callable) -> void:
	_run = run
	_view = view
	_allowed = allowed
	name = "CaseSizeBar"
	custom_minimum_size.x = view.get_combined_minimum_size().x
	_veil = Control.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.visible = false
	_veil.draw.connect(_paint)
	view.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	refresh()


## 背包变了、拿了牌、改了信：收起预览重来
func refresh() -> void:
	_open = false
	_rebuild()


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_note = null
	visible = Case.adjustable(_run) and _allowed.call()
	_veil.visible = visible and _open
	if not visible:
		return
	var now := Geometry.dims(Case.box_of(_run))
	if not _open:
		_key(UiText.pick({"zh": "展柜大小 %d×%d", "en": "Case Size %d×%d"}) % [now.x, now.y], _start).name = "Open"
		return
	var most := Case.limit(_run)
	_stepper(UiText.pick({"zh": "宽", "en": "Width"}), Vector2i.RIGHT, _want.x, most.x)
	_stepper(UiText.pick({"zh": "高", "en": "Height"}), Vector2i.DOWN, _want.y, most.y)
	var plan := Case.plan(_run, _want)
	var ok := _key(UiText.pick({"zh": "确定", "en": "Confirm"}), confirm)
	ok.name = "Confirm"
	ok.disabled = plan.is_empty()
	_key(UiText.pick({"zh": "取消", "en": "Cancel"}), refresh).name = "Cancel"
	_note = UiTheme.label(Label.new(), 13, UiPalette.DIM)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = custom_minimum_size.x
	_note.text = _say(plan, now)
	add_child(_note)
	_veil.queue_redraw()


func _say(plan: Dictionary, now: Vector2i) -> String:
	if _want == now:
		return ""
	if plan.is_empty():
		return UiText.pick({"zh": "这里有动不了的东西", "en": "Something here can't be moved"})
	var names: Array[String] = []
	for uid in plan["drops"]:
		names.append(Names.of(_run.board.get_item(int(uid)).def))
	if names.is_empty():
		return UiText.pick({"zh": "没有东西会移到地上", "en": "Nothing will move to the ground"})
	return UiText.pick({"zh": "会移到地上：", "en": "Moves to the ground: "}) + UiText.pick({"zh": "、", "en": ", "}).join(names)


func note_text() -> String:
	return _note.text if _note != null else ""


func _start() -> void:
	if not _allowed.call():
		return
	_want = Geometry.dims(Case.box_of(_run))
	_open = true
	_rebuild()


## 加减一格（[param by] 是横向或纵向的一格）
func step(by: Vector2i) -> void:
	_want = (_want + by).clamp(Vector2i(Case.BASE, Case.BASE), Case.limit(_run))
	_rebuild()


func confirm() -> void:
	if _allowed.call() and Case.commit(_run, _want):
		refresh()
	else:
		_rebuild()


func _stepper(caption: String, axis: Vector2i, value: int, most: int) -> void:
	var less := _key("−", step.bind(-axis))
	less.disabled = value <= Case.BASE
	var label := UiTheme.label(Label.new(), 14, UiPalette.DIM)
	label.text = "%s %d" % [caption, value]
	add_child(label)
	var more := _key("+", step.bind(axis))
	more.disabled = value >= most


func _key(caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.pressed.connect(action)
	add_child(b)
	return b


func _paint() -> void:
	var plan := Case.plan(_run, _want)
	if plan.is_empty():
		return
	var cell := Vector2.ONE * _view.cell_px
	_veil.draw_rect(Rect2(_view.cell_origin_px(plan["origin"]), cell * Vector2(_want)), AREA)
	for uid in plan["drops"]:
		var inst := _run.board.get_item(int(uid))
		for c in inst.cells():
			_veil.draw_rect(Rect2(_view.cell_origin_px(inst.origin + c), cell), LEAVING)

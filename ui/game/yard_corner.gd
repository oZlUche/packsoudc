## YARD-01 主界面右下角：上面是棚子（点【棚子】才摊开），下面是院子（[code]yard_board.gd[/code]）。
## 棚子里的一样点一下自己找地方，或者拖进院子
extends VBoxContainer

const Yard := preload("res://core/meta/yard.gd")
const Board := preload("res://ui/game/yard_board.gd")
const CELL := 52.0
const CHIP := 44.0

var flow: GameFlow = null
var board: Board = null
var shed: PanelContainer = null
var key: Button = null
var undo_key: Button = null
var undo: BoardUndo = null
## 门口那把旧椅子：四页日志齐了才在，坐过就归院子（PAGES-03）
var chair: Control = null
var _chips: HFlowContainer = null
var _scale := 0.0


func setup(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "YardCorner"
	mouse_filter = MOUSE_FILTER_IGNORE
	shed = UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_SUMMARY_NOTE)
	shed.name = "Shed"
	shed.visible = false
	add_child(shed)
	_chips = UiTheme.hflow(8)
	shed.add_child(_chips)
	board = Board.new()
	board.setup(flow.meta.yard, Yard.tree_stage(flow.meta.runs), CELL)
	add_child(BoardFrame.wrap(board, "plain", true))
	key = UiTheme.make_menu_link(UiText.t("yard.shed"), toggle)
	var gate := UiTheme.hbox(12)
	gate.alignment = BoxContainer.ALIGNMENT_END
	add_child(gate)
	if LogPages.chair_out(flow.meta):
		chair = _picture(Yard.CHAIR)
		chair.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				chair.accept_event()
				sit())
		gate.add_child(chair)
	gate.add_child(key)
	undo = BoardUndo.new(func() -> Dictionary: return {"rows": flow.meta.yard.rows()}, func(to: Dictionary) -> bool: return flow.yard_lay(to["rows"]))
	undo_key = UiTheme.make_menu_link(UiText.t("board.undo"), back)
	undo_key.name = "Undo"
	undo_key.visible = false
	gate.add_child(undo_key)
	gate.move_child(undo_key, key.get_index())
	undo.changed.connect(func() -> void: undo_key.visible = undo.steps() > 0)
	var hand := Board.Hand.new(board, back)
	var near: Array[BoardCursor] = []
	BoardCursor.on(board, hand, near)
	BoardCursor.on(_chips, BoardHand.RowHand.new(_chips.get_children, func(i: int, twice: bool) -> void: _take_chip(i, twice), hand), near)
	board.moved.connect(func(id: int, at: Vector2i, rot: int) -> void: _done(flow.yard_put(id, at, rot)))
	board.shelved.connect(func(id: int) -> void: _done(flow.yard_put(id, Vector2i(-1, -1))))
	board.happened.connect(func(id: String) -> void:
		if id != Board.LEAVING and not flow.meta.yard.seen.has(id):
			flow.yard_seen(id)
			board.yard = flow.meta.yard)     # 存不上会换回原来那份
	_fill()


## 跟着菜单一起缩放
func fit(s: float) -> void:
	if not is_equal_approx(s, _scale):
		_scale = s
		if chair != null:
			chair.custom_minimum_size = Vector2.ONE * roundf(CHIP * s)
		board.set_cell(roundf(CELL * s))
		_fill()
	reset_size()


func toggle() -> void:
	shed.visible = not shed.visible
	_fill()
	if shed.visible:
		FirstWindow.offer(self, flow, &"yard")


## 坐一下：看见一个人走远，椅子进了棚子
func sit() -> void:
	if not flow.yard_sit():
		_done(false)
		return
	chair.queue_free()
	chair = null
	board.refresh(flow.meta.yard)
	board.play({"id": Board.LEAVING})
	_fill()


## 退一步；手上拿着就只放回原处
func back() -> void:
	if board.is_dragging():
		board.cancel()
		return
	if undo.steps() > 0:
		_done(undo.undo())


## 键盘、手柄从棚子里拿：拿在手上走进院子；双击自己找地方
func _take_chip(i: int, twice: bool) -> void:
	var id := int(_chips.get_child(i).get_meta("piece"))
	var p: Dictionary = board.yard.piece(id)
	if twice:
		put(p)
		return
	p["rot"] = 0
	board.grab(p, Vector2.ZERO, Vector2.ONE * board.cell * 0.5)
	board.lift()


func _done(ok: bool) -> void:
	undo.note()
	board.refresh(flow.meta.yard)
	if not ok:     # 做不成：闪一下
		board.modulate = Color(1.0, 0.6, 0.55)
		board.create_tween().tween_property(board, "modulate", Color.WHITE, 0.3)
	_fill()


func _fill() -> void:
	if not shed.visible:
		return
	UiTheme.clear_children(_chips)
	_chips.custom_minimum_size = Vector2(0, CHIP * _scale)
	for p in board.yard.pieces:
		if not Yard.placed(p):
			_chips.add_child(_chip(p))


func _chip(p: Dictionary) -> Control:
	var c := _picture(p["kind"])
	c.set_meta("piece", int(p["id"]))
	c.gui_input.connect(_chip_input.bind(p, c))
	return c


## 画着一样东西、能点的一小块
func _picture(kind: String) -> Control:
	var c := Control.new()
	var s := Vector2(Yard.size_of(kind, 0))
	var side := roundf(CHIP * _scale)
	c.custom_minimum_size = Vector2(side * maxf(1.0, s.x / s.y), side)
	c.tooltip_text = Board.title(kind)
	c.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	c.draw.connect(func() -> void: Board.paint(c, kind, Rect2(Vector2.ZERO, c.size), board.tree_stage))
	return c


func _chip_input(event: InputEvent, p: Dictionary, c: Control) -> void:
	var at: Vector2 = board.get_global_transform().affine_inverse() * (c.get_global_transform() * (event as InputEventMouse).position) if event is InputEventMouse else Vector2.ZERO
	if event is InputEventMouseMotion:
		board.drag_to(at)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			p["rot"] = 0
			board.grab(p, at, Vector2(Yard.size_of(p["kind"], 0)) * board.cell * 0.5)
		elif not board.drop():
			put(p)
		c.accept_event()


## 点了一下：自己找地方；院子满了就闪一下
func put(p: Dictionary) -> void:
	var spot: Dictionary = board.yard.find_spot(p)
	_done(not spot.is_empty() and flow.yard_put(int(p["id"]), spot["at"], spot["rot"]))

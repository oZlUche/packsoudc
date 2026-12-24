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
	key.size_flags_horizontal = SIZE_SHRINK_END
	add_child(key)
	board.moved.connect(func(id: int, at: Vector2i, rot: int) -> void: _done(flow.yard_put(id, at, rot)))
	board.shelved.connect(func(id: int) -> void: _done(flow.yard_put(id, Vector2i(-1, -1))))
	board.happened.connect(func(id: String) -> void:
		if not flow.meta.yard.seen.has(id):
			flow.yard_seen(id)
			board.yard = flow.meta.yard)     # 存不上会换回原来那份
	_fill()


## 跟着菜单一起缩放
func fit(s: float) -> void:
	if not is_equal_approx(s, _scale):
		_scale = s
		board.set_cell(roundf(CELL * s))
		_fill()
	reset_size()


func toggle() -> void:
	shed.visible = not shed.visible
	_fill()


func _done(ok: bool) -> void:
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
	var c := Control.new()
	var s := Vector2(Yard.size_of(p["kind"], 0))
	var side := roundf(CHIP * _scale)
	c.custom_minimum_size = Vector2(side * maxf(1.0, s.x / s.y), side)
	c.tooltip_text = Board.title(p["kind"])
	c.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	c.set_meta("piece", int(p["id"]))
	c.draw.connect(func() -> void: Board.paint(c, p["kind"], Rect2(Vector2.ZERO, c.size), board.tree_stage))
	c.gui_input.connect(_chip_input.bind(p, c))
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

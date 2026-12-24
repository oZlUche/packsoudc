## BOARD-SAME-01 键盘和手柄在一块棋盘上按格走。跟着焦点亮，用鼠标时看不见。
## 方向键、十字键走一格，走到边上接着走进旁边那块；确认拿起、放下，放下后停在原地。
## 手柄：B 放回原处（空手 = 返回），X 是双击那件事，Y 撤回，左右肩键转向。键盘转向和放回照背包（[DragLayer]），Shift + 确认是双击，Ctrl + Z 撤回
class_name BoardCursor
extends Control

const RING := Color("ffe08a")
const WALK := {&"ui_left": Vector2i.LEFT, &"ui_right": Vector2i.RIGHT, &"ui_up": Vector2i.UP, &"ui_down": Vector2i.DOWN}

## 最近一下按的是键盘、手柄（真）还是鼠标（假），全部棋盘共用
static var by_keys := false

var board: Control = null
var hand: BoardHand = null
## 这一屏上挨着的几块，走到边上往里接
var peers: Array[BoardCursor] = []
var cell := Vector2i.ZERO
## 拿着东西走出了边：停在外面那一格，确认 = 扔到地上（那里许扔才走得出去）
var out := Vector2i.ZERO


## 给 [param p_board] 配上。[param near] 是这一屏共用的那份名单
static func on(p_board: Control, p_hand: BoardHand, near: Array[BoardCursor]) -> BoardCursor:
	var c := BoardCursor.new()
	c.name = "Cursor"
	c.board = p_board
	c.hand = p_hand
	c.peers = near
	c.visible = false
	near.append(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.z_index = 1
	p_board.focus_mode = Control.FOCUS_ALL
	p_board.add_child(c, false, Node.INTERNAL_MODE_BACK)
	p_board.gui_input.connect(c.take)
	p_board.focus_entered.connect(c.show_at)
	p_board.focus_exited.connect(c._left)
	return c


## 一层 [DragLayer] 上的几块棋盘一次配齐
static func on_grids(views: Array, drag: DragLayer, back: Callable = Callable()) -> Array[BoardCursor]:
	var near: Array[BoardCursor] = []
	for v in views:
		if v != null:
			on(v, BoardHand.GridHand.new(v, drag, back), near)
	return near


## 摘下来（棋盘还在，要换一份光标）
func drop() -> void:
	board.gui_input.disconnect(take)
	board.focus_entered.disconnect(show_at)
	board.focus_exited.disconnect(_left)
	peers.erase(self)
	queue_free()


func _exit_tree() -> void:
	peers.erase(self)


func _input(event: InputEvent) -> void:
	if event.device == KeyWalk.DEVICE or (KeyWalk.on and event is InputEventMouse):
		return     # KEYS-01 替玩家挪的鼠标；真动了鼠标它先收起来
	if event is InputEventKey or event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		by_keys = true
	elif event is InputEventMouseButton or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative != Vector2.ZERO):
		if by_keys:
			by_keys = false
			get_tree().call_group(&"board_cursors", "show_at")


func _ready() -> void:
	add_to_group(&"board_cursors")


## 没人拿着焦点时按方向：从这一屏第一块走起
func _unhandled_input(event: InputEvent) -> void:
	if peers.is_empty() or peers[0] != self or not board.is_visible_in_tree() or get_viewport().gui_get_focus_owner() != null:
		return
	if _way(event) != Vector2i.ZERO:
		enter()
		get_viewport().set_input_as_handled()


func lit() -> bool:
	return by_keys and board.has_focus() and hand.size() != Vector2i.ZERO


## 照现在的焦点和用的什么，亮起来或者收起来
func show_at() -> void:
	var was := visible
	visible = lit()
	if not visible:
		if was:
			hand.untip()
		return
	cell = cell.clamp(Vector2i.ZERO, hand.size() - Vector2i.ONE)
	if not hand.holding():
		out = Vector2i.ZERO
	var r := hand.rect(cell)
	r.position += Vector2(out) * r.size * 1.5
	position = r.position
	size = r.size
	queue_redraw()
	_scroll_to()
	if out != Vector2i.ZERO:
		hand.hover_out(r.get_center())
	elif hand.holding():
		hand.hover(cell)
	else:
		hand.tip(cell)


func _left() -> void:
	show_at()


## 走进这一块；[param from] 给了全局位置就停在最近的一格
func enter(from: Vector2 = Vector2.INF) -> void:
	by_keys = true
	if from.is_finite():
		var best := INF
		for y in hand.size().y:
			for x in hand.size().x:
				var d := from.distance_squared_to(board.get_global_transform() * hand.rect(Vector2i(x, y)).get_center())
				if d < best:
					best = d
					cell = Vector2i(x, y)
	board.grab_focus()
	show_at()


## 棋盘收到的输入都先过这里
func take(event: InputEvent) -> void:
	if act(event) and board.is_inside_tree():
		board.accept_event()


## 做这一下。返回接没接
func act(event: InputEvent) -> bool:
	var way := _way(event)
	if way != Vector2i.ZERO:
		by_keys = true
		if visible:
			return walk(way)
		show_at()
		return visible
	if not lit():
		return false
	if event.is_action_pressed(&"ui_accept") or _is_pad(event, JOY_BUTTON_A):     # 引擎自带的确认里没有手柄
		if event is InputEventKey and (event as InputEventKey).shift_pressed:
			_quick()
		else:
			press()
		return true
	if event.is_action_pressed(&"ui_undo") and not hand.holding():
		hand.undo()
		show_at()
		return true
	var pad := event as InputEventJoypadButton
	if pad == null or not pad.pressed:
		return false
	match pad.button_index:
		JOY_BUTTON_B:
			if hand.holding():
				hand.cancel()
				show_at()
			else:
				_escape.call_deferred()
		JOY_BUTTON_X:
			_quick()
		JOY_BUTTON_Y:
			if hand.holding():
				hand.cancel()
			else:
				hand.undo()
			show_at()
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			hand.turn(1 if pad.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
			show_at()
		_:
			return false
	return true


## 拿起来，或者放下。放下后还停在这一格
func press() -> void:
	hand.untip()
	if out != Vector2i.ZERO:
		hand.throw(position + size * 0.5)
	elif hand.holding():
		hand.put(cell)
	else:
		hand.pick(cell)
	if is_inside_tree():
		show_at()


func _quick() -> void:
	if hand.holding():
		return
	hand.untip()
	hand.quick(cell)
	if is_inside_tree():
		show_at()


func walk(way: Vector2i) -> bool:
	if out != Vector2i.ZERO:
		if way == -out:
			out = Vector2i.ZERO
			show_at()
		return true
	var to := cell + way
	if Rect2i(Vector2i.ZERO, hand.size()).has_point(to) and hand.rect(to).has_area():
		cell = to
		show_at()
		return true
	var here := board.get_global_transform() * hand.rect(cell).get_center()
	var best: BoardCursor = null
	var near := INF
	for p in peers:
		if p == self or not p.board.is_visible_in_tree() or p.hand.size() == Vector2i.ZERO:
			continue
		var r := p.board.get_global_rect()
		var to_it := here.clamp(r.position, r.end) - here
		if to_it.dot(Vector2(way)) > 0.0 and to_it.length() < near:
			near = to_it.length()
			best = p
	if best != null:
		best.enter(here)
		return true
	if hand.holding() and hand.can_throw():
		out = way
		show_at()
	if not hand.holding() and KeyWalk.leave_board(board, way):
		return true
	return hand.holding()     # 手上拿着东西不离开棋盘；空手就照常走到旁边的键


## 空手按返回：和键盘的 Esc 一样
func _escape() -> void:
	if not is_inside_tree():
		return
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc)


static func _is_pad(event: InputEvent, button: JoyButton) -> bool:
	return event is InputEventJoypadButton and event.is_pressed() and (event as InputEventJoypadButton).button_index == button


## 这一下是往哪边走（摇杆推住只算一下）
static func _way(event: InputEvent) -> Vector2i:
	for action: StringName in WALK:
		if event is InputEventJoypadMotion:
			if event.is_action(action) and Input.is_action_just_pressed(action):
				return WALK[action]
		elif event.is_action_pressed(action, true):
			return WALK[action]
	return Vector2i.ZERO


func _scroll_to() -> void:
	var n := board.get_parent()
	while n != null:
		if n is ScrollContainer:
			(n as ScrollContainer).ensure_control_visible(self)
			return
		n = n.get_parent()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), Color(0, 0, 0, 0.7), false, 5.0)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), RING, false, 2.5)

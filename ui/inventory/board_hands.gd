## BOARD-SAME-01 一处小棋盘的手法：【撤回】和按格走的光标，挂在 [DragLayer] 管着的几块棋盘上。
## 拿起、放下、转向、右键和 Esc 放回本来就是 [DragLayer] 那一段，这里不另写
class_name BoardHands
extends Node

## 退了一步
signal undone()

var drag: DragLayer = null
var undo: BoardUndo = null
var cursors: Array[BoardCursor] = []
var _rooms: Callable
var _keys: Array[BaseButton] = []


## [param rooms] 见 [method BoardUndo.of_items]；空的 = 这里的规矩是不能反悔，只要光标
static func on(host: Node, p_drag: DragLayer, views: Array, rooms: Callable = Callable()) -> BoardHands:
	var h := BoardHands.new()
	h.name = "Hands"
	h.drag = p_drag
	h._rooms = rooms
	host.add_child(h)
	if rooms.is_valid():
		h.undo = BoardUndo.of_items(rooms)
		h.undo.changed.connect(h.sync)
		p_drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: h._soon())
	h.rewire(views)
	return h


## 棋盘视图或者棋盘换过了：光标和变动重新接上
func rewire(views: Array) -> void:
	for c in cursors:
		if is_instance_valid(c):
			c.drop()
	cursors = BoardCursor.on_grids(views, drag, back)
	if not _rooms.is_valid():
		return
	for room: Array in _rooms.call():
		for box: ItemContainer in room:
			if not box.changed.is_connected(_soon):
				box.changed.connect(_soon)
	_soon()


## [param b] 是【撤回】键（按下叫 [method back]）：没得退就按不动
func bind_key(b: BaseButton) -> void:
	_keys.append(b)
	b.name = "Undo"
	sync()


func sync() -> void:
	for b in _keys:
		if is_instance_valid(b):
			b.disabled = undo == null or undo.steps() == 0


## 撤回一步。手上拿着东西就只放回原处
func back() -> bool:
	if drag != null and drag.is_dragging():
		drag.cancel()
		return false
	settle()
	if undo == null or not undo.undo():
		return false
	undone.emit()
	return true


func _soon() -> void:
	settle.call_deferred()


## 同一帧里连着变的几下算一步；拿在手上不算
func settle() -> void:
	if undo != null and not drag.is_dragging():
		undo.note()

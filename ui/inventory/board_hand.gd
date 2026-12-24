## BOARD-SAME-01 [BoardCursor] 按格走时，在这一块棋盘上能做什么。默认什么也不做，各种棋盘各写一份；
## 背包那一类用 [GridHand]，和鼠标走的是 [DragLayer] 同一段拿起、放下
class_name BoardHand
extends RefCounted

func size() -> Vector2i:
	return Vector2i.ZERO


## 这一格画在棋盘控件的哪儿
func rect(_c: Vector2i) -> Rect2:
	return Rect2()


func holding() -> bool:
	return false


func pick(_c: Vector2i) -> void:
	pass


## 拿着东西走到这一格
func hover(_c: Vector2i) -> void:
	pass


func put(c: Vector2i) -> void:
	hover(c)


## 能不能扔到棋盘外面的地上
func can_throw() -> bool:
	return false


## 拿着走到棋盘外面的一点（棋盘坐标）
func hover_out(_at: Vector2) -> void:
	pass


func throw(_at: Vector2) -> void:
	pass


## 双击做的那件事
func quick(_c: Vector2i) -> void:
	pass


func turn(_step: int) -> void:
	pass


func cancel() -> void:
	pass


func undo() -> void:
	pass


## 空手停在这一格：出说明窗；没东西就收
func tip(_c: Vector2i) -> void:
	pass


func untip() -> void:
	pass


## 一块 [InventoryView]
class GridHand extends BoardHand:
	var view: InventoryView
	var drag: DragLayer
	var back: Callable

	func _init(p_view: InventoryView, p_drag: DragLayer, p_back: Callable = Callable()) -> void:
		view = p_view
		drag = p_drag
		back = p_back

	func size() -> Vector2i:
		return view.inventory.size if view.inventory != null else Vector2i.ZERO

	func rect(c: Vector2i) -> Rect2:
		return Rect2(view.cell_origin_px(c), Vector2.ONE * view.cell_px)

	func at(c: Vector2i) -> Vector2:
		return view.get_global_transform() * rect(c).get_center()

	func holding() -> bool:
		return drag != null and drag.is_dragging()

	func pick(c: Vector2i) -> void:
		var uid := view.uid_at_cell(c)
		if uid == GridInventory.EMPTY_UID:
			return
		if view.select_mode:
			view.item_picked.emit(view, uid)
			return
		if drag == null:     # 只能拿、不能摆的一窝
			quick(c)
			return
		view.grab_requested.emit(view, uid, rect(c).get_center())
		if holding():
			drag.point_at(at(c))

	func hover(c: Vector2i) -> void:
		drag.point_at(at(c))

	func put(c: Vector2i) -> void:
		drag.drop_at(at(c))

	func can_throw() -> bool:
		return drag != null and drag.drop_outside_to_stash and drag.stash != null

	func hover_out(p: Vector2) -> void:
		drag.point_at(view.get_global_transform() * p)

	func throw(p: Vector2) -> void:
		drag.drop_at(view.get_global_transform() * p)

	func quick(c: Vector2i) -> void:
		var uid := view.uid_at_cell(c)
		if uid != GridInventory.EMPTY_UID and not view.select_mode:
			view.item_double_clicked.emit(view, uid)

	func turn(step: int) -> void:
		if holding():
			drag.rotate_dragged(step)

	func cancel() -> void:
		drag.cancel()

	func undo() -> void:
		if back.is_valid():
			back.call()

	func tip(c: Vector2i) -> void:
		var window := HoverTip.host_for(view)
		if window != null:
			window.point_at(view, rect(c).get_center())

	func untip() -> void:
		var window := HoverTip.host_for(view)
		if window != null:
			window.unpoint()


## 排成一溜的格子（旧物的碎块、棚子里的东西、架子上的影子）：[param cells] = `func() -> Array` 当下的那几个控件，
## [param on_press] = `func(第几个, 是不是双击)`，拿起、挑中都是它；[param host] 是手上那件归谁管的那块棋盘
class RowHand extends BoardHand:
	var cells: Callable
	var on_press: Callable
	var host: BoardHand
	var columns := 0

	func _init(p_cells: Callable, p_press: Callable, p_host: BoardHand = null, p_columns: int = 0) -> void:
		cells = p_cells
		on_press = p_press
		host = p_host
		columns = p_columns

	func size() -> Vector2i:
		var n: int = cells.call().size()
		if n == 0:
			return Vector2i.ZERO
		return Vector2i(n, 1) if columns == 0 else Vector2i(columns, ceili(float(n) / columns))

	func _one(c: Vector2i) -> Control:
		var all: Array = cells.call()
		var i := c.y * maxi(1, columns) + c.x
		return all[i] if i < all.size() else null

	func rect(c: Vector2i) -> Rect2:
		var one := _one(c)
		if one == null:
			return Rect2()
		return Rect2(one.position, one.size)

	func holding() -> bool:
		return host != null and host.holding()

	func pick(c: Vector2i) -> void:
		if _one(c) != null:
			on_press.call(c.y * maxi(1, columns) + c.x, false)

	func put(_c: Vector2i) -> void:
		if host != null:
			host.cancel()

	func quick(c: Vector2i) -> void:
		if _one(c) != null:
			on_press.call(c.y * maxi(1, columns) + c.x, true)

	func turn(step: int) -> void:
		if host != null:
			host.turn(step)

	func cancel() -> void:
		if host != null:
			host.cancel()

	func undo() -> void:
		if host != null:
			host.undo()

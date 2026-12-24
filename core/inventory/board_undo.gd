## BOARD-SAME-01 小棋盘的【撤回】：每变一次记一份「谁在哪儿」，一步一步退回去，至少十步。
## 只搬位置，不碰别的。东西多了、少了（吃掉、成交、放桶下去）就说明那一步不能反悔，从那里重新记起。
## 快照的样子：{rows: {编号: 位置}, …}。背包那一类用 [method of_items]；院子、旧物桌自己给读和写
class_name BoardUndo
extends RefCounted

signal changed()

const DEPTH := 30

var _read: Callable
var _write: Callable
var _past: Array[Dictionary] = []
var _now := {}
## 正在往回搬：途中的变动不算新的一步
var busy := false


## [param read] = `func() -> Dictionary`；[param write] = `func(快照) -> bool`，做不成要自己退回原样
func _init(read: Callable, write: Callable) -> void:
	_read = read
	_write = write
	_now = _read.call()


## [param rooms] = `func() -> Array`：每一项是一组 [ItemContainer]，同一组里东西能互相搬、编号不重
static func of_items(rooms: Callable) -> BoardUndo:
	return BoardUndo.new(func() -> Dictionary: return _snap(rooms.call()), func(to: Dictionary) -> bool: return _lay(rooms.call(), to))


## 棋盘变过了。和上次一样就不算一步。返回记没记
func note() -> bool:
	if busy:
		return false
	var at: Dictionary = _read.call()
	if at["rows"] == _now["rows"]:
		return false
	if _ids(at) == _ids(_now):
		_past.append(_now)
		if _past.size() > DEPTH:
			_past.pop_front()
	else:
		_past.clear()
	_now = at
	changed.emit()
	return true


## 做了不能反悔的事：从现在记起
func forget() -> void:
	_past.clear()
	_now = _read.call()
	changed.emit()


func steps() -> int:
	return _past.size()


## 退一步。东西已经不全、退不回去就作罢，什么也不动
func undo() -> bool:
	if _past.is_empty():
		return false
	busy = true
	var ok: bool = _write.call(_past.back())
	busy = false
	if not ok:
		forget()
		return false
	_past.pop_back()
	_now = _read.call()
	changed.emit()
	return true


## 直接回到造出来那一刻（中间没有一步步记）
func rewind() -> bool:
	return _write.call(_now)


static func _ids(at: Dictionary) -> Array:
	var out: Array = (at["rows"] as Dictionary).keys()
	out.sort()
	return out


#region 背包那一类
static func _snap(rooms: Array) -> Dictionary:
	var rows := {}
	var orders := []
	for r in rooms.size():
		var seats := []
		for c in (rooms[r] as Array).size():
			var box: ItemContainer = rooms[r][c]
			seats.append((box as GridInventory).order_snapshot() if box is GridInventory else {})
			for inst: ItemInstance in box.items():
				var ground := box as ItemStash
				rows["%d:%d" % [r, inst.uid]] = [c, inst.origin, inst.rotation] if ground == null \
					else [c, ground.index_of(inst.uid), inst.rotation, ground.spot_of(inst.uid), ground.tilt_of(inst.uid)]
		orders.append(seats)
	return {"rows": rows, "orders": orders}


static func _lay(rooms: Array, to: Dictionary) -> bool:
	var from := _snap(rooms)
	if _ids(from) != _ids(to):
		return false
	if _move(rooms, from, to):
		return true
	if not _move(rooms, _snap(rooms), from):
		push_error("BoardUndo: 没退成，也没能搬回原样")
	return false


## 先把要动的都拿起来（东西在前、包在后），再照 [param to] 放下（包在前）。哪件放不下就近收着，返回假
static func _move(rooms: Array, from: Dictionary, to: Dictionary) -> bool:
	var ok := true
	for r in rooms.size():
		var boxes: Array = rooms[r]
		var lift := {}
		for c in boxes.size():
			var box: ItemContainer = boxes[c]
			box.begin_batch()
			var moved := {}
			for inst: ItemInstance in box.items():
				var key := "%d:%d" % [r, inst.uid]
				if from["rows"][key] != to["rows"][key]:
					moved[inst] = true
			if moved.keys().any(func(i: ItemInstance) -> bool: return i.def.is_bag):
				for inst: ItemInstance in box.items():     # 包一动，压在上面的先都拿开
					if not inst.is_pinned() and not inst.def.is_bag:
						moved[inst] = true
			for bags: bool in [false, true]:
				for inst: ItemInstance in moved:
					if inst.def.is_bag == bags:
						lift[inst] = box
		for inst: ItemInstance in lift.keys():
			if (lift[inst] as ItemContainer).remove(inst.uid) == null:
				lift.erase(inst)
				ok = false
		var order := lift.keys()
		order.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _rank(a, to["rows"]["%d:%d" % [r, a.uid]]) < _rank(b, to["rows"]["%d:%d" % [r, b.uid]]))
		for inst: ItemInstance in order:
			var row: Array = to["rows"]["%d:%d" % [r, inst.uid]]
			var box: ItemContainer = boxes[row[0]] if int(row[0]) < boxes.size() else null
			if box != null and _set_down(box, inst, row):
				continue
			ok = false
			if not (lift[inst] as ItemContainer).admit(inst) and not boxes.any(func(b: ItemContainer) -> bool: return b.admit(inst)):
				push_error("BoardUndo: uid %d 没处放" % inst.uid)
		for c in boxes.size():
			if boxes[c] is GridInventory and c < (to["orders"][r] as Array).size() and not (to["orders"][r][c] as Dictionary).is_empty():
				(boxes[c] as GridInventory).restore_order(to["orders"][r][c])
			(boxes[c] as ItemContainer).end_batch()
	return ok


## 先放包；地上的按原来的先后放
static func _rank(inst: ItemInstance, row: Array) -> Array:
	return [0 if inst.def.is_bag else 1, row[1] if row.size() > 3 else 0, inst.uid]


static func _set_down(box: ItemContainer, inst: ItemInstance, row: Array) -> bool:
	inst.container_id = box.id     # 退回去不算重新置入
	if box is GridInventory:
		return row.size() == 3 and ((box as GridInventory).place(inst, row[1], row[2]) or (box as GridInventory).put_back(inst, row[1], row[2]))
	if not box is ItemStash or row.size() < 5:
		return false
	inst.rotation = row[2]
	if not (box as ItemStash).insert(inst, row[1], row[3]):
		return false
	(box as ItemStash).landing_from[inst.uid] = false
	(box as ItemStash).set_tilt(inst.uid, row[4])
	return true
#endregion

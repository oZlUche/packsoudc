## BOARD-SAME-01 小棋盘的【撤回】：每变一次记一份「谁在哪儿」，一步一步退回去，至少十步。
## 只搬位置、朝向、折法和叠放，不碰别的。东西多了、少了（吃掉、成交、放桶下去）就说明那一步不能反悔，从那里重新记起。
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
## 每件记一行：[code]{box: 第几个容器, at, rot, fold: 包的折角, half: 长武器折没折, over: 压着谁}[/code]；地上的 at 是第几个，多记 spot、tilt
static func _snap(rooms: Array) -> Dictionary:
	var rows := {}
	var orders := []
	var linings := {}
	for r in rooms.size():
		var seats := []
		for c in (rooms[r] as Array).size():
			var box: ItemContainer = rooms[r][c]
			var grid := box as GridInventory
			var ground := box as ItemStash
			seats.append(grid.order_snapshot() if grid != null else {})
			for inst: ItemInstance in box.items():
				var low := BoardStack.lower_of(grid, inst.uid)
				var row := {"box": c, "at": inst.origin, "rot": inst.rotation, "fold": BagFold.clean(inst.state.get(BagFold.KEY)),
					"half": WeaponFold.is_folded(inst.def), "over": low.uid if low != null else 0}
				if ground != null:
					row.merge({"over": int(inst.state.get(BoardStack.KEY, 0)), "at": ground.index_of(inst.uid), "spot": ground.spot_of(inst.uid), "tilt": ground.tilt_of(inst.uid)}, true)
				rows[_key(r, inst)] = row
				if grid != null and BagTune.kind_of(inst) == BagTune.LINING:
					linings[_key(r, inst)] = (inst.state[BagTune.KEY] as Dictionary).duplicate(true)
		orders.append(seats)
	return {"rows": rows, "orders": orders, "linings": linings}


static func _key(room: int, inst: ItemInstance) -> String:
	return "%d:%d" % [room, inst.uid]


## 做不成就全部搬回原样，中途放不下的一直拿在手上，不找别处塞
static func _lay(rooms: Array, to: Dictionary) -> bool:
	var from := _snap(rooms)
	if _ids(from) != _ids(to) or not _can_reshape(rooms, to):
		return false
	for boxes: Array in rooms:
		for box: ItemContainer in boxes:
			box.begin_batch()
	var hand := {}
	var ok := _move(rooms, to, hand)
	if not ok and not _move(rooms, from, hand):
		push_error("BoardUndo: 没退成，也没能搬回原样")
		for inst: ItemInstance in hand:
			if not (rooms[hand[inst]] as Array).any(func(b: ItemContainer) -> bool: return b.admit(inst)):
				push_error("BoardUndo: uid %d 没处放" % inst.uid)
	for boxes: Array in rooms:
		for box: ItemContainer in boxes:
			box.end_batch()
	return ok


## 折法变过的，现在还变不变得回去（比如折角的包后来改装了配重扣，就不行）
static func _can_reshape(rooms: Array, to: Dictionary) -> bool:
	for r in rooms.size():
		for box: ItemContainer in rooms[r]:
			for inst: ItemInstance in box.items():
				var row: Dictionary = to["rows"][_key(r, inst)]
				if BagFold.clean(inst.state.get(BagFold.KEY)) != row["fold"] \
						and not (BagTune.kind_of(inst) in ["", BagTune.FOLD] and (row["fold"].is_empty() or BagFold.can_remake(inst, row["fold"], BagFold.MAX_MOVES.size() - 1))):
					return false
				if WeaponFold.is_folded(inst.def) != row["half"] and not WeaponFold.can(inst):
					return false
	return true


## 先把要动的都拿起来（东西在前、包在后），再照 [param to] 放下（包在前，叠在上面的最后）。
## [param hand] = 拿在手上的：件 → 哪一组；放不下的留在里面，返回假
static func _move(rooms: Array, to: Dictionary, hand: Dictionary) -> bool:
	var ok := true
	var now: Dictionary = _snap(rooms)["rows"]
	for r in rooms.size():
		var boxes: Array = rooms[r]
		var bag_in_hand := hand.keys().any(func(i: ItemInstance) -> bool: return hand[i] == r and i.def.is_bag)
		for box: ItemContainer in boxes:
			var moved := {}
			for inst: ItemInstance in box.items():
				if now[_key(r, inst)] != to["rows"][_key(r, inst)]:
					moved[inst] = true
			if bag_in_hand or moved.keys().any(func(i: ItemInstance) -> bool: return i.def.is_bag):
				for inst: ItemInstance in box.items():     # 包一动，压在上面的先都拿开
					if not inst.is_pinned() and not inst.def.is_bag:
						moved[inst] = true
			for bags: bool in [false, true]:
				for inst: ItemInstance in moved:
					if inst.def.is_bag != bags:
						continue
					if box.remove(inst.uid) != null:
						hand[inst] = r
					else:
						ok = false
		var order := hand.keys().filter(func(i: ItemInstance) -> bool: return hand[i] == r)
		order.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _rank(a, to["rows"][_key(r, a)]) < _rank(b, to["rows"][_key(r, b)]))
		for inst: ItemInstance in order:
			var row: Dictionary = to["rows"][_key(r, inst)]
			if int(row["box"]) < boxes.size() and _set_down(boxes[row["box"]], inst, row, to["linings"].get(_key(r, inst), {})):
				hand.erase(inst)
			else:
				ok = false
		for c in boxes.size():
			if boxes[c] is GridInventory and c < (to["orders"][r] as Array).size() and not (to["orders"][r][c] as Dictionary).is_empty():
				(boxes[c] as GridInventory).restore_order(to["orders"][r][c])
	return ok


## 先放包，叠在别人上面的最后；地上的按原来的先后放
static func _rank(inst: ItemInstance, row: Dictionary) -> Array:
	return [0 if inst.def.is_bag else (1 if row["over"] == 0 or row.has("spot") else 2), row["at"] if row.has("spot") else 0, inst.uid]


static func _set_down(box: ItemContainer, inst: ItemInstance, row: Dictionary, lining: Dictionary) -> bool:
	_reshape(inst, row)
	inst.container_id = box.id     # 退回去不算重新置入
	var grid := box as GridInventory
	if grid != null:
		if row.has("spot") or not (BoardStack.put(grid, inst, row["at"], row["rot"], row["over"] != 0) or grid.put_back(inst, row["at"], row["rot"])):
			return false
		if not lining.is_empty() and BagTune.kind_of(inst) == "" and _linings_on(grid) < BagTune.lining_limit(int(lining["lv"])):
			inst.state[BagTune.KEY] = lining.duplicate(true)     # 收进包架时拆掉的衬板装回来
		return true
	var ground := box as ItemStash
	if ground == null or not row.has("spot"):
		return false
	inst.rotation = row["rot"]
	if not ground.insert(inst, row["at"], row["spot"]):
		return false
	ground.landing_from[inst.uid] = false
	ground.set_tilt(inst.uid, row["tilt"])
	return true


## 手上这件换回那时的折法和叠放记号
static func _reshape(inst: ItemInstance, row: Dictionary) -> void:
	if BagFold.clean(inst.state.get(BagFold.KEY)) != row["fold"]:
		BagFold.remake(inst, row["fold"])
	if WeaponFold.is_folded(inst.def) != row["half"]:
		WeaponFold.turn(inst, row["half"])
	if row["over"] != 0:
		inst.state[BoardStack.KEY] = row["over"]
	else:
		inst.state.erase(BoardStack.KEY)


static func _linings_on(board: GridInventory) -> int:
	return board.bags().filter(func(b: ItemInstance) -> bool: return BagTune.kind_of(b) == BagTune.LINING).size()
#endregion

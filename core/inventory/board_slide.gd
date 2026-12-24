## MAP07-A：背包歪过去以后，每件东西落在哪。只算位置，不改原来那块棋盘；战前敌情、战前准备、开战都用这一份。
##
## 每件往低的一边平移，最多 [param limit] 格，一格一格地挪：前面有别的东西、根须、缺格、没有包的格、不收它的包，就停。
## 挨着油缆的、货网里的不动，外面的也滑不进货网（MAP07-E，[member ItemDef.slide_hold]）。
## 从最低那边的开始挪；前面的让开了，后面的接着挪，直到谁也动不了。不转向、不换行。包自己不动。
class_name BoardSlide
extends RefCounted

## 低的一边：−1 = 左，1 = 右，0 = 放平
const LEFT := -1
const FLAT := 0
const RIGHT := 1


## 滑过以后的棋盘：一块副本，原来的一格不动。放平时就是原来那块。
## 副本里的东西和原件共用 [member ItemInstance.state]：编译时往东西身上记的账仍记在原件上
static func board_of(board: GridInventory, side: int, limit: int) -> GridInventory:
	if board == null or side == FLAT or limit <= 0:
		return board
	var out := board.layout_copy()
	for inst: ItemInstance in out.items():
		inst.state = board.get_item(inst.uid).state
	_run(out, side, limit)
	return out


## 每件滑了几格（uid → 1 以上的格数，没动的不在里面）
static func moved(board: GridInventory, side: int, limit: int) -> Dictionary:
	if board == null or side == FLAT or limit <= 0:
		return {}
	return _run(board.layout_copy(), side, limit)


## 这一件歪了也不动：包、钉在身上的、扎了根的、锁住的、油缆拴着的、货网兜着的
static func stays(board: GridInventory, inst: ItemInstance) -> bool:
	return inst.def == null or board.acts_as_bag(inst.def) or inst.is_pinned() or board.is_locked(inst.uid) or tied(board, inst) or BoardStack.in_stack(board, inst.uid)     # STACK-01：叠着的互相卡住，不滑


const BESIDE := &"beside"
const INSIDE := &"inside"


## MAP07-E：油缆自己、和油缆贴着边的（斜对角不算）、有一格在货网里的
static func tied(board: GridInventory, inst: ItemInstance) -> bool:
	if inst.def.slide_hold == BESIDE:
		return true
	for c in inst.cells():
		var at := inst.origin + c
		if _netted(board, at):
			return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := board.get_item(board.cell_uid(at + d)) if board.in_bounds(at + d) else null
			if next != null and next.def != null and next.def.slide_hold == BESIDE:
				return true
	return false


static func _netted(board: GridInventory, at: Vector2i) -> bool:
	var bag := board.get_item(board.bag_at(at))
	return bag != null and bag.def != null and bag.def.slide_hold == INSIDE


## 再挪一步会不会钻进货网
static func _into_net(board: GridInventory, inst: ItemInstance, step: Vector2i) -> bool:
	return inst.cells().any(func(c: Vector2i) -> bool: return _netted(board, inst.origin + c + step))


static func _run(grid: GridInventory, side: int, limit: int) -> Dictionary:
	var step := Vector2i(signi(side), 0)
	var loose: Array[ItemInstance] = []
	for inst: ItemInstance in grid.items():
		if not stays(grid, inst):
			loose.append(inst)
	loose.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var ea := _edge(a, step.x)
		var eb := _edge(b, step.x)
		return ea > eb if ea != eb else a.uid < b.uid)
	var out := {}
	var again := true
	while again:
		again = false
		for inst in loose:
			while int(out.get(inst.uid, 0)) < limit and not _into_net(grid, inst, step) and grid.shift(inst.uid, step):
				out[inst.uid] = int(out.get(inst.uid, 0)) + 1
				again = true
	return out


## 这一件最靠低处的那一格有多低
static func _edge(inst: ItemInstance, dir: int) -> int:
	var best := -9999
	for c in inst.cells():
		best = maxi(best, (inst.origin.x + c.x) * dir)
	return best

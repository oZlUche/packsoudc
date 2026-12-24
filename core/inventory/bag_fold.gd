## TECH-FOLD-01 折角背架：把一只普通矩形包的角格挪到外边 —— 能不能折、能挪到哪、折完的形状、存读。
##
## 折法记在实例状态 [constant KEY] 里：[code][[角 x, 角 y, 新 x, 新 y], …][/code]，坐标是这只包没折、没转时的格子
## （角在矩形里，新位置紧挨矩形外侧，可以是负数）。形状装在这只包自己的定义副本上（同补丁包、机关匣），价钱、名字照原定义。
class_name BagFold
extends RefCounted

const KEY := "fold"
const PATCH_KEY := "scav_patch_cells"
## 定义副本上的记号：[code]{"size": 没折时的长宽, "moves": 折法}[/code]（[ItemPainter] 按它从原图裁）
const META := &"bag_fold"
## 折几级能挪几个角
const MAX_MOVES: Array[int] = [0, 1, 1, 2]
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## 不能折的原因（文案键 `fold.why_<…>`）
const X_LEVEL := "level"
const X_BAG := "bag"
const X_LOAN := "loan"
const X_PINNED := "pinned"
const X_CORNER := "corner"
const X_SPOT := "spot"
const X_COUNT := "count"
const X_SPLIT := "split"
const X_EDGE := "edge"
const X_OVER := "over"
const X_ITEM := "item"
## STACK-01：包里有叠着的
const X_STACK := "stack"


#region 形状
## 普通包：没有稀有度、标签和任何特色字段的整块矩形包。特色包（专门收什么、有加成、有规矩的）不算
static func plain_def(def: ItemDef) -> bool:
	if def == null or not def.is_bag or def.shape == null or def.rarity != 0 or not def.tags.is_empty() or def.has_faith():
		return false
	if not def.bag_accept_tags.is_empty() or not def.bag_target_tags.is_empty() or not def.bag_mods.is_empty() \
			or not def.haul.is_empty() or not def.bag_solo.is_empty() or not def.effects.is_empty():
		return false
	if def.bag_extra_uses != 0 or def.bag_entrust_uses != 0 or def.bag_sacrifice or def.bag_homing or def.bag_wear_free or def.bag_exhibit:
		return false
	return true


## 这只包现在能不能折（空 = 能）
static func bag_why(bag: ItemInstance) -> String:
	if bag == null or not plain_def(bag.def) or size_of(bag) == Vector2i.ZERO or bag.state.has(PATCH_KEY) or FungusBag.is_fungus(bag):
		return X_BAG
	if bag.is_loan() or bag.state.has("role_loan") or bag.is_issued():
		return X_LOAN
	return X_PINNED if bag.is_pinned() else ""


## 没折时的长宽；不是整块矩形 = (0, 0)
static func size_of(bag: ItemInstance) -> Vector2i:
	if bag == null or bag.def == null or bag.def.shape == null:
		return Vector2i.ZERO
	return bag.def.get_meta(META)["size"] if bag.def.has_meta(META) else rect_of(bag.def.shape)


static func rect_of(shape: ItemShape) -> Vector2i:
	var s := shape.size_rotated(0)
	return s if s.x * s.y == shape.cell_count() and s.x * s.y >= 4 else Vector2i.ZERO


## 折了哪几处：每处 [code][角, 新位置][/code]；没折 = 空
static func moves_of(bag: ItemInstance) -> Array:
	return _parse(bag.state.get(KEY, null)) if bag != null else []


static func corners(size: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in [Vector2i.ZERO, Vector2i(size.x - 1, 0), Vector2i(0, size.y - 1), size - Vector2i.ONE]:
		if not out.has(c):
			out.append(c)
	return out


## [param corner] 在 [param level] 级能挪到哪几格（[param moves] = 别的已经挪了的角）。只看形状，不看棋盘
static func targets(size: Vector2i, corner: Vector2i, level: int, moves: Array = []) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(-1, size.y + 1):
		for x in range(-1, size.x + 1):
			var p := Vector2i(x, y)
			if shape_why(size, moves + [[corner, p]], level) == "":
				out.append(p)
	return out


## 这样折合不合规矩（空 = 合）
static func shape_why(size: Vector2i, moves: Array, level: int) -> String:
	if level < 1:
		return X_LEVEL
	if moves.size() > MAX_MOVES[mini(level, MAX_MOVES.size() - 1)]:
		return X_COUNT
	var gone := {}
	var added := {}
	for m in moves:
		if not corners(size).has(m[0]) or gone.has(m[0]):
			return X_CORNER
		gone[m[0]] = true
	for m in moves:
		var to: Vector2i = m[1]
		if _in_rect(to, size) or added.has(to):
			return X_SPOT
		added[to] = true
		var home := _side_cell(to, size)
		if not _in_rect(home, size) or gone.has(home):
			return X_EDGE     # 要贴着没挪走的边
		if level < 2 and not _same_long_side(m[0], to, size):
			return X_SPOT
	return "" if _connected(cells_with(size, moves)) else X_SPLIT


static func cells_with(size: Vector2i, moves: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(Vector2i(x, y))
	for m in moves:
		out.erase(m[0])
	for m in moves:
		out.append(m[1])
	return out


## 外侧那一格贴着矩形的哪一格；斜对角外面的不贴边
static func _side_cell(p: Vector2i, size: Vector2i) -> Vector2i:
	return Vector2i(clampi(p.x, 0, size.x - 1), clampi(p.y, 0, size.y - 1)) if (p.x >= 0 and p.x < size.x) != (p.y >= 0 and p.y < size.y) else Vector2i(-1, -1)


## Ⅰ 级：新位置在这个角自己那条长边的外侧（正方形四条边都算长边）
static func _same_long_side(corner: Vector2i, to: Vector2i, size: Vector2i) -> bool:
	if to.y < 0 or to.y >= size.y:
		return size.x >= size.y and corner.y == clampi(to.y, 0, size.y - 1)
	return size.y >= size.x and corner.x == clampi(to.x, 0, size.x - 1)


static func _in_rect(p: Vector2i, size: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(p)


static func _connected(cells: Array[Vector2i]) -> bool:
	if cells.is_empty():
		return false
	var seen := {cells[0]: true}
	var queue: Array[Vector2i] = [cells[0]]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in DIRS:
			if cells.has(c + d) and not seen.has(c + d):
				seen[c + d] = true
				queue.append(c + d)
	return seen.size() == cells.size()
#endregion


#region 棋盘上折
## 没折时的某一格现在在棋盘的哪一格（矩形外侧的也能问）
static func board_cell(bag: ItemInstance, p: Vector2i) -> Vector2i:
	return bag.origin + bag.def.shape.transform_point(p, bag.rotation)


## [method board_cell] 的逆
static func bag_cell(bag: ItemInstance, c: Vector2i) -> Vector2i:
	return bag.def.shape.untransform_point(c - bag.origin, bag.rotation)


## 把棋盘上的 [param bag] 折成 [param moves]（空 = 折回原样）会怎样，不动任何东西：
## [code]{"ok", "why", "item": 挡住的那一件（没有 = null）}[/code]。别的格子原地不动，包里的东西也不挪
static func check(board: GridInventory, bag: ItemInstance, moves: Array, level: int) -> Dictionary:
	if board == null or bag == null or board.get_item(bag.uid) != bag:
		return _no(X_BAG)
	var why := bag_why(bag)
	if why == "" and not moves.is_empty():
		why = shape_why(size_of(bag), moves, level)
	if why == "" and not moves.is_empty() and BoardStack.in_bag(board, bag):
		why = X_STACK
	if why != "":
		return _no(why)
	var now := {}
	for c in cells_with(size_of(bag), moves):
		now[board_cell(bag, c)] = true
	for c in now:
		if not board.in_bounds(c) or board.is_blocked(c):
			return _no(X_EDGE)
		var other := board.bag_at(c)
		if other != GridInventory.EMPTY_UID and other != bag.uid:
			return _no(X_OVER, board.get_item(other))
		var held := board.get_item(board.cell_uid(c)) if board.cell_uid(c) != GridInventory.EMPTY_UID else null
		if held != null and not bag_touches(board, bag, held):
			return _no(X_OVER, held)
	for c in bag.def.shape.cells_rotated(bag.rotation):
		var g := bag.origin + c
		if not now.has(g) and board.cell_uid(g) != GridInventory.EMPTY_UID:
			return _no(X_ITEM, board.get_item(board.cell_uid(g)))
	return {"ok": true, "why": "", "item": null}


static func bag_touches(board: GridInventory, bag: ItemInstance, held: ItemInstance) -> bool:
	return board.bags_touching(held.uid).has(bag.uid)


## 折。成不了什么都不变；返回同 [method check]
static func apply(board: GridInventory, bag: ItemInstance, moves: Array, level: int) -> Dictionary:
	var r := check(board, bag, moves, level)
	if not r["ok"] or moves == moves_of(bag):
		return r
	var old_def := bag.def
	var old_state: Variant = bag.state.get(KEY, null)
	var old_origin := bag.origin
	var rot := bag.rotation
	var cells: Array[Vector2i] = []
	for c in cells_with(size_of(bag), moves):
		cells.append(board_cell(bag, c))
	board.begin_batch()
	var payload := board.detach_bag(bag.uid)
	_install(bag, moves)
	bag.origin = ItemShape.min_of(cells)
	var ok := _put(board, bag, payload, bag.origin, rot)
	if not ok:
		bag.def = old_def
		bag.origin = old_origin
		if old_state == null:
			bag.state.erase(KEY)
		else:
			bag.state[KEY] = old_state
		if not _put(board, bag, payload, old_origin, rot):
			push_error("BagFold: 放不回去")
	board.end_batch()
	return r if ok else _no(X_ITEM)


static func _put(board: GridInventory, bag: ItemInstance, payload: Dictionary, origin: Vector2i, rot: int) -> bool:
	var locals: Array[Dictionary] = []
	for it: ItemInstance in payload["contents"]:
		locals.append(GridInventory.to_local(bag, it))
	payload["locals"] = locals
	payload["rotation"] = rot
	var report := board.bag_fit_report(payload, origin, rot)
	return report["ok"] and (report["fallen"] as Array).is_empty() and board.attach_bag(payload, origin, rot)


static func _no(why: String, item: ItemInstance = null) -> Dictionary:
	return {"ok": false, "why": why, "item": item}
#endregion


#region 存读
## 把 [param moves] 装到这只包上（只动这一件的定义副本和状态）
static func _install(bag: ItemInstance, moves: Array) -> void:
	var size := size_of(bag)
	var def := bag.def.duplicate(true) as ItemDef
	var shape := ItemShape.new()
	shape.cells = cells_with(size, moves)
	def.shape = shape
	if moves.is_empty():
		def.remove_meta(META)
		bag.state.erase(KEY)
	else:
		def.set_meta(META, {"size": size, "moves": moves.duplicate(true)})
		bag.state[KEY] = moves.map(func(m: Array) -> Array: return [m[0].x, m[0].y, m[1].x, m[1].y])
	bag.def = def


## 读档：按状态里的折法把形状装回去。读不懂的、不合规矩的当没折（包留着）
static func restore(bag: ItemInstance) -> void:
	if bag == null or not bag.state.has(KEY):
		return
	set_moves(bag, bag.state[KEY])


## 给一只不在棋盘上的包装上存档里的折法；返回认不认
static func set_moves(bag: ItemInstance, raw: Variant) -> bool:
	bag.state.erase(KEY)
	var moves := _parse(raw)
	var size := size_of(bag)
	if moves.is_empty() or not plain_def(bag.def) or size == Vector2i.ZERO or shape_why(size, moves, MAX_MOVES.size() - 1) != "":
		return false
	_install(bag, moves)
	return true


## BOOK-01：不在棋盘上的包改成这种折法（[param raw] 同存档那份，空 = 折回原样）。成不成先问 [method can_remake]
static func remake(bag: ItemInstance, raw: Array) -> void:
	_install(bag, _parse(raw))


static func can_remake(bag: ItemInstance, raw: Array, level: int) -> bool:
	return bag_why(bag) == "" and shape_why(size_of(bag), _parse(raw), level) == ""


## 存档那份折法收拾干净：全是整数；读不懂 = 空
static func clean(raw: Variant) -> Array:
	return _parse(raw).map(func(m: Array) -> Array: return [m[0].x, m[0].y, m[1].x, m[1].y])


static func _parse(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for row in raw:
		if not (row is Array) or (row as Array).size() != 4:
			return []
		for v in row:
			if not (v is int or v is float) or float(v) != floorf(float(v)) or absf(float(v)) > 64.0:
				return []
		out.append([Vector2i(int(row[0]), int(row[1])), Vector2i(int(row[2]), int(row[3]))])
	return out
#endregion

## START-01：出征页把一整套预设摆上棋盘。换几种先后来放，挑剩得最少的那种；展示柜里的东西用不了，不往里放。
class_name KitLayout
extends RefCounted

## 除了照单子和从大到小，再打乱几次
const SHUFFLES := 40


## 摆上去，返回摆不下的
static func lay(board: GridInventory, kit: Array[ItemInstance]) -> Array[ItemInstance]:
	var draft := board.layout_copy()     # 在副本上试，免得画面跟着一遍遍重画
	var big := kit.duplicate()
	big.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.def.cell_count() > b.def.cell_count())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kit.map(func(it: ItemInstance) -> String: return String(it.def.id)))
	var spots := {}
	var fewest := kit.size() + 1
	for n in SHUFFLES + 2:
		var order: Array = kit.duplicate() if n == 0 else big.duplicate()
		if n > 1:
			_shuffle(order, rng)
		var missed := _try(draft, order)
		if missed < fewest:
			fewest = missed
			spots.clear()
			for it: ItemInstance in kit:
				if draft.has_item(it.uid):
					spots[it.uid] = [it.origin, it.rotation]
		for it: ItemInstance in kit:
			if draft.has_item(it.uid):
				draft.remove(it.uid)
		if fewest == 0:
			break
	var out: Array[ItemInstance] = []
	for it in kit:
		if not spots.has(it.uid) or not board.place(it, spots[it.uid][0], spots[it.uid][1]):
			out.append(it)
	return out


static func _try(board: GridInventory, order: Array) -> int:
	var missed := 0
	for it: ItemInstance in order:
		missed += int(not _place(board, it))
	return missed


static func _place(board: GridInventory, it: ItemInstance) -> bool:
	for y in board.size.y:
		for x in board.size.x:
			for rot in it.def.shape.distinct_rotation_count():
				var at := Vector2i(x, y)
				if board.can_place_item(it, at, rot) and not in_case(board, it.def, at, rot) and not board._in_hole(at + it.def.cells_rotated(rot)[0]):
					return board.place(it, at, rot)
	return false


## 这样放会不会碰到展示柜
static func in_case(board: GridInventory, def: ItemDef, at: Vector2i, rot: int) -> bool:
	for c in def.cells_rotated(rot):
		var bag := board.get_item(board.bag_at(at + c))
		if bag != null and bag.def.bag_exhibit:
			return true
	return false


static func _shuffle(order: Array, rng: RandomNumberGenerator) -> void:
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: Variant = order[i]
		order[i] = order[j]
		order[j] = kept

## 敌人的核心区：武器和给它增益、被它收下的道具拼成的一整块（作者 2026-12-23）。
##
## 一组道具怎么拼只算一次、按内容记住（[method layouts]），之后整块随机转向、随机落在包里某处（[method place]），
## 不再每件在棋盘上逐格试。落点按每件真实占的格判断，不按外框：包是异形时外框放不下的，实际常常放得下。
class_name CoreBlock
extends RefCounted

## 一组最多留几种拼法（外框小的优先），拼的过程中每一步也只留这么多
const KEEP := 24
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## 内容键 → {"all": 拼法, "turned": {拼法下标 * 4 + 转几下: 转好的拼法}}。一种拼法是 [[格, 朝向] 或 null（没处挨着）, ...]，和组里的先后对应
static var _known: Dictionary = {}


## 把 [param g]（[param defs] 的下标，第一件是锚）整块摆上棋盘，摆上的写进 [param insts]。
## 返回没进这一块的下标：空 = 整组都在；一件都没摆上时就是整组
static func place(
	board: GridInventory, defs: Array[ItemDef], g: Array, rng: RandomNumberGenerator, insts: Dictionary
) -> Array[int]:
	var left: Array[int] = []
	var group := g.duplicate() if board.size.x * board.size.y <= GridInventory.MASK_CELLS else []
	if group.is_empty():
		left.assign(g)
	while group.size() >= 2:     # 整组摆不开就去掉最后一件再试，武器和前面的增益件仍在一起
		var spots := _find(board, defs, group, rng)
		if not spots.is_empty():
			for k in group.size():
				var i := int(group[k])
				if spots[k] == null:
					left.append(i)
					continue
				var inst := ItemInstance.create(defs[i], int(spots[k][1]))
				if board.place(inst, spots[k][0], int(spots[k][1])):
					insts[i] = inst
				else:
					left.append(i)
			return left
		left.append(int(group.pop_back()))
	for i in group:
		left.append(int(i))
	return left


## 找一处落点：随机挑拼法和朝向，头一个放得下的里再随机挑位置（没有随机数就都取第一个）。放不下返回空
static func _find(board: GridInventory, defs: Array[ItemDef], g: Array, rng: RandomNumberGenerator) -> Array:
	var parts: Array[ItemDef] = []
	var open: Array[int] = []
	for i in g:
		parts.append(defs[int(i)])
		open.append(board.open_mask(defs[int(i)]))
	var known := _entry_of(parts)
	var all: Array = known["all"]
	var order := range(all.size() * 4)
	if rng != null:
		EnemyPlacer._shuffle(order, rng)
	for n in order:
		var laid := _turned(known, parts, int(n))
		var span: Vector2i = laid["span"]
		var masks: Array[int] = []
		for k in parts.size():
			masks.append(0 if laid["at"][k] == null else mask_of(parts[k], laid["at"][k][0], int(laid["at"][k][1]), board.size.x))
		var fits: Array[Vector2i] = []
		for y in range(0, board.size.y - span.y + 1):
			for x in range(0, board.size.x - span.x + 1):
				var ok := true
				for k in parts.size():
					if (masks[k] << (y * board.size.x + x)) & ~open[k] != 0:
						ok = false
						break
				if ok:
					fits.append(Vector2i(x, y))
		if fits.is_empty():
			continue
		var o: Vector2i = fits[rng.randi_range(0, fits.size() - 1)] if rng != null else fits[0]
		var spots: Array = []
		for s: Variant in laid["at"]:
			if s == null:
				spots.append(null)
			else:
				spots.append([o + s[0], s[1]])
		return spots
	return []


## 占格记成整数：第 y 行第 x 列是第 y × [param width] + x 位
static func mask_of(def: ItemDef, at: Vector2i, rot: int, width: int) -> int:
	var m := 0
	for c in def.cells_rotated(rot):
		m |= 1 << ((at.y + c.y) * width + at.x + c.x)
	return m


## 这组道具的全部拼法（外框小的在前）
static func layouts(parts: Array[ItemDef]) -> Array:
	return _entry_of(parts)["all"]


static func _entry_of(parts: Array[ItemDef]) -> Dictionary:
	var points := []     # points[a][b]：a 的哪些格压在 b 身上就算挨着生效
	for i in parts.size():
		var row := []
		for j in parts.size():
			row.append([] if i == j else _points(parts[i], parts[j]))
		points.append(row)
	var key := var_to_str([parts.map(func(d: ItemDef) -> Array: return [d.shape.cells, d.adjacency != null]), points])
	if not _known.has(key):
		_known[key] = {"all": _build(parts, points), "turned": {}}
	return _known[key]


static func _points(a: ItemDef, b: ItemDef) -> Array:
	var out := []
	if a.adjacency == null:
		return out
	if a.adjacency.has_grant() and a.adjacency.grant_accepts(b):
		out.append_array(a.adjacency.grant_cells)
	if EnemyPlacer._receives_from(a, b):
		out.append_array(a.adjacency.receive_cells)
	if EnemyPlacer._loads_from(a, b):
		out.append_array(a.adjacency.load_cells)
	return out


## 从锚起一件件往上拼，每件都和已拼上的某件挨着生效；没有相邻关系的（作者硬配的组合）挨着边就行
static func _build(parts: Array[ItemDef], points: Array) -> Array:
	var kept: Array = [{"at": [[Vector2i.ZERO, 0]], "cells": EnemyPlacer._cell_set(parts[0].cells_rotated(0), Vector2i.ZERO)}]
	for k in range(1, parts.size()):
		var next: Array = []
		var seen := {}
		for one in kept:
			for rot in (4 if parts[k].adjacency != null else parts[k].shape.distinct_rotation_count()):
				for o in _origins(parts, points, one["at"], k, rot):
					var cells: Dictionary = one["cells"].duplicate()
					var clear := true
					for c in parts[k].cells_rotated(rot):
						if cells.has(o + c):
							clear = false
							break
						cells[o + c] = true
					if not clear:
						continue
					var at: Array = one["at"] + [[o, rot]]
					var mark := str(at)
					if not seen.has(mark):
						seen[mark] = true
						next.append({"at": at, "cells": cells, "area": _area(cells), "n": next.size()})
		if next.is_empty():     # 没处可挨：这件不进核心区
			for one in kept:
				one["at"].append(null)
			continue
		next.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a["area"] < b["area"] if a["area"] != b["area"] else a["n"] < b["n"])
		kept = next.slice(0, KEEP)
	return kept.map(func(one: Dictionary) -> Array: return one["at"])


## 第 [param k] 件以 [param rot] 朝向摆在哪些格能和已拼上的挨着生效
static func _origins(parts: Array[ItemDef], points: Array, at: Array, k: int, rot: int) -> Array:
	var out := {}
	var mine := parts[k].cells_rotated(rot)
	var related := false
	for j in at.size():
		related = related or not points[k][j].is_empty() or not points[j][k].is_empty()
	for j in at.size():
		if at[j] == null:
			continue
		var o: Vector2i = at[j][0]
		var theirs := parts[j].cells_rotated(int(at[j][1]))
		for p: Vector2i in points[k][j]:
			for c in theirs:
				out[o + c - parts[k].shape.transform_point(p, rot)] = true
		for p: Vector2i in points[j][k]:
			for c in mine:
				out[o + parts[j].shape.transform_point(p, int(at[j][1])) - c] = true
		if not related:
			for c in theirs:
				for side in SIDES:
					for m in mine:
						out[o + c + side - m] = true
	return out.keys()


static func _area(cells: Dictionary) -> int:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for c: Vector2i in cells:
		lo = lo.min(c)
		hi = hi.max(c)
	return (hi.x - lo.x + 1) * (hi.y - lo.y + 1)


## 第 [param n] 种摆法 = 第 n / 4 种拼法转 n % 4 下，挪回左上角
static func _turned(known: Dictionary, parts: Array[ItemDef], n: int) -> Dictionary:
	if known["turned"].has(n):
		return known["turned"][n]
	@warning_ignore("integer_division")
	var base: Array = known["all"][n / 4]
	var idx: Array = range(base.size()).filter(func(k: int) -> bool: return base[k] != null)
	var fixed := {}
	for k in idx:
		fixed[k] = base[k]
	var moved := EnemyPlacer._turn_group(parts, idx, fixed, n % 4)
	var at := []
	at.resize(base.size())
	var span := Vector2i.ZERO
	for j in idx.size():
		at[idx[j]] = moved[j]
		span = span.max((moved[j][0] as Vector2i) + parts[idx[j]].shape.size_rotated(int(moved[j][1])))
	known["turned"][n] = {"at": at, "span": span}
	return known["turned"][n]

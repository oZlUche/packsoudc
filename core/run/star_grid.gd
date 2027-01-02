extends RefCounted

const Matcher := preload("res://core/inventory/star_match.gd")
const Items := preload("res://core/inventory/star_items.gd")

const SIZES := {"ruler": Vector2i(4, 2), "cross": Vector2i(3, 3), "fork": Vector2i(4, 4)}
## 第一条线读完以后拐下去的那一格，只给五枚的线用（STAR-TUNE-01）
const TURNS := {"ruler": Vector2i(3, 1)}


## 这个型号的几条线，每条是按顺序的本地格；不认识的型号 = 空
static func lanes_of(model: String) -> Array:
	match model:
		"ruler":
			return [_line(Vector2i(0, 0), Vector2i(1, 0), 4)]
		"cross":
			return [_line(Vector2i(0, 1), Vector2i(1, 0), 3), _line(Vector2i(1, 0), Vector2i(0, 1), 3)]
		"fork":
			return [_line(Vector2i(0, 1), Vector2i(1, 0), 4), _line(Vector2i(1, 0), Vector2i(0, 1), 4), _line(Vector2i(0, 0), Vector2i(1, 1), 4)]
	return []


## 试着放一件、还没真放上去的（[method read] 的 ghost），它的 uid。和根须的 [constant GridInventory.ROOT_UID] 错开
const GHOST := -2
## 读线时一并核对的旧认法，新的在前
const OLD: Array[int] = [Items.GAPPED, Items.FIRST]


## [param ghost] = 假装放上去的一件：棋盘格 → [字母, 从哪一回的认法起才认得]（STAR-READ-01）。
## 每条线 {text, uids}。拐弯那格有东西时多一项 turn = [uid, 字母]；
## 照旧认法读出来不一样时，多一项 before = [上一回的认法, 最早的认法]，各是一条 {text, uids, turn}
static func read(grid: GridInventory, bag_uid: int, model: String, elements: Dictionary, sealed: Dictionary, recolor: Dictionary = {}, ghost: Dictionary = {}) -> Array:
	if grid == null or bag_uid <= 0:
		return []
	var lanes := lanes_of(model)
	if lanes.is_empty():
		return []
	var w: int = SIZES[model].x
	var h: int = SIZES[model].y
	var bag: ItemInstance = grid.get_item(bag_uid)
	if bag == null or bag.def == null or bag.def.shape == null or not bag.def.is_bag:
		return []
	var rot: int = bag.rotation
	if rot < 0 or rot > 3:
		return []
	var shape: Array = bag.def.cells_rotated(0)
	if shape.size() != w * h:
		return []
	var seen: Dictionary = {}
	for v: Variant in shape:
		if typeof(v) != TYPE_VECTOR2I:
			return []
		var c: Vector2i = v
		if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h or seen.has(c):
			return []
		seen[c] = true
	var origin: Vector2i = bag.origin
	for y: int in range(h):
		for x: int in range(w):
			if grid.bag_at(origin + bag.def.shape.transform_point(Vector2i(x, y), rot)) != bag_uid:
				return []
	var out: Array = []
	for lane: Array in lanes:
		var line := {"text": "", "uids": [] as Array[int]}
		var before: Array[Dictionary] = [{"text": "", "uids": [] as Array[int]}, {"text": "", "uids": [] as Array[int]}]
		var turn: Array[Vector2i] = []
		if out.is_empty() and TURNS.has(model):
			turn.append(TURNS[model])
		for local: Vector2i in lane + turn:
			var at: Vector2i = origin + bag.def.shape.transform_point(local, rot)
			var uid: int = grid.cell_uid(at)
			if uid <= 0 and ghost.has(at):
				uid = GHOST
			if uid == 0 or uid == bag_uid or sealed.has(uid) or line["uids"].has(uid) or before.any(func(old: Dictionary) -> bool: return old["uids"].has(uid)):
				continue
			var letter := ""
			var olds: Array[String] = ["", ""]
			if uid == GHOST:
				letter = String(ghost[at][0])
				for i in OLD.size():
					olds[i] = letter if OLD[i] >= int(ghost[at][1]) else ""
			else:
				if grid.bag_of(uid) != bag_uid:
					continue
				var item: ItemInstance = grid.get_item(uid)
				if item == null or item.def == null:
					continue
				letter = Items.letter_of(item.def, item.rotation, elements)
				for i in OLD.size():
					olds[i] = Items.letter_of(item.def, item.rotation, elements, OLD[i])
				if recolor.has(uid) and int(recolor[uid][0]) == out.size():
					letter = String(recolor[uid][1])
					olds.fill(letter)
				if item.def.id == RuleBreakers.BLANK and item == RuleBreakers.blank(grid):
					letter = Matcher.ANY     # UNIQUE-02 空白铭牌
					olds.fill(letter)
			for row: Array in [[line, letter], [before[0], olds[0]], [before[1], olds[1]]]:
				if row[1] == "":
					continue
				if turn.has(local):
					row[0]["turn"] = [uid, row[1]]
				else:
					row[0]["text"] += row[1]
					row[0]["uids"].append(uid)
		if before.any(func(old: Dictionary) -> bool: return old["text"] != line["text"] or old.get("turn") != line.get("turn")):
			line["before"] = before
		out.append(line)
	return out


## 拐弯那一小段在棋盘上的两格：[从哪格, 到哪格, 往哪边鼓]；这个型号不拐 = 空
static func turn_of(bag: ItemInstance, model: String) -> Array[Vector2i]:
	if bag == null or not TURNS.has(model):
		return []
	var lane: Array = lanes_of(model)[0]
	var at := [lane[-2], lane[-1], TURNS[model]].map(func(c: Vector2i) -> Vector2i: return bag.origin + bag.def.shape.transform_point(c, bag.rotation))
	return [at[1], at[2], at[1] - at[0]]


static func _line(start: Vector2i, step: Vector2i, n: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i: int in range(n):
		cells.append(start + step * i)
	return cells

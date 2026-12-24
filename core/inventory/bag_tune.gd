## TECH-TUNE-01 改包：普通矩形包上的配重扣与转向衬板。和折角（[BagFold]）、穿带（[BagStrap]）四选一，记在包的实例状态里。
##
## - 配重扣：[code]state["tune"] = {"kind": "ballast", "lv": 级数, "spare": 省不省着}[/code]。哪两件材料作配重不记，
##   每次照棋盘现看（[method ballast_of]）：各贴一条相对的边、减得最多的那一对。拿走一件就没了
## - 转向衬板：包记 [code]{"kind": "lining", "lv", "id"}[/code]，那件道具记 [code]state["lining"] = {"id", "turn"}[/code]。
##   道具整件在这只包里时方向才是转过的（[method sync] 换它自己的定义副本），拿出来就是原来的方向
class_name BagTune
extends RefCounted

const KEY := "tune"
const LINING_KEY := "lining"
## 定义副本上的记号：没转之前的定义
const META := &"bag_lining"

const FOLD := "fold"
const BALLAST := "ballast"
const LINING := "lining"
const STRAP := "strap"
const KINDS: Array[String] = [FOLD, BALLAST, LINING, STRAP]
const MAX_LEVEL := 3

const PCT := 25
const EVEN_PCT := 40
## 两边差不超过重的那侧的几分之一算平衡
const EVEN_PART := 4

## 不成的原因（文案键 `tune.why_<…>`）
const X_FEW := "few"
const X_TILT := "tilt"
const X_LINE := "line"
const X_TURN := "turn"
const X_LIMIT := "limit"

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]


#region 哪一种
## 这只包现在用着哪种（空 = 没有）
static func kind_of(bag: ItemInstance) -> String:
	if bag == null:
		return ""
	return FOLD if bag.state.has(BagFold.KEY) else String(_mark(bag).get("kind", ""))


static func _mark(bag: ItemInstance) -> Dictionary:
	var raw: Variant = bag.state.get(KEY, null) if bag != null else null
	return raw if raw is Dictionary else {}


static func level_of(bag: ItemInstance) -> int:
	return clampi(int(_mark(bag).get("lv", 0)), 0, MAX_LEVEL)


## 换成 [param kind] 之前把原来的那种拆掉；折角折不回去（里面有东西挡着）时什么都不动，返回同 [method BagFold.check]
static func clear(board: GridInventory, bag: ItemInstance) -> Dictionary:
	if bag.state.has(BagFold.KEY):
		var r := BagFold.apply(board, bag, [], BagFold.MAX_MOVES.size() - 1)
		if not r["ok"]:
			return r
	if bag.state.has(KEY):
		_drop_lining(board, bag)
		BagStrap.drop(board, bag)
		bag.state.erase(KEY)
		board.touch()
	return {"ok": true, "why": "", "item": null}


## 收进包架时带走什么：配重扣跟着包；衬板指着的那件、穿带的另一只包已经不在了
static func on_rack(bag: ItemInstance) -> void:
	if [LINING, STRAP].has(kind_of(bag)):
		bag.state.erase(KEY)


## 科技升级后，配重扣照新的级数算
static func refresh_level(bag: ItemInstance, level: int) -> bool:
	if kind_of(bag) != BALLAST or level <= level_of(bag):
		return false
	bag.state[KEY]["lv"] = mini(level, MAX_LEVEL)
	return true


## 存档里的记号认不认；不认就去掉
static func normalize(inst: ItemInstance) -> void:
	if inst == null:
		return
	if inst.state.has(KEY):
		var m := _mark(inst)
		var ok := [BALLAST, LINING, STRAP].has(String(m.get("kind", ""))) and _whole(m.get("lv", null)) and int(m["lv"]) in range(1, MAX_LEVEL + 1) \
			and (BagStrap.bag_def_ok(inst.def) if m["kind"] == STRAP else BagFold.plain_def(inst.def)) and not inst.state.has(BagFold.KEY)
		if ok and m["kind"] != BALLAST:
			ok = m.get("id", null) is String and (m["kind"] == LINING or m.get("main", null) is bool)
		if ok:
			m["lv"] = int(m["lv"])
		else:
			inst.state.erase(KEY)
	if inst.state.has(BagStrap.KEY) and not inst.state[BagStrap.KEY] is String:
		inst.state.erase(BagStrap.KEY)
	if inst.state.has(LINING_KEY):
		var l: Variant = inst.state[LINING_KEY]
		if l is Dictionary and l.get("id", null) is String and _whole(l.get("turn", null)) and int(l["turn"]) in [1, 2, 3] and turned(inst.def, int(l["turn"])) != null:
			l["turn"] = int(l["turn"])
		else:
			inst.state.erase(LINING_KEY)


static func _whole(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v) == floorf(float(v))
#endregion


#region 配重扣
static func set_ballast(board: GridInventory, bag: ItemInstance, level: int, spare: bool) -> Dictionary:
	if BoardStack.in_bag(board, bag):
		return {"ok": false, "why": BagFold.X_STACK, "item": null}
	if not ["", BALLAST].has(kind_of(bag)):
		var r0 := clear(board, bag)
		if not r0["ok"]:
			return r0
	var r := {"ok": true, "why": "", "item": null}
	var m := {"kind": BALLAST, "lv": clampi(level, 1, MAX_LEVEL)}
	if spare and level >= MAX_LEVEL:
		m["spare"] = true
	bag.state[KEY] = m
	board.touch()
	return r


## 这只包照 [param level] 级装上配重扣会怎样：
## [code]{"pair": [重的, 轻的], "weights": [重, 轻], "even": 平不平衡, "cut": 减几, "why": 没有配重的原因 / 没平衡}[/code]。
## [param taken] = 已经被运输架、肩带减过的件（不重复减）
static func weigh(board: GridInventory, bag: ItemInstance, level: int, taken: Dictionary = {}) -> Dictionary:
	var out := {"pair": [], "weights": [], "even": false, "cut": 0, "why": X_FEW}
	var size := BagFold.size_of(bag)
	if board == null or size == Vector2i.ZERO:
		return out
	var cargo: Array[ItemInstance] = []
	for uid in board.contents_of(bag.uid):
		var it := board.get_item(uid)
		if HaulRelief.is_cargo(it) and not taken.has(uid) and ItemWeight.of_in(it, board) > 0:
			cargo.append(it)
	cargo.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	var sides := {}
	for it in cargo:
		sides[it.uid] = _sides_of(bag, it, size)
	var best := -1
	for i in cargo.size():
		for j in range(i + 1, cargo.size()):
			if not _faces(sides[cargo[i].uid], sides[cargo[j].uid]):
				continue
			var a := cargo[i]
			var b := cargo[j]
			var wa := ItemWeight.of_in(a, board)
			var wb := ItemWeight.of_in(b, board)
			if wb > wa:
				a = cargo[j]
				b = cargo[i]
				var w := wa
				wa = wb
				wb = w
			var even := (wa - wb) * EVEN_PART <= wa
			var cut := floori((wa + wb) * (EVEN_PCT if even and level >= 2 else PCT) / 100.0)
			var score := (cut * 2 + int(even)) * 1000 + wa + wb
			if score > best:
				best = score
				out = {"pair": [a, b], "weights": [wa, wb], "even": even, "cut": cut, "why": "" if even or level < 2 else X_TILT}
	return out


## 装着的配重扣现在怎样（同 [method weigh]，多一个 `"spare"`：平衡着、留着抵超重，这时不减重）；没装 = 空
static func ballast_of(board: GridInventory, bag: ItemInstance, taken: Dictionary = {}) -> Dictionary:
	if kind_of(bag) != BALLAST:
		return {}
	var out := weigh(board, bag, level_of(bag), taken)
	out["spare"] = bool(_mark(bag).get("spare", false)) and bool(out["even"])
	if out["spare"]:
		out["cut"] = 0
	return out


static func wants_spare(bag: ItemInstance) -> bool:
	return bool(_mark(bag).get("spare", false))


## 有没有一只包平衡着、留着抵超重
static func spare_ready(c: ItemContainer) -> bool:
	var g := c as GridInventory
	if g == null or not g.requires_bag:
		return false
	for bag in g.bags():
		if bool(ballast_of(g, bag).get("spare", false)):
			return true
	return false


## 贴着包的哪几条边：0 左 1 右 2 上 3 下（按没转时的包）
static func _sides_of(bag: ItemInstance, it: ItemInstance, size: Vector2i) -> Array:
	var out := [false, false, false, false]
	for c in it.cells():
		var p := BagFold.bag_cell(bag, it.origin + c)
		out[0] = out[0] or p.x == 0
		out[1] = out[1] or p.x == size.x - 1
		out[2] = out[2] or p.y == 0
		out[3] = out[3] or p.y == size.y - 1
	return out


static func _faces(a: Array, b: Array) -> bool:
	return (a[0] and b[1]) or (a[1] and b[0]) or (a[2] and b[3]) or (a[3] and b[2])
#endregion


#region 转向衬板
## 这件能转的那一种标记：`grant` / `receive`；不能转 = 空。
## 要每一格都明明白白贴着某一条边（斜着的、凹角里两边都贴的不算），不收包、唯一件、会成长的、法杖弓弩的装载格
static func marks_kind(def: ItemDef) -> String:
	if def == null or def.is_bag or def.is_unique() or def.growth != null or def.shape == null or def.adjacency == null or def.adjacency.has_load():
		return ""
	for kind in ["grant", "receive"]:
		var on := def.adjacency.has_grant() if kind == "grant" else def.adjacency.has_receive()
		if on and not _by_side(def.shape, _cells_of(def.adjacency, kind)).is_empty():
			return kind
	return ""


static func _cells_of(p: AdjacencyProfile, kind: String) -> Array[Vector2i]:
	return p.grant_cells if kind == "grant" else p.receive_cells


## 标记格按朝哪边分：方向下标 → 几格；有一格分不清就整个作废（空）
static func _by_side(shape: ItemShape, cells: Array[Vector2i]) -> Dictionary:
	var out := {}
	for c in cells:
		var d := _side_of(shape, c)
		if d < 0:
			return {}
		out[d] = int(out.get(d, 0)) + 1
	return out


static func _side_of(shape: ItemShape, c: Vector2i) -> int:
	var at := -1
	if shape.cells.has(c):
		return -1
	for d in DIRS.size():
		if shape.cells.has(c - DIRS[d]):
			if at >= 0:
				return -1
			at = d
	return at


## 这条边外侧的全部格，顺时针排
static func _slots(shape: ItemShape, d: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in shape.cells:
		var p := c + DIRS[d]
		if not out.has(p) and _side_of(shape, p) == d:
			out.append(p)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		match d:
			0:
				return a.x < b.x
			1:
				return a.y < b.y
			2:
				return a.x > b.x
		return a.y > b.y)
	return out


## 顺时针转 [param turn] 个 90° 后标记落在哪几格：原来占满一条边的还占满，没占满的照原来几格
static func turned_cells(def: ItemDef, turn: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var kind := marks_kind(def)
	if kind == "":
		return out
	var by := _by_side(def.shape, _cells_of(def.adjacency, kind))
	for d: int in by:
		var to := _slots(def.shape, posmod(d + turn, 4))
		var full: bool = by[d] == _slots(def.shape, d).size()
		out.append_array(to if full else to.slice(0, by[d]))
	return out


## [param level] 级能把这件转几下（1 = 顺时针 90°，2 = 掉头，3 = 逆时针）；转了和没转一样的不列
static func turns_for(def: ItemDef, level: int) -> Array[int]:
	var out: Array[int] = []
	def = plain(def)
	var kind := marks_kind(def)
	if kind == "":
		return out
	for n: int in ([1] if level < 2 else [1, 2, 3]):
		if turned(def, n) != null:
			out.append(n)
	return out


## 转过的定义副本；转不了、转了没变化 = null
static func turned(def: ItemDef, turn: int) -> ItemDef:
	def = plain(def)
	var kind := marks_kind(def)
	if kind == "":
		return null
	var cells := turned_cells(def, turn)
	var was := _cells_of(def.adjacency, kind)
	if cells.is_empty() or (cells.size() == was.size() and cells.all(func(c: Vector2i) -> bool: return was.has(c))):
		return null
	var out := def.duplicate() as ItemDef
	out.adjacency = def.adjacency.duplicate() as AdjacencyProfile
	if kind == "grant":
		out.adjacency.grant_cells = cells
	else:
		out.adjacency.receive_cells = cells
	out.set_meta(META, def)
	return out


## 没转之前的定义
static func plain(def: ItemDef) -> ItemDef:
	return def.get_meta(META) if def != null and def.has_meta(META) else def


## 给 [param item] 垫上衬板，转 [param turn] 下；返回 `{"ok", "why", "item"}`
static func set_lining(board: GridInventory, bag: ItemInstance, item: ItemInstance, turn: int, level: int) -> Dictionary:
	var why := lining_why(board, bag, item, turn, level)
	if why != "":
		return {"ok": false, "why": why, "item": item}
	var r := clear(board, bag)
	if not r["ok"]:
		return r
	var id := "%d:%d" % [bag.uid, item.uid]
	bag.state[KEY] = {"kind": LINING, "lv": clampi(level, 1, MAX_LEVEL), "id": id}
	item.state[LINING_KEY] = {"id": id, "turn": turn}
	board.touch()
	return r


static func lining_why(board: GridInventory, bag: ItemInstance, item: ItemInstance, turn: int, level: int) -> String:
	if BoardStack.in_bag(board, bag):
		return BagFold.X_STACK
	if item == null or board.bag_of(item.uid) != bag.uid or marks_kind(plain(item.def)) == "" or item.is_loan():
		return X_LINE
	if not turns_for(item.def, level).has(turn):
		return X_TURN
	var used := 0
	for other in board.bags():
		if other != bag and lined_item(board, other) != null:
			used += 1
	return X_LIMIT if used >= lining_limit(level) else ""


static func lining_limit(level: int) -> int:
	return 2 if level >= MAX_LEVEL else 1


## 这只包的衬板现在垫着哪件（不在包里了 = null）
static func lined_item(board: GridInventory, bag: ItemInstance) -> ItemInstance:
	if kind_of(bag) != LINING:
		return null
	for uid in board.contents_of(bag.uid):
		var it := board.get_item(uid)
		if it != null and _lining_id(it) == String(_mark(bag)["id"]):
			return it
	return null


static func turn_of(item: ItemInstance) -> int:
	return int(item.state[LINING_KEY]["turn"]) if item != null and item.state.has(LINING_KEY) else 0


static func _lining_id(it: ItemInstance) -> String:
	return String(it.state[LINING_KEY]["id"]) if it.state.has(LINING_KEY) else ""


static func _drop_lining(board: GridInventory, bag: ItemInstance) -> void:
	if kind_of(bag) != LINING:
		return
	for it: ItemInstance in board.items():
		if _lining_id(it) == String(_mark(bag)["id"]):
			it.state.erase(LINING_KEY)
			it.def = plain(it.def)


## 容器变了之后对一遍：在自己那只包里的用转过的定义，别的用原来的。没有衬板的棋盘什么都不动
static func sync(c: ItemContainer) -> void:
	var g := c as GridInventory
	for it: ItemInstance in c.items():
		if not it.state.has(LINING_KEY):
			continue
		var bag := g.get_item(g.bag_of(it.uid)) if g != null and g.requires_bag and g.bag_of(it.uid) != GridInventory.EMPTY_UID else null
		var on := kind_of(bag) == LINING and String(_mark(bag)["id"]) == _lining_id(it)
		if on and not it.def.has_meta(META):
			var def := turned(it.def, turn_of(it))
			if def != null:
				it.def = def
		elif not on:
			it.def = plain(it.def)
#endregion

## STRAP-01 穿带：给跨在两只包上的一件指定一个主包。它从此整件算主包的（吃它的加成、算它的件数和重量），
## 另一只包只是被压住几格。和折角、配重扣、衬板一样是改包的一种（[BagTune]），两只包都占着这一种。
##
## 记号：两只包各记 [code]state["tune"] = {"kind": "strap", "lv", "id", "main": 是不是主包}[/code]，那件记 [code]state["strap"] = id[/code]。
## 算不算每次照棋盘现看（[method home_of]）：包拆开、那件挪走就松了，原样摆回去又系上。没系着时和没有穿带一样，哪只包都不算
class_name BagStrap
extends RefCounted

const KEY := "strap"
## 几级能系几件、两只包之间最多几处相接
const LIMITS: Array[int] = [0, 1, 1, 2]
const TOUCHES: Array[int] = [0, 1, 2, 2]
## 里面的格子各有讲究的（镜面、裂隙、机梭），别的格子进来就乱了
const CELL_PACKS: Array[String] = ["mirror", "rift", "shuttle"]

## 不成的原因（文案键 `strap.why_<…>`）
const X_SPAN := "span"
const X_BAG := "bag"
const X_SHAPE := "shape"
const X_BEND := "bend"
const X_TOUCH := "touch"
const X_BUSY := "busy"


#region 能不能系
## 这种包能不能参与：自己有一套摆法、有护送规矩、只归某个角色的不行，其余的（包括有加成的）都行
static func bag_def_ok(def: ItemDef) -> bool:
	if def == null or not def.is_bag or def.bag_exhibit or def.bag_sacrifice or def.bag_homing or def.bag_escape or def.bag_entrust_uses != 0:
		return false
	if def.has_any_tag([&"no_random_source", &"run_only"] as Array[StringName]) or CELL_PACKS.has(String(def.pack.get("kind", ""))):
		return false
	return FieldBags.kind_of(def) == "" and TradeKits.kind_of(def) == "" and PackBags.kind_of(def) == ""


static func bag_ok(bag: ItemInstance) -> bool:
	return bag != null and bag_def_ok(bag.def) and not bag.is_pinned() and not bag.is_loan() and not bag.is_issued() and not bag.state.has("role_loan")


## 这一件的形状：1 = 一格宽的长条，2 = L 形，0 = 别的
static func form_of(inst: ItemInstance) -> int:
	var cells := inst.cells()
	var box := inst.def.shape.size_rotated(inst.rotation)
	if cells.size() < 2:
		return 0
	if box.x == 1 or box.y == 1:
		return 1
	if cells.size() != box.x + box.y - 1:
		return 0
	for x: int in [0, box.x - 1]:
		for y: int in [0, box.y - 1]:
			if cells.all(func(c: Vector2i) -> bool: return c.x == x or c.y == y):
				return 2
	return 0


## 这一件在 [param bag_uid] 里的格 → 紧挨着的、在另一只包里的格：[code][[里, 外], …][/code]
static func seams(board: GridInventory, inst: ItemInstance, bag_uid: int) -> Array:
	var mine := {}
	for c in inst.cells():
		mine[inst.origin + c] = true
	var out: Array = []
	for c: Vector2i in mine:
		if board.bag_at(c) != bag_uid:
			continue
		for d in BagTune.DIRS:
			if mine.has(c + d) and board.bag_at(c + d) != bag_uid:
				out.append([c, c + d])
	return out


## 摆法够不够 [param level] 级（不看记号）；空 = 够
static func _layout_why(board: GridInventory, inst: ItemInstance, bag_uid: int, level: int) -> String:
	var touched := board.bags_touching(inst.uid)
	if touched.size() != 2 or not touched.has(bag_uid):
		return X_SPAN
	var form := form_of(inst)
	if form == 0:
		return X_SHAPE
	if form > level:
		return X_BEND
	return X_TOUCH if seams(board, inst, bag_uid).size() > TOUCHES[clampi(level, 0, BagTune.MAX_LEVEL)] else ""


## 把 [param item] 系给 [param bag] 行不行（空 = 行）
static func why_not(board: GridInventory, bag: ItemInstance, item: ItemInstance, level: int) -> String:
	if item == null or bag == null:
		return X_SPAN
	var why := _layout_why(board, item, bag.uid, level)
	if why != "":
		return why
	var other := _other(board, item, bag.uid)
	if not bag_ok(bag) or not bag_ok(other) or item.is_loan():
		return X_BAG
	if BoardStack.in_bag(board, bag) or BoardStack.in_bag(board, other):
		return BagFold.X_STACK     # STACK-01：里面有叠着的，两只包都不能改
	var busy := {}
	for b: ItemInstance in board.bags():
		var on := item_of(board, b)
		if on != null and on != item and not board.bags_touching(on.uid).any(func(u: int) -> bool: return u == bag.uid or u == other.uid):
			busy[on.uid] = true
	return X_BUSY if busy.size() >= LIMITS[clampi(level, 0, BagTune.MAX_LEVEL)] else ""


## 现在能系给这只包的几件，uid 升序
static func candidates(board: GridInventory, bag: ItemInstance, level: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for uid in board.straddlers_of(bag.uid):
		if why_not(board, bag, board.get_item(uid), level) == "":
			out.append(board.get_item(uid))
	return out


static func _other(board: GridInventory, item: ItemInstance, bag_uid: int) -> ItemInstance:
	for uid in board.bags_touching(item.uid):
		if uid != bag_uid:
			return board.get_item(uid)
	return null
#endregion


#region 系上、解开
## 系上；两只包原来的改法都拆掉。拆不掉（折角折不回去）就什么都不动。返回 `{"ok", "why", "item"}`
static func apply(board: GridInventory, bag: ItemInstance, item: ItemInstance, level: int) -> Dictionary:
	var why := why_not(board, bag, item, level)
	if why != "":
		return {"ok": false, "why": why, "item": item, "page": KEY}
	var other := _other(board, item, bag.uid)
	if bag.state.has(BagFold.KEY) or other.state.has(BagFold.KEY):     # 折回去会改包的形状：先在副本上走一遍
		var trial := board.layout_copy()
		var r := _tie(trial, trial.get_item(bag.uid), trial.get_item(other.uid), trial.get_item(item.uid), level)
		if not r["ok"]:
			if r["item"] != null:
				r["item"] = board.get_item((r["item"] as ItemInstance).uid)
			return r
	return _tie(board, bag, other, item, level)


static func _tie(board: GridInventory, bag: ItemInstance, other: ItemInstance, item: ItemInstance, level: int) -> Dictionary:
	board.begin_batch()
	var r := {"ok": true, "why": "", "item": null}
	for b: ItemInstance in [bag, other]:
		r = BagTune.clear(board, b)
		if not r["ok"]:
			break
	if r["ok"]:
		var why := why_not(board, bag, item, level)
		if why != "":
			r = {"ok": false, "why": why, "item": item, "page": KEY}
	if r["ok"]:
		for b: ItemInstance in board.bags():     # 松着的顺手解掉，免得回头凑出超过上限的几件
			if BagTune.kind_of(b) == BagTune.STRAP and item_of(board, b) == null:
				drop(board, b)
		var id := "%d:%d:%d" % [bag.uid, other.uid, item.uid]
		for b: ItemInstance in [bag, other]:
			b.state[BagTune.KEY] = {"kind": BagTune.STRAP, "lv": clampi(level, 1, BagTune.MAX_LEVEL), "id": id, "main": b == bag}
		item.state[KEY] = id
		board.touch()
	board.end_batch()
	return r


## 解开这只包上的穿带：两只包和那件的记号一起去掉
static func drop(board: GridInventory, bag: ItemInstance) -> void:
	var id := _id(bag)
	if id == "":
		return
	for it: ItemInstance in board.items():
		if _id(it) == id:
			it.state.erase(BagTune.KEY)
		if String(it.state.get(KEY, "")) == id:
			it.state.erase(KEY)


static func _id(bag: ItemInstance) -> String:
	return String((bag.state[BagTune.KEY] as Dictionary).get("id", "")) if BagTune.kind_of(bag) == BagTune.STRAP else ""


static func is_main(bag: ItemInstance) -> bool:
	return BagTune.kind_of(bag) == BagTune.STRAP and bool((bag.state[BagTune.KEY] as Dictionary).get("main", false))
#endregion


#region 现在系着什么
## 跨包的这件系给了哪只包；没系着 = [constant GridInventory.EMPTY_UID]（[method GridInventory.bag_of] 用）
static func home_of(board: GridInventory, inst: ItemInstance) -> int:
	var id := String(inst.state.get(KEY, ""))
	if id == "":
		return GridInventory.EMPTY_UID
	var home: ItemInstance = null
	for uid in board.bags_touching(inst.uid):
		var bag := board.get_item(uid)
		if _id(bag) != id:
			return GridInventory.EMPTY_UID
		if is_main(bag):
			home = bag
	if home == null or _layout_why(board, inst, home.uid, BagTune.level_of(home)) != "":
		return GridInventory.EMPTY_UID
	return home.uid


## 这只包（主包、另一只都算）上现在系着哪件；没有、松着 = null
static func item_of(board: GridInventory, bag: ItemInstance) -> ItemInstance:
	var id := _id(bag)
	if board == null or id == "":
		return null
	for uid in board.straddlers_of(bag.uid):
		var it := board.get_item(uid)
		if String(it.state.get(KEY, "")) == id and home_of(board, it) != GridInventory.EMPTY_UID:
			return it
	return null


## 拿起 [param uid] 这只包会松开哪件（没有 = null）
static func loosens(c: ItemContainer, uid: int) -> ItemInstance:
	var g := c as GridInventory
	var bag := g.get_item(uid) if g != null and g.requires_bag else null
	return item_of(g, bag) if bag != null else null
#endregion

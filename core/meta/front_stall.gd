## STALL-01 门口的小摊（docs/plans/2026-12-24-little-stall.md）：营地门口一张 5×4 的桌子。仓库里的东西照原来的大小摆上去，
## 每出征一次来三位客人，各买一件；来的是谁提前写着（[member next]）。没卖掉的留在桌上，随时能收回仓库。
##
## 谁买哪件只看桌上怎么摆（[method choose]），不掷骰子。集市上刚买的这一轮没人要（[member fresh]）；
## 贵重品和金银按面值收，客人不加价 —— 集市只加价一成多，加了就能来回倒卖；
## 自己打的，识货的也只给平常价 —— 多给三成就能一直打了卖
extends RefCounted

const SIZE := Vector2i(5, 4)
const GRID_ID := 111
## 成功撤离几次才有桌子
const OPENS_AT := 5
const VISITS := 3

const WALKER := "walker"
const JUDGE := "judge"
const PAIRS := "pairs"
const CHILD := "child"
const COOK := "cook"
const RAGS := "rags"
const WHO: Array[String] = [WALKER, JUDGE, PAIRS, CHILD, COOK, RAGS]

const PAY := 1.1
const PAY_JUDGE := 1.3
const PAY_RAGS := 1.0
const COOK_STEP := 0.05
const COOK_MOST := 0.2
## 传说以上不能摆
const RARITY_MOST := 3
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]

const WHY_LOCKED := "locked"
const WHY_FAVORITE := "favorite"
const WHY_WANTED := "wanted"
const WHY_RARE := "rare"
const WHY_KEEP := "keep"

var grid: GridInventory = null
## 下一趟来的三位，按先后
var next: Array[String] = []
## 集市上买的，这一轮没人要（uid）
var fresh: Array[int] = []
## 上一趟来过的：[{"who", "got": [道具 id], "pay"}]；"got" 空 = 空手走的
var last: Array[Dictionary] = []
## 算到第几位时已经被前面的人买走的（uid）
var _gone: Array[int] = []


func _init() -> void:
	_take_grid(GridInventory.new(SIZE, GRID_ID, false))


func _take_grid(g: GridInventory) -> void:
	g.id = GRID_ID
	g.accept_filter = func(def: ItemDef) -> bool: return why_not_kind(def) == ""
	grid = g


#region 什么能摆
static func open(meta: MetaState) -> bool:
	return meta != null and meta.extractions >= OPENS_AT


static func why_not_kind(def: ItemDef) -> String:
	if def == null or def.is_bag or def.is_unique() or def.is_ticket() or def.is_commission() or def.is_token():
		return WHY_KEEP
	return WHY_RARE if def.rarity > RARITY_MOST else ""


## 这一件为什么不能摆；空串 = 能
static func why_not(meta: MetaState, inst: ItemInstance) -> String:
	var why := _why_kept(meta, inst)
	if why == "" and Alchemy.hand_in_uids(meta).has(inst.uid):
		return WHY_WANTED
	return why


## 摆上去以后才锁上、收藏的，客人也不买
static func _why_kept(meta: MetaState, inst: ItemInstance) -> String:
	if inst == null or inst.def == null or inst.is_loan() or P07ExpeditionBags.is_loan(inst) or inst.is_staked():
		return WHY_KEEP
	if inst.is_locked_by_player() or inst.is_reserved():
		return WHY_LOCKED
	if meta.is_favorite(inst.def.id):
		return WHY_FAVORITE
	return WHY_RARE if inst.rarity() > RARITY_MOST else why_not_kind(inst.def)
#endregion


#region 客人
## 还没写过下一趟来谁就写上。只看存档里的数，读几次都一样
func ensure(meta: MetaState) -> void:
	if next.is_empty() and open(meta):
		_draw("first:%d:%d:%d" % [meta.runs, meta.score, meta.deaths])


func _draw(key: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("stall:" + key)
	var pool := WHO.duplicate()
	next.clear()
	for i in VISITS:
		next.append(String(pool.pop_at(rng.randi_range(0, pool.size() - 1))))


## 集市上买进一件
func note_bought(uid: int) -> void:
	fresh.append(uid)


## 出征一趟回来：三位先后来过，钱当场进账，再写下一趟来谁。返回 (卖了几件, 收了多少)
func after_run(meta: MetaState, run_id: String, ratio: float) -> Vector2i:
	last.clear()
	if run_id == "" or not open(meta):
		return Vector2i.ZERO
	SameAgain.note_stall(meta.same, layout())     # AGAIN-01：客人来之前桌上的样子
	var sum := Vector2i.ZERO
	for sale in visits(meta, ratio):
		var got: Array[String] = []
		for inst: ItemInstance in sale["items"]:
			got.append(String(inst.def.id))
			grid.remove(inst.uid)
		meta.funds += int(sale["pay"])
		sum += Vector2i(got.size(), int(sale["pay"]))
		last.append({"who": sale["who"], "got": got, "pay": int(sale["pay"])})
	fresh.clear()
	_draw(run_id)
	return sum


## 照桌上现在的样子，三位先后各买什么：[{"who", "items", "pay"}]。只算，不动桌子
func visits(meta: MetaState, ratio: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_gone.clear()
	for who in next:
		var sale := choose(meta, who, ratio)
		sale["who"] = who
		out.append(sale)
		for inst: ItemInstance in sale["items"]:
			_gone.append(inst.uid)
	_gone.clear()
	return out


## 这位现在会买走什么：{"items": [ItemInstance]（空 = 没有合心意的）, "pay"}
func choose(meta: MetaState, who: String, ratio: float) -> Dictionary:
	var all: Array[ItemInstance] = []
	for raw in grid.items():
		var inst := raw as ItemInstance
		if not _gone.has(inst.uid) and not fresh.has(inst.uid) and _why_kept(meta, inst) == "":
			all.append(inst)
	all.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _spot(a) < _spot(b))
	var got: Array[ItemInstance] = []
	var rate := PAY
	match who:
		WALKER:
			got = _least(all, func(i: ItemInstance) -> Array: return [_depth(i), i.def.weight])
		JUDGE:
			var top := 0
			for i in all:
				top = maxi(top, i.rarity())
			got = _least(all.filter(func(i: ItemInstance) -> bool: return i.rarity() == top and touching(i).is_empty()),
				func(i: ItemInstance) -> Array: return [-pay(i, _judged(i), ratio)])
			if not got.is_empty():
				rate = _judged(got[0])
		PAIRS:
			var best := -1
			for a in all:
				for b in touching(a):
					if all.has(b) and alike(a, b) and pay(a, PAY, ratio) + pay(b, PAY, ratio) > best:
						best = pay(a, PAY, ratio) + pay(b, PAY, ratio)
						got = [a, b]
		CHILD:
			got = _least(all.filter(func(i: ItemInstance) -> bool: return i.cells().size() == 1 and _spot(i)[0] == SIZE.y - 1), func(_i: ItemInstance) -> Array: return [0])
		COOK:
			got = _least(all.filter(func(i: ItemInstance) -> bool: return edible(i.def)),
				func(i: ItemInstance) -> Array: return [-_beside(i), -pay(i, 1.0, ratio)])
			if not got.is_empty():
				rate = PAY * (1.0 + minf(COOK_MOST, COOK_STEP * _beside(got[0])))
		RAGS:
			rate = PAY_RAGS
			got = _least(all, func(i: ItemInstance) -> Array: return [pay(i, 1.0, ratio)])
	var sum := 0
	for i in got:
		sum += pay(i, rate, ratio)
	return {"items": got, "pay": sum}


static func pay(inst: ItemInstance, rate: float, ratio: float) -> int:
	var base := MetaState.sell_price_of(inst, ratio)
	return base if inst.def.is_valuable() or inst.def.is_bullion() else floori(base * rate + 0.0001)


static func _judged(inst: ItemInstance) -> float:
	return PAY if ItemStory.of(inst).get("from", "") == ItemStory.FORGE else PAY_JUDGE


## 挨着的（上下左右）
func touching(inst: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for c in inst.absolute_cells(inst.cells()):
		for d in SIDES:
			var other := grid.get_item(grid.cell_uid(c + d)) if grid.in_bounds(c + d) else null
			if other != null and other != inst and not out.has(other) and not _gone.has(other.uid):
				out.append(other)
	return out


## 同类：和整理背包时分的类一样；食材自成一类
static func alike(a: ItemInstance, b: ItemInstance) -> bool:
	return _kind(a.def) == _kind(b.def)


static func _kind(def: ItemDef) -> int:
	return -1 if Canteen.is_ingredient(def) else GridTidy.kind_of(def)


static func edible(def: ItemDef) -> bool:
	return Canteen.is_ingredient(def) or def.has_tag(&"remedy")


func _beside(inst: ItemInstance) -> int:
	return touching(inst).filter(func(o: ItemInstance) -> bool: return edible(o.def) and alike(inst, o)).size()


## 离桌边几格；挨着边 = 0
static func _depth(inst: ItemInstance) -> int:
	var out := SIZE.x
	for c in inst.absolute_cells(inst.cells()):
		out = mini(out, mini(mini(c.x, c.y), mini(SIZE.x - 1 - c.x, SIZE.y - 1 - c.y)))
	return out


## [行, 列]：分不出高下时，上面的先、左边的先
static func _spot(inst: ItemInstance) -> Array:
	var out := [SIZE.y, SIZE.x]
	for c in inst.absolute_cells(inst.cells()):
		if [c.y, c.x] < out:
			out = [c.y, c.x]
	return out


static func _least(from: Array[ItemInstance], rank: Callable) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var best: Array = []
	for i in from:
		var r: Array = rank.call(i)
		if out.is_empty() or r < best:
			best = r
			out = [i]
	return out
#endregion


#region 照上回摆（AGAIN-01）
## 记不记、照不照着摆：武器、防具、饰物、独一和带神的不进，免得手滑卖掉
static func routine(def: ItemDef) -> bool:
	return why_not_kind(def) == "" and not def.has_faith() and GridTidy.kind_of(def) > 2


## 桌上现在怎么摆的（只算 [method routine]）
func layout() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it: ItemInstance in grid.items():
		if routine(it.def):
			out.append({"id": String(it.def.id), "x": it.origin.x, "y": it.origin.y, "rot": it.rotation})
	return out


func gaps_of(cells: Array) -> Array:
	var here := layout()
	return cells.filter(func(c: Dictionary) -> bool: return not here.has(c))


## 照 [param cells] 摆要用哪几件：{"items": 一格一件（没有 = null）, "miss", "gaps"}。桌上的先用；这一轮没人要的不拿来凑
func supply(meta: MetaState, cells: Array) -> Dictionary:
	var pool := {}
	for it: ItemInstance in grid.items() + meta.canteen.store.items() + meta.warehouse.items():
		if grid.has_item(it.uid) or not fresh.has(it.uid) and why_not(meta, it) == "":
			(pool.get_or_add(String(it.def.id), []) as Array).append(it)
	var out := {"items": [], "miss": 0, "gaps": [] as Array[Dictionary]}
	for c: Dictionary in cells:
		var it: ItemInstance = (pool.get(String(c["id"]), []) as Array).pop_front()
		(out["items"] as Array).append(it)
		if it == null:
			out["miss"] += 1
			(out["gaps"] as Array[Dictionary]).append(c)
	return out


## 照着摆，缺的空着；桌上别的不挡就留在原处，挡着的收回仓库
func lay_out(meta: MetaState, cells: Array) -> void:
	grid.begin_batch()
	var got: Array = supply(meta, cells)["items"]
	var others: Array = grid.items().filter(func(it: ItemInstance) -> bool: return not got.has(it))
	var spots := others.map(func(it: ItemInstance) -> Array: return [it.origin, it.rotation])
	for it: ItemInstance in grid.items():
		grid.remove(it.uid)
	for i in cells.size():
		var it: ItemInstance = got[i]
		if it == null:
			continue
		if meta.canteen.store.has_item(it.uid):
			meta.canteen.store.remove(it.uid)
		elif meta.warehouse.has_item(it.uid):
			meta.warehouse.remove(it.uid)
		if not grid.place(it, Vector2i(int(cells[i]["x"]), int(cells[i]["y"])), int(cells[i]["rot"])):
			BrewBarrel.send_home(meta, it)
	for i in others.size():
		if not grid.place(others[i], spots[i][0], spots[i][1]):
			BrewBarrel.send_home(meta, others[i])
	grid.end_batch()
#endregion


#region 存读
func untouched() -> bool:
	return grid.item_count() == 0 and next.is_empty() and fresh.is_empty() and last.is_empty()


func to_dict() -> Dictionary:
	return {"grid": grid.to_dict(), "next": next.duplicate(), "fresh": fresh.duplicate(), "last": last.duplicate(true)}


static func from_dict(d: Variant, items: ItemDatabase) -> RefCounted:
	var s := new()
	if not d is Dictionary:
		return s
	if d.get("grid") is Dictionary and items != null:
		s._take_grid(GridInventory.from_dict(d["grid"], items, SIZE))
	for who in d["next"] if d.get("next") is Array else []:
		if WHO.has(String(who)) and s.next.size() < VISITS:
			s.next.append(String(who))
	if s.next.size() < VISITS:
		s.next.clear()
	for uid in d["fresh"] if d.get("fresh") is Array else []:
		s.fresh.append(int(uid))
	for row in d["last"] if d.get("last") is Array else []:
		if row is Dictionary and WHO.has(String(row.get("who", ""))):
			s.last.append({"who": String(row["who"]), "got": (row["got"] as Array).map(func(x: Variant) -> String: return String(x)) if row.get("got") is Array else [], "pay": maxi(0, int(row.get("pay", 0)))})
	return s
#endregion

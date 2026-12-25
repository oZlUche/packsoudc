## 门口的小摊（作者 2026-12-24：改成拍卖行的样子）：营地门口一张 5×4 的桌子。仓库里的东西照原来的大小摆上去，每件自己定价；
## 每出征一次回来，桌上每件各掷一次（[method chance]），卖掉的当场进账，没卖掉的留着，随时能收回仓库。
##
## 定价从营地收购价（[method base_of]）到集市卖价（[method market_of]）：越靠近集市价越难卖，到顶也只等于集市价，买来再摆不赚。
## 自己打的装备最多加价一成（[constant FORGED_MOST]）：放开了买料、打、卖就回得了本还有赚（[EconomyCheck]）
extends RefCounted

const SIZE := Vector2i(5, 4)
const GRID_ID := 111
## 成功撤离几次才有桌子
const OPENS_AT := 5

## 标收购价时卖出的机会；标集市价时的
const CHANCE_MOST := 0.9
const CHANCE_LEAST := 0.08
const CHANCE_BEND := 1.5
## 没定过价的先标在两头之间的这一处
const START := 0.2
## 从头到顶分几下
const STEPS := 10
const FORGED_MOST := 1.1
## 传说以上不能摆
const RARITY_MOST := 3

const WHY_LOCKED := "locked"
const WHY_FAVORITE := "favorite"
const WHY_WANTED := "wanted"
const WHY_RARE := "rare"
const WHY_KEEP := "keep"

var grid: GridInventory = null
## 定过的价：{uid: 金币}；没有的照 [member habit]
var asks: Dictionary = {}
## 每种东西上一次标在两头之间的哪一处：{道具 id: 百分之几}，下回摆同样的就照它
var habit: Dictionary = {}
## 上一趟卖掉的：[{"id", "pay"}]
var last: Array[Dictionary] = []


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


## 摆上去以后才锁上、收藏的，也不卖
static func _why_kept(meta: MetaState, inst: ItemInstance) -> String:
	if inst == null or inst.def == null or inst.is_loan() or P07ExpeditionBags.is_loan(inst) or inst.is_staked():
		return WHY_KEEP
	if inst.is_locked_by_player() or inst.is_reserved():
		return WHY_LOCKED
	if meta.is_favorite(inst.def.id):
		return WHY_FAVORITE
	return WHY_RARE if inst.rarity() > RARITY_MOST else why_not_kind(inst.def)
#endregion


#region 定价
## 营地收购价：最低标到这里
static func base_of(inst: ItemInstance, ratio: float) -> int:
	return maxi(1, MetaState.sell_price_of(inst, ratio))


## 集市卖这一件要多少
static func market_of(inst: ItemInstance, ratio: float) -> int:
	var rules := Market.load_rules()
	var mult := 1.0
	if rules != null:
		mult = rules.valuable_price_mult if inst.def.is_valuable() else rules.price_mult
	return maxi(base_of(inst, ratio), floori(ItemValue.of_instance(inst) * mult + 0.0001))


## 最高标到多少
static func most_of(inst: ItemInstance, ratio: float) -> int:
	var top := market_of(inst, ratio)
	return mini(top, floori(base_of(inst, ratio) * FORGED_MOST + 0.0001)) if forged(inst) else top


static func forged(inst: ItemInstance) -> bool:
	return ItemStory.of(inst).get("from", "") == ItemStory.FORGE


## 点一下加减多少
static func step_of(inst: ItemInstance, ratio: float) -> int:
	return maxi(1, roundi((market_of(inst, ratio) - base_of(inst, ratio)) / float(STEPS)))


## 这一件现在标多少
func ask_of(inst: ItemInstance, ratio: float) -> int:
	var low := base_of(inst, ratio)
	var at := float(habit.get(String(inst.def.id), START * 100.0)) / 100.0
	return clampi(int(asks.get(inst.uid, low + roundi(at * (market_of(inst, ratio) - low)))), low, most_of(inst, ratio))


func set_ask(inst: ItemInstance, price: int, ratio: float) -> void:
	var low := base_of(inst, ratio)
	var ask := clampi(price, low, most_of(inst, ratio))
	asks[inst.uid] = ask
	var room := market_of(inst, ratio) - low
	if room > 0:
		habit[String(inst.def.id)] = roundi(100.0 * (ask - low) / room)


## 标 [param ask] 一趟卖出的机会
static func chance(inst: ItemInstance, ask: int, ratio: float) -> float:
	var low := base_of(inst, ratio)
	var room := market_of(inst, ratio) - low
	var at := clampf(float(ask - low) / room, 0.0, 1.0) if room > 0 else 0.0
	return CHANCE_LEAST + (CHANCE_MOST - CHANCE_LEAST) * pow(1.0 - at, CHANCE_BEND)


## 摆着但卖不掉的（摆上去以后才锁上、收藏的）；空串 = 能卖
static func why_held(meta: MetaState, inst: ItemInstance) -> String:
	return _why_kept(meta, inst)


## 出征一趟回来：每件各掷一次，只看是哪一局、哪一件，读档重来也一样。返回 (卖了几件, 收了多少)
func after_run(meta: MetaState, run_id: String, ratio: float) -> Vector2i:
	last.clear()
	if run_id == "" or not open(meta):
		return Vector2i.ZERO
	SameAgain.note_stall(meta.same, layout())     # AGAIN-01：卖掉以前桌上的样子
	var sum := Vector2i.ZERO
	for inst: ItemInstance in grid.items():
		if _why_kept(meta, inst) != "":
			continue
		var ask := ask_of(inst, ratio)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("stall:%s:%d" % [run_id, inst.uid])
		if rng.randf() >= chance(inst, ask, ratio):
			continue
		grid.remove(inst.uid)
		meta.funds += ask
		sum += Vector2i(1, ask)
		last.append({"id": String(inst.def.id), "pay": ask})
	_tidy()
	return sum


## 不在桌上的不记价
func _tidy() -> void:
	for uid: int in asks.keys():
		if not grid.has_item(uid):
			asks.erase(uid)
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


## 照 [param cells] 摆要用哪几件：{"items": 一格一件（没有 = null）, "miss", "gaps"}。桌上的先用
func supply(meta: MetaState, cells: Array) -> Dictionary:
	var pool := {}
	for it: ItemInstance in grid.items() + meta.canteen.store.items() + meta.warehouse.items():
		if grid.has_item(it.uid) or why_not(meta, it) == "":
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
	return grid.item_count() == 0 and habit.is_empty() and last.is_empty()


func to_dict() -> Dictionary:
	_tidy()
	var priced := {}
	for uid: int in asks:
		priced[str(uid)] = asks[uid]
	return {"grid": grid.to_dict(), "asks": priced, "habit": habit.duplicate(), "last": last.duplicate(true)}


## 以前的存档（写着下次来的客人）：桌上的东西照样在，没有定价的先照 [constant START]
static func from_dict(d: Variant, items: ItemDatabase) -> RefCounted:
	var s := new()
	if not d is Dictionary:
		return s
	if d.get("grid") is Dictionary and items != null:
		s._take_grid(GridInventory.from_dict(d["grid"], items, SIZE))
	var asks_raw: Dictionary = d["asks"] if d.get("asks") is Dictionary else {}
	for uid: Variant in asks_raw:
		if s.grid.has_item(int(uid)):
			s.asks[int(uid)] = maxi(1, int(asks_raw[uid]))
	var habit_raw: Dictionary = d["habit"] if d.get("habit") is Dictionary else {}
	for id: Variant in habit_raw:
		s.habit[String(id)] = clampi(int(habit_raw[id]), 0, 100)
	for row: Variant in d["last"] if d.get("last") is Array else []:
		if row is Dictionary and row.has("id"):
			s.last.append({"id": String(row["id"]), "pay": maxi(0, int(row.get("pay", 0)))})
	return s
#endregion

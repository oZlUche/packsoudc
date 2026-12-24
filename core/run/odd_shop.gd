## SHOP-KIND-01 三种怪店（docs/plans/2026-12-24-odd-shops.md）。每家普通商店有四分之一的机会换成其中一种：
##
## - 论斤的：货按重量算钱，收你的东西也按重量
## - 一板一板的：三块 3×3 的板，摆好的几件连位置一起卖，不拆
## - 猜价的：不写价，每件报一次价；低于底价那件就收走
##
## 是哪种站上出生点时就定，写在 `node.content[KEY]`（跟着图存）；用自己的随机数，没换的店和原来一样。
## 后两种的货记在 [member ShopSession.offers]，商人的棋盘只留着收你的东西
class_name OddShop
extends RefCounted

const KEY := "odd_shop"
const WEIGH := &"weigh"
const SLAB := &"slab"
const GUESS := &"guess"
const ALL: Array[StringName] = [WEIGH, SLAB, GUESS]
const CHANCE := 0.25
## 板和猜价的店里，收东西的那块棋盘
const DROP_SIZE := Vector2i(8, 2)

const WEIGH_STOCK := 8
const WEIGH_PRICE := 14
const WEIGH_PAYS := 5
const WEIGH_LIMIT := 20
## 按重量算的价至少是它本身价值的这么多：再低，带回营地转手就赚了
const WEIGH_FLOOR := 0.6
## 也不能贵过它本身价值的这么多倍：又重又不值钱的占满货架就没得挑了
const WEIGH_CEIL := 1.41

const SLABS := 3
const SLAB_SIZE := Vector2i(3, 3)
const SLAB_MIN := 3
const SLAB_MAX := 5
const SLAB_PRICE := 0.7
## 板上的好货至少这么稀有
const SLAB_RARE := 2
## 不想要的那件也得占点份量，不然整板等于打七折白送
const SLAB_JUNK := 24

const GUESSES := 4
const FLOOR_LOW := 0.6
const FLOOR_HIGH := 0.86
const FACES := 4

## 猜价的货不写它值多少（悬浮窗上那个数换成问号）；买到手就摘掉
const UNPRICED := "unpriced"


#region 哪家店换成哪种
static func of(node: MapNode) -> StringName:
	return StringName(String(node.content.get(KEY, ""))) if node != null else &""


static func _rng(node: MapNode, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [node.content_seed if node != null else 0, what])
	return rng


static func roll(node: MapNode) -> StringName:
	var rng := _rng(node, "odd_shop")
	return ALL[rng.randi_range(0, ALL.size() - 1)] if rng.randf() < CHANCE else &""


## 出发时给这张图上的普通商店掷一遍。教学、固定地图不来（[param run] 是正式的一局才叫它）；写死货架的、有别的用处的不换
static func place(run: RunState) -> void:
	if run.chapter == null or run.chapter.profile != &"" or run.chapter.side_area != null or run.map == null:
		return
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if node.type != &"shop" or NodeEvents.effective_type(node) != &"shop" or not node.content.is_empty() or node.is_visited():
			continue
		var kind := roll(node)
		if kind != &"":
			node.content[KEY] = String(kind)


## 站着的、走过的点隔壁看得出是哪种
static func seen(graph: MapGraph, node: MapNode, at: int) -> bool:
	if of(node) == &"":
		return false
	if node.id == at or node.is_visited():
		return true
	for id in graph.neighbors(node.id):
		if id == at or graph.get_node(id).is_visited():
			return true
	return false


## 看得出来的怪店 → 店牌
static func labels(run: RunState) -> Dictionary:
	var out := {}
	if run == null or run.map == null or run.travel == null:
		return out
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if seen(run.map, node, run.travel.current_id):
			out[id] = name_of(of(node))
	return out


static func name_of(kind: StringName) -> String:
	return UiText.t("oddshop.%s" % kind)
#endregion


#region 论斤的
## 一件（一摞）多重；不到 1 算 1
static func weight(inst: ItemInstance) -> int:
	return maxi(1, ItemWeight.of_in(inst, null))


static func weigh_price(def: ItemDef) -> int:
	return WEIGH_PRICE * maxi(1, ItemWeight.of(def))


## 金银、贵重品按面值卖，哪种怪店都不摆；成对的包也不摆
static func plain(rules: EconomyRules, items: ItemDatabase) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in ShopSession.candidates(rules, items):
		var def := items.get_def(id)
		if not def.is_valuable() and not PackRules.is_paired(def):
			out.append(def)
	return out


## 论斤的货架上会有的：同一档里重量在中位数以上的，再去掉转手能赚的和贵得离谱的
static func weigh_pool(rules: EconomyRules, items: ItemDatabase) -> Array[ItemDef]:
	var by_rarity := {}
	for def in plain(rules, items):
		(by_rarity.get_or_add(def.rarity, []) as Array).append(def)
	var out: Array[ItemDef] = []
	for rarity in by_rarity:
		var tier: Array = by_rarity[rarity]
		var weights := tier.map(func(d: ItemDef) -> int: return ItemWeight.of(d))
		weights.sort()
		@warning_ignore("integer_division")
		var middle := int(weights[weights.size() / 2])
		for def: ItemDef in tier:
			var share := float(weigh_price(def)) / ItemValue.of(def)
			if ItemWeight.of(def) >= middle and share >= WEIGH_FLOOR and share <= WEIGH_CEIL:
				out.append(def)
	return out


static func weigh_picks(rules: EconomyRules, items: ItemDatabase, depth: float, rng: RandomNumberGenerator, n: int, held: ItemDef = null) -> Array[ItemDef]:
	var pool := weigh_pool(rules, items)
	pool.erase(held)
	return _draw(pool, rules, depth, rng, n)


## 按稀有度 × 深度的权重不重复抽 [param n] 件（和普通商店同一张权重表）
static func _draw(pool: Array[ItemDef], rules: EconomyRules, depth: float, rng: RandomNumberGenerator, n: int) -> Array[ItemDef]:
	var left := pool.duplicate()
	var weights: Array[float] = []
	for def in left:
		weights.append(rules.shop_rarity_weight(def.rarity, depth))
	var out: Array[ItemDef] = []
	while out.size() < n and not left.is_empty():
		var k := ShopSession._weighted(rng, weights)
		out.append(left[k])
		left.remove_at(k)
		weights.remove_at(k)
	return out
#endregion


#region 开张
## 这家店摆出来的几份货：{"board": 摆着的那几件, "price": 整板价, "floor": 底价, "gone": 卖掉或收走了}
static func stock(session: ShopSession, kind: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if session.rules == null or session.items == null:
		return out
	if kind == SLAB:
		var rng := _rng(session.node, "shop_slab")
		for _i in SLABS:
			var board := _slab(session, rng)
			var full := 0
			for inst: ItemInstance in board.items():
				full += ShopSession.price_for(inst.def, session.rules)
			out.append({"board": board, "price": maxi(1, ceili(full * SLAB_PRICE - 0.000001)), "gone": false})
	elif kind == GUESS:
		var rng := _rng(session.node, "shop_guess")
		for def in _draw(plain(session.rules, session.items), session.rules, session.depth, rng, GUESSES):
			var inst := _fresh(def)
			inst.state[UNPRICED] = true
			var box := GridInventory.new(_box_of(def), 0, false)
			box.place(inst, Vector2i.ZERO)
			var u := rng.randf()     # 底价偏高的多：看懂了他的脸也不至于件件半价
			var share := FLOOR_HIGH - (FLOOR_HIGH - FLOOR_LOW) * u * u
			out.append({"board": box, "floor": maxi(1, ceili(ShopSession.price_for(def, session.rules) * share - 0.000001)), "face": face_of(share), "gone": false})
	return out


static func _fresh(def: ItemDef) -> ItemInstance:
	var inst := ItemInstance.create(def, 0)
	inst.set_basis(ItemValue.of_instance(inst))
	return inst


static func _box_of(def: ItemDef) -> Vector2i:
	var far := Vector2i.ONE
	for c in def.cells_rotated(0):
		far = Vector2i(maxi(far.x, c.x + 1), maxi(far.y, c.y + 1))
	return far


## 你多半不想要的：白档绿档的材料和零件，这一趟里用不上
static func unwanted(def: ItemDef) -> bool:
	return def.rarity < SLAB_RARE and (def.has_tag(&"material") or def.has_tag(&"component"))


## 一块板：一件稀有以上、一件多半不想要的，其余照普通商店的权重抽；位置随便摆，摆不下就重来
static func _slab(session: ShopSession, rng: RandomNumberGenerator) -> GridInventory:
	var fits := plain(session.rules, session.items).filter(func(d: ItemDef) -> bool:
		var box := _box_of(d)
		return box.x <= SLAB_SIZE.x and box.y <= SLAB_SIZE.y)
	var rare: Array[ItemDef] = []
	var junk: Array[ItemDef] = []
	var rest: Array[ItemDef] = []
	rare.assign(fits.filter(func(d: ItemDef) -> bool: return d.rarity >= SLAB_RARE and d.cell_count() <= 4))
	junk.assign(fits.filter(func(d: ItemDef) -> bool: return unwanted(d) and ItemValue.of(d) >= SLAB_JUNK))
	rest.assign(fits.filter(func(d: ItemDef) -> bool: return d.rarity < SLAB_RARE and d.cell_count() <= 4))
	var board := GridInventory.new(SLAB_SIZE, 0, false)
	for _try in 40:
		board = GridInventory.new(SLAB_SIZE, 0, false)
		var want := rng.randi_range(SLAB_MIN, SLAB_MAX)
		var picks := _draw(rare, session.rules, session.depth, rng, 1) + _draw(junk, session.rules, session.depth, rng, 1)
		for def in _draw(rest, session.rules, session.depth, rng, want):
			if picks.size() < want and not picks.has(def):
				picks.append(def)
		var ok := picks.size() >= SLAB_MIN
		for def: ItemDef in picks:
			ok = ok and _drop_in(board, _fresh(def), rng)
		if ok:
			return board
	return board


## 随便找个放得下的位置和朝向
static func _drop_in(board: GridInventory, inst: ItemInstance, rng: RandomNumberGenerator) -> bool:
	var spots := []
	for rot in 4:
		for y in board.size.y:
			for x in board.size.x:
				if board.can_place_def(inst.def, Vector2i(x, y), rot):
					spots.append([Vector2i(x, y), rot])
	if spots.is_empty():
		return false
	var at: Array = spots[rng.randi_range(0, spots.size() - 1)]
	return board.place(inst, at[0], at[1])


## 底价占原价的几成 → 他的哪张脸（0 = 最好说话）
static func face_of(share: float) -> int:
	return clampi(floori((share - FLOOR_LOW) / (FLOOR_HIGH - FLOOR_LOW) * FACES), 0, FACES - 1)


static func save(offers: Array[Dictionary]) -> Array:
	return offers.map(func(o: Dictionary) -> Dictionary:
		var row := o.duplicate()
		row["board"] = (o["board"] as GridInventory).to_dict()
		return row)


static func read(rows: Array, items: ItemDatabase) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw: Dictionary in rows:
		var row := raw.duplicate()
		row["board"] = GridInventory.from_dict(raw["board"], items)
		for key in ["price", "floor", "face"]:
			if row.has(key):
				row[key] = int(row[key])
		out.append(row)
	return out
#endregion


#region 买
## 整板放得进 [param into] 的哪儿：3×3 全空、每件都放得下；没有返回 (−1, −1)
static func slab_spot(slab: GridInventory, into: GridInventory) -> Vector2i:
	for y in into.size.y - SLAB_SIZE.y + 1:
		for x in into.size.x - SLAB_SIZE.x + 1:
			if _slab_fits(slab, into, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


static func _slab_fits(slab: GridInventory, into: GridInventory, at: Vector2i) -> bool:
	for y in SLAB_SIZE.y:
		for x in SLAB_SIZE.x:
			var c := at + Vector2i(x, y)
			if not into.is_covered(c) or into.cell_uid(c) != GridInventory.EMPTY_UID:
				return false
	return slab.items().all(func(inst: ItemInstance) -> bool: return into.can_place_item(inst, at + inst.origin, inst.rotation))


static func _why_not(session: ShopSession, i: int, kind: StringName) -> String:
	if session.odd != kind or not session.active or i < 0 or i >= session.offers.size() or bool(session.offers[i]["gone"]):
		return UiText.t("shop.no_shop")
	return "" if session.table_empty() else UiText.t("shop.refresh_table")


## 第 [param i] 块板现在买不了的原因；空串 = 能买
static func slab_why(session: ShopSession, i: int) -> String:
	var why := _why_not(session, i, SLAB)
	if why != "":
		return why
	if session.home_board == null or slab_spot(session.offers[i]["board"], session.home_board).x < 0:
		return UiText.t("oddshop.no_room")
	return "" if session.wallet.can_afford(int(session.offers[i]["price"])) else UiText.t("shop.refresh_poor")


## 买下第 [param i] 块板，原样放进背包。返回原因，空串 = 买了
static func buy_slab(session: ShopSession, i: int) -> String:
	var why := slab_why(session, i)
	if why != "":
		return why
	var offer := session.offers[i]
	var slab: GridInventory = offer["board"]
	var at := slab_spot(slab, session.home_board)
	if not session.wallet.spend(int(offer["price"]), &"shop"):
		return UiText.t("shop.refresh_poor")
	var got := slab.items()
	session.home_board.begin_batch()
	for inst: ItemInstance in got:
		var spot := at + inst.origin
		var rot := inst.rotation
		slab.remove(inst.uid)
		session.home_board.place(inst, spot, rot)
	session.home_board.end_batch()
	offer["gone"] = true
	session.sold_offer(got, int(offer["price"]))
	return ""


## 给第 [param i] 件报 [param price]。返回 {"why": 报不了的原因, "sold": 成交没有}；没成交那件就收走了
static func bid(session: ShopSession, i: int, price: int) -> Dictionary:
	var why := _why_not(session, i, GUESS)
	if why == "" and price <= 0:
		why = UiText.t("oddshop.no_bid")
	if why == "" and not session.wallet.can_afford(price):
		why = UiText.t("shop.refresh_poor")
	if why != "":
		return {"why": why, "sold": false}
	var offer := session.offers[i]
	offer["gone"] = true
	var box: GridInventory = offer["board"]
	var inst := box.items()[0] as ItemInstance
	box.remove(inst.uid)
	if price < int(offer["floor"]) or not session.wallet.spend(price, &"shop"):
		session.sold_offer([], 0)
		return {"why": "", "sold": false}
	inst.state.erase(UNPRICED)
	session._to_player(inst)
	session.sold_offer([inst], price)
	return {"why": "", "sold": true}
#endregion

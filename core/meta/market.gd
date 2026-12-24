## 251：基地集市（作者 2026-10-24：「出售直接用钱购买的道具和低稀有度素材（白到蓝）」）—— 262 起默认 1 级，科技「高级货物」再升（[TechFacility]）。
## 270（作者 2026-10-31 12:01 / 12:58）分摊位：
## - 五个**固定摊**（[StallDef]）：货单 = 库里带该摊标签、稀有度到本级上限的全部道具（[method catalogue]），买了不减；
## - **散货摊**（原来的木凉棚）：货位按级 4 / 6 / 8，只进战斗道具（[member MarketRules.battle_tags]），绿起按递减权重抽；
##   每局回来免费换一批，在家能花钱【换货】（[method refresh]），锁着的格（[method toggle_lock]）换货不动，买走就解锁。
## 447（作者 2026-12-05）：散货摊还进材料、零件、珍宝（[member MarketRules.loose_extra_tags]），红色不进；每格先抽稀有度，再在这一档所有道具里等权抽。
## 散货摊的货存在 [member MetaState.market_stock]（每格 {"id", "sold", "locked"}）与 [member MetaState.market_seed]，级数是派生值（120）。
## 买：钱走 [method MetaState.spend_funds]，东西进仓库按页序第一处空位（包进包架）；仓库满了不卖。纯逻辑，存盘由 [GameFlow] 做
class_name Market
extends RefCounted

const ID := &"market"
## 散货摊的摊位 id
const LOOSE := &"loose"
## 按数量买：白送又不占仓库时数量条最多拉到这么多
const QTY_OPEN := 99

static var _rules: MarketRules = null
static var _stalls: Array[StallDef] = []


## 资产里的集市规矩（没导入时用默认）
static func load_rules() -> MarketRules:
	if _rules == null:
		_rules = ContentPaths.load_asset("base_rules", String(ID)) as MarketRules
		if _rules == null:
			_rules = MarketRules.new()
	return _rules


## 270：全部摊位，按 [member StallDef.order]（左列从上到下）；没导入时只有一个散货摊
static func stalls() -> Array[StallDef]:
	if _stalls.is_empty():
		_stalls.assign(ContentPaths.load_typed(ContentPaths.MARKET_STALLS, StallDef))
		_stalls.sort_custom(func(a: StallDef, b: StallDef) -> bool: return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
		if not _stalls.any(func(st: StallDef) -> bool: return not st.fixed):
			var loose := StallDef.new()
			loose.id = LOOSE
			loose.display_name = "散货摊"
			loose.fixed = false
			loose.order = 1 << 20
			_stalls.append(loose)
	return _stalls


static func stall(id: StringName) -> StallDef:
	for st in stalls():
		if st.id == id:
			return st
	return null


static func level(meta: MetaState) -> int:
	return meta.facility_level(ID) if meta != null else 0


## 集市卖不卖这一件（包、金银、贵重品、铸牌、封存件、信物、排除表里的都不卖）
static func _sellable(rules: MarketRules, d: ItemDef) -> bool:
	if d == null or d.is_bag or d.is_bullion() or d.is_valuable() or d.is_token() or d.is_sealed() or d.has_faith():
		return false
	if not rules.allowed_ids.is_empty() and not rules.allowed_ids.has(d.id):
		return false     # 统一教程 D2：切片基地只卖清单里的货
	return not d.tags.any(func(t: StringName) -> bool: return rules.excluded_tags.has(t)) and not rules.excluded_ids.has(d.id)


## 447：散货摊的上架判断 —— 带 [member MarketRules.loose_bypass_tags]（珍宝）的不看排除标签和贵重品，其余同 [method _sellable]
static func _loose_sellable(rules: MarketRules, d: ItemDef) -> bool:
	if d == null:
		return false
	if not d.tags.any(func(t: StringName) -> bool: return rules.loose_bypass_tags.has(t)):
		return _sellable(rules, d)
	if d.is_bag or d.is_bullion() or d.is_token() or d.is_sealed() or d.has_faith() or rules.excluded_ids.has(d.id):
		return false
	return rules.allowed_ids.is_empty() or rules.allowed_ids.has(d.id)


## 270：固定摊 [param st] 在 [param lv] 级的货单 —— 带它的标签、稀有度 ≤ 本级上限（常备货 [member StallDef.staple_ids] 不看上限），按稀有度、价钱、id 排；
## 不到 [member MarketRules.stall_min_listed] 件从更高档按同样的顺序补到那么多件（待定 1 过渡规则）。散货摊 / 没有集市给空
static func catalogue(rules: MarketRules, items: ItemDatabase, st: StallDef, lv: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if rules == null or items == null or st == null or not st.fixed or lv <= 0:
		return out
	var cap := rules.rarity_cap_at(lv) if rules.allowed_ids.is_empty() else 99     # 游戏测试 v6.40：切片清单就是货单，不按级数卡稀有度（切片集市升不了级）
	var listed: Array[ItemDef] = []
	var above: Array[ItemDef] = []
	for id in items.ids() + _named_only(items, st):
		var d := items.get_def(id)
		if not _sellable(rules, d) or st.excluded_ids.has(d.id):
			continue
		if st.staple_ids.has(d.id):
			listed.append(d)     # 常备货：不看级数上限
			continue
		if not (st.extra_ids.has(d.id) or d.tags.any(func(t: StringName) -> bool: return st.tags.has(t))):
			continue
		(listed if d.rarity <= cap else above).append(d)
	var by := func(a: ItemDef, b: ItemDef) -> bool:
		if a.rarity != b.rarity:
			return a.rarity < b.rarity
		var pa := price_of(rules, a)
		var pb := price_of(rules, b)
		return pa < pb if pa != pb else String(a.id) < String(b.id)
	listed.sort_custom(by)
	above.sort_custom(by)
	while listed.size() < rules.stall_min_listed and not above.is_empty():
		listed.append(above.pop_front())
	for d in listed:
		out.append(d.id)
	return out


## ITEM-SLIT-SHIELD：不进随机来源（`no_random_source`）的道具，被这个摊点名（[member StallDef.extra_ids] / [member StallDef.staple_ids]）就照样上货单。
## 别的不进随机来源的理由（科技锁、红武、劣化版、券）不放过
static func _named_only(items: ItemDatabase, st: StallDef) -> Array:
	var out: Array = []
	for id in st.extra_ids + st.staple_ids:
		var d := items.get_def(id)
		if d == null or not d.is_no_random_source() or out.has(id) or items.is_locked(id) or d.is_unique() or d.is_lesser() or d.is_ticket():
			continue
		if items.ids(true).has(id):
			out.append(id)
	return out


## 270：散货摊能进的货，按 id 升序（抽出来才可复现）：战斗道具、稀有度有权重（绿起，不受级数上限）；447 起还有材料 / 零件 / 珍宝
static func loose_candidates(rules: MarketRules, items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	if rules == null or items == null:
		return out
	var tags := rules.loose_tags()
	for id in items.ids():
		var d := items.get_def(id)
		if _loose_sellable(rules, d) and rules.loose_weight(d.rarity) > 0.0 and d.tags.any(func(t: StringName) -> bool: return tags.has(t)):
			out.append(id)
	Ids.sort(out)     # 按文本排，不是 StringName 的指针序（见 [Ids]）
	return out


## 散货摊重新上货（换种子）：锁着的格原样留在原位，其余按稀有度权重重抽、不重复（也不和锁着的重）；
## 到 [member MarketRules.bag_slot_from_level] 级最后一格换成一只空包（锁着的话照留）。没有集市就清空
static func restock(meta: MetaState, rules: MarketRules, items: ItemDatabase, pool: BagPool = null) -> void:
	if meta == null:
		return
	var extra := meta.market_stock.filter(Regulars.is_extra)
	meta.market_stock = meta.market_stock.filter(func(e: Dictionary) -> bool: return not Regulars.is_extra(e))
	_restock_base(meta, rules, items, pool)
	if _add_extra(meta, rules, items, extra):
		meta.changed.emit()


## NPC-01：店主那三段办完后，原来的几格上完货再多摆一件（自己的随机数，别的格逐种子不变）；锁着的照留
static func _add_extra(meta: MetaState, rules: MarketRules, items: ItemDatabase, old: Array) -> bool:
	if not Regulars.has_perk(meta, NpcDef.SHOPKEEPER) or rules == null or items == null or level(meta) <= 0:
		return false
	if not old.is_empty() and bool(old[0].get("locked", false)) and not bool(old[0].get("sold", false)):
		meta.market_stock.append(old[0])
		return true
	var kind := Regulars.extra_kind(meta)
	var cands: Array[StringName] = []
	for id in loose_candidates(rules, items):
		if (kind == &"" or items.get_def(id).has_tag(kind)) and not meta.market_stock.any(func(e: Dictionary) -> bool: return e["id"] == String(id)):
			cands.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("market_extra:%d" % meta.market_seed)
	var id := _draw(cands, rules, items, rng)
	if id == &"":
		return false
	meta.market_stock.append({"id": String(id), "sold": false, "locked": false, "regular": true})
	return true


static func _restock_base(meta: MetaState, rules: MarketRules, items: ItemDatabase, pool: BagPool) -> void:
	var old := meta.market_stock
	meta.market_stock = []
	var lv := level(meta)
	if rules == null or items == null or lv <= 0:
		meta.changed.emit()
		return
	var n := rules.slots_at(lv)
	if order_on(meta) and _restock_order(meta, rules, items, old, n):
		meta.changed.emit()
		return
	var kept := {}
	for i in mini(old.size(), n):
		if bool(old[i].get("locked", false)) and not bool(old[i].get("sold", false)):
			kept[i] = old[i]
	meta.market_seed += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("market:%d" % meta.market_seed)
	var cands := loose_candidates(rules, items)
	for i in kept:
		cands.erase(StringName(String(kept[i]["id"])))
	var bag := _draw_bag(rules, items, pool, lv, rng) if not kept.has(n - 1) else &""
	for i in n:
		if kept.has(i):
			meta.market_stock.append(kept[i])
			continue
		var id: StringName = bag if i == n - 1 and bag != &"" else _draw(cands, rules, items, rng)
		if id != &"":
			meta.market_stock.append({"id": String(id), "sold": false, "locked": false})
	meta.changed.emit()


#region 订货格（TECH-TREE-01）
## 「高级货物」Ⅱ 的另一种选法：最后两格换成一格订货 —— 换货前先定大类，那一格只在这一类的蓝色及以下里抽，价钱和稀有度的比重照旧
const ORDER_RARITY := 2
const ORDER_SLOTS := 2


static func order_on(meta: MetaState) -> bool:
	return meta != null and TechService.alt_on(meta, ID)


## 能订哪些大类
static func order_kinds(rules: MarketRules) -> Array[StringName]:
	return rules.loose_tags() if rules != null else [] as Array[StringName]


## 这一类现在能抽出什么（锁着的那几件不重复进）
static func order_candidates(meta: MetaState, rules: MarketRules, items: ItemDatabase, kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if kind == &"" or not order_kinds(rules).has(kind):
		return out
	for id in loose_candidates(rules, items):
		var d := items.get_def(id)
		if d.rarity <= ORDER_RARITY and d.has_tag(kind) and not _locked_id(meta, id):
			out.append(id)
	return out


static func _locked_id(meta: MetaState, id: StringName) -> bool:
	return meta.market_stock.any(func(e: Dictionary) -> bool: return bool(e.get("locked", false)) and not bool(e.get("sold", false)) and e["id"] == String(id))


## 定下大类（空 = 不订，照旧八格）。没货的类定不了
static func set_order(meta: MetaState, rules: MarketRules, items: ItemDatabase, kind: StringName) -> bool:
	if meta == null or (kind != &"" and order_candidates(meta, rules, items, kind).is_empty()):
		return false
	meta.market_order = kind
	meta.changed.emit()
	return true


## 订着货、现在却抽不到（同类的都锁在摊上了）：不许花钱换
static func order_blocked(meta: MetaState, rules: MarketRules, items: ItemDatabase) -> bool:
	return order_on(meta) and meta.market_order != &"" and not _order_kept(meta.market_stock) and order_candidates(meta, rules, items, meta.market_order).is_empty()


static func is_order(entry: Dictionary) -> bool:
	return bool(entry.get("order", false))


static func _order_kept(stock: Array) -> bool:
	return stock.any(func(e: Dictionary) -> bool: return is_order(e) and bool(e.get("locked", false)) and not bool(e.get("sold", false)))


## 按订货的摆法上货：前 n − 2 格照旧抽，最后一格是订的那一类。没定大类、抽不到、锁着的普通货太多放不下时返回 false（照旧八格）
static func _restock_order(meta: MetaState, rules: MarketRules, items: ItemDatabase, old: Array[Dictionary], n: int) -> bool:
	var plain := n - ORDER_SLOTS
	var kept := {}
	var spill: Array[Dictionary] = []
	var slot := {}
	for i in old.size():
		if not bool(old[i].get("locked", false)) or bool(old[i].get("sold", false)):
			continue
		if is_order(old[i]):
			slot = old[i]
		elif i < plain:
			kept[i] = old[i]
		else:
			spill.append(old[i])
	if plain <= 0 or kept.size() + spill.size() > plain:
		return false
	for i in plain:     # 锁在最后两格的往前挪到空位
		if not kept.has(i) and not spill.is_empty():
			kept[i] = spill.pop_front()
	meta.market_stock = old
	var ordered := order_candidates(meta, rules, items, meta.market_order)
	meta.market_stock = []
	if slot.is_empty() and ordered.is_empty():
		return false
	meta.market_seed += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("market:%d" % meta.market_seed)
	var cands := loose_candidates(rules, items)
	for i in kept:
		cands.erase(StringName(String(kept[i]["id"])))
	if slot.is_empty():
		slot = {"id": String(_draw(ordered, rules, items, rng)), "sold": false, "locked": false, "order": true}
	cands.erase(StringName(String(slot["id"])))
	for i in plain:
		var id := &"" if kept.has(i) else _draw(cands, rules, items, rng)
		if kept.has(i):
			meta.market_stock.append(kept[i])
		elif id != &"":
			meta.market_stock.append({"id": String(id), "sold": false, "locked": false})
	meta.market_stock.append(slot)
	return true
#endregion


## 有集市、却一格货都没有（老档、开发区改了级数）：上一次货
static func ensure(meta: MetaState, rules: MarketRules, items: ItemDatabase, pool: BagPool = null) -> bool:
	if meta == null or level(meta) <= 0 or not meta.market_stock.is_empty():
		return false
	restock(meta, rules, items, pool)
	return true


## 270：先按 [member MarketRules.loose_rarity_weights] 抽一档稀有度（这一档还有货的才算），再在这一档里等概率抽一件并拿掉；抽空了给空
static func _draw(from: Array, rules: MarketRules, items: ItemDatabase, rng: RandomNumberGenerator) -> StringName:
	if from.is_empty():
		return &""
	var tiers := {}
	for j in from.size():
		var r := items.get_def(from[j]).rarity
		(tiers.get_or_add(r, []) as Array).append(j)
	var keys := tiers.keys()
	keys.sort()
	var weights: Array[float] = []
	for r in keys:
		weights.append(rules.loose_weight(r))
	var i := MapRng.pick_index(weights, rng)
	var tier: Array = tiers[keys[i if i >= 0 else keys.size() - 1]]
	var k: int = tier[rng.randi_range(0, tier.size() - 1)]
	var id: StringName = from[k]
	from.remove_at(k)
	return id


## 270：这次换货要多少钱（40 + 20 × 在家已换的次数）
static func refresh_cost(meta: MetaState, rules: MarketRules) -> int:
	return rules.refresh_cost + rules.refresh_step * (meta.market_refreshes if meta != null else 0)


## 能不能换货：空串 = 行；否则是说给玩家听的那一句
static func can_refresh(meta: MetaState, rules: MarketRules, items: ItemDatabase = null) -> String:
	if meta == null or rules == null or level(meta) <= 0:
		return UiText.t("market.empty")
	if items != null and order_blocked(meta, rules, items):
		return UiText.t("market.order_none")
	if meta.funds < refresh_cost(meta, rules):
		return UiText.t("market.refresh_poor")
	return ""


## 花钱换货：扣钱、次数加一、没锁的格重抽。不能换返回假，钱和货都不动
static func refresh(meta: MetaState, rules: MarketRules, items: ItemDatabase, pool: BagPool = null) -> bool:
	if can_refresh(meta, rules, items) != "":
		return false
	meta.spend_funds(refresh_cost(meta, rules))
	meta.market_refreshes += 1
	restock(meta, rules, items, pool)
	return true


static func is_locked(meta: MetaState, i: int) -> bool:
	return meta != null and i >= 0 and i < meta.market_stock.size() and bool(meta.market_stock[i].get("locked", false))


## 锁上 / 解开散货摊第 i 格（卖掉了的不能锁）；返回现在锁没锁
static func toggle_lock(meta: MetaState, i: int) -> bool:
	if meta == null or i < 0 or i >= meta.market_stock.size() or is_sold(meta, i):
		return false
	meta.market_stock[i]["locked"] = not is_locked(meta, i)
	meta.changed.emit()
	return is_locked(meta, i)


static func _draw_bag(rules: MarketRules, items: ItemDatabase, pool: BagPool, lv: int, rng: RandomNumberGenerator) -> StringName:
	if pool == null or rules.bag_slot_from_level <= 0 or lv < rules.bag_slot_from_level:
		return &""
	return BagPool.pick(pool.candidates(items, rules.rarity_cap_at(lv)), rng)


static func price_of(rules: MarketRules, def: ItemDef) -> int:
	if def == null:
		return 0
	if def.is_valuable() and rules != null and rules.valuable_price_mult != 1.0:     # P05-3b：贵重品面值全收，买价向上取整加价
		return maxi(1, ceili(float(ItemValue.of(def)) * rules.valuable_price_mult - 0.000001))
	return maxi(1, roundi(float(ItemValue.of(def)) * (rules.price_mult if rules != null else 1.0))) * PackRules.copies(def)     # BAG-PACK-01：裂隙双袋两只一个价


## 第 i 格的定义；没有 / 道具库里没有 null
static func def_at(meta: MetaState, items: ItemDatabase, i: int) -> ItemDef:
	if meta == null or items == null or i < 0 or i >= meta.market_stock.size():
		return null
	return items.get_def(StringName(String(meta.market_stock[i].get("id", ""))))


static func is_sold(meta: MetaState, i: int) -> bool:
	return i >= 0 and i < meta.market_stock.size() and bool(meta.market_stock[i].get("sold", false))


## 第 i 格能不能买：空串 = 行；否则是说给玩家听的那一句（卖掉了 / 钱不够 / 仓库放不下）
static func can_buy(meta: MetaState, rules: MarketRules, items: ItemDatabase, i: int) -> String:
	var def := def_at(meta, items, i)
	if def == null or is_sold(meta, i):
		return UiText.t("market.sold_out")
	return _can_take(meta, rules, def)


## 买散货摊第 i 格：东西进仓库（包进包架）、扣钱、格子标卖掉（270：也解锁）。不能买返回 null，钱与仓库都不动
static func buy(meta: MetaState, rules: MarketRules, items: ItemDatabase, i: int) -> ItemInstance:
	if can_buy(meta, rules, items, i) != "":
		return null
	var inst := _take(meta, rules, def_at(meta, items, i))
	if inst != null:
		meta.market_stock[i]["sold"] = true
		meta.market_stock[i]["locked"] = false
		meta.changed.emit()
	return inst


## 270：固定摊这一件能不能买：空串 = 行；不在本级货单里 / 钱不够 / 仓库放不下说一句
static func can_buy_listed(meta: MetaState, rules: MarketRules, items: ItemDatabase, st: StallDef, id: StringName) -> String:
	var def := items.get_def(id) if items != null else null
	if def == null or not catalogue(rules, items, st, level(meta)).has(id):
		return UiText.t("market.sold_out")
	return _can_take(meta, rules, def)


## 270：买固定摊的一件 —— 货单不减；进仓库（包进包架）、扣钱。不能买返回 null
static func buy_listed(meta: MetaState, rules: MarketRules, items: ItemDatabase, st: StallDef, id: StringName) -> ItemInstance:
	if can_buy_listed(meta, rules, items, st, id) != "":
		return null
	return _take(meta, rules, items.get_def(id))


## 固定摊按数量买的两道上限：`room` = 仓库还放得下几件（包进包架、不占仓库：-1 = 不限），`afford` = 钱够买几件（白送的 -1 = 不限）；
## `most` = 两者取小（都不限时按 [constant QTY_OPEN] 算）
static func qty_limits(meta: MetaState, rules: MarketRules, def: ItemDef) -> Dictionary:
	if def == null:
		return {"room": 0, "afford": 0, "most": 0}
	var price := price_of(rules, def)
	var afford := -1 if price <= 0 else floori(float(meta.funds) / price)
	var cap := afford if afford >= 0 else QTY_OPEN
	var free := 0
	for p in meta.warehouse.pages:
		free += p.free_cell_count()     # 一件至少占一格：数到空格数就够
	var room := -1 if BagRack.holds(def) else meta.warehouse.room_for(def, free)
	var most := cap if room < 0 else mini(room, cap)
	return {"room": room, "afford": afford, "most": most}


## 270 + 按数量买：固定摊这一件一次买 [param n] 件 —— 能放几件放几件（钱按放进去的件数扣，一次存一次变）。返回买到的件数
static func buy_listed_n(meta: MetaState, rules: MarketRules, items: ItemDatabase, st: StallDef, id: StringName, n: int) -> int:
	if n <= 0 or can_buy_listed(meta, rules, items, st, id) != "":
		return 0
	var def := items.get_def(id)
	var price := price_of(rules, def)
	var got := 0
	var boxes: Array[ItemContainer] = [meta.warehouse]
	boxes.append_array(meta.warehouse.pages)
	for b in boxes:
		b.begin_batch()     # 一次买一摞：格子只刷一次
	while got < n and meta.funds >= price * (got + 1):
		var inst := ItemInstance.create(def, 0)
		inst.uid = meta.allocate_uid()
		ItemStory.begin(inst, ItemStory.MARKET)
		if not (meta.rack.insert(inst) if BagRack.holds(def) else meta.warehouse.try_add(inst, true)):
			break
		meta.stall.note_bought(inst.uid)     # STALL-01
		got += 1
	for b in boxes:
		b.end_batch()
	if got > 0 and price > 0:
		meta.spend_funds(price * got)     # 扣钱会发 changed
	elif got > 0:
		meta.changed.emit()
	return got


static func _can_take(meta: MetaState, rules: MarketRules, def: ItemDef) -> String:
	if meta.funds < price_of(rules, def):
		return UiText.t("market.no_funds")
	if not (BagRack.holds(def) or meta.warehouse.can_admit(def)):
		return UiText.t("market.full")
	return ""


## 一件放进仓库（包进包架）、扣钱；放不下返回 null、钱不动
static func _take(meta: MetaState, rules: MarketRules, def: ItemDef) -> ItemInstance:
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	ItemStory.begin(inst, ItemStory.MARKET)
	var placed := meta.rack.insert(inst) if BagRack.holds(def) else meta.warehouse.try_add(inst, true)
	if not placed:
		return null
	if PackRules.is_paired(def):     # BAG-PACK-01：裂隙双袋一次两只
		var twin := ItemInstance.create(def, 0)
		twin.uid = meta.allocate_uid()
		meta.rack.insert(twin)
	else:
		meta.stall.note_bought(inst.uid)     # STALL-01：今天买的，小摊上这一轮没人要
	meta.spend_funds(price_of(rules, def))
	meta.changed.emit()
	return inst


## 说明面板：到第 k 级集市是什么样（270：固定摊卖到哪一档、散货摊几个货位）
static func describe_level(rules: MarketRules, lv: int) -> String:
	if rules == null or lv <= 0:
		return ""
	var text := UiText.t("market.level_line") % [UiText.t("tip.rarity_%d" % clampi(rules.rarity_cap_at(lv), 0, 4)), rules.slots_at(lv)]
	if rules.bag_slot_from_level > 0 and lv >= rules.bag_slot_from_level:
		text += UiText.t("market.level_bag")
	return text

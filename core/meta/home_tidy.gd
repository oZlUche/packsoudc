## RETURN-01【收拾】：撤离回来的东西按类分成几摞，每摞选一样做法，点一次一起做完；离开这一页之前能全部退回。
##
## 卖走 [method MetaState.sell_item]、炼走 [method Alchemy.dissolve]、食材走 [member Canteen.store] —— 价钱和一件件做的一样。
## 该留的（锁住的、收藏的、任务和科技要用的、图鉴头一次见的、传说以上的）单独一摞，只放仓库。
## 仓库放不下就整张不动
class_name HomeTidy
extends RefCounted

## 完成过几次成功撤离才有
const NEED := 8
const GEAR := &"gear"
const MATERIAL := &"material"
const FOOD := &"food"
const TREASURE := &"treasure"
const BAG := &"bag"
const OTHER := &"other"
const KINDS: Array[StringName] = [GEAR, MATERIAL, FOOD, TREASURE, BAG, OTHER]
const TAGS := {
	GEAR: [&"weapon", &"shield", &"armor", &"trinket", &"ammo"],
	MATERIAL: [&"material", &"component", &"crystal"],
	FOOD: [&"ingredient", &"food"],
	TREASURE: [&"valuable"],
}
const STORE := &"store"
const SELL := &"sell"
const DUST := &"dust"
const CANTEEN := &"canteen"
const WAYS: Array[StringName] = [STORE, SELL, DUST, CANTEEN]
const LEGENDARY := 4


static func ready(meta: MetaState) -> bool:
	return meta != null and meta.extractions >= NEED and meta.has_pending_board()


static func kind_of(def: ItemDef) -> StringName:
	if BagRack.holds(def):
		return BAG
	for kind: StringName in TAGS:
		if (TAGS[kind] as Array).any(func(t: StringName) -> bool: return def.tags.has(t)):
			return kind
	return OTHER


#region 分摞
## 带回来的东西分好：{"keep": [{"inst", "why"}…], "piles": {类: [实例…]}}（空的类不列）
static func piles(meta: MetaState, tech_defs: Array) -> Dictionary:
	var out := {"keep": [], "piles": {}}
	if meta.board == null:
		return out
	var needed := _needed(meta, tech_defs)
	var by := {}
	for it: ItemInstance in meta.board.items():
		var why := keep_why(meta, it, needed)
		if why != "":
			(out["keep"] as Array).append({"inst": it, "why": why})
		else:
			(by.get_or_add(kind_of(it.def), []) as Array).append(it)
	for kind in KINDS:
		if by.has(kind):
			out["piles"][kind] = by[kind]
	return out


## 这件为什么要留（文案键的尾巴，空 = 不用留）
static func keep_why(meta: MetaState, inst: ItemInstance, needed: Dictionary) -> String:
	if inst.is_locked_by_player():
		return "locked"
	if meta.is_favorite(inst.def.id):
		return "favorite"
	if needed.has(inst.uid):
		return "needed"
	if inst.def.rarity >= LEGENDARY:
		return "legendary"
	if _first_seen(meta, inst.def):
		return "first"
	return ""


## 图鉴里的次数全是这一趟带回来的这几件 = 以前没见过
static func _first_seen(meta: MetaState, def: ItemDef) -> bool:
	var seen := int(meta.codex.get(String(def.id), 0))
	return seen > 0 and seen <= meta.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == def.id).size()


## 追踪着的科技还缺的、手上委托这一步要交的：uid → true。仓库里已经有的先算上，只留还差的那几件（便宜的先留）
static func _needed(meta: MetaState, tech_defs: Array) -> Dictionary:
	var out := {}
	var pool: Array = meta.board.items()
	pool.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var va := ItemValue.of_instance(a)
		var vb := ItemValue.of_instance(b)
		return va < vb if va != vb else a.uid < b.uid)
	var short: Dictionary = TechTarget.shortfall(meta, TechService.find(tech_defs, meta.tracked_tech)).get("items", {})
	for id: String in short:
		_take(out, pool, int(short[id]), func(d: ItemDef) -> bool: return String(d.id) == id)
	for id in meta.commissions.taken():
		var d := Commissions.def(id)
		var st := Commissions.current_stage(meta.commissions, id)
		if d == null or st < 0 or st >= d.stages.size() or d.stages[st].goal != &"hand_in":
			continue
		var left := Commissions.hand_in_need(meta, d, st) - Commissions.hand_in_choices(meta, d, st).size()
		_take(out, pool, left, func(def: ItemDef) -> bool: return Commissions.hand_in_fits(d.stages[st], def))
	return out


static func _take(out: Dictionary, pool: Array, n: int, fits: Callable) -> void:
	for it: ItemInstance in pool:
		if n <= 0:
			return
		if not out.has(it.uid) and bool(fits.call(it.def)):
			out[it.uid] = true
			n -= 1
#endregion


#region 做法
## 这一摞能选哪几样。[param open] = 营地现在开着哪几样 {"sell", "dust", "canteen"}
static func ways_for(kind: StringName, pile: Array, open: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = [STORE]
	for way: StringName in [SELL, DUST, CANTEEN]:
		if bool(open.get(String(way), false)) and not pile.filter(func(i: ItemInstance) -> bool: return can(way, i)).is_empty() and (way != CANTEEN or kind == FOOD):
			out.append(way)
	return out


## 这一件能不能这样做；不能的跟着放仓库
static func can(way: StringName, inst: ItemInstance) -> bool:
	match way:
		SELL:
			return not (inst.def.is_unique() or inst.def.is_ticket() or inst.def.is_commission() or P07ExpeditionBags.is_loan(inst) or PackRules.is_paired(inst.def))
		DUST:
			return not BagRack.holds(inst.def) and Alchemy.can_dissolve(inst) and not Alchemy.guarded(null, inst, null, {-1: true})     # 炼金页一键炼金跳过的（珍宝、孤品），这里也不炼
		CANTEEN:
			return Canteen.is_ingredient(inst.def)
	return true


## 上回选的，这回做不了就放仓库
static func way_of(meta: MetaState, kind: StringName, pile: Array, open: Dictionary) -> StringName:
	var way := StringName(String(meta.home_ways.get(String(kind), STORE)))
	return way if ways_for(kind, pile, open).has(way) else STORE


## 这一摞卖掉 / 炼掉一共得多少（件数、金币、尘；做不了的不算）
static func worth(meta: MetaState, pile: Array, way: StringName, ratio: float, items: ItemDatabase) -> Dictionary:
	var out := {"count": 0, "funds": 0, "dust": 0}
	var uids: Array = []
	for it: ItemInstance in pile:
		if can(way, it):
			uids.append(it.uid)
			if way == SELL:
				out["funds"] += MetaState.sell_price_of(it, ratio)
	out["count"] = uids.size()
	if way == DUST:
		out["dust"] = int(Alchemy.preview(meta, uids, ratio, null, items)["dust"])
	return out


static func ways_from_save(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			if KINDS.has(StringName(String(k))) and WAYS.has(StringName(String(d[k]))) and String(d[k]) != String(STORE):
				out[String(k)] = String(d[k])
	return out


static func remember(meta: MetaState, ways: Dictionary) -> void:
	for kind: StringName in ways:
		if StringName(ways[kind]) == STORE:
			meta.home_ways.erase(String(kind))
		else:
			meta.home_ways[String(kind)] = String(ways[kind])
#endregion


#region 收拾、退回
## 照 [param ways]（类 → 做法）一次做完。返回 {"ok", "short": 还差几格, "stored", "sold", "funds", "dusted", "dust", "fed", "undo"}；
## 仓库放不下 = 不 ok，什么也没动
static func run(meta: MetaState, ways: Dictionary, ratio: float, items: ItemDatabase, tech_defs: Array) -> Dictionary:
	var out := {"ok": false, "short": 0, "stored": 0, "sold": 0, "funds": 0, "dusted": 0, "dust": 0, "fed": 0}
	if meta.board == null or meta.board.item_count() == 0:
		return out
	var sorted := piles(meta, tech_defs)
	var undo := {"board": meta.board.to_dict(), "funds": 0, "dust": 0, "uids": [], "warehouse": meta.warehouse.order_snapshot(), "store": meta.canteen.store.order_snapshot()}
	var sell: Array[int] = []
	var melt: Array[int] = []
	var rest: Array[ItemInstance] = []
	var fed: Array[ItemInstance] = []
	for row: Dictionary in sorted["keep"]:
		rest.append(row["inst"])
	for kind: StringName in sorted["piles"]:
		var way := StringName(ways.get(kind, STORE))
		for it: ItemInstance in sorted["piles"][kind]:
			if way == STORE or not can(way, it):
				rest.append(it)
			elif way == SELL and kind != BAG:
				sell.append(it.uid)
			elif way == DUST:
				melt.append(it.uid)
			elif way == CANTEEN:
				fed.append(it)
			else:
				rest.append(it)
	meta.warehouse.begin_batch()
	for uid in sell:
		out["funds"] += maxi(0, meta.sell_item(uid, ratio, meta.board))
	out["sold"] = sell.size()
	var got := Alchemy.dissolve(meta, melt, null, items)
	out["dusted"] = int(got["count"])
	out["dust"] = int(got["dust"])
	for it in _big_first(fed):
		if InventoryService.transfer_auto(meta.board, it.uid, meta.canteen.store):
			out["fed"] += 1
			(undo["uids"] as Array).append(it.uid)
		else:
			rest.append(it)     # 食材仓库满了进主仓库（和一键置入一样）
	for it in _big_first(rest):
		if BagRack.holds(it.def):
			continue
		if InventoryService.transfer_auto(meta.board, it.uid, meta.warehouse):
			out["stored"] += 1
			(undo["uids"] as Array).append(it.uid)
		else:
			out["short"] += it.cells().size()
	meta.warehouse.end_batch()
	undo["funds"] = out["funds"]
	undo["dust"] = out["dust"]
	if int(out["short"]) > 0:
		revert(meta, undo, items)
		return {"ok": false, "short": out["short"], "stored": 0, "sold": 0, "funds": 0, "dusted": 0, "dust": 0, "fed": 0}
	for it: ItemInstance in meta.board.items():     # 货都走了，剩下全是空包
		meta.board.remove(it.uid)
		if not meta.put_bag(it):
			push_warning("HomeTidy.run: %s 收不进包架" % it.def.id)
			continue
		var way := StringName(ways.get(BAG, STORE))
		var price := meta.sell_bag(it.uid, ratio) if way == SELL and can(SELL, it) and not _kept(sorted, it) else -1
		if price >= 0:
			out["sold"] += 1
			out["funds"] += price
			undo["funds"] += price
		else:
			out["stored"] += 1
			if meta.rack.get_item(it.uid) != null:
				(undo["uids"] as Array).append(it.uid)
	remember(meta, ways)
	out["ok"] = true
	out["undo"] = undo
	meta.changed.emit()
	return out


static func _kept(sorted: Dictionary, inst: ItemInstance) -> bool:
	return (sorted["keep"] as Array).any(func(r: Dictionary) -> bool: return r["inst"] == inst)


static func _big_first(list: Array[ItemInstance]) -> Array[ItemInstance]:
	var out := list.duplicate()
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.cells().size() > b.cells().size() if a.cells().size() != b.cells().size() else a.uid < b.uid)
	return out


## 现在还退不退得回：收进去的都还在、得来的钱和尘没花掉、棋盘空着
static func can_undo(meta: MetaState, undo: Dictionary) -> bool:
	if undo.is_empty() or meta.has_pending_board() or meta.funds < int(undo["funds"]) or meta.dust < int(undo["dust"]):
		return false
	return (undo["uids"] as Array).all(func(uid: int) -> bool: return _home_of(meta, uid) != null)


static func revert(meta: MetaState, undo: Dictionary, items: ItemDatabase) -> void:
	meta.warehouse.begin_batch()
	for uid: int in undo["uids"]:
		_home_of(meta, uid).remove(uid)
	meta.warehouse.restore_order(undo["warehouse"])
	meta.canteen.store.restore_order(undo["store"])
	for p: GridInventory in meta.warehouse.pages + [meta.canteen.store]:     # 中间又放过别的：序号不往回倒
		for it: ItemInstance in p.items():
			p.place_seq = maxi(p.place_seq, it.placed_seq)
	meta.warehouse.end_batch()
	meta.funds -= int(undo["funds"])
	meta.dust -= int(undo["dust"])
	meta.board = GridInventory.from_dict(undo["board"], items)
	meta.changed.emit()


static func _home_of(meta: MetaState, uid: int) -> ItemContainer:
	for box: ItemContainer in [meta.warehouse, meta.canteen.store, meta.rack]:
		if box.get_item(uid) != null:
			return box
	return null
#endregion

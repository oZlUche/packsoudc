class_name MarketWishes
extends RefCounted


static func supports(def: ItemDef) -> bool:
	return def != null and (def.tags.has(&"material") or def.tags.has(&"shield")) and not def.is_bag


static func holdings(m: MetaState, id: StringName) -> Dictionary:
	var out := {"stored": 0, "returning": 0, "pending": 0, "uncertain": false}
	if m == null or m.warehouse == null:
		out.uncertain = true
		return out
	var seen := {}
	var pools := {"stored": m.warehouse.items(), "returning": m.board.items() if m.board != null else [], "pending": m.reward_pending}
	for pool in pools:
		for item: ItemInstance in pools[pool]:
			if item == null or ItemInstance.is_preview_uid(item.uid):
				continue
			var matches := item.def != null and item.def.id == id
			if item.uid <= 0:
				if matches:
					out.uncertain = true
				continue
			if seen.has(item.uid):
				var prior: Dictionary = seen[item.uid]
				if (matches or prior.matches) and (pool != prior.pool or item != prior.item):
					out.uncertain = true
				continue
			seen[item.uid] = {"pool": pool, "matches": matches, "item": item}
			if matches:
				out[pool] += 1
	return out


## 当前固定摊货单：道具 id → 按摊序排列的摊位 id。
static func fixed_listings(m: MetaState, rules: MarketRules, db: ItemDatabase) -> Dictionary:
	var out: Dictionary = {}
	if m == null or rules == null or db == null or Market.level(m) <= 0:
		return out
	for st: StallDef in Market.stalls():
		if st.fixed:
			for id: StringName in Market.catalogue(rules, db, st, Market.level(m)):
				if not out.has(id):
					out[id] = []
				(out[id] as Array).append(st.id)
	return out


## 当前未售、匹配该道具的散货格下标；[param used] 供批次计划避免同一格重复使用。
static func loose_slots(m: MetaState, db: ItemDatabase, id: StringName, used: Dictionary = {}) -> Array[int]:
	var out: Array[int] = []
	if m == null or db == null:
		return out
	for i: int in m.market_stock.size():
		if used.has(i) or Market.is_sold(m, i):
			continue
		var d: ItemDef = Market.def_at(m, db, i)
		if d != null and d.id == id:
			out.append(i)
	return out


## 只读克隆仓库页布局，不分配编号、不动玩家布局。
static func warehouse_copy(m: MetaState) -> Array[GridInventory]:
	var out: Array[GridInventory] = []
	if m == null or m.warehouse == null:
		return out
	for page: GridInventory in m.warehouse.pages:
		if page != null:
			out.append(page.layout_copy())
	return out


## 在传入的独立布局副本上按页序、允许旋转试放一件预览物。
static func place_preview(pages: Array[GridInventory], def: ItemDef, serial: int) -> bool:
	if def == null or serial <= 0:
		return false
	var inst: ItemInstance = ItemInstance.create_preview(def, 0, serial)
	for page: GridInventory in pages:
		if page != null and page.try_add(inst, true):
			return true
	return false


static func plan(m: MetaState, rules: MarketRules, db: ItemDatabase) -> Array:
	var rows: Array = []
	if m.market_wishes.is_empty() or Market.level(m) <= 0:
		return rows
	var listings: Dictionary = fixed_listings(m, rules, db)
	var harvested: Dictionary = WishHarvestPlan.build(m, db)
	var harvest_on: bool = bool(harvested.get("enabled", false))
	var harvest_space: Dictionary = harvested.get("space", {}) as Dictionary
	var harvest_counts: Dictionary = harvested.get("counts", {}) as Dictionary
	var harvest_sources: Dictionary = harvested.get("sources", {}) as Dictionary
	var blocked_ids: Dictionary = harvested.get("blocked", {}) as Dictionary
	var check_ids: Dictionary = harvested.get("check", {}) as Dictionary
	for key in m.market_wishes:
		var id := StringName(key)
		var def := db.get_def(id)
		var held: Dictionary = holdings(m, id)
		if not supports(def):
			held.uncertain = true
		var target: int = int(m.market_wishes[key])
		var need: int = maxi(0, target - int(held.stored) - int(held.returning))
		var plots: Array = harvest_sources.get(id, []) as Array
		var harvest_gain: int = int(harvest_counts.get(id, 0)) if harvest_on and not plots.is_empty() else 0
		var blocked: bool = harvest_on and not plots.is_empty() and blocked_ids.has(id)
		var checking: bool = harvest_on and not plots.is_empty() and check_ids.has(id)
		var post_need: int = maxi(0, need - harvest_gain)
		var offer: Dictionary = {}
		if need > 0 and not bool(held.uncertain) and int(held.pending) == 0 \
				and not blocked and not checking and post_need > 0:
			var room: int = -1
			if harvest_on and not plots.is_empty():
				room = WishHarvestPlan.room_after(harvest_space, def, post_need)
			offer = quote(m, rules, db, id, post_need, listings, room)
		rows.append({"id": id, "target": target, "held": held, "need": need, "offer": offer,
			"post_need": post_need, "plots": plots, "harvest_gain": harvest_gain,
			"harvest_blocked": blocked, "harvest_check": checking,
			"title": Names.of(def) if def != null else UiText.pick({"zh":"已失效心愿", "en":"Unavailable wish"})})
	return rows


## 原数量购买的 room_for 会分配实物编号。报价只往独立副本放预览件。
static func _room(m: MetaState, def: ItemDef, gap: int) -> int:
	var count := 0
	for page in m.warehouse.pages:
		if page == null:
			continue
		var copy := page.layout_copy()
		while count < gap and copy.try_add(ItemInstance.create_preview(def, 0, count + 1), true):
			count += 1
		if count == gap:
			break
	return count


static func quote(m: MetaState, rules: MarketRules, db: ItemDatabase, id: StringName, need: int, listings: Dictionary, room_override: int = -1) -> Dictionary:
	var gap: int = maxi(need, 0)
	var stalls: Array[StringName] = []
	var out: Dictionary = {"stalls": stalls, "unit": 0, "qty": 0, "cost": 0, "funds": false, "space": false, "short": gap > 0}
	if Market.level(m) <= 0:
		return out
	var def: ItemDef = db.get_def(id)
	if def == null:
		return out
	var fixed: Array = listings.get(id, []) as Array
	for s: Variant in fixed:
		var sid: StringName = StringName(s)
		if not stalls.has(sid):
			stalls.append(sid)
	var loose: int = loose_slots(m, db, id).size()
	if loose > 0:
		stalls.append(Market.LOOSE)
	if stalls.is_empty():
		return out
	var supply: int = -1 if not fixed.is_empty() else loose
	var unit: int = Market.price_of(rules, def)
	var room: int = room_override
	if room < 0:
		room = _room(m, def, gap)
	var afford: int = floori(float(m.funds) / unit)
	var qty: int = gap
	if supply >= 0:
		qty = mini(qty, supply)
	if room >= 0:
		qty = mini(qty, room)
	if afford >= 0:
		qty = mini(qty, afford)
	qty = maxi(qty, 0)
	out["unit"] = unit
	out["qty"] = qty
	out["cost"] = qty * unit
	out["funds"] = afford >= 0 and afford < gap
	out["space"] = room >= 0 and room < gap
	out["short"] = supply >= 0 and supply < gap
	return out

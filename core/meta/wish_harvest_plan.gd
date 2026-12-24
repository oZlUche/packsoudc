## Q119：心愿补差前的苗圃只读核算。
## 仅复制布局试放成熟株的普通产物；不收获、不购买、不分配真实编号，也不推进随机状态。
class_name WishHarvestPlan
extends RefCounted

const STATE_OK := "ok"
const STATE_FULL := "full"
const STATE_BONUS := "bonus"
const STATE_CHECK := "check"
const ROOM_SERIAL := 1000000


static func _nursery_open(m: MetaState) -> bool:
	return m != null and m.nursery != null and m.commissions != null \
		and bool(m.commissions.grants.get("nursery", false))


static func _copy_space(m: MetaState) -> Dictionary:
	var pages: Array[GridInventory] = []
	for page: GridInventory in m.warehouse.pages:
		pages.append(page.layout_copy())
	var store_copy: GridInventory = null
	if m.canteen_open() and m.canteen != null and m.canteen.store != null:
		var source_store: GridInventory = m.canteen.store as GridInventory
		if source_store != null:
			store_copy = source_store.layout_copy()
	return {"warehouse": pages, "canteen": store_copy}


static func _clone_space(space: Dictionary) -> Dictionary:
	var pages: Array[GridInventory] = []
	var raw_pages: Array = space.get("warehouse", []) as Array
	for raw: Variant in raw_pages:
		var page: GridInventory = raw as GridInventory
		if page != null:
			pages.append(page.layout_copy())
	var source_store: GridInventory = space.get("canteen", null) as GridInventory
	var store_copy: GridInventory = source_store.layout_copy() if source_store != null else null
	return {"warehouse": pages, "canteen": store_copy}


static func _place_preview(space: Dictionary, def: ItemDef, serial: int) -> bool:
	if def == null:
		return false
	var inst: ItemInstance = ItemInstance.create_preview(def, 0, serial)
	if inst == null:
		return false
	var store: GridInventory = space.get("canteen", null) as GridInventory
	if store != null and Canteen.is_ingredient(def) and store.try_add(inst, true):
		return true
	var raw_pages: Array = space.get("warehouse", []) as Array
	for raw: Variant in raw_pages:
		var page: GridInventory = raw as GridInventory
		if page != null and page.try_add(inst, true):
			return true
	return false


static func _place_all(space: Dictionary, defs: Array[ItemDef], start_serial: int) -> bool:
	for i: int in defs.size():
		var def: ItemDef = defs[i]
		if not _place_preview(space, def, start_serial + i):
			return false
	return true


## 返回 enabled / space / counts / sources / blocked / check。
## space 是最不利的已保证布局（含可能出现的额外收成占位），用于收后估价；counts 只算确定的普通产物。
static func build(m: MetaState, db: ItemDatabase) -> Dictionary:
	var out: Dictionary = {"enabled": false, "space": {}, "counts": {}, "sources": {}, "blocked": {}, "check": {}}
	if m == null or db == null or not _nursery_open(m):
		return out
	out["enabled"] = true
	var n: Nursery = m.nursery
	var initial: Dictionary = _copy_space(m)
	var space_min: Dictionary = _clone_space(initial)
	var space_max: Dictionary = initial
	var count_map: Dictionary = {}
	var source_map: Dictionary = {}
	var blocked_map: Dictionary = {}
	var check_map: Dictionary = {}
	var serial_min: int = 1
	var serial_max: int = 1
	var stop_check: bool = false
	var unlocked: int = mini(n.fields.size(), Nursery.plots_for(m.commissions))
	for i: int in unlocked:
		var ripe: Array[ItemInstance] = n.ripe_units(i)
		if ripe.is_empty():
			continue
		var ordinary: Array[ItemDef] = []
		var maximum: Array[ItemDef] = []
		var counts: Dictionary = {}
		var seen: Dictionary = {}
		for unit: ItemInstance in ripe:
			if unit == null or unit.def == null or seen.has(unit.uid):
				continue
			seen[unit.uid] = true
			var crop: StringName = n.crop_of(unit.uid)
			var spec: Dictionary = Nursery.CROPS.get(crop, {}) as Dictionary
			var amount: int = int(spec.get("yield", 1))
			if amount <= 0:
				continue
			var product: ItemDef = unit.def
			for _k: int in amount:
				ordinary.append(product)
				maximum.append(product)
			var pid: StringName = product.id
			counts[pid] = int(counts.get(pid, 0)) + amount
			var bonus: Dictionary = spec.get("bonus", {}) as Dictionary
			if not bonus.is_empty() and float(bonus.get("chance", 0.0)) > 0.0:
				var bonus_def: ItemDef = db.get_def(StringName(bonus.get("id", &"")))
				if bonus_def != null:
					maximum.append(bonus_def)
		if ordinary.is_empty():
			continue
		for _k: int in FieldGear.honey(n, i):
			maximum.append(db.get_def(FieldGear.HONEY))
		var status: String = STATE_OK
		if stop_check:
			status = STATE_CHECK
		else:
			var max_trial: Dictionary = _clone_space(space_max)
			if _place_all(max_trial, maximum, serial_max):
				var min_trial: Dictionary = _clone_space(space_min)
				if _place_all(min_trial, ordinary, serial_min):
					space_max = max_trial
					space_min = min_trial
					serial_max += maximum.size()
					serial_min += ordinary.size()
				else:
					status = STATE_CHECK
					stop_check = true
			else:
				var max_ord: Dictionary = _clone_space(space_max)
				if _place_all(max_ord, ordinary, serial_max):
					status = STATE_CHECK
					stop_check = true
				else:
					var min_trial: Dictionary = _clone_space(space_min)
					if _place_all(min_trial, ordinary, serial_min):
						status = STATE_CHECK
						stop_check = true
					else:
						status = STATE_FULL
		for key: Variant in counts:
			var pid: StringName = StringName(key)
			var qty: int = int(counts[key])
			var list: Array = source_map.get(pid, []) as Array
			list.append({"plot": i, "qty": qty, "status": status})
			source_map[pid] = list
			if status == STATE_OK:
				count_map[pid] = int(count_map.get(pid, 0)) + qty
			elif status == STATE_FULL:
				blocked_map[pid] = true
			else:
				check_map[pid] = true
	out["space"] = space_max
	out["counts"] = count_map
	out["sources"] = source_map
	out["blocked"] = blocked_map
	out["check"] = check_map
	return out


## 只读试放后续购买件，返回仓库还能放几件；不改传入的布局副本。
static func room_after(space: Dictionary, def: ItemDef, limit: int) -> int:
	var gap: int = maxi(limit, 0)
	if gap <= 0 or def == null:
		return 0
	var count: int = 0
	var raw_pages: Array = space.get("warehouse", []) as Array
	for raw: Variant in raw_pages:
		var page: GridInventory = raw as GridInventory
		if page == null:
			continue
		var copy: GridInventory = page.layout_copy()
		while count < gap:
			var preview: ItemInstance = ItemInstance.create_preview(def, 0, ROOM_SERIAL + count)
			if not copy.try_add(preview, true):
				break
			count += 1
		if count >= gap:
			break
	return count

## Q119：多项心愿共用余额、货源与同一套仓库布局副本的只读试算。
## 不购买、不占款、不锁货、不分配真实编号、不改货架或随机状态。
class_name WishBatchPlan
extends RefCounted

const STOP_NONE := &""
const STOP_FUNDS := &"funds"
const STOP_SPACE := &"space"
const STOP_SUPPLY := &"supply"

const STATE_DIRECT := &"direct"
const STATE_DONE := &"done"
const STATE_PENDING := &"pending"
const STATE_UNCERTAIN := &"uncertain"
const STATE_HARVEST := &"harvest"
const STATE_HARVEST_BLOCKED := &"harvest_blocked"
const STATE_HARVEST_CHECK := &"harvest_check"


static func build(m: MetaState, rules: MarketRules, db: ItemDatabase, plan_rows: Array = []) -> Dictionary:
	var out: Dictionary = {
		"rows": [], "conflicts": false, "estimated_only": true,
		"funds_before": 0, "funds_after": 0, "total_cost": 0,
		"total_buyable": 0, "total_remaining": 0, "direct_remaining": 0,
		"total_held": 0, "total_pending": 0, "total_harvest": 0
	}
	if m == null or rules == null or db == null:
		return out
	var rows: Array = plan_rows if not plan_rows.is_empty() else MarketWishes.plan(m, rules, db)
	out["funds_before"] = m.funds
	out["funds_after"] = m.funds
	if rows.is_empty():
		return out
	var listings: Dictionary = MarketWishes.fixed_listings(m, rules, db)
	var pages: Array[GridInventory] = MarketWishes.warehouse_copy(m)
	var used_loose: Dictionary = {}
	var funds: int = m.funds
	var serial: int = 1
	var entries: Array = []
	var total_cost: int = 0
	var total_buyable: int = 0
	var total_remaining: int = 0
	var direct_remaining: int = 0
	var total_held: int = 0
	var total_pending: int = 0
	var total_harvest: int = 0
	var conflicts: bool = false
	for row_index: int in rows.size():
		var row: Dictionary = rows[row_index] as Dictionary
		var id: StringName = StringName(String(row.get("id", "")))
		var title: String = String(row.get("title", ""))
		var target: int = int(row.get("target", 0))
		var need: int = maxi(0, int(row.get("need", 0)))
		var held: Dictionary = row.get("held", {}) as Dictionary
		var stored: int = int(held.get("stored", 0))
		var returning: int = int(held.get("returning", 0))
		var pending: int = int(held.get("pending", 0))
		var uncertain: bool = bool(held.get("uncertain", false))
		var plots: Array = row.get("plots", []) as Array
		var harvest_gain: int = int(row.get("harvest_gain", 0))
		var def: ItemDef = db.get_def(id)
		var unit: int = Market.price_of(rules, def) if def != null else 0
		var shape: Vector2i = _base_shape(def)
		var state: StringName = STATE_DIRECT
		if need <= 0:
			state = STATE_DONE
		elif uncertain:
			state = STATE_UNCERTAIN
		elif pending > 0:
			state = STATE_PENDING
		elif not plots.is_empty():
			if bool(row.get("harvest_blocked", false)):
				state = STATE_HARVEST_BLOCKED
			elif bool(row.get("harvest_check", false)):
				state = STATE_HARVEST_CHECK
			else:
				state = STATE_HARVEST
		var entry: Dictionary = {
			"id": id, "title": title, "order": row_index + 1, "target": target, "need": need,
			"held": held, "stored": stored, "returning": returning, "pending": pending,
			"uncertain": uncertain, "plots": plots, "harvest_gain": harvest_gain,
			"state": state, "unit": unit, "buyable": 0, "cost": 0, "remaining": need,
			"stop_reason": STOP_NONE, "missing_funds": 0, "shape": shape, "locations": []
		}
		if state == STATE_DIRECT and def != null and need > 0:
			var sources: Array = _available_sources(m, db, id, listings, used_loose)
			var source_pos: int = 0
			var bought: int = 0
			var stop: StringName = STOP_NONE
			var missing_funds: int = 0
			var locations: Array = []
			while bought < need:
				if source_pos >= sources.size():
					stop = STOP_SUPPLY
					break
				var source: Dictionary = sources[source_pos] as Dictionary
				if funds < unit:
					stop = STOP_FUNDS
					missing_funds = maxi(0, (need - bought) * unit - funds)
					break
				if not MarketWishes.place_preview(pages, def, serial):
					stop = STOP_SPACE
					break
				serial += 1
				funds -= unit
				bought += 1
				_record_location(locations, source, id, int(m.market_seed))
				if StringName(String(source.get("kind", ""))) == &"loose":
					used_loose[int(source.get("slot", -1))] = true
					source_pos += 1
			if locations.is_empty() and not sources.is_empty():
				var first: Dictionary = (sources[0] as Dictionary).duplicate(true)
				first["qty"] = 0
				first["market_seed"] = int(m.market_seed)
				locations.append(first)
			entry["buyable"] = bought
			entry["cost"] = bought * unit
			entry["remaining"] = maxi(0, need - bought)
			entry["stop_reason"] = stop
			entry["missing_funds"] = missing_funds
			entry["locations"] = locations
			if stop == STOP_FUNDS or stop == STOP_SPACE:
				conflicts = true
		var entry_remaining: int = int(entry.get("remaining", 0))
		var entry_buyable: int = int(entry.get("buyable", 0))
		var entry_cost: int = int(entry.get("cost", 0))
		total_buyable += entry_buyable
		total_cost += entry_cost
		total_remaining += entry_remaining
		if state == STATE_DIRECT:
			direct_remaining += entry_remaining
		total_held += stored + returning
		total_pending += pending
		total_harvest += harvest_gain
		entries.append(entry)
	out["rows"] = entries
	out["funds_after"] = funds
	out["total_cost"] = total_cost
	out["total_buyable"] = total_buyable
	out["total_remaining"] = total_remaining
	out["direct_remaining"] = direct_remaining
	out["total_held"] = total_held
	out["total_pending"] = total_pending
	out["total_harvest"] = total_harvest
	out["conflicts"] = conflicts
	return out


static func _available_sources(m: MetaState, db: ItemDatabase, id: StringName,
		listings: Dictionary, used_loose: Dictionary) -> Array:
	var out: Array = []
	var expiring: Array[int] = []
	var retained: Array[int] = []
	for slot: int in MarketWishes.loose_slots(m, db, id, used_loose):
		if Market.is_locked(m, slot):
			retained.append(slot)
		else:
			expiring.append(slot)
	## 同价先用确定会先到期的未锁散货；锁定散货不保证到期，固定摊优先于它。
	for slot: int in expiring:
		out.append({"kind": &"loose", "stall": Market.LOOSE, "slot": slot, "id": id})
	var fixed: Array = listings.get(id, []) as Array
	for raw: Variant in fixed:
		var stall_id: StringName = StringName(String(raw))
		out.append({"kind": &"fixed", "stall": stall_id, "slot": -1, "id": id})
	for slot: int in retained:
		out.append({"kind": &"loose", "stall": Market.LOOSE, "slot": slot, "id": id})
	return out


static func _record_location(locations: Array, source: Dictionary, id: StringName, market_seed: int) -> void:
	var kind: StringName = StringName(String(source.get("kind", "")))
	var stall_id: StringName = StringName(String(source.get("stall", "")))
	var slot: int = int(source.get("slot", -1))
	if kind == &"fixed":
		for raw: Variant in locations:
			var existing: Dictionary = raw as Dictionary
			if StringName(String(existing.get("kind", ""))) == &"fixed" \
					and StringName(String(existing.get("stall", ""))) == stall_id:
				existing["qty"] = int(existing.get("qty", 0)) + 1
				return
	locations.append({"kind": kind, "stall": stall_id, "slot": slot, "id": id, "qty": 1, "market_seed": market_seed})


static func _base_shape(def: ItemDef) -> Vector2i:
	if def == null or def.shape == null:
		return Vector2i.ONE
	var size: Vector2i = def.shape.size_rotated(0)
	return size if size.x > 0 and size.y > 0 else Vector2i.ONE

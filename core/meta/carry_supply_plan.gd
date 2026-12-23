## Q119：以最近一次实际出征的 last_carry 生成一次性本次补给清单。
## 只读核对实物、货源、待领、成熟作物与缺口；不购买、不占款、不锁货、不改长期心愿。
class_name CarrySupplyPlan
extends RefCounted

const REASON_NONE := ""
const REASON_RECORD := "record"
const REASON_MARKET := "market"
const REASON_EMPTY := "empty"
const REASON_NO_SUPPORTED := "no_supported"

const EXCLUDED_MALFORMED := "malformed"
const EXCLUDED_UNKNOWN := "unknown"
const EXCLUDED_SPECIAL := "special"
const EXCLUDED_CARRY := "carry"


## 最近一局已经完成回营且真实历史字段齐全；不含“无进行中存档/当前角色章节可解析”等 GameFlow 层条件。
static func record_valid(m: MetaState) -> bool:
	if m == null or m.last_character == &"":
		return false
	if m.history.is_empty() or not (m.history[0] is Dictionary):
		return false
	var row: Dictionary = m.history[0] as Dictionary
	var outcome: Variant = row.get("outcome", "")
	if not (outcome is String or outcome is StringName):
		return false
	if outcome != "extracted" and outcome != "defeated":
		return false
	if not (row.get("character") is String or row.get("character") is StringName) or not (row.get("chapter") is String or row.get("chapter") is StringName):
		return false
	if String(row.character).is_empty() or String(row.chapter).is_empty():
		return false
	if not row.has("scale") or not row.has("difficulty"):
		return false
	return true


## 出征页与集市共用同一套当前可用性检查。读档可能保留旧角色或旧章节。
static func current(flow: GameFlow) -> Dictionary:
	if flow == null or not record_valid(flow.meta) or flow.meta.last_carry.is_empty():
		return {}
	if flow.has_save() or flow.new_run_target() != null or not flow.facility_open(Market.ID):
		return {}
	var m := flow.meta
	var row: Dictionary = m.history[0]
	var chapter := flow.chapter_of(StringName(row.chapter))
	var ch := flow.character_of(m.last_character)
	if chapter == null or not chapter.allow_carry_in or not flow.available_chapters().has(chapter):
		return {}
	if ch == null or ch.id != StringName(row.character) or not flow.characters_for(chapter).has(ch):
		return {}
	return build(m, flow.market(), flow.items, true, ch)


static func build(m: MetaState, rules: MarketRules, db: ItemDatabase, record_ok: bool = true,
		ch: CharacterDef = null) -> Dictionary:
	var out: Dictionary = {
		"available": false, "reason": REASON_RECORD, "rows": [], "excluded": [],
		"show_entry": false, "has_gap": false, "target_total": 0, "need_total": 0,
		"manual_review": 0, "batch": {}, "scope_warning": false
	}
	if m == null or rules == null or db == null:
		return out
	if not record_ok:
		return out
	if Market.level(m) <= 0:
		out["reason"] = REASON_MARKET
		return out
	if m.last_carry == null or not (m.last_carry is Array):
		out["reason"] = REASON_RECORD
		return out
	var raw_entries: Array = m.last_carry as Array
	if raw_entries.is_empty():
		out["reason"] = REASON_EMPTY
		return out
	var excluded: Array = []
	var order: Array[StringName] = []
	var counts: Dictionary = {}
	for raw: Variant in raw_entries:
		if not (raw is Dictionary):
			excluded.append({"id": "", "qty": 1, "reason": EXCLUDED_MALFORMED})
			continue
		var entry: Dictionary = raw as Dictionary
		var id_v: Variant = entry.get("id", null)
		var origin_v: Variant = entry.get("origin", null)
		var rot_v: Variant = entry.get("rot", null)
		var bad_id: String = String(id_v) if id_v is String else ""
		if not (id_v is String) or bad_id.is_empty() or not (origin_v is Array) \
				or (origin_v as Array).size() != 2 or not _is_integer(rot_v):
			excluded.append({"id": bad_id, "qty": 1, "reason": EXCLUDED_MALFORMED})
			continue
		var origin: Array = origin_v as Array
		var rot: int = int(rot_v)
		if not _is_integer(origin[0]) or not _is_integer(origin[1]) or rot < 0 or rot > 3 \
				or absi(int(origin[0])) > 2147483647 or absi(int(origin[1])) > 2147483647:
			excluded.append({"id": bad_id, "qty": 1, "reason": EXCLUDED_MALFORMED})
			continue
		var id: StringName = StringName(bad_id)
		if not counts.has(id):
			order.append(id)
			counts[id] = 0
		counts[id] = int(counts.get(id, 0)) + 1
	var accepted: Array[Dictionary] = []
	var accepted_total: int = 0
	for id: StringName in order:
		var qty: int = int(counts.get(id, 0))
		var def: ItemDef = db.get_def(id)
		if def == null:
			excluded.append({"id": String(id), "qty": qty, "reason": EXCLUDED_UNKNOWN})
			continue
		if not _regular(def) or not Market._sellable(rules, def):
			excluded.append({"id": String(id), "qty": qty, "reason": EXCLUDED_SPECIAL})
			continue
		if ch != null and _carry_blocked(ch, def, qty):
			excluded.append({"id": String(id), "qty": qty, "reason": EXCLUDED_CARRY})
			continue
		accepted.append({"id": id, "def": def, "qty": qty})
		accepted_total += qty
	out["excluded"] = excluded
	if accepted.is_empty():
		out["reason"] = REASON_NO_SUPPORTED
		return out
	if ch != null and ch.carry_max_items >= 0 and accepted_total > ch.carry_max_items:
		out["scope_warning"] = true
	var harvested: Dictionary = WishHarvestPlan.build(m, db)
	var harvest_on: bool = bool(harvested.get("enabled", false))
	var harvest_counts: Dictionary = harvested.get("counts", {}) as Dictionary
	var harvest_sources: Dictionary = harvested.get("sources", {}) as Dictionary
	var blocked_ids: Dictionary = harvested.get("blocked", {}) as Dictionary
	var check_ids: Dictionary = harvested.get("check", {}) as Dictionary
	var plan_rows: Array = []
	for item: Dictionary in accepted:
		var id: StringName = item.get("id", &"") as StringName
		var def: ItemDef = item.get("def", null) as ItemDef
		var target: int = int(item.get("qty", 0))
		var held: Dictionary = MarketWishes.holdings(m, id)
		var need: int = maxi(0, target - int(held.get("stored", 0)) - int(held.get("returning", 0)))
		var plots: Array = harvest_sources.get(id, []) as Array
		var harvest_gain: int = int(harvest_counts.get(id, 0)) if harvest_on and not plots.is_empty() else 0
		var blocked: bool = harvest_on and not plots.is_empty() and blocked_ids.has(id)
		var checking: bool = harvest_on and not plots.is_empty() and check_ids.has(id)
		var post_need: int = maxi(0, need - harvest_gain)
		var row: Dictionary = {
			"id": id, "title": Names.of(def), "target": target, "held": held, "need": need,
			"post_need": post_need, "plots": plots, "harvest_gain": harvest_gain,
			"harvest_blocked": blocked, "harvest_check": checking,
			"manual": _manual_review(m, id),
			"long_term": int(m.market_wishes.get(String(id), 0))
		}
		plan_rows.append(row)
	# 空数组会改用长期心愿。待收好的实物先整理，不能占其他行的预算或仓位。
	var requests := plan_rows.filter(func(row: Dictionary) -> bool:
		return row.need > 0 and row.held.returning == 0)
	var batch_plan := WishBatchPlan.build(m, rules, db, requests) if not requests.is_empty() else {}
	var batch_by_id: Dictionary = {}
	for raw: Variant in batch_plan.get("rows", []) as Array:
		var batch_entry: Dictionary = raw as Dictionary
		batch_by_id[StringName(String(batch_entry.get("id", "")))] = batch_entry
	var target_total: int = 0
	var need_total: int = 0
	var manual_total: int = 0
	var uncertain_any: bool = false
	for raw: Variant in plan_rows:
		var row: Dictionary = raw as Dictionary
		var id: StringName = StringName(String(row.get("id", "")))
		var batch_entry: Dictionary = batch_by_id.get(id, {}) as Dictionary
		row["batch"] = batch_entry
		target_total += int(row.get("target", 0))
		var row_need: int = int(row.get("need", 0))
		need_total += row_need
		manual_total += int((row.get("manual", {}) as Dictionary).get("count", 0))
		var held: Dictionary = row.get("held", {}) as Dictionary
		if bool(held.get("uncertain", false)):
			uncertain_any = true
	var has_attention: bool = need_total > 0 or uncertain_any
	out["available"] = true
	out["reason"] = REASON_NONE
	out["rows"] = plan_rows
	out["batch"] = batch_plan
	out["target_total"] = target_total
	out["need_total"] = need_total
	out["manual_review"] = manual_total
	out["has_gap"] = has_attention
	out["show_entry"] = has_attention
	return out


static func _regular(def: ItemDef) -> bool:
	return def != null and MarketWishes.supports(def) and not def.is_bag and not def.is_token() \
		and not def.is_ticket() and not def.is_unique() and MetaState.keeps(def)


static func _carry_blocked(ch: CharacterDef, def: ItemDef, qty: int) -> bool:
	var defs: Array = []
	for _i: int in qty:
		defs.append(def)
	return ch.carry_problem(defs) != ""


static func _manual_review(m: MetaState, id: StringName) -> Dictionary:
	var out: Dictionary = {"count": 0, "locked": 0, "favorite": 0, "state": 0}
	var favorite: bool = m.is_favorite(id)
	var pools: Array = []
	pools.append(m.warehouse.items())
	if m.board != null:
		pools.append(m.board.items())
	pools.append(m.reward_pending)
	var seen: Dictionary = {}
	for pool_v: Variant in pools:
		for item_v: Variant in pool_v as Array:
			var item: ItemInstance = item_v as ItemInstance
			if item == null or item.def == null or item.def.id != id:
				continue
			if item.uid > 0 and not ItemInstance.is_preview_uid(item.uid):
				if seen.has(item.uid):
					continue
				seen[item.uid] = true
			var hit: bool = false
			if item.is_locked_by_player():
				out["locked"] = int(out.get("locked", 0)) + 1
				hit = true
			if favorite:
				out["favorite"] = int(out.get("favorite", 0)) + 1
				hit = true
			if not ItemStory.is_plain(item.state):
				out["state"] = int(out.get("state", 0)) + 1
				hit = true
			if hit:
				out["count"] = int(out.get("count", 0)) + 1
	return out


static func _is_integer(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		var f: float = float(value)
		return is_finite(f) and f == floor(f)
	return false

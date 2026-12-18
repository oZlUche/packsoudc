## MOD-148：读档时原位放不回的物品去向对账（候选，不改宿主、不改定价 / 存档格式 / 正式写盘）。
##
## 原规则（[method RunState.from_dict]）：棋盘按原位放回（先包后物），放不回的交 [method RunState.rehome]：
## 先在原容器找空位，再进地上（[ItemStash]，当前点的地），都不行按 [method ItemValue.of_instance] 折钱进钱包并记 [SaveReport]；
## 地上读回之后依次处理棋盘、待拾取、存档时开着的搜索收获。查不到定义的件 [method ItemInstance.from_dict] 返回 null 直接丢（只告警）；
## 地上满了时读回的地上件 insert 失败也被丢；没给报告时折钱照付但不记流水。
## 这里在外面加：
## - 副本预演 [method preview]：在存档字典的副本上按原顺序走一遍（原容器空位 → 地上 → 折钱），逐件给 UID、定义、从哪来、去哪、
##   价值；缺定义、同一 UID 出现两次（冲突）、地上读回就放不下、没有补偿流水 / 存档没有钱袋的，列成未决。附凭据（存档摘要 + 未决）。
## - 实收 [method restore]：凭据复核（同一份存档），有未决 = 拒绝（不静默结清、不覆盖原档），除非调用方明说接受；
##   通过后调原 from_dict 一次，逐件核去向、钱包增量 = 折钱合计、报告流水一行不多一行不少（否则 check）。
class_name Mod148Rehome
extends RefCounted

const WHY_BAD := "bad_request"
const WHY_STALE := "stale"
const WHY_PENDING := "pending"
const WHY_CHECK := "check"
const WHY_FAILED := "load_failed"

const TO_HOME := "home"
const TO_GROUND := "storage"
const TO_REFUND := "refund"


static func stamp_of(d: Dictionary) -> String:
	return str(hash(JSON.stringify(d)))


## 副本预演：不改 [param d]，不占 UID 号段
static func preview(d: Dictionary, items: ItemDatabase, has_report: bool = true) -> Dictionary:
	var keep := ItemInstance._next_uid
	var copy: Dictionary = d.duplicate(true)
	var rows: Array = []
	var pending: Array = []
	# 缺定义与冲突（同一 UID 在棋盘 / 地上 / 待拾取 / 搜索收获里出现两次）
	var seen := {}
	for src in _sources(copy):
		for raw in src[1]:
			if not (raw is Dictionary):
				continue
			var def_id := String((raw as Dictionary).get("def", ""))
			var uid := int((raw as Dictionary).get("uid", -1))
			if def_id == "":
				continue
			if items.get_def(StringName(def_id)) == null:
				pending.append({"why": "missing_def", "uid": uid, "def": def_id, "from": src[0]})
			if seen.has(uid):
				pending.append({"why": "conflict", "uid": uid, "def": def_id, "from": src[0], "also": seen[uid]})
			else:
				seen[uid] = src[0]
	if not copy.has("wallet"):
		pending.append({"why": "no_wallet"})
	# 原顺序：地上 → 棋盘放不回的 → 待拾取放不回的 → 搜索收获放不回的
	var stash_d: Dictionary = copy.get("storage", {}) if copy.get("storage", null) is Dictionary else {}
	var storage := ItemStash.from_dict(stash_d, items)
	var ground_raw := 0
	for raw in stash_d.get("items", []):
		if raw is Dictionary and items.get_def(StringName(String((raw as Dictionary).get("def", "")))) != null:
			ground_raw += 1
	if storage.item_count() < ground_raw:
		pending.append({"why": "ground_overflow", "lost": ground_raw - storage.item_count()})
	var refund := 0
	var grids := [["board", copy.get("board", {})]]
	if copy.get("pending_loot", null) is Dictionary:
		grids.append(["pending_loot", copy["pending_loot"]])
	var ev: Dictionary = copy.get("events", {}) if copy.get("events", null) is Dictionary else {}
	if ev.get("search_haul", null) is Dictionary:
		grids.append(["search_haul", ev["search_haul"]])
	for g in grids:
		var lost: Array = []
		var home := GridInventory.from_dict(g[1] if g[1] is Dictionary else {}, items, Vector2i.ZERO, lost)
		if String(g[0]) == "pending_loot":
			home.loose_cells = home.requires_bag
		for inst in lost:
			var it := inst as ItemInstance
			var row := {"uid": it.uid, "def": String(it.def.id), "from": String(g[0]), "value": ItemValue.of_instance(it)}
			if home.try_add(it):
				row["to"] = TO_HOME
			elif storage.insert(it):
				row["to"] = TO_GROUND
			else:
				row["to"] = TO_REFUND
				refund += int(row["value"])
			rows.append(row)
	if refund > 0 and not has_report:
		pending.append({"why": "no_report", "value": refund})
	ItemInstance._next_uid = keep
	var out := {"rows": rows, "pending": pending, "refund": refund, "stamp": stamp_of(d)}
	out["ticket"] = {"stamp": str(hash(JSON.stringify([out["stamp"], rows, pending, has_report])))}
	return out


static func _sources(d: Dictionary) -> Array:
	var out: Array = []
	for k in ["board", "storage", "pending_loot"]:
		var c: Variant = d.get(k, null)
		if c is Dictionary:
			out.append([k, (c as Dictionary).get("items", [])])
	var ev: Variant = d.get("events", null)
	if ev is Dictionary and (ev as Dictionary).get("search_haul", null) is Dictionary:
		out.append(["search_haul", ((ev as Dictionary)["search_haul"] as Dictionary).get("items", [])])
	return out


## 实收：同一份存档、没有未决（或调用方明说接受）才调原 from_dict 一次
static func restore(d: Dictionary, ticket: Dictionary, chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase = null,
		report: SaveReport = null, accept_pending := false) -> Dictionary:
	if not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var now := preview(d, items, report != null)
	if String((now["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "preview": now}
	if not (now["pending"] as Array).is_empty() and not accept_pending:
		return {"ok": false, "why": WHY_PENDING, "pending": (now["pending"] as Array).duplicate(true), "preview": now}
	var before := int((d.get("wallet", {}) as Dictionary).get("balance", 0)) if d.get("wallet", null) is Dictionary else 0
	var flows0 := report.refunded.size() if report != null else 0
	var moves0 := report.rehomed.size() if report != null else 0
	var run := RunState.from_dict(d, chapter, items, enemies, sets, report)
	if run == null:
		return {"ok": false, "why": WHY_FAILED, "preview": now}
	var bad: Array = []
	for r in now["rows"]:
		var uid := int(r["uid"])
		match String(r["to"]):
			TO_HOME:
				var c := _home_of(run, String(r["from"]))
				if c != null and not c.has_item(uid):
					bad.append("home %d" % uid)
			TO_GROUND:
				if not run.storage.has_item(uid) and String(r["from"]) != "search_haul":
					bad.append("ground %d" % uid)
			TO_REFUND:
				if run.holder_of(uid) != null:
					bad.append("refund %d still here" % uid)
	var gained := run.wallet.balance - before
	if gained != int(now["refund"]):
		bad.append("wallet %d/%d" % [gained, int(now["refund"])])
	if report != null:
		var refunds := 0
		for r in now["rows"]:
			if String(r["to"]) == TO_REFUND:
				refunds += 1
		if report.refunded.size() - flows0 != refunds:
			bad.append("flows %d/%d" % [report.refunded.size() - flows0, refunds])
		if report.rehomed.size() - moves0 != (now["rows"] as Array).size() - refunds:
			bad.append("moves")
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "run": run, "rows": (now["rows"] as Array).duplicate(true),
		"refund": int(now["refund"]), "pending": (now["pending"] as Array).duplicate(true), "stamp": String(now["stamp"])}
	if not bad.is_empty():
		res["check"] = bad
	return res


static func _home_of(run: RunState, from: String) -> ItemContainer:
	match from:
		"board":
			return run.board
		"pending_loot":
			return run.pending_loot
	return null     # 搜索收获读档后转成待拾取，只核没丢

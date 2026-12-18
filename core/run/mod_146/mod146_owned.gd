## MOD-146：实物首次取得与临时占位分开登记（候选，不改宿主、不改交易 / 信仰 / 保险）。
##
## 原规则（[RunState]）：[method RunState.record_source] 只记一次最初来源（按 UID，之后不覆盖）；
## [method RunState._trade_committed] 只在成交时把买到的记「shop」、卖出的补记「found」并记一笔交易；
## [method RunState.reconcile_owned] 把棋盘 / 地上 / 保险箱里没对过账、也不归商人的实例各对一次账
## （记来源、记 owned_uids、这种定义头一回见到记 acquired_ids，给信仰发一次 item_acquired），返回新对上的件数；
## 商人货拖上你的棋盘但没成交时 [method RunState._merchant_owns] 为真，对账跳过。
## 这里在外面加：
## - 只读差异 [method diff]：现在手上每件的 UID、定义、位置与状态（已对账 / 待对账 / 商人的临时占位），
##   待对账的预计来源（已有最初来源照旧，否则 found）与「首次见到这种定义」；已对账但不在手上的（卖掉 / 用掉）单列；
##   成交记录只读（买到 / 卖出的 UID），不重做交易。附凭据。
## - 一次登记 [method register]：凭据复核（同一份待对账清单），变了 = stale；通过后调原 reconcile_owned 一次，
##   核新对上的件数、UID、来源、定义首见与预览一致（否则 check）。
class_name Mod146Owned
extends RefCounted

const WHY_NO_RUN := "no_run"
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"

const ST_OWNED := "owned"
const ST_NEW := "new"
const ST_MERCHANT := "merchant"


static func _where(run: RunState, uid: int) -> String:
	if run.board != null and run.board.has_item(uid):
		return "board"
	if run.storage != null and run.storage.has_item(uid):
		return "ground"
	return "safe"


static func diff(run: RunState) -> Dictionary:
	if run == null or run.board == null:
		return {"why": WHY_NO_RUN, "ticket": {}}
	var rows: Array = []
	var fresh: Array = []
	var held: Array = []
	var seen_defs := run.acquired_ids.duplicate()
	var here := {}
	for v in run._owned_now():
		var inst := v as ItemInstance
		if inst == null or inst.def == null:
			continue
		here[inst.uid] = true
		var key := str(inst.uid)
		var known: Dictionary = run.item_sources.get(key, {}) if run.item_sources.get(key, null) is Dictionary else {}
		var row := {"uid": inst.uid, "def": String(inst.def.id), "where": _where(run, inst.uid),
			"source": String(known.get("source", "")), "bag": run.board.bag_of(inst.uid) if run.board.has_item(inst.uid) else -1}
		if run._merchant_owns(inst.uid):     # 归属先看商人：卖出后拖回、还没成交的也是他的（哪怕这个 UID 早已对过账）
			row["status"] = ST_MERCHANT
			row["registered"] = run.owned_uids.has(inst.uid)
			held.append(inst.uid)
		elif run.owned_uids.has(inst.uid):
			row["status"] = ST_OWNED
		else:
			row["status"] = ST_NEW
			if String(row["source"]) == "":
				row["source"] = "found"
			row["first_def"] = not seen_defs.has(String(inst.def.id))
			seen_defs[String(inst.def.id)] = true
			fresh.append({"uid": inst.uid, "def": row["def"], "source": row["source"], "first_def": row["first_def"]})
		rows.append(row)
	var gone: Array = []
	for k in run.owned_uids:
		if not here.has(int(k)):
			gone.append(int(k))
	gone.sort()
	var bought: Array = []
	var sold: Array = []
	for deal in run.trades:
		if deal is Dictionary:
			bought.append_array((deal as Dictionary).get("bought", []))
			sold.append_array((deal as Dictionary).get("sold", []))
	var out := {"why": "", "rows": rows, "fresh": fresh, "merchant": held, "gone": gone,
		"trades": {"count": run.trades.size(), "bought": bought, "sold": sold},
		"owned_count": run.owned_uids.size(), "defs_seen": run.acquired_ids.size()}
	out["ticket"] = {"stamp": str(hash(JSON.stringify([fresh, held, run.owned_uids.size(), run.acquired_ids.size(), run.run_id])))}
	return out


## 一次登记：同一份待对账清单才走原 reconcile_owned 一次
static func register(run: RunState, ticket: Dictionary) -> Dictionary:
	if run == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var now := diff(run)
	if String((now["ticket"] as Dictionary).get("stamp", "")) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "diff": now}
	var expect: Array = now["fresh"]
	var n := run.reconcile_owned()
	var bad: Array = []
	if n != expect.size():
		bad.append("count %d/%d" % [n, expect.size()])
	for r in expect:
		var uid := int(r["uid"])
		if not run.owned_uids.has(uid):
			bad.append("owned %d" % uid)
		var got: Dictionary = run.item_sources.get(str(uid), {}) if run.item_sources.get(str(uid), null) is Dictionary else {}
		if String(got.get("source", "")) != String(r["source"]):
			bad.append("source %d" % uid)
		if not run.acquired_ids.has(String(r["def"])):
			bad.append("def %s" % String(r["def"]))
	for row in now["rows"]:
		if String(row["status"]) == ST_MERCHANT and not bool(row["registered"]) and run.owned_uids.has(int(row["uid"])):
			bad.append("merchant %d" % int(row["uid"]))
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "fresh": expect.duplicate(true), "count": n}
	if not bad.is_empty():
		res["check"] = bad
	return res

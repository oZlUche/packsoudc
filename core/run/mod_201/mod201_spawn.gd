## MOD-201 选出生点与撤离点重标：在原 [method RunState.pick_spawn]（[method MapGraph.demote_entries] 降级没挑的入口、两头出生的图
## 在 [method RunState._remark_extracts] 里清旧标记、重标付费与「倒计时过半关闭」、再按难度 [method RunState._trim_extracts]）之上，
## 给只读预演（[method look]：地图副本上跑同一串原步骤，逐点给类型、费用、关闭时点前后）与按地图版本一次提交（[method commit]：
## 复核版本后调原 pick_spawn 一次，落完与预演逐点对账，钱与步数不动）。难度（no_paid_extract）与章节例外（profile）原样取，
## 不做 MOD-93 路线搜索、不做 MOD-118 到点收费。本卡不另设开关。
## 账本 book = {v, done: {请求号: 回执}, maps: {局@地图版本: 请求号}}
class_name Mod201Spawn
extends RefCounted

const PREFIX := "mod201:"
const X_NO_RID := "no_request"
const X_PHASE := "not_picking"       # 不在挑出生点阶段（已开局）
const X_NOT_ENTRY := "not_entry"     # 不是入口：不改图
const X_STALE := "stale"             # 地图版本变了（换图 / 重启 / 别处改过）：重预演
const X_DONE := "done"               # 同号重发：原回执
const X_MISMATCH := "mismatch"       # 同号异单
const X_TAKEN := "taken"             # 这一版地图已由别的号提交过
const X_CHECK := "check"             # 落完与预演对不上

const BLOCKED := [
	{"at": "RunState.pick_spawn", "need": "returns only a bool; the remark of fees and the closing extract is read back by MOD-201 from the map"},
	{"at": "map screen spawn pick", "need": "calls run.pick_spawn directly; MOD-201 asks Mod201Spawn.look for the preview and commit for the pick"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}, "maps": {}}


## 地图版本：局号 + map.version + 整张图
static func map_stamp(run: RunState) -> String:
	return "%s@%d@%s" % [run.run_id, run.map.version, hash(JSON.stringify(run.map.to_dict()))]


## 逐点：{id, type, fee, closes_at}（按 id 排）
static func rows(map: MapGraph) -> Array:
	var ids: Array = map.node_ids()
	ids.sort()
	var out: Array = []
	for nid in ids:
		var n := map.get_node(nid)
		out.append({"id": int(nid), "type": String(n.type), "fee": PaidExtracts.fee_of(n), "closes_at": int(n.content.get("closes_at", -1))})
	return out


static func _diff(before: Array, after: Array) -> Array:
	var out: Array = []
	for i in before.size():
		if JSON.stringify(before[i]) != JSON.stringify(after[i]):
			out.append({"id": int(before[i]["id"]), "from": before[i], "to": after[i]})
	return out


## 钱与步数（提交前后要一样）
static func _ledger(run: RunState) -> Dictionary:
	var cd := CountdownModule.of(run)
	return {"funds": run.wallet.balance, "clock": run.travel.clock.total if run.travel != null and run.travel.clock != null else -1,
		"closing": cd.closing_extract_id() if cd != null else -1, "limit": cd.limit() if cd != null else -1}


static func _why_not(run: RunState, id: int) -> String:
	if run == null or run.map == null or run.phase != RunState.Phase.PICK_SPAWN:
		return X_PHASE
	if not run.map.entry_ids.has(id):
		return X_NOT_ENTRY
	return ""


## 只读预演：地图副本上跑原 demote_entries（+ 两头出生的图 _remark_extracts）。原局的图、钱、步数都不动
static func look(run: RunState, id: int) -> Dictionary:
	var why := _why_not(run, id)
	if why != "":
		return {"ok": false, "why": PREFIX + why}
	var real := run.map
	var before := rows(real)
	var copy := MapGraph.from_dict(real.to_dict())
	run.map = copy     # 原 _remark_extracts / _trim_extracts 只认 run.map：借副本跑完立刻换回
	copy.demote_entries(id)
	var two := bool(copy.layout_meta.get("two_sided", false))
	if two:
		run._remark_extracts()
	run.map = real
	var after := rows(copy)
	var ticket := {"entry": id, "stamp": map_stamp(run), "after": after, "entries": [id], "routes": copy.routes.size(),
		"erosion_reversed": bool(copy.layout_meta.get("erosion_reversed", false))}
	return {"ok": true, "why": "", "two_sided": two, "before": before, "after": after, "changes": _diff(before, after),
		"no_paid": run.difficulty != null and run.difficulty.no_paid_extract, "profile": String(run.chapter.profile) if run.chapter != null else "",
		"ticket": ticket}


## 提交：同号重发 = 原回执；这一版地图别的号提交过 = taken；版本变了 = stale；不是入口 / 不在挑点阶段 = 不改图。
## 复核后调原 pick_spawn 一次；落完逐点等于预演、入口只剩这一个、钱与步数不动，否则 check
static func commit(run: RunState, book: Dictionary, ticket: Dictionary, rid: String) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var done: Dictionary = book["done"]
	if done.has(rid):
		var old: Dictionary = done[rid]
		if int(old["entry"]) != int(ticket.get("entry", -1)) or String(old["stamp"]) != String(ticket.get("stamp", "")):
			return {"why": PREFIX + X_MISMATCH}
		return {"why": PREFIX + (X_DONE if String(old["state"]) == "done" else X_CHECK), "receipt": old.duplicate(true)}
	var stamp := String(ticket.get("stamp", ""))
	if (book["maps"] as Dictionary).has(stamp):
		return {"why": PREFIX + X_TAKEN, "by": String(book["maps"][stamp])}
	var id := int(ticket.get("entry", -1))
	var why := _why_not(run, id)
	if why != "":
		return {"why": PREFIX + why}
	if map_stamp(run) != stamp:
		return {"why": PREFIX + X_STALE}
	var led := _ledger(run)
	if not run.pick_spawn(id):     # 原入口一次
		return {"why": PREFIX + X_PHASE}
	var after := rows(run.map)
	var bad := ""
	if JSON.stringify(after) != JSON.stringify(ticket["after"]):
		bad = "nodes"
	elif run.map.entry_ids != ([id] as Array[int]) or run.map.routes.size() != int(ticket["routes"]):
		bad = "entries"
	elif bool(run.map.layout_meta.get("erosion_reversed", false)) != bool(ticket["erosion_reversed"]):
		bad = "erosion"
	else:
		var now := _ledger(run)
		if int(now["funds"]) != int(led["funds"]) or int(now["clock"]) != int(led["clock"]):
			bad = "ledger"
	var rec := {"state": "done" if bad == "" else "check", "entry": id, "stamp": stamp, "map_after": map_stamp(run), "after": after,
		"funds": int(led["funds"]), "clock": int(led["clock"]), "closing": int(_ledger(run)["closing"])}
	if bad != "":
		rec["why"] = bad
	done[rid] = rec
	book["maps"][stamp] = rid
	return {"why": "" if bad == "" else PREFIX + X_CHECK + ":" + bad, "receipt": rec.duplicate(true)}

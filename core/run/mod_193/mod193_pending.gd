## MOD-193 奖励暂存与腾位后入库：读 MetaState.reward_pending（已发、已编 uid 的实物与券）给出待存清单；入库只调原
## [method MetaState.store_pending] 一次（原顺序：先 pocket 收券，再 warehouse.rescue 按页序找空位、不够临时加页），不另放、不重发。
## [method look] 在 MetaState 副本上跑原入库，给出预期（进仓 / 收券 / 仍待存 / 加了几页）；[method store] 落真档后与预期逐项对账：
## 待存与已入互斥、券只入账一次、无丢件、没新编 uid（不重新授予、不新建来源凭据）。存档失败记 unsaved，同号重试只补存、不再入库。
## 教程领取（TutorialRewards）与修复单不碰；提醒（Mod193Config）关着照样入库。
class_name Mod193Pending
extends RefCounted

const PREFIX := "mod193:"
const X_NONE := "nothing"            # 没有待存
const X_NO_RID := "no_request"
const X_DONE := "done"               # 同号重发：原回执
const X_UNSAVED := "unsaved"         # 入了库但存档没写成：同号重试只补存
const X_CHECK := "check"             # 落完与预期对不上 / 读回既非入库前也非入库后
const X_CHANGED := "changed"         # unsaved 之后档又变了：不补存这一份，交开发工具看

const BLOCKED := [
	{"at": "GameFlow.show_meta / _migrate_tutorial_ledger", "need": "call meta.store_pending() then save_meta() directly; the save result is ignored on the first and the store result is not returned on the second"},
	{"at": "MetaState.store_pending", "need": "returns only a count; which uid went where (ticket / page) is read back by MOD-193 from the containers"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "jobs": {}}


static func _copy(flow: GameFlow) -> MetaState:
	return MetaState.from_dict(flow.meta.to_dict(), flow.items, flow.meta.rules, flow.tech_defs)


## 待存清单：按原顺序每件 {i, uid, def, ticket, n}
static func rows(meta: MetaState) -> Array:
	var out: Array = []
	for i in meta.reward_pending.size():
		var inst: ItemInstance = meta.reward_pending[i]
		out.append({"i": i, "uid": inst.uid, "def": String(inst.def.id) if inst.def != null else "", "ticket": inst.def != null and inst.def.is_ticket(), "n": inst.stack_count()})
	return out


## 档版本：待存清单、仓库、券夹、下一个 uid
static func stamp(meta: MetaState) -> String:
	var d := meta.to_dict()
	return "%s:%s:%s" % [hash(JSON.stringify(rows(meta))), hash(JSON.stringify(meta.warehouse.to_dict())), hash(JSON.stringify([meta.tickets, d.get("next_uid", 0)]))]


static func _tickets(meta: MetaState) -> Dictionary:
	var out := {}
	for k in meta.tickets:
		out[String(k)] = int(meta.tickets[k])
	return out


## 入库结果（对 before 清单）：stored = 进了仓库的 {uid, def, page}；pocketed = 收进券夹的 {def, n}；left = 仍待存 {uid, def}
static func _outcome(meta: MetaState, before: Array, tickets_before: Dictionary, pages_before: int) -> Dictionary:
	var stored: Array = []
	var pocketed: Array = []
	var left: Array = []
	var now := rows(meta)
	var left_keys := {}
	for r in now:
		left_keys["%d:%s" % [int(r["uid"]), String(r["def"])]] = int(left_keys.get("%d:%s" % [int(r["uid"]), String(r["def"])], 0)) + 1
	for r in before:
		var k := "%d:%s" % [int(r["uid"]), String(r["def"])]
		if int(left_keys.get(k, 0)) > 0:
			left_keys[k] = int(left_keys[k]) - 1
			left.append({"uid": int(r["uid"]), "def": String(r["def"])})
		elif bool(r["ticket"]):
			pocketed.append({"def": String(r["def"]), "n": int(r["n"])})
		else:
			stored.append({"uid": int(r["uid"]), "def": String(r["def"]), "page": meta.warehouse.page_of(int(r["uid"]))})
	var delta := {}
	var t := _tickets(meta)
	for k in t:
		var dn := int(t[k]) - int(tickets_before.get(k, 0))
		if dn != 0:
			delta[k] = dn
	for k in tickets_before:
		if not t.has(k):
			delta[k] = -int(tickets_before[k])
	return {"stored": stored, "pocketed": pocketed, "left": left, "tickets": delta, "pages_added": meta.warehouse.page_count() - pages_before,
		"next_uid": int(meta.to_dict().get("next_uid", 0))}


## 只读预期：副本上跑原入库一次
static func look(flow: GameFlow) -> Dictionary:
	var meta := flow.meta
	var before := rows(meta)
	if before.is_empty():
		return {"ok": false, "why": PREFIX + X_NONE, "rows": before, "stamp": stamp(meta)}
	var copy := _copy(flow)
	var tb := _tickets(copy)
	var pb := copy.warehouse.page_count()
	var n := copy.store_pending()
	var out := _outcome(copy, before, tb, pb)
	out["ok"] = true
	out["why"] = ""
	out["rows"] = before
	out["count"] = n
	out["stamp"] = stamp(meta)
	return out


## 落完对账：互斥、券一次、无丢件、没新编 uid、与预期一样。返回 "" 或对不上的那一条
static func verify(meta: MetaState, before: Array, next_before: int, got: Dictionary, plan: Dictionary) -> String:
	var still := {}
	for inst in meta.reward_pending:
		still[(inst as ItemInstance).uid] = int(still.get((inst as ItemInstance).uid, 0)) + 1
	for s in got["stored"]:
		var uid := int(s["uid"])
		if not meta.warehouse.has_item(uid):
			return "lost:%d" % uid
		if still.has(uid):
			return "both:%d" % uid
	for l in got["left"]:
		if meta.warehouse.has_item(int(l["uid"])) and int(l["uid"]) != 0:
			return "both:%d" % int(l["uid"])
	var want := {}
	for p in got["pocketed"]:
		want[String(p["def"])] = int(want.get(String(p["def"]), 0)) + int(p["n"])
	if _sorted(want) != _sorted(got["tickets"]):
		return "tickets"
	if int(got["next_uid"]) != next_before:
		return "new_uid"
	if got["stored"].size() + got["pocketed"].size() + got["left"].size() != before.size():
		return "count"
	for k in ["stored", "pocketed", "left", "tickets", "pages_added"]:
		if JSON.stringify(got[k]) != JSON.stringify(plan.get(k)):
			return "plan:" + k
	return ""


static func _sorted(d: Dictionary) -> String:
	var ks := d.keys()
	ks.sort()
	return JSON.stringify(ks.map(func(k: Variant) -> Array: return [k, d[k]]))


## 进基地（或读档迁移）时入库。opts：{save: () -> bool（缺省 flow.save_meta）, break_check: 测试注入}
## 返回 {why, receipt, notice}；why "" = 这次入了库并存了档
static func store(flow: GameFlow, cfg: Mod193Config, book: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var meta := flow.meta
	var jobs: Dictionary = book["jobs"]
	var save: Callable = opts.get("save", Callable(flow, "save_meta"))
	if jobs.has(rid):
		var old: Dictionary = jobs[rid]
		match String(old["state"]):
			"done":
				return {"why": PREFIX + X_DONE, "receipt": old.duplicate(true)}
			"unsaved":
				var now := stamp(meta)
				if now == String(old["after"]):
					if bool(save.call()):
						old["state"] = "done"
						old["saved_late"] = true
						return {"why": "", "receipt": old.duplicate(true), "notice": old.get("notice", {})}
					return {"why": PREFIX + X_UNSAVED, "receipt": old.duplicate(true)}
				if now == String(old["before"]):     # 读回的是入库前那份（存档没写成）：照常再入一次
					jobs.erase(rid)
				else:
					old["state"] = "check"
					old["why"] = X_CHANGED
					return {"why": PREFIX + X_CHECK, "receipt": old.duplicate(true)}
			_:
				return {"why": PREFIX + X_CHECK, "receipt": old.duplicate(true)}
	var plan := look(flow)
	if not bool(plan["ok"]):
		return {"why": String(plan["why"]), "plan": plan}
	var before: Array = plan["rows"]
	var tb := _tickets(meta)
	var pb := meta.warehouse.page_count()
	var nb := int(meta.to_dict().get("next_uid", 0))
	var job := {"state": "pending", "before": stamp(meta), "rows": before.duplicate(true)}
	jobs[rid] = job
	var n := meta.store_pending()     # 原入库一次
	var got := _outcome(meta, before, tb, pb)
	got["count"] = n
	var bad := verify(meta, before, nb, got, plan)
	if bad == "" and opts.has("break_check"):
		bad = String(opts["break_check"])
	for k in ["stored", "pocketed", "left", "tickets", "pages_added", "count"]:
		job[k] = got[k]
	job["after"] = stamp(meta)
	if bad != "":
		job["state"] = "check"
		job["why"] = bad
		return {"why": PREFIX + X_CHECK + ":" + bad, "receipt": job.duplicate(true)}
	var nw := cfg.notice_why()
	job["notice"] = {"stored": got["stored"].size(), "pocketed": got["pocketed"].size(), "left": got["left"].size()} if nw == "" else {}
	job["notice_off"] = nw
	if not bool(save.call()):
		job["state"] = "unsaved"
		return {"why": PREFIX + X_UNSAVED, "receipt": job.duplicate(true), "notice": job["notice"]}
	job["state"] = "done"
	return {"why": "", "receipt": job.duplicate(true), "notice": job["notice"]}

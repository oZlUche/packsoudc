## MOD-124：声望赠礼抽取与到账核对。包住 Commissions.gifts_due / claim_gift：
## 预览只列原规则的范围（份数、可能给的、各档几率），不预抽；领取时用「存档 + 阵营 + 第几份」定下的随机种子，
## 先在读档副本上跑原 claim_gift，再对真实存档跑同一入口，金钱、件数、仓库与待入库去向逐项一致才写盘。
## 同一份重领还是同一个种子，靠重领换不出别的东西；写入结果不明先挂待核，读回核实后再放行。
## 不改声望、资格、委托进度与奖励表。
class_name Mod124Gift
extends RefCounted

const X_OK := ""
const X_BAD := "bad"
const X_NO_FACTION := "no_faction"
const X_NONE_DUE := "none_due"           # 没有可领的（没赠礼、声望不够、领完了）
const X_PENDING := "pending"             # 这一方有一份写入结果不明，先待核
const X_STALE := "stale"
const X_SAVE := "save"
const X_REPLAY := "replay"
const X_REQ_CLASH := "req_clash"
const X_MISMATCH := "mismatch"
const X_WRITE := "write"
const X_UNKNOWN := "unknown"             # 写入结果不明：已挂待核

## 读回核对结果
const R_NONE := "none"
const R_WRITTEN := "written"             # 读回已领：补回执
const R_UNWRITTEN := "unwritten"         # 读回没领：撤掉待核，同一份可再领（同一个种子）

var flow: GameFlow = null
var save := ""
var book: Dictionary = {}
## 写盘：返回 true 成功、false 明确失败、null 不明。空 = flow.save_meta
var writer: Callable = Callable()
## 测试 / 工具用的阵营（id → FactionDef）；没有就查 Commissions.faction
var factions: Dictionary = {}


static func fresh_book() -> Dictionary:
	return {"reqs": {}, "pending": {}}


func _init(p_flow: GameFlow, p_save: String, p_book: Dictionary = {}) -> void:
	flow = p_flow
	save = p_save
	book = p_book.duplicate(true) if p_book.has("reqs") and p_book.has("pending") else fresh_book()


func faction_of(id: StringName) -> FactionDef:
	return factions[String(id)] as FactionDef if factions.has(String(id)) else Commissions.faction(id)


static func seed_of(p_save: String, fid: String, n: int) -> int:
	return ("mod124|%s|%s|%d" % [p_save, fid, n]).sha256_text().left(15).hex_to_int()


static func _claimed(meta: MetaState, fid: String) -> int:
	return int(meta.commissions.gifts_claimed.get(fid, 0))


## 只读：份数与范围，不抽
func view(id: StringName) -> Dictionary:
	var f := faction_of(id)
	if flow == null or f == null:
		return {"why": X_NO_FACTION}
	var rep := flow.meta.commissions.rep_of(f.id)
	var pool: Array = []
	for g in Commissions.gift_contents(f):
		var row := {"gift": (g as Dictionary).duplicate(true)}
		if Commissions.is_tag_gift(g):
			row["odds"] = Array(Commissions.gift_odds(g, rep, flow.items))
			row["kinds"] = [Commissions.gift_kinds(g).x, Commissions.gift_kinds(g).y]
			row["count"] = [Commissions.gift_count(g).x, Commissions.gift_count(g).y]
		pool.append(row)
	return {"why": X_OK, "every": Commissions.gift_every(f), "rep": rep, "claimed": _claimed(flow.meta, String(f.id)),
		"due": Commissions.gifts_due(flow.meta, f), "to_next": Commissions.rep_to_next_gift(flow.meta, f), "pool": pool}


## 预览一份：{why, save, faction, n, seed, stamp, view}
func quote(id: StringName) -> Dictionary:
	var out := {"why": X_BAD, "save": save, "faction": String(id), "n": 0, "seed": 0, "stamp": "", "view": {}}
	var v := view(id)
	out["view"] = v
	if String(v["why"]) != X_OK:
		out["why"] = String(v["why"])
		return out
	if (book["pending"] as Dictionary).has(String(id)):
		out["why"] = X_PENDING
		return out
	if int(v["due"]) <= 0:
		out["why"] = X_NONE_DUE
		return out
	out["n"] = int(v["claimed"]) + 1
	out["seed"] = seed_of(save, String(id), int(out["n"]))
	out["stamp"] = JSON.stringify([save, String(id), out["n"], v["rep"], v["due"], JSON.stringify(Commissions.gift_contents(faction_of(id)))]).sha256_text()
	out["why"] = X_OK
	return out


static func _goods(meta: MetaState) -> Dictionary:
	var wh := {}
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		wh[str(it.uid)] = String(it.def.id)
	var pend: Array = []
	for inst in meta.reward_pending:
		pend.append(String((inst as ItemInstance).def.id))
	return {"wh": wh, "pending": pend, "funds": meta.funds, "pages": meta.warehouse.page_count()}


## 跑一次原 claim_gift，记下去向
func _run(meta: MetaState, f: FactionDef, sd: int) -> Dictionary:
	var g0 := _goods(meta)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var r := Commissions.claim_gift(meta, f, flow.items, rng)
	var g1 := _goods(meta)
	var stored := {}
	for u in g1["wh"]:
		if not (g0["wh"] as Dictionary).has(u):
			stored[u] = g1["wh"][u]
	var pend: Array = (g1["pending"] as Array).slice((g0["pending"] as Array).size())
	return {"ok": bool(r["ok"]), "funds": int(r["funds"]), "got": JSON.parse_string(JSON.stringify(r["got"])), "items": int(r["items"]),
		"stored": stored, "pending": pend, "pages": [int(g0["pages"]), int(g1["pages"])], "claimed": _claimed(meta, String(f.id))}


func _copy() -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(flow.meta.to_dict())), flow.items, flow.meta.rules, flow.tech_defs)


## 领一份：{ok, why, receipt}
func claim(ticket: Dictionary, req: String) -> Dictionary:
	if flow == null or req == "":
		return {"ok": false, "why": X_BAD, "receipt": {}}
	if String(ticket.get("why", X_BAD)) != X_OK:     # 预览就没过：原因照报
		return {"ok": false, "why": String(ticket.get("why", X_BAD)), "receipt": {}}
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old["save"]) == save and String(old["faction"]) == String(ticket.get("faction", "")) and int(old["n"]) == int(ticket.get("n", 0)):
			return {"ok": true, "why": X_REPLAY, "receipt": old.duplicate(true)}
		return {"ok": false, "why": X_REQ_CLASH, "receipt": {}}
	if String(ticket.get("save", "")) != save:
		return {"ok": false, "why": X_SAVE, "receipt": {}}
	var id := StringName(String(ticket.get("faction", "")))
	var now := quote(id)
	if String(now["why"]) != X_OK:
		return {"ok": false, "why": String(now["why"]), "receipt": {}}
	if String(now["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": X_STALE, "receipt": {}}
	var f := faction_of(id)
	var sd := int(now["seed"])
	var sim := _run(_copy(), f, sd)
	var before := flow.meta.to_dict()
	var real := _run(flow.meta, f, sd)
	if JSON.stringify(real) != JSON.stringify(sim):
		_restore(before)
		return {"ok": false, "why": X_MISMATCH, "receipt": {"want": sim, "have": real}}
	var receipt := {"req": req, "save": save, "faction": String(id), "n": int(now["n"]), "seed": sd, "funds": real["funds"], "got": real["got"],
		"stored": real["stored"], "pending": real["pending"], "pages": real["pages"], "claimed": real["claimed"]}
	var w: Callable = writer if writer.is_valid() else flow.save_meta
	var res: Variant = w.call()
	if res == null:
		var b0 := book.duplicate(true)
		(b0["pending"] as Dictionary)[String(id)] = receipt
		book = b0
		return {"ok": false, "why": X_UNKNOWN, "receipt": receipt}
	if not bool(res):
		_restore(before)
		return {"ok": false, "why": X_WRITE, "receipt": {}}
	var b := book.duplicate(true)
	(b["reqs"] as Dictionary)[req] = receipt
	book = b
	return {"ok": true, "why": X_OK, "receipt": receipt}


## 写入结果不明的那一份：拿读回来的存档核对（读回已领到第 n 份 = 写进去了）
func recover(id: StringName, disk: MetaState) -> Dictionary:
	var pend: Dictionary = book["pending"]
	if not pend.has(String(id)):
		return {"state": R_NONE, "receipt": {}}
	var rc: Dictionary = pend[String(id)]
	var b := book.duplicate(true)
	(b["pending"] as Dictionary).erase(String(id))
	if disk != null and _claimed(disk, String(id)) >= int(rc["n"]):
		(b["reqs"] as Dictionary)[String(rc["req"])] = rc
		book = b
		if flow != null:
			flow.meta = disk
		return {"state": R_WRITTEN, "receipt": rc}
	book = b
	if flow != null and disk != null:
		flow.meta = disk
	return {"state": R_UNWRITTEN, "receipt": rc}


func _restore(before: Dictionary) -> void:
	flow.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(before)), flow.items, flow.meta.rules, flow.tech_defs)

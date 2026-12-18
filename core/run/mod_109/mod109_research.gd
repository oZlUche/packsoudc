## MOD-109：科技研究的投料与升级凭据。站在 [Mod05CampHost] 外面，围绕原 submit_tech / upgrade_tech：
## look 只读列出本级所缺材料与仓库里可交的实例；投料、升级各出一张凭据（科技、当前级、已交进度、那一件的 UID 与种类、
## 本级要的钱与见识），确认前重核研究开关、级别、已交进度、库存，过了才调一次原入口，再核对结果（只少那一件、只加一件进度；
## 只升一级、只扣本级的钱）。拒绝不动存档；同一请求号成交后重发只回原结果，写盘失败时重发只重试写盘。
## 关研究只拒绝投料与升级，不清已交进度、不动等级；已学效果推导（derive_effects）本卡不碰。
class_name Mod109Research
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const PREFIX := "mod109:"
const X_TECH := PREFIX + "tech"        # 没有这项科技
const X_MAX := PREFIX + "max"          # 已满级
const X_LEVEL := PREFIX + "level"      # 凭据的级别不是现在的级别（旧级别请求，不跨级）
const X_GONE := PREFIX + "gone"        # 凭据上的那件不在仓库了（含同一件已交过）
const X_NEED := PREFIX + "need"        # 这件不是本级还差的材料
const X_STALE := PREFIX + "stale"      # 已交进度、那件的种类或本级价码与凭据不同
const X_READY := PREFIX + "ready"      # 升级条件没齐（前置、材料、钱、见识）
const X_REQ := PREFIX + "req"          # 同一请求号配了另一张凭据
const X_DIFF := PREFIX + "diff"        # 原入口的结果和应有的对不上（不该出现；出现就照实回报）

var host: Mod05CampHost = null
var receipts: Dictionary = {}     # 请求号 → {"ticket", "res"}


func _init(p_host: Mod05CampHost) -> void:
	host = p_host


func _flow_ok() -> bool:
	return host != null and host.flow != null and host.flow.meta != null


func _def(id: StringName) -> TechDef:
	return host.flow.tech_of(id)


## 只读：本级所缺材料、已交、可交实例（种类 → 升序 UID）、价码与能不能升。不问研究开关（看照旧），只标 research
func look(id: StringName) -> Dictionary:
	if not _flow_ok():
		return {"ok": false, "why": H.PREFIX + H.WHY_NO_SERVICE}
	var def := _def(id)
	if def == null:
		return {"ok": false, "why": X_TECH}
	var meta := host.flow.meta
	var lv := TechService.level(meta, id)
	var tier := TechService.next_tier(meta, def)
	var out := {"ok": true, "why": "", "tech": String(id), "level": lv, "research": K.on(host.snap, K.TECH_RESEARCH),
		"max": tier == null, "needed": {}, "deposited": {}, "can_use": {}, "funds": 0, "insight": 0, "ready": false}
	if tier == null:
		return out
	var need := TechService.needed(meta, def)
	out["needed"] = need
	out["deposited"] = (meta.tech_deposits.get(String(id), {}) as Dictionary).duplicate()
	var can := {}
	for key in need:
		if int(need[key]) <= 0:
			continue
		var uids: Array = []
		for raw in meta.warehouse.items():
			var inst := raw as ItemInstance
			if String(inst.def.id) == String(key):
				uids.append(inst.uid)
		uids.sort()
		can[String(key)] = uids
	out["can_use"] = can
	out["funds"] = tier.funds
	out["insight"] = tier.insight
	out["ready"] = TechService.ready(meta, def)
	return out


#region 投料
func quote_submit(id: StringName, uid: int) -> Dictionary:
	var l := look(id)
	if not bool(l["ok"]):
		return {"ok": false, "why": l["why"], "ticket": {}}
	if bool(l["max"]):
		return {"ok": false, "why": X_MAX, "ticket": {}}
	var inst := host.flow.meta.warehouse.get_item(uid)
	if inst == null:
		return {"ok": false, "why": X_GONE, "ticket": {}}
	if int((l["needed"] as Dictionary).get(String(inst.def.id), 0)) <= 0:
		return {"ok": false, "why": X_NEED, "ticket": {}}
	return {"ok": true, "why": "", "ticket": _submit_ticket(id, inst)}


func _submit_ticket(id: StringName, inst: ItemInstance) -> Dictionary:
	var meta := host.flow.meta
	return {"kind": "submit", "tech": String(id), "level": TechService.level(meta, id), "uid": inst.uid,
		"item": String(inst.def.id), "dep": TechService.deposited(meta, id, inst.def.id)}


func confirm_submit(ticket: Dictionary, req: String) -> Dictionary:
	var rep := _replay(ticket, req)
	if not rep.is_empty():
		return rep
	if not _flow_ok():
		return _no(H.PREFIX + H.WHY_NO_SERVICE)
	var r := host.ask("tech.submit")
	if not bool(r["ok"]):
		return _no(H.refused(r))
	var id := StringName(String(ticket.get("tech", "")))
	var def := _def(id)
	if def == null or String(ticket.get("kind", "")) != "submit":
		return _no(X_TECH)
	var meta := host.flow.meta
	if TechService.level(meta, id) != int(ticket.get("level", -1)):
		return _no(X_LEVEL)
	var uid := int(ticket.get("uid", -1))
	var inst := meta.warehouse.get_item(uid)
	if inst == null:
		return _no(X_GONE)
	if not _same(_submit_ticket(id, inst), ticket):
		return _no(X_STALE)
	if not TechService.can_submit(meta, def, inst.def):
		return _no(X_NEED)
	var dep0 := TechService.deposited(meta, id, inst.def.id)
	var held0 := meta.warehouse.items().size()
	if not host.submit_tech(id, uid):
		return _no(X_DIFF)
	var ok := meta.warehouse.get_item(uid) == null and meta.warehouse.items().size() == held0 - 1 \
		and TechService.deposited(meta, id, inst.def.id) == dep0 + 1 and TechService.level(meta, id) == int(ticket["level"])
	return _done(ticket, req, {"ok": ok, "why": "" if ok else X_DIFF, "level": TechService.level(meta, id),
		"dep": TechService.deposited(meta, id, inst.def.id), "spent": 0})
#endregion


#region 升级
func quote_upgrade(id: StringName) -> Dictionary:
	var l := look(id)
	if not bool(l["ok"]):
		return {"ok": false, "why": l["why"], "ticket": {}}
	if bool(l["max"]):
		return {"ok": false, "why": X_MAX, "ticket": {}}
	return {"ok": true, "why": "", "ready": bool(l["ready"]), "ticket": _upgrade_ticket(id)}


func _upgrade_ticket(id: StringName) -> Dictionary:
	var meta := host.flow.meta
	var tier := TechService.next_tier(meta, _def(id))
	return {"kind": "upgrade", "tech": String(id), "level": TechService.level(meta, id),
		"deposits": _ints(meta.tech_deposits.get(String(id), {})), "funds": tier.funds if tier != null else 0,
		"insight": tier.insight if tier != null else 0}


func confirm_upgrade(ticket: Dictionary, req: String) -> Dictionary:
	var rep := _replay(ticket, req)
	if not rep.is_empty():
		return rep
	if not _flow_ok():
		return _no(H.PREFIX + H.WHY_NO_SERVICE)
	var r := host.ask("tech.upgrade")
	if not bool(r["ok"]):
		return _no(H.refused(r))
	var id := StringName(String(ticket.get("tech", "")))
	var def := _def(id)
	if def == null or String(ticket.get("kind", "")) != "upgrade":
		return _no(X_TECH)
	var meta := host.flow.meta
	var lv := TechService.level(meta, id)
	if lv != int(ticket.get("level", -1)):
		return _no(X_LEVEL)
	if TechService.next_tier(meta, def) == null:
		return _no(X_MAX)
	if not _same(_upgrade_ticket(id), ticket):
		return _no(X_STALE)
	if not TechService.ready(meta, def):
		return _no(X_READY)
	var funds0 := meta.funds
	var insight0 := meta.insight
	if not host.upgrade_tech(id):
		return _no(X_DIFF)
	var spent := funds0 - meta.funds
	var ok := TechService.level(meta, id) == lv + 1 and spent == int(ticket["funds"]) \
		and insight0 - meta.insight == int(ticket["insight"]) and not meta.tech_deposits.has(String(id))
	return _done(ticket, req, {"ok": ok, "why": "" if ok else X_DIFF, "level": TechService.level(meta, id), "dep": 0,
		"spent": spent})
#endregion


func _replay(ticket: Dictionary, req: String) -> Dictionary:
	if not receipts.has(req):
		return {}
	var old: Dictionary = receipts[req]
	if not _same(old["ticket"], ticket):
		return _no(X_REQ)
	var back: Dictionary = (old["res"] as Dictionary).duplicate(true)
	if not bool(back["saved"]) and _flow_ok():
		back["saved"] = host.flow.save_meta()     # 只重试写盘，不再交、不再升
		(old["res"] as Dictionary)["saved"] = back["saved"]
	back["replay"] = true
	return back


func _done(ticket: Dictionary, req: String, res: Dictionary) -> Dictionary:
	res["saved"] = host.flow.save_meta()
	res["replay"] = false
	receipts[req] = {"ticket": _norm(ticket), "res": res.duplicate(true)}
	return res


static func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "level": -1, "dep": -1, "spent": 0, "saved": false, "replay": false}


static func _ints(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			out[String(k)] = int(d[k])
	return out


## 两张凭据一致（存读后数字可能变成浮点：统一整数化再比）
static func _same(a: Dictionary, b: Dictionary) -> bool:
	return _norm(a) == _norm(b)


static func _norm(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_norm(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[String(k)] = _norm(v[k])
		return out
	return v


func to_dict() -> Dictionary:
	return {"receipts": receipts.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	receipts = {}
	var src: Dictionary = d.get("receipts", {})
	for req in src:
		var row: Dictionary = src[req]
		receipts[String(req)] = {"ticket": _norm(row.get("ticket", {})), "res": _norm(row.get("res", {}))}

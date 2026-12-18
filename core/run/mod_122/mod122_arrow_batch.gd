## MOD-122：营地「全部补满」箭的整单报价与实付清单。在 MOD-97 单捆凭据之外包装原 Fletching.bundles 与 refill_all：
## 报价按原顺序列出每一捆（UID、种类、剩几支、满几支、单价、费用），并按原规则算出实际范围 ——
## 从头一捆一捆累加，第一捆付不起就停（不跳过贵的一捆去补后面的）。凭据绑整张清单、范围（count / spent / left）与开关、设施。
## 确认时重查开关与资格，复算清单：范围、顺序、单价或任一捆变化就交回新报价，不扣钱；一致才调一次原整单入口
## GameFlow.refill_all_arrows（不循环调单捆付款），再核对 count / spent / left、补满的正是范围内那几捆、其余不动、余额只少 spent。
## 同一请求号成交后重发只回原结果。
class_name Mod122ArrowBatch
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const PREFIX := "mod122:"
const X_NONE := PREFIX + "none"        # 没有要补的，或第一捆就付不起（范围为空，不扣钱）
const X_STALE := PREFIX + "stale"      # 清单、顺序、单价、范围或开关与报价时不同
const X_REQ := PREFIX + "req"          # 同一请求号配了另一张凭据
const X_DIFF := PREFIX + "diff"        # 原整单入口的结果与报价对不上（不该出现；出现就照实回报）

var host: Mod05CampHost = null
var receipts: Dictionary = {}     # 请求号 → {"ticket", "res"}


func _init(p_host: Mod05CampHost) -> void:
	host = p_host


func _flow_ok() -> bool:
	return host != null and host.flow != null and host.flow.meta != null


## 现在的整单（只读）：按原顺序的每捆 + 原规则的实际范围 + 受影响页
func facts() -> Dictionary:
	var meta := host.flow.meta
	var rules := host.flow.market()
	var rows: Array = []
	var count := 0
	var spent := 0
	var stopped := false
	var pages: Array = []
	for inst in Fletching.bundles(meta):
		var c := Fletching.cost_of(rules, inst)
		rows.append({"uid": inst.uid, "def": String(inst.def.id), "left": inst.charges(), "max": inst.def.wear.max_charges,
			"unit": Market.price_of(rules, inst.def), "cost": c})
		if not stopped and c <= meta.funds - spent:
			count += 1
			spent += c
			var pi := meta.warehouse.page_of(inst.uid)
			if not pages.has(pi):
				pages.append(pi)
		else:
			stopped = true
	pages.sort()
	return {"rows": rows, "count": count, "spent": spent, "left": rows.size() - count, "pages": pages,
		"fletch": K.on(host.snap, K.FLETCHING), "smithy_open": host.facility_open(&"smithy")}


## 报价：先过补箭键与资格（原 fletch.quote），再出整单凭据。不扣钱
func quote() -> Dictionary:
	if not _flow_ok():
		return {"ok": false, "why": H.PREFIX + H.WHY_NO_SERVICE, "ticket": {}}
	var r := host.ask("fletch.quote")
	if not bool(r["ok"]):
		return {"ok": false, "why": H.refused(r), "ticket": {}}
	var t := facts()
	return {"ok": int(t["count"]) > 0, "why": "" if int(t["count"]) > 0 else X_NONE, "ticket": t}


## 确认：回 {"ok", "why", "count", "spent", "left", "filled", "pages", "replay", "fresh"}
func confirm(ticket: Dictionary, req: String) -> Dictionary:
	if receipts.has(req):
		var old: Dictionary = receipts[req]
		if _norm(old["ticket"]) != _norm(ticket):
			return _no(X_REQ)
		var back: Dictionary = (old["res"] as Dictionary).duplicate(true)
		back["replay"] = true
		return back
	if not _flow_ok():
		return _no(H.PREFIX + H.WHY_NO_SERVICE)
	var r := host.ask("fletch.refill")
	if not bool(r["ok"]):
		return _no(H.refused(r))
	var now := facts()
	if _norm(now) != _norm(ticket):
		var out := _no(X_STALE)
		out["fresh"] = quote()
		return out
	if int(now["count"]) <= 0:
		return _no(X_NONE)
	var meta := host.flow.meta
	var funds0 := meta.funds
	var got: Dictionary = host.flow.refill_all_arrows()
	var rows: Array = now["rows"]
	var filled: Array = []
	var ok := int(got["count"]) == int(now["count"]) and int(got["spent"]) == int(now["spent"]) \
		and int(got["left"]) == int(now["left"]) and funds0 - meta.funds == int(now["spent"])
	for i in rows.size():
		var row: Dictionary = rows[i]
		var inst := meta.warehouse.get_item(int(row["uid"]))
		if i < int(now["count"]):
			filled.append(int(row["uid"]))
			ok = ok and inst != null and inst.charges() == int(row["max"])
		else:
			ok = ok and inst != null and inst.charges() == int(row["left"])
	var res := {"ok": ok, "why": "" if ok else X_DIFF, "count": int(got["count"]), "spent": int(got["spent"]),
		"left": int(got["left"]), "filled": filled, "pages": now["pages"], "replay": false, "fresh": {}}
	receipts[req] = {"ticket": _norm(ticket), "res": res.duplicate(true)}
	return res


static func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "count": 0, "spent": 0, "left": 0, "filled": [], "pages": [], "replay": false, "fresh": {}}


## 存读后数字可能变成浮点：统一整数化再比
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

## MOD-97：营地补箭的报价凭据与实付核对。站在 [Mod05CampHost] 外面：报价走原 arrow_quote（补箭键 + 铁匠铺资格），
## 凭据记下这一捆的 UID、种类、剩几支、满几支、集市单价与要付的钱；确认时重查开关与资格、这捆还在不在仓库、
## 各项是否与凭据一致、余额够不够，都过了才调一次原 refill_arrows，并核对实扣 = 报价、这捆补满。
## 拒绝不扣钱、不动箭；同一请求号重发只回原结果，不再付钱；请求号只在成功后记账，拒绝后可以拿新报价再试。
## 锻造与补箭各看各的键（[constant Mod05CampKeys.SMITHY] / [constant Mod05CampKeys.FLETCHING]），本卡不碰锻造。
class_name Mod97ArrowQuote
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const PREFIX := "mod97:"
const X_FULL := PREFIX + "full"        # 这捆不缺箭（或不是箭捆）
const X_GONE := PREFIX + "gone"        # 凭据上的那捆不在仓库了
const X_OTHER := PREFIX + "other"      # 拿 A 捆的凭据去补 B 捆
const X_STALE := PREFIX + "stale"      # 剩几支、单价或钱数和报价时不一样
const X_FUNDS := PREFIX + "funds"      # 余额不够
const X_REQ := PREFIX + "req"          # 同一请求号配了另一张凭据
const X_PAID := PREFIX + "paid"        # 原服务扣的钱和报价对不上（不该出现；出现就照实回报）

const FIELDS := ["uid", "def", "left", "max", "unit", "cost", "fletch", "smithy_open"]

var host: Mod05CampHost = null
var receipts: Dictionary = {}     # 请求号 → {"ticket", "res"}


func _init(p_host: Mod05CampHost) -> void:
	host = p_host


## 这捆现在的凭据（只读，不问开关）；不是箭捆返回空
func facts_of(uid: int) -> Dictionary:
	if host == null or host.flow == null or host.flow.meta == null or host.flow.meta.warehouse == null:
		return {}
	var inst := host.flow.meta.warehouse.get_item(uid)
	if not Fletching.is_bundle(inst):
		return {}
	var rules := host.flow.market()
	return {"uid": uid, "def": String(inst.def.id), "left": inst.charges(), "max": inst.def.wear.max_charges,
		"unit": Market.price_of(rules, inst.def), "cost": Fletching.cost_of(rules, inst),
		"fletch": K.on(host.snap, K.FLETCHING), "smithy_open": host.facility_open(&"smithy")}


## 报价：先过原 arrow_quote（键与资格），再出凭据。不扣钱；钱不够照样报价，只标 enough
func quote(uid: int) -> Dictionary:
	if host == null or host.flow == null:
		return {"ok": false, "why": H.PREFIX + H.WHY_NO_SERVICE, "cost": 0, "ticket": {}}
	var r: Dictionary = host.arrow_quote(uid)
	if not bool(r["ok"]):
		return {"ok": false, "why": String(r["why"]) if String(r["why"]) != "" else X_FULL, "cost": 0, "ticket": {}}
	var t := facts_of(uid)
	if t.is_empty() or int(t["cost"]) <= 0:
		return {"ok": false, "why": X_FULL, "cost": 0, "ticket": {}}
	return {"ok": true, "why": "", "cost": int(t["cost"]), "ticket": t, "enough": host.flow.meta.funds >= int(t["cost"])}


## 确认：[param uid] 是玩家这次点的那捆，[param ticket] 是报价凭据，[param req] 是这次提交的请求号。
## 回 {"ok", "why", "paid", "replay", "fresh"}；fresh 是凭据过期时顺手给的新报价（不扣钱）
func confirm(uid: int, ticket: Dictionary, req: String) -> Dictionary:
	if receipts.has(req):
		var old: Dictionary = receipts[req]
		if _same(old["ticket"], ticket) and int(ticket.get("uid", -1)) == uid:
			var back: Dictionary = (old["res"] as Dictionary).duplicate()
			back["replay"] = true
			return back
		return _no(X_REQ)
	var r := host.ask("fletch.refill") if host != null else {"ok": false, "why": H.WHY_NO_SERVICE}
	if not bool(r["ok"]):
		return _no(H.PREFIX + String(r["why"]))
	if ticket.is_empty() or int(ticket.get("uid", -1)) != uid:
		return _no(X_OTHER)
	var now := facts_of(uid)
	if now.is_empty():
		return _no(X_GONE)
	if not _same(now, ticket):
		var out := _no(X_STALE if int(now["cost"]) > 0 else X_FULL)
		if int(now["cost"]) > 0:
			out["fresh"] = quote(uid)
		return out
	var cost := int(ticket["cost"])
	var meta := host.flow.meta
	if meta.funds < cost:
		return _no(X_FUNDS)
	var before := meta.funds
	var why := host.refill_arrows(uid)
	if why != "":
		return _no(why)
	var paid := before - meta.funds
	var inst := meta.warehouse.get_item(uid)
	var res := {"ok": paid == cost and inst != null and inst.charges() == int(ticket["max"]), "why": "", "paid": paid,
		"replay": false, "fresh": {}}
	if not bool(res["ok"]):
		res["why"] = X_PAID
	receipts[req] = {"ticket": _plain(ticket), "res": res.duplicate()}
	return res


static func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "paid": 0, "replay": false, "fresh": {}}


## 两张凭据各项一致（存读后数字可能变成浮点，按整数比）
static func _same(a: Dictionary, b: Dictionary) -> bool:
	for f in FIELDS:
		if not a.has(f) or not b.has(f):
			return false
		var va: Variant = a[f]
		var vb: Variant = b[f]
		if (va is float or va is int) and (vb is float or vb is int):
			if int(va) != int(vb):
				return false
		elif va != vb:
			return false
	return true


static func _plain(t: Dictionary) -> Dictionary:
	var out := {}
	for f in FIELDS:
		out[f] = t.get(f)
	return out


func to_dict() -> Dictionary:
	return {"receipts": receipts.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	receipts = {}
	var src: Dictionary = d.get("receipts", {})
	for req in src:
		var row: Dictionary = src[req]
		var res: Dictionary = (row.get("res", {}) as Dictionary).duplicate()
		res["paid"] = int(res.get("paid", 0))
		receipts[String(req)] = {"ticket": row.get("ticket", {}), "res": res}

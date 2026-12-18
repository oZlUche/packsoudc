## MOD-129：锻造成功与配方委托记账。在 MOD-104 的报价与副本核对之上，把原 GameFlow.forge 里 _credit_forge 那一步拆成一次记账：
## - due：只读列出这件产物按原规则该记的委托（正在做、当前步是「按选定配方打造」、选的正是这张配方），
##   每行 {id, stage, times（第几轮）, key = "forge:<产物 UID>"}，与原 _credit_forge 传给 Commissions.credit 的来源键相同；
## - confirm：经 [Mod104ForgeQuote] 成交（宿主换成 [Mod129ForgeHost]，锻造本身不记委托），再按 due 调一次 Commissions.credit，
##   连同成交回执一起写盘。委托开关关着时只锻造不记账，原进度不动；重开后不补算关着时的锻造；
## - 同一请求号重发只回原回执；锻造已成而记账或写盘没完成时，重发只补没做完的那一步（来源键保证同一件只记一次），不重造。
## 记满后只停在「办成了」等玩家点【完成】，不自动领奖（沿用 Commissions.credit）。
class_name Mod129ForgeCredit
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Q104 := preload("res://core/run/mod_104/mod104_forge_quote.gd")
const GOAL := &"smith_forge"
const KEY_FMT := "forge:%d"

var host: Mod129ForgeHost = null
var quote: Mod104ForgeQuote = null
var receipts: Dictionary = {}     # 请求号 → {"made", "recipe", "rows", "credited", "saved"}


func _init(p_host: Mod129ForgeHost) -> void:
	host = p_host
	quote = Q104.new(p_host)


## 只读：这件产物该记哪些委托（与原 _credit_forge 同一判断）
static func due(meta: MetaState, recipe: StringName, made_uid: int) -> Array:
	var out: Array = []
	if meta == null or made_uid < 0:
		return out
	for cid in meta.commissions.taken():
		var d := Commissions.def(cid)
		var s := Commissions.current_stage(meta.commissions, cid)
		if d == null or s < 0 or s >= d.stages.size() or d.stages[s].goal != GOAL:
			continue
		var e := meta.commissions.entry(cid)
		if String(e.get("pick", "")) != String(recipe):
			continue
		out.append({"id": String(cid), "stage": s, "times": int(e.get("times", 0)), "key": KEY_FMT % made_uid})
	return out


func preview(id: StringName, dust: Dictionary = {}, picks: Dictionary = {}) -> Dictionary:
	return quote.preview(id, dust, picks)


## 回 MOD-104 的回执 + {credit（每行 Commissions.credit 的结果）, credit_on, saved}
func confirm(ticket: Dictionary, req: String) -> Dictionary:
	if receipts.has(req):
		return _resume(ticket, req)
	var r := quote.confirm(ticket, req)
	if not bool(r["ok"]):
		return r
	var recipe := StringName(String(ticket.get("recipe", "")))
	var on := K.on(host.snap, K.COMMISSIONS)
	var rows := due(host.flow.meta, recipe, int(r["made"])) if on else []
	var rec := {"made": int(r["made"]), "recipe": String(recipe), "rows": rows, "credit_on": on, "credited": false,
		"saved": false, "res": r.duplicate(true)}
	receipts[req] = rec
	return _finish(rec, false)


## 重发：MOD-104 回执照回；记账没做完就补（来源键去重），写盘没成就重写
func _resume(ticket: Dictionary, req: String) -> Dictionary:
	var r := quote.confirm(ticket, req)
	if not bool(r.get("replay", false)):
		return r     # 凭据不同：MOD-104 拒绝（同号配了别的凭据）
	return _finish(receipts[req], true)


func _finish(rec: Dictionary, replay: bool) -> Dictionary:
	var meta := host.flow.meta
	var got: Array = rec.get("got", [])
	if not bool(rec["credited"]):
		got = []
		for row in rec["rows"]:
			var d := Commissions.def(StringName(String(row["id"])))
			got.append(Commissions.credit(meta, d, int(row["stage"]), String(row["key"]), host.flow.items))
		rec["got"] = got
		rec["credited"] = true
		if not got.is_empty():
			meta.changed.emit()
	if not bool(rec["saved"]):
		rec["saved"] = host.flow.save_meta()
	var out: Dictionary = (rec["res"] as Dictionary).duplicate(true)
	out["credit"] = got.duplicate(true)
	out["credit_rows"] = (rec["rows"] as Array).duplicate(true)
	out["credit_on"] = bool(rec["credit_on"])
	out["saved"] = bool(rec["saved"])
	out["replay"] = replay
	return out


func to_dict() -> Dictionary:
	return {"q104": quote.to_dict(), "receipts": receipts.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	quote.from_dict(d.get("q104", {}))
	receipts = {}
	var src: Dictionary = d.get("receipts", {})
	for req in src:
		receipts[String(req)] = Q104._norm(src[req])

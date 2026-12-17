## MOD-31：普通升级供选与休息补次的开关层。开升级、选牌、跳过、休息、存读全是原服务（[P07ActionLedgerCards] /
## [P07ActionLedger]），本层只做三件事：
## - 供选：原 open_up 照开照记（记下的原始供选不动），交出去的供选拿掉关着的牌，另附 off；同号重开同样过滤；
## - 选牌：关着的牌在调原 pick 前拒绝（disabled），升级仍开着，可改选别的合法牌；同一请求已成功 = 交原服务回原结果；
## - 休息：补次关着时不调原 rest（不给回、不写账本），这次休息事件记进本层的已消费表；之后再开，同号不补发。
## 已持份数、留一手已加的上限与余量、共享账本、请求历史、升级记录一概不动；七张牌的效果读数照原（只管供选）。
class_name Mod31Ledger
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")

const BLOCKED := [
	{"at": "P07ActionLedgerCards.open_up builds the offer from why_hidden only (core/run/faith/p07_action_ledger_cards.gd)", "need": "ctx.off (card ids to leave out of the offer) read by why_hidden and pick"},
	{"at": "P07ActionLedger.rest has no refill switch", "need": "rest(s, settle_id, cancelled, refill) with refill = false: mark the settle id seen, give 0"},
]


## 本层自己的小记录：补次关着时消费掉的休息号
static func fresh_rec() -> Dictionary:
	return {"rests_off": []}


static func _filter(rec: Dictionary, cfg: Mod31Config) -> Dictionary:
	var out := rec.duplicate(true)
	var offer: Array = []
	var off := {}
	for card in rec.get("offer", []):
		var w := cfg.why_off(String(card))
		if w == "":
			offer.append(card)
		else:
			off[String(card)] = w
	out["offer"] = offer
	out["off"] = off
	return out


## 开一次普通升级（同号重开 = 原记录）：{ok, why, state, res}，res 的供选已过滤
static func open_up(s0: Dictionary, cfg: Mod31Config, up_id: String, ctx: Dictionary = {}) -> Dictionary:
	var r := C.open_up(s0, up_id, ctx)
	if bool(r["ok"]):
		r["res"] = _filter(r["res"], cfg)
	return r


## 现在这次升级给玩家看的样子（不存在 = {}）
static func view_up(s: Dictionary, cfg: Mod31Config, up_id: String) -> Dictionary:
	var ups: Dictionary = s["ups"]
	if not ups.has(up_id):
		return {}
	return _filter(ups[up_id], cfg)


## 选牌：同一请求已成功先交原服务（回原结果）；关着的牌在原服务前拒；其余交原服务
static func pick(s0: Dictionary, cfg: Mod31Config, up_id: String, card: String, req: String, ctx: Dictionary = {}) -> Dictionary:
	var ups: Dictionary = s0["ups"]
	if ups.has(up_id):
		var rec: Dictionary = ups[up_id]
		if String(rec["state"]) == C.UP_PICKED and req != "" and String(rec["req"]) == req:
			return C.pick(s0, up_id, card, req, ctx)
		var w := cfg.why_off(card)
		if w != "" and String(rec["state"]) == C.UP_OPEN:
			return L._no(s0, w, rec)
	return C.pick(s0, up_id, card, req, ctx)


static func skip(s0: Dictionary, up_id: String) -> Dictionary:
	return C.skip(s0, up_id)


## 休息：{ok, why, state, res, rec}。补次关着：休息照常（ok），不给回、不写账本，本号记进本层已消费表（why = 关闭原因）
static func rest(s0: Dictionary, cfg: Mod31Config, rec0: Dictionary, settle_id: String, cancelled: bool = false) -> Dictionary:
	var rec := rec0.duplicate(true)
	var r: Dictionary
	if cancelled or settle_id == "":
		r = L.rest(s0, settle_id, cancelled)
	elif (rec["rests_off"] as Array).has(settle_id) or (s0["rests"] as Array).has(settle_id):
		r = L._no(s0, L.X_REST_SEEN, {"gained": 0})
	elif not cfg.on(Mod31Keys.REST):
		(rec["rests_off"] as Array).append(settle_id)
		r = {"ok": true, "why": String(cfg.reasons.get(Mod31Keys.REST, "disabled")), "state": s0,
			"res": {"ok": true, "gained": 0, "left": int(s0["left"]), "cap": int(s0["cap"]), "off": true}}
	else:
		r = L.rest(s0, settle_id, cancelled)
	r["rec"] = rec
	return r

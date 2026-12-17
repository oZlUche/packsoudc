## MOD-37：谈判加抵 / 讨个价支出两个开关，套在 L2-16 [P07EscapeOddsRansom] 上（plan / deal 原样调用，只改递进去的 cards）。
##
## 两项都开 = 原服务逐字一致。谈判关着：持 01P2 也不给最高价那件多抵；讨个价关着：持 01S2 也不开讨价、不扣随机应变，
## 玩家开了讨价也只当没开。关着的项给原因（与原「没有牌」分开）。基础求饶、估价、实物超额不找零、钱不够不成交照原。
## 预览带版本戳：确认时开关或账已变、或重算的实付高于预览 = 拒（stale）并附新预览，不按更高实付自动成交。
## 同一请求号已成交 = 只回原结果（原 deal 的重发）。托盘里同一件实例出现两次 = 在原服务之前拒（dup）。
## 一切只在传入的状态副本上算，不动正式钱包与物品。
class_name Mod37Tray
extends RefCounted

const R := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const X_STALE := "stale"
const X_DUP := "dup"
const W_OFF := "off"   # 持牌但开关关着

const BLOCKED := [
	{"at": "P07EscapeOddsRansom.plan / deal read cards {neg, haggle} as held; no switch",
		"need": "the host passes cards with neg / haggle false while ransom.neg / ransom.haggle is off (Mod37Tray.cards_of)"},
	{"at": "P07EscapeOddsRansom.plan sums the tray as given (the same instance twice counts twice)",
		"need": "the tray host refuses a repeated instance key before plan (Mod37Tray.X_DUP)"},
]


## 有效的牌：持有且开着
static func cards_of(held: Dictionary, cfg: Mod37Config) -> Dictionary:
	return {"neg": bool(held.get("neg", false)) and cfg.on(Mod37Keys.NEG),
		"haggle": bool(held.get("haggle", false)) and cfg.on(Mod37Keys.HAGGLE)}


static func stamp(s: Dictionary, cfg: Mod37Config) -> String:
	return "%s@%d" % [",".join(cfg.off_keys()), int(s.get("ver", 0))]


static func _dup(tray: Array) -> bool:
	var seen := {}
	for row in tray:
		var k := String((row as Dictionary).get("key", ""))
		if seen.has(k):
			return true
		seen[k] = true
	return false


## 预览（什么都不变）：原 plan 的全部字段 + off（关着的持有牌 → 原因）、base_need（两牌都不算时要补的）、saved、
## fates（每件 → given）、stamp、why（dup 时）
static func look(s: Dictionary, cfg: Mod37Config, q: Dictionary) -> Dictionary:
	var tray: Array = q.get("tray", [])
	var held: Dictionary = q.get("cards", {})
	var cards := cards_of(held, cfg)
	var p := R.plan(int(q.get("price", 0)), tray, cards, bool(q.get("haggle_on", false)), int(s["left"]), int(s["coins"]))
	var off := {}
	if bool(held.get("neg", false)) and not cards["neg"]:
		off["neg"] = cfg.why_off(Mod37Keys.NEG)
	if bool(held.get("haggle", false)) and not cards["haggle"]:
		off["haggle"] = cfg.why_off(Mod37Keys.HAGGLE)
		p["haggle_why"] = W_OFF
	p["off"] = off
	var base := R.plan(int(q.get("price", 0)), tray, {}, false, int(s["left"]), int(s["coins"]))
	p["base_need"] = int(base["need_plain"])
	p["saved"] = int(base["need_plain"]) - int(p["coins"])
	var fates := {}
	for row in tray:
		fates[String((row as Dictionary).get("key", ""))] = "given"
	p["fates"] = fates
	p["stamp"] = stamp(s, cfg)
	if _dup(tray):
		p["ok"] = false
		p["why"] = X_DUP
	return p


## 成交。[param quote] 确认所依据的预览（可空）。返回原 deal 的 {ok, why, state, res}，另加 fresh（stale 时的新预览）
static func deal(s: Dictionary, cfg: Mod37Config, q: Dictionary, quote: Dictionary = {}) -> Dictionary:
	var req := String(q.get("req", ""))
	if req != "" and (s["deals"] as Dictionary).has(req):
		var again := R.deal(s, q)
		again["fresh"] = {}
		return again
	var tray: Array = q.get("tray", [])
	if _dup(tray):
		return {"ok": false, "why": X_DUP, "state": s, "res": {}, "fresh": {}}
	if not quote.is_empty():
		var now := look(s, cfg, q)
		if String(quote.get("stamp", "")) != String(now["stamp"]) or int(now["coins"]) > int(quote.get("coins", 0)):
			return {"ok": false, "why": X_STALE, "state": s, "res": {}, "fresh": now}
	var eff := q.duplicate(true)
	eff["cards"] = cards_of(q.get("cards", {}), cfg)
	var out := R.deal(s, eff)
	out["fresh"] = {}
	return out


## 收据：每件归属（given / kept）、报价差异（全开 vs 当前）、实付、实省、剩余机会、成交号
static func receipt(s0: Dictionary, out: Dictionary, q: Dictionary, bag: Array) -> Dictionary:
	var res: Dictionary = out.get("res", {})
	var given: Array = res.get("given", []) if bool(out.get("ok", false)) else []
	var fates := {}
	for k in bag:
		fates[String(k)] = "given" if given.has(String(k)) else "kept"
	var full := R.plan(int(q.get("price", 0)), q.get("tray", []), q.get("cards", {}), bool(q.get("haggle_on", false)), int(s0["left"]), int(s0["coins"]))
	var base := R.plan(int(q.get("price", 0)), q.get("tray", []), {}, false, int(s0["left"]), int(s0["coins"]))
	var s: Dictionary = out["state"]
	return {"ok": bool(out["ok"]), "why": String(out["why"]), "fates": fates,
		"quote_full": int(full["coins"]), "quote_now": int(res.get("coins", -1)) if bool(out["ok"]) else -1,
		"paid": int(s0["coins"]) - int(s["coins"]), "saved": int(base["need_plain"]) - (int(s0["coins"]) - int(s["coins"])) if bool(out["ok"]) else 0,
		"left": int(s["left"]), "req": String(res.get("req", "")) if bool(out["ok"]) else "", "replay": bool(res.get("replay", false)),
		"waste": int(res.get("waste", 0))}

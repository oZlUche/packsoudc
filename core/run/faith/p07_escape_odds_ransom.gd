## P07-L2-16 A2 · 败后求饶的支付对照（只算账，不动钱包、不动物品）：沿用原求饶的报价和实物估价，加上两张专属牌。
##
## - 原报价：这一场打赢的基础钱 × 求饶倍数（[method NodeEvents.ransom_price] 同一算法），实物按局内出售价估（调用方给）
## - 01P2 谈判（常驻）：托盘上原估价最高的一件合法普通实物多抵一半（向下取整），多抵的部分最多为原报价的 25%
##   （Codex 无信者首行文案与 1T 已核代码）；同价取先放的一件
## - 01S2 讨个价（主动）：成交时用 1 次随机应变，抵原报价的 40%（向下取整）。只有成交且真的少付金币才扣；
##   托盘已抵足、取整后省不了钱、零次、撤回或没成交都不扣
## - 实物超额不找零。零次仍可求饶（不讨价）
## 纯状态转换：[method deal] 收一份状态、给一份新状态；同一请求号回首次结果。
class_name P07EscapeOddsRansom
extends RefCounted

const V := 1

const NEG_EXTRA_PCT := 50
const NEG_CAP_PCT := 25
const HAGGLE_PCT := 40
const DEFAULT_MULT := 3.0

## 讨个价为什么不能开（"" = 能，开了就少付 savings 金）
const H_OK := ""
const H_NO_CARD := "no_card"
const H_NO_LEFT := "no_left"
const H_COVERED := "covered"
const H_NO_SAVING := "no_saving"
const HAGGLE_WHYS: Array[String] = [H_NO_CARD, H_NO_LEFT, H_COVERED, H_NO_SAVING]

const X_OK := ""
const X_BAD := "bad"
const X_SHORT := "short"
const X_DONE := "done"
const REASONS: Array[String] = [X_BAD, X_SHORT, X_DONE]


## [param value] 的 [param pct]%，向下取整
static func part(value: int, pct: int) -> int:
	return floori(float(value * pct) / 100.0)


## 原报价：基础钱 × 倍数（四舍五入），与 NodeEvents.ransom_price 同一算法
static func price_of(base_reward: int, mult: float = DEFAULT_MULT) -> int:
	return roundi(float(base_reward) * mult)


## 托盘上谈判那件：合法普通实物（`ordinary`）里原估价最高的，同价取先放的（托盘按放入先后排）；没有返回 -1
static func top_index(tray: Array) -> int:
	var best := -1
	var best_value := 0
	for i in tray.size():
		var item := tray[i] as Dictionary
		var value := int(item.get("value", 0))
		if not bool(item.get("ordinary", true)) or value <= 0:
			continue
		if best < 0 or value > best_value:
			best = i
			best_value = value
	return best


## 算一次账。[param price] 原报价（同一张天平的几笔已合并），[param tray] `[{key, value, ordinary}]` 按放入先后，
## [param cards] `{neg, haggle}` 持哪张牌，[param haggle_on] 玩家开了讨价，[param left] 随机应变余量，[param coins] 钱包里有多少。
## 返回 `{price, items, top, top_key, neg_extra, credit, need_plain, haggle, savings, haggle_why, use, coins, ok, why, waste}`：
## need_plain 不讨价时要补的金币；use 这笔成交扣几次；coins 实际要付的金币；waste 实物超额（不找零）
static func plan(price: int, tray: Array, cards: Dictionary, haggle_on: bool, left: int, coins: int) -> Dictionary:
	var items := 0
	for raw in tray:
		items += maxi(0, int((raw as Dictionary).get("value", 0)))
	var ti := top_index(tray)
	var neg_extra := 0
	if bool(cards.get("neg", false)) and ti >= 0:
		var top := int((tray[ti] as Dictionary)["value"])
		neg_extra = mini(part(top, NEG_EXTRA_PCT), part(price, NEG_CAP_PCT))
	var credit := items + neg_extra
	var need_plain := maxi(0, price - credit)
	var haggle := part(price, HAGGLE_PCT)
	var need_haggle := maxi(0, price - credit - haggle)
	var savings := need_plain - need_haggle
	var why := H_OK
	if not bool(cards.get("haggle", false)):
		why = H_NO_CARD
	elif left < 1:
		why = H_NO_LEFT
	elif need_plain == 0:
		why = H_COVERED
	elif savings <= 0:
		why = H_NO_SAVING
	var use := 1 if haggle_on and why == H_OK else 0
	var pay := need_haggle if use == 1 else need_plain
	var out := {"price": price, "items": items, "top": ti, "top_key": String((tray[ti] as Dictionary).get("key", "")) if ti >= 0 else "",
		"neg_extra": neg_extra, "credit": credit, "need_plain": need_plain, "haggle": haggle if use == 1 else 0, "savings": savings,
		"haggle_why": why, "use": use, "coins": pay, "ok": pay <= coins, "why": X_OK if pay <= coins else X_SHORT,
		"waste": maxi(0, credit + (haggle if use == 1 else 0) - price)}
	return out


static func fresh(left: int, coins: int) -> Dictionary:
	return {"v": V, "left": left, "coins": coins, "deals": {}, "ver": 0, "hist": []}


## 成交：[param q] `{req, price, tray, cards, haggle_on}`。不够就什么都不动（讨价也不扣）；成交时一起扣金币和讨价那 1 次。
## 同一请求号回首次结果；已成交过（这一张天平只成交一次）回 done
static func deal(s0: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	if req == "":
		return _no(s0, X_BAD)
	if (s0["deals"] as Dictionary).has(req):
		var again: Dictionary = (s0["deals"][req] as Dictionary).duplicate(true)
		again["replay"] = true
		return _done(s0, again)
	if not (s0["deals"] as Dictionary).is_empty():
		return _no(s0, X_DONE)
	var p := plan(int(q.get("price", 0)), q.get("tray", []), q.get("cards", {}), bool(q.get("haggle_on", false)),
		int(s0["left"]), int(s0["coins"]))
	if not bool(p["ok"]):
		return _no(s0, X_SHORT, p)
	var s := s0.duplicate(true)
	s["left"] = int(s["left"]) - int(p["use"])
	s["coins"] = int(s["coins"]) - int(p["coins"])
	var rec := p.duplicate(true)
	rec["req"] = req
	rec["given"] = (q.get("tray", []) as Array).map(func(row): return String((row as Dictionary).get("key", "")))
	(s["deals"] as Dictionary)[req] = rec
	s["ver"] = int(s["ver"]) + 1
	(s["hist"] as Array).append(["deal", int(p["price"]), int(p["coins"]), int(p["use"])])
	var out := rec.duplicate(true)
	out["replay"] = false
	return _done(s, out)


#region text
const TEXT := {
	"zh": {
		H_NO_CARD: "没有讨个价",
		H_NO_LEFT: "随机应变用完了，不能讨价",
		H_COVERED: "已抵足，无需讨价",
		H_NO_SAVING: "这次讨价省不了钱",
		"save": "用 1 次随机应变，少付 %d 金",
		X_BAD: "请求不完整",
		X_SHORT: "还差 %d 金",
		X_DONE: "这一笔已经成交了",
		"price": "开价 %d",
		"neg": "谈判：%s 多抵 %d",
		"neg_cap": "（到了上限）",
		"pay": "还需补 %d 金",
		"waste": "多抵的 %d 不找零",
	},
	"en": {
		H_NO_CARD: "No Haggle",
		H_NO_LEFT: "No Wits left to haggle",
		H_COVERED: "Already covered.",
		H_NO_SAVING: "No savings on this offer.",
		"save": "Use 1 Wits to save %d gold.",
		X_BAD: "Incomplete request",
		X_SHORT: "%d gold short",
		X_DONE: "That deal is already done",
		"price": "Asking %d",
		"neg": "Negotiation: %s counts %d more",
		"neg_cap": " (at the cap)",
		"pay": "Still to pay: %d gold",
		"waste": "%d over, no change",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))


## 讨个价那一行：能开写省多少，不能开写原因
static func haggle_line(p: Dictionary, lang: String = "zh") -> String:
	if String(p["haggle_why"]) == H_OK:
		return text("save", lang) % int(p["savings"])
	return text(String(p["haggle_why"]), lang)


## 谈判多抵是不是被 25% 卡住了
static func neg_capped(p: Dictionary, tray: Array) -> bool:
	var ti := int(p["top"])
	if ti < 0 or int(p["neg_extra"]) <= 0:
		return false
	return int(p["neg_extra"]) < part(int((tray[ti] as Dictionary)["value"]), NEG_EXTRA_PCT)
#endregion


static func _done(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}

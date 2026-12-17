## MOD-59：败局进求饶，托盘（MOD-37 [Mod37Tray]，L2-16 求饶账）与共享次数账本（L2-14 P07ActionLedger）统一记一笔。
##
## - [method lose]：账本 battle_over(false) 进 ransom，同时开一份求饶副本：余次 = 账本余次，钱包 = 传入的钱包副本，
##   绑定这一场的遭遇号与敌人
## - [method look] / [method deal] 都在同一份副本上算（同一余次、同一钱包）。成交时：讨价真的用了 1 次 → 账本交
##   A_HAGGLE + IN_DEAL 一次；没讨价 → 不交请求。两种都再走原 ransom_done 结束遭遇。结束后托盘余次必须等于账本余次
##   （同笔镜像），核过才整体写入；任何一步不成 = 全不写
## - 没成交（钱不够、重复实例、请求不完整）、取消：账本不交任何请求，仍停在求饶
## - 已结束再结一次 = 拒（不二次 ransom_done）；同一请求号 = 只回首次结果
## - 预览带账本版本戳：确认时账本或开关已变、或实付高于预览 = 拒并附新预览
## 一切只在传入的副本上算；写失败 = 旧状态原样，可用同一请求号重发。
class_name Mod59Ransom
extends RefCounted

const R := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const X_ABSENT := Mod59Keys.WHY_ABSENT
const X_NOT_LOST := "mod59:not_lost"      # 账本不在败后求饶
const X_ENEMY := "mod59:enemy_changed"    # 账本这一场与副本绑定的不是同一场 / 同一敌人
const X_MIRROR := "mod59:mirror"          # 托盘余次与账本余次对不上
const X_ENDED := "mod59:ended"            # 这一场求饶已结束
const X_STALE := "mod59:stale"            # 请求属于别的遭遇，或预览已过期
const X_WRITE := "mod59:write"            # 写入失败，旧状态不动
const X_LEDGER := "mod59:ledger"          # 账本拒收（原因见 ledger_why）

const BLOCKED := [
	{"at": "P07EscapeOddsRansom keeps its own left / coins; P07ActionLedger keeps the shared left",
		"need": "the host keeps one state {ledger, ransom} and writes both only through Mod59Ransom.deal (mirror checked)"},
	{"at": "P07ActionLedger.ransom_done accepts the ransom stage with no deal record",
		"need": "the host settles only through Mod59Ransom.deal, which refuses a second settle (mod59:ended)"},
]


static func _res(ok: bool, why: String, st: Dictionary, res: Dictionary = {}) -> Dictionary:
	var out := res.duplicate(true)
	out["ok"] = ok
	out["why"] = why
	return {"ok": ok, "why": why, "state": st, "res": out}


## 败局进求饶。[param ledger0] 账本（遭遇刚以 battle 结束），[param coins] 钱包副本。返回 {ok, why, state, res}；
## state = {ledger, ransom, bind {enc, enemy, run}, done {}}
static func lose(ledger0: Dictionary, coins: int, write_ok: bool = true) -> Dictionary:
	var L: Variant = Mod59Keys.ledger()
	if L == null:
		return _res(false, X_ABSENT, {})
	var step: Dictionary = L.battle_over(ledger0, false)
	if not bool(step["ok"]):
		return _res(false, X_LEDGER, {}, {"ledger_why": String(step["why"])})
	if not write_ok:
		return _res(false, X_WRITE, {})
	var led: Dictionary = step["state"]
	var e: Dictionary = led["enc"]
	var st := {"ledger": led, "ransom": R.fresh(int(led["left"]), coins),
		"bind": {"enc": int(e["no"]), "enemy": String(e["enemy"]), "run": String(led.get("run", ""))}, "done": {}}
	return _res(true, "", st, {"enc": int(e["no"]), "left": int(led["left"]), "coins": coins})


## 现在能不能在这份副本上求饶（"" = 能）
static func check(st: Dictionary) -> String:
	if not Mod59Keys.present():
		return X_ABSENT
	if not st.has("ledger") or not st.has("ransom"):
		return X_NOT_LOST
	var led: Dictionary = st["ledger"]
	var e: Dictionary = led["enc"]
	var bind: Dictionary = st["bind"]
	var stage := String(e["stage"])
	if stage == Mod59Keys.ST_RANSOM:
		if int(e["no"]) != int(bind["enc"]) or String(e["enemy"]) != String(bind["enemy"]) or String(led.get("run", "")) != String(bind["run"]):
			return X_ENEMY
		if int((st["ransom"] as Dictionary)["left"]) != int(led["left"]):
			return X_MIRROR
		return ""
	if not ((st["ransom"] as Dictionary)["deals"] as Dictionary).is_empty():
		return X_ENDED
	if int(e["no"]) != int(bind["enc"]) and stage != Mod59Keys.ST_NONE:
		return X_ENEMY
	return X_NOT_LOST


static func stamp(st: Dictionary, cfg: Mod37Config) -> String:
	var led: Dictionary = st.get("ledger", {})
	return "%s|L%d@%d" % [Mod37Tray.stamp(st.get("ransom", {"ver": 0}), cfg), int((st.get("bind", {}) as Dictionary).get("enc", -1)), int(led.get("ver", -1))]


## 预览（什么都不变）：MOD-37 的全部字段 + enc、ledger_left、stamp（带账本版本）；不能求饶时 ok=false、why = 原因
static func look(st: Dictionary, cfg: Mod37Config, q: Dictionary) -> Dictionary:
	var why := check(st)
	if why == X_ABSENT or why == X_NOT_LOST and not st.has("ransom"):
		return {"ok": false, "why": why}
	var p := Mod37Tray.look(st["ransom"], cfg, q)
	p["enc"] = int((st["bind"] as Dictionary)["enc"])
	p["ledger_left"] = int((st["ledger"] as Dictionary)["left"])
	p["stamp"] = stamp(st, cfg)
	if why != "":
		p["ok"] = false
		p["why"] = why
	return p


## 成交 / 结清。[param q] = {req, enc, price, tray, cards, haggle_on}；[param quote] 确认所依据的预览（可空）。
## 返回 {ok, why, state, res, fresh}；res = {req, enc, paid, use, left, given, coins, haggled, replay}
static func deal(st: Dictionary, cfg: Mod37Config, q: Dictionary, quote: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	var req := String(q.get("req", ""))
	var done: Dictionary = st.get("done", {})
	if req != "" and done.has(req):
		var first: Dictionary = done[req]
		if int(first["enc"]) != int(q.get("enc", -1)):
			return _fresh(_res(false, X_STALE, st), {})
		var again := first.duplicate(true)
		again["replay"] = true
		return _fresh(_res(true, "", st, again), {})
	var why := check(st)
	if why != "":
		return _fresh(_res(false, why, st), {})
	var bind: Dictionary = st["bind"]
	if req == "":
		return _fresh(_res(false, R.X_BAD, st), {})
	if int(q.get("enc", -1)) != int(bind["enc"]):
		return _fresh(_res(false, X_STALE, st), look(st, cfg, q))
	if not quote.is_empty():
		var now := look(st, cfg, q)
		if String(quote.get("stamp", "")) != String(now["stamp"]) or int(now["coins"]) > int(quote.get("coins", 0)):
			return _fresh(_res(false, X_STALE, st), now)
	var r0: Dictionary = st["ransom"]
	var out: Dictionary = Mod37Tray.deal(r0, cfg, q)
	if not bool(out["ok"]):
		return _fresh(_res(false, String(out["why"]), st, out.get("res", {})), {})
	var rres: Dictionary = out["res"]
	var r1: Dictionary = out["state"]
	var use := int(rres["use"])
	var L: Variant = Mod59Keys.ledger()
	var led: Dictionary = st["ledger"]
	if use == 1:
		var hq := {"req": "mod59:%d:%s" % [int(bind["enc"]), req], "enc": int(bind["enc"]), "ver": int(led["ver"]), "act": Mod59Keys.A_HAGGLE, "input": Mod59Keys.IN_DEAL}
		var hs: Dictionary = L.request(led, hq)
		if not bool(hs["ok"]):
			return _fresh(_res(false, X_LEDGER, st, {"ledger_why": String(hs["why"])}), {})
		led = hs["state"]
	var fin: Dictionary = L.ransom_done(led)
	if not bool(fin["ok"]):
		return _fresh(_res(false, X_LEDGER, st, {"ledger_why": String(fin["why"])}), {})
	led = fin["state"]
	if int(led["left"]) != int(r1["left"]):
		return _fresh(_res(false, X_MIRROR, st), {})
	if not write_ok:
		return _fresh(_res(false, X_WRITE, st), {})
	var res := {"req": req, "enc": int(bind["enc"]), "paid": int(r0["coins"]) - int(r1["coins"]), "use": use,
		"left": int(led["left"]), "given": (rres.get("given", []) as Array).duplicate(), "coins": int(r1["coins"]),
		"haggled": use == 1, "waste": int(rres.get("waste", 0)), "replay": false}
	var st2 := {"ledger": led, "ransom": r1, "bind": bind.duplicate(true), "done": done.duplicate(true)}
	(st2["done"] as Dictionary)[req] = res.duplicate(true)
	return _fresh(_res(true, "", st2, res), {})


## 取消（不成交、退回求饶页）：什么都不交、不扣，账本仍在求饶
static func cancel(st: Dictionary) -> Dictionary:
	var why := check(st)
	if why != "":
		return _res(false, why, st)
	return _res(true, "", st, {"cancelled": true})


static func _fresh(r: Dictionary, now: Dictionary) -> Dictionary:
	r["fresh"] = now
	return r


## 账本与托盘的事实（工具 / 证据用）
static func facts(st: Dictionary) -> Dictionary:
	var led: Dictionary = st.get("ledger", {})
	var r: Dictionary = st.get("ransom", {})
	var haggles := 0
	var dones := 0
	for line in led.get("hist", []):
		if String((line as Array)[0]) == Mod59Keys.A_HAGGLE:
			haggles += 1
		if String((line as Array)[0]) == "ransom_done":
			dones += 1
	return {"ledger_left": int(led.get("left", -1)), "ransom_left": int(r.get("left", -1)), "coins": int(r.get("coins", -1)),
		"stage": String((led.get("enc", {}) as Dictionary).get("stage", "")), "haggles": haggles, "ransom_done": dones,
		"deals": (r.get("deals", {}) as Dictionary).size(), "spent": int(led.get("spent", -1))}

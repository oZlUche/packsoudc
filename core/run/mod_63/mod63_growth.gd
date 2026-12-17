## MOD-63：真实偷取之后的升级资格与休息补次。选单、报价、判定、付款、选物、整理、战斗结束、换敌全走 MOD-57
## （Mod57Menu.look / go / pick / tidied / battle_over / face → MOD-50 → 共享账本）；本层只在同一份账本 s50.ledger 上接
## 背包升级与休息：
## - [method offer] / [method pick] / [method skip] 直接交 Mod31Ledger.open_up / pick / skip，[method rest] 交 Mod31Ledger.rest；
##   本层从不调 P07ActionLedger.request（付款只在 Mod57Menu.go 里发生一次），留一手的资格由账本的首次实付决定；
## - 锁：账本这一场停在选物、整理、强制应战、已开战或求饶时，升级与休息拒 [constant X_BUSY]（附阶段），回背包再领；
## - card.keep 只管供选里有没有留一手，rest.refill 只管休息给不给回 1，两键分开（MOD-31 原语义）；已得的上限不撤；
## - 写失败 = 旧状态原样，同号重发照常。
## 状态 = MOD-57 状态 {v, s50, rec}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod63Growth
extends RefCounted

const X_BUSY := "mod63:busy"
const X_WRITE := "mod63:write"
const X_ABSENT := Mod57Keys.WHY_ABSENT
## 账本阶段里允许回背包领升级 / 休息的
const FREE_STAGES: Array[String] = ["none", "arrive", "back"]

const BLOCKED := [
	{"at": "the pack upgrade and the rest stay open while a theft pick, tidying or a fight is pending",
		"need": "the pack host asks Mod63Growth.offer / pick / rest, refused (mod63:busy) until the ledger is back on the page or the encounter closed"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _absent(s: Dictionary, cfg: Mod57Config) -> String:
	if not Mod63Keys.present() or cfg.c50 == null or cfg.c50.c31 == null:
		return X_ABSENT
	if (s.get("s50", {}).get("ledger", {}) as Dictionary).is_empty():
		return Mod50Keys.WHY_ABSENT
	return ""


## 现在为什么不能领升级 / 休息（"" = 能）
static func busy(s: Dictionary) -> String:
	var L: Variant = Mod50Keys.ledger()
	var led: Dictionary = s["s50"]["ledger"]
	var st := String(L.stage(led))
	if st in FREE_STAGES:
		return ""
	if st == "done" and String(L.enc(led)["outcome"]) == "stay":
		return ""
	return st


static func _with(s0: Dictionary, r: Dictionary, write_ok: bool, rec31: Variant = null) -> Dictionary:
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r.get("res", {}))
	if not write_ok:
		return _no(s0, X_WRITE)
	var s := s0.duplicate(true)
	s["s50"]["ledger"] = r["state"]
	if rec31 != null:
		s["s50"]["rec31"] = rec31
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["left"] = int(s["s50"]["ledger"]["left"])
	res["cap"] = int(s["s50"]["ledger"]["cap"])
	return _ok(s, res)


static func _gate(s: Dictionary, cfg: Mod57Config) -> String:
	var w := _absent(s, cfg)
	if w != "":
		return w
	var b := busy(s)
	return "" if b == "" else X_BUSY


## 背包：开一次普通升级（Mod31Ledger.open_up，供选按 card.* 过滤；留一手只在首次实付之后开的升级里出现）
static func offer(s0: Dictionary, cfg: Mod57Config, up_id: String, ctx: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	var w := _gate(s0, cfg)
	if w != "":
		return _no(s0, w, {"stage": busy(s0)} if w == X_BUSY else {})
	return _with(s0, Mod63Keys.m31().open_up(s0["s50"]["ledger"], cfg.c50.c31, up_id, ctx), write_ok)


## 背包：选牌（Mod31Ledger.pick；关着的牌拒 disabled，升级仍开着）
static func pick(s0: Dictionary, cfg: Mod57Config, up_id: String, card: String, req: String, write_ok: bool = true) -> Dictionary:
	var w := _gate(s0, cfg)
	if w != "":
		return _no(s0, w, {"stage": busy(s0)} if w == X_BUSY else {})
	return _with(s0, Mod63Keys.m31().pick(s0["s50"]["ledger"], cfg.c50.c31, up_id, card, req), write_ok)


static func skip(s0: Dictionary, cfg: Mod57Config, up_id: String, write_ok: bool = true) -> Dictionary:
	var w := _gate(s0, cfg)
	if w != "":
		return _no(s0, w, {"stage": busy(s0)} if w == X_BUSY else {})
	return _with(s0, Mod63Keys.m31().skip(s0["s50"]["ledger"], up_id), write_ok)


## 休息结算 [param settle_id]（Mod31Ledger.rest：补次开 = 原 rest 给回 1 到上限；关 = 不给、不写账本、号记已消费）
static func rest(s0: Dictionary, cfg: Mod57Config, settle_id: String, cancelled: bool = false, write_ok: bool = true) -> Dictionary:
	var w := _gate(s0, cfg)
	if w != "":
		return _no(s0, w, {"stage": busy(s0)} if w == X_BUSY else {})
	var r: Dictionary = Mod63Keys.m31().rest(s0["s50"]["ledger"], cfg.c50.c31, s0["s50"]["rec31"], settle_id, cancelled)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r.get("res", {}))
	if not write_ok:
		return _no(s0, X_WRITE)
	var s := s0.duplicate(true)
	s["s50"]["ledger"] = r["state"]
	s["s50"]["rec31"] = r["rec"]
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["why_off"] = String(r["why"])
	res["left"] = int(s["s50"]["ledger"]["left"])
	res["cap"] = int(s["s50"]["ledger"]["cap"])
	return _ok(s, res)


# 选单 / 偷取 / 选物 / 整理 / 战斗结束 / 换敌：原样交 MOD-57
static func look(s: Dictionary, cfg: Mod57Config, act: String, req: String, enc: Dictionary = {}) -> Dictionary:
	return Mod57Menu.look(s, cfg, act, req, enc)


static func go(s: Dictionary, cfg: Mod57Config, plan: Dictionary, req: String, enc: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	return Mod57Menu.go(s, cfg, plan, req, enc, write_ok)


static func take(s: Dictionary, hand: int, uid: int, write_ok: bool = true) -> Dictionary:
	return Mod57Menu.pick(s, hand, uid, write_ok)


static func tidied(s: Dictionary) -> Dictionary:
	return Mod57Menu.tidied(s)


static func battle_over(s: Dictionary, won: bool) -> Dictionary:
	return Mod57Menu.battle_over(s, won)


static func face(s: Dictionary, which: String) -> Dictionary:
	return Mod57Menu.face(s, which)


## 可比事实：MOD-57 facts + 账本请求次数、首次实付序号、升级记录、休息记录
static func facts(s: Dictionary) -> Dictionary:
	var f := Mod57Menu.facts(s)
	var led: Dictionary = s["s50"]["ledger"]
	var acts := {}
	for line in led.get("hist", []):
		var k := String((line as Array)[0])
		acts[k] = int(acts.get(k, 0)) + 1
	var ups: Array = []
	for id in led.get("up_order", []):
		var r: Dictionary = led["ups"][id]
		ups.append([String(id), String(r["state"]), String(r["pick"]), (r["offer"] as Array).has("keep")])
	f["acts"] = acts
	f["first_spend_up"] = int(led.get("first_spend_up", -1))
	f["keep"] = int(led.get("keep", 0))
	f["ups"] = ups
	f["rests"] = (led.get("rests", []) as Array).duplicate()
	f["rests_off"] = (s["s50"]["rec31"].get("rests_off", []) as Array).duplicate()
	f["busy"] = busy(s)
	return f

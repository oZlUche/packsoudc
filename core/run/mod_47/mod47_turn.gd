## MOD-47 A1：行动选单与扣次共用 [P07ActionLedger] 的同一份状态。选单快照（Mod30Choice.view / intent / check 用的那份）
## 每次都从账本现读：敌人（遭遇的敌人键）、遭遇号、阶段、对该敌已偷手数、本遭遇已偷与格数、已知空、余量与上限；
## 页面种类、持牌、技能、负重等账本没有的事实由调用方在 ctx 里给。
##
## 提交顺序：同一已结请求（账本 done 里有这个号）先交原账本回第一次结果（换遭遇的旧号 = stale）；不进账本的返回类动作
## （总开关关着的旧版「退回」）同号回本层记下的第一次；然后 Mod30Choice.check 复核动作、费用、概率、对象与遭遇，
## 再用原账本 why_not 复核资格，最后只由 [method P07ActionLedger.request] 按凭据里的遭遇号、页版本、手序记一次实付，
## 预设的命中 / 失手、留下 / 开战照请求带来，本层不掷点，也不再走选单演练自己的扣次。写入失败 = 原账本 attempt：旧状态不动、可重试。
## 选物、整理、丢弃、战后、求饶收尾不看行动开关；升级、选牌、休息交 [Mod31Ledger]。
class_name Mod47Turn
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")

const X_NO_ENC := "mod47:no_encounter"
const A_RETREAT := "retreat"
const LEDGER_ACTS: Array[String] = ["ambush", "steal", "slip", "free", "flee", "chaos", "fight", "feint", "haggle"]

## 账本阶段 → 选单阶段（求饶 / 没有遭遇在选单上 = 已结束）
const STAGES := {L.ST_ARRIVE: "arrive", L.ST_PICK: "pick", L.ST_TIDY: "tidy", L.ST_BACK: "back", L.ST_FORCED: "forced",
	L.ST_DONE: "done", L.ST_RANSOM: "done", L.ST_NONE: "done"}
## ctx 里可给的选单事实（账本没有的）
const CTX_KEYS: Array[String] = ["on", "kind", "prev_step", "fight_why", "has_skill", "skill_why", "flee_base", "flee_bonus",
	"weight", "capacity", "load_on", "cards", "tread", "insight", "probe", "foe_shown", "foe_hp", "hp_fraction"]


static func fresh_rec() -> Dictionary:
	return {"rests_off": [], "outside": {}}


static func _choice() -> Variant:
	return Mod47Keys.m30(Mod47Keys.M30_CHOICE)


#region 选单
## 选单快照（从账本现读）。ctx.on 缺省 = 新版（true）
static func snapshot(s: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var e := L.enc(s)
	var foe := L.enemy(s)
	var d := {"on": true, "role": String(s.get("role", L.ANDREUS)), "stage": String(STAGES.get(L.stage(s), "done")),
		"left": int(s["left"]), "cap": int(s["cap"]), "enemy_hands": int(foe.get("hands", 0)), "stolen": int(e["stolen"]),
		"cells": int(e["cells"]), "known_empty": bool(foe.get("known_empty", false)),
		"enemy_id": String(e["enemy"]), "enc_no": int(e["no"])}
	for k in CTX_KEYS:
		if ctx.has(k):
			d[k] = ctx[k]
	return d


static func view(s: Dictionary, cfg: Mod47Config, ctx: Dictionary = {}) -> Dictionary:
	if not cfg.ready30():
		return {"why": Mod47Keys.WHY_ABSENT, "rows": [], "left": int(s["left"]), "cap": int(s["cap"]), "acts": 0, "off": {}}
	var v: Dictionary = _choice().view(snapshot(s, ctx), cfg.c30)
	v["why"] = ""
	return v


static func ids(s: Dictionary, cfg: Mod47Config, ctx: Dictionary = {}) -> Array:
	if not cfg.ready30():
		return []
	return _choice().ids(snapshot(s, ctx), cfg.c30)


## 显示时的意图凭据（不能选 = {}）：Mod30 凭据 + 账本页版本 ver + 手序 hand
static func intent(s: Dictionary, cfg: Mod47Config, ctx: Dictionary, id: String) -> Dictionary:
	if not cfg.ready30():
		return {}
	var it: Dictionary = _choice().intent(snapshot(s, ctx), cfg.c30, id)
	if not it.is_empty():
		it["ver"] = int(s["ver"])
		it["hand"] = L.next_hand(s)
	return it
#endregion


#region 提交
static func _base(s: Dictionary, act: String) -> Dictionary:
	return {"act": act, "cost": 0, "enc": int(L.enc(s)["no"]), "at": int(s["ver"]), "hand": -1, "outcome": L.O_REFUSED,
		"left": int(s["left"]), "cap": int(s["cap"]), "replay": false, "ledger": true}


## 提交意图 [param it]。[param q]：req（请求号）、input（预设结果 hit / miss / stay / battle / deal / no_deal）、item、cells、
## empty；write_ok（缺省 true；false = 账本写入失败，旧状态不动）。返回 {ok, why, state, res, rec}
static func submit(s0: Dictionary, cfg: Mod47Config, rec0: Dictionary, ctx: Dictionary, it: Dictionary, q: Dictionary) -> Dictionary:
	var rec := rec0.duplicate(true)
	var act := String(it.get("id", ""))
	var req := String(q.get("req", ""))
	var r: Dictionary
	if not cfg.ready30():
		r = L._no(s0, Mod47Keys.WHY_ABSENT, _base(s0, act))
	elif req == "":
		r = L._no(s0, L.X_BAD, _base(s0, act))
	elif (s0["done"] as Dictionary).has(req):
		r = L.request(s0, {"req": req})
	elif (rec["outside"] as Dictionary).has(req):
		var first: Dictionary = (rec["outside"][req] as Dictionary).duplicate(true)
		first["replay"] = true
		r = {"ok": true, "why": "", "state": s0, "res": first}
	else:
		r = _fresh(s0, cfg, rec, ctx, it, q)
	r["rec"] = rec
	return r


static func _fresh(s0: Dictionary, cfg: Mod47Config, rec: Dictionary, ctx: Dictionary, it: Dictionary, q: Dictionary) -> Dictionary:
	var act := String(it.get("id", ""))
	var req := String(q.get("req", ""))
	var snap := snapshot(s0, ctx)
	var w := String(_choice().check(snap, cfg.c30, it))
	if w != "":
		return L._no(s0, w, _base(s0, act))
	if int(it.get("ver", -1)) != int(s0["ver"]) or int(it.get("hand", -1)) != L.next_hand(s0):
		return L._no(s0, L.X_STALE, _base(s0, act))
	if not act in LEDGER_ACTS:
		# 不进账本的返回类动作（旧版退回）：只记本层，同号回第一次
		var res := _base(s0, act)
		res["outcome"] = "step"
		res["ledger"] = false
		res["ok"] = true
		res["why"] = ""
		(rec["outside"] as Dictionary)[req] = res.duplicate(true)
		return {"ok": true, "why": "", "state": s0, "res": res}
	if L.stage(s0) == L.ST_NONE:
		return L._no(s0, X_NO_ENC, _base(s0, act))
	var lw := L.why_not(s0, act)
	if lw != L.X_OK:
		return L._no(s0, lw, _base(s0, act))
	var step := L.request(s0, {"req": req, "enc": int(it.get("enc", -1)), "ver": int(it["ver"]), "act": act,
		"hand": L.next_hand(s0), "input": String(q.get("input", "")), "item": String(q.get("item", "")),
		"cells": int(q.get("cells", 1)), "empty": bool(q.get("empty", false))})
	step = L.attempt(s0, step, bool(q.get("write_ok", true)))
	(step["res"] as Dictionary)["ledger"] = true
	return step
#endregion


#region 收尾（不看行动开关）
static func took(s0: Dictionary) -> Dictionary:
	return L.took(s0)


static func tidied(s0: Dictionary) -> Dictionary:
	return L.tidied(s0)


static func dropped(s0: Dictionary, item: String) -> Dictionary:
	return L.dropped(s0, item)


static func battle_over(s0: Dictionary, won: bool) -> Dictionary:
	return L.battle_over(s0, won)


static func ransom_done(s0: Dictionary) -> Dictionary:
	return L.ransom_done(s0)
#endregion


#region 升级与休息（MOD-31）
static func open_up(s0: Dictionary, cfg: Mod47Config, up_id: String, ctx: Dictionary = {}) -> Dictionary:
	return Mod31Ledger.open_up(s0, cfg.c31, up_id, ctx)


static func pick(s0: Dictionary, cfg: Mod47Config, up_id: String, card: String, req: String, ctx: Dictionary = {}) -> Dictionary:
	return Mod31Ledger.pick(s0, cfg.c31, up_id, card, req, ctx)


## 休息：Mod31Ledger.rest（补次关着不给回、本号记下，之后再开同号不补）。{ok, why, state, res, rec}
static func rest(s0: Dictionary, cfg: Mod47Config, rec0: Dictionary, settle_id: String, cancelled: bool = false) -> Dictionary:
	var r := Mod31Ledger.rest(s0, cfg.c31, {"rests_off": (rec0.get("rests_off", []) as Array).duplicate()}, settle_id, cancelled)
	var rec := rec0.duplicate(true)
	rec["rests_off"] = (r["rec"] as Dictionary)["rests_off"]
	r["rec"] = rec
	return r
#endregion

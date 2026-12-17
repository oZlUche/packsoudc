## MOD-57：行动选单到真实偷取池的一次确认。选单的行、资格与原因全是原选单（经 Mod30Choice.rows / intent / check），
## 偷取的报价、判定、付款与选物全是 MOD-50（Mod50Flow.quote / steal / pick / tidied）。本层只把两段接成一次：
## - 选单快照：[method snap] 用账本与池的实况（阶段、余次、手序、已偷、已知空、踩点、洞察）加本次遭遇事实拼成原选单的快照；
## - 显示：偷取那一行的概率与费用换成同一份 50 报价（模板概率只用于资格复核，不展示）；不给种子、下一掷与未揭实例；
## - 确认：[method go] 先绑存档、趟、敌、遭遇、手序、账本版本、报价戳与请求号（变了拒 [constant X_STALE] 带新方案），
##   再交 Mod30Choice.check 只验资格（关 action.steal = disabled），最后只由 Mod50Flow.steal 判定与付款一次；
##   不调 Mod30Choice.submit、不调原演练、不调 MOD-47；
## - 已付之后的选物与整理照走 MOD-50（不归行动开关）；同号再发 = 首次回执；换敌或跨遭遇拒。
## 状态 {v, s50, rec}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod57Menu
extends RefCounted

const V := 1
const ACT_STEAL := "steal"
const X_STALE := "mod57:stale"
const X_REQ := "mod57:req_mismatch"
const X_STEAL_OFF := "mod57:steal_off"
const X_POOL_ACT := "mod57:pool_act"
## 选单上不碰池、只交账本一次的行动
const LEDGER_ACTS: Array[String] = ["fight", "free", "slip", "flee", "feint", "ambush"]
## 报价里不进玩家方案的键（只留显示与确认需要的数）
const SHOWN: Array[String] = ["hand", "pct", "base", "left", "cap", "eye", "shown", "insight", "eff_case", "mark_tier", "busy"]

const BLOCKED := [
	{"at": "the action page shows the template steal chance (P07ActionChoice.steal_pct) and submits through the practice",
		"need": "the page row and the confirm both come from one Mod50Flow.quote; Mod57Menu.view / look / go"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _c() -> Variant:
	return Mod57Keys.get_script_at(Mod57Keys.M30_CHOICE)


static func _menu_absent(s: Dictionary, cfg: Mod57Config) -> String:
	if not Mod57Keys.has30() or cfg.c30 == null:
		return Mod57Keys.WHY_ABSENT
	if not Mod57Keys.has50() or (s.get("s50", {}).get("ledger", {}) as Dictionary).is_empty():
		return Mod50Keys.WHY_ABSENT
	return ""


## 新的一趟：MOD-50 开局（两份踩点等），本层回执空
static func open(save: String, trip: String, cfg: Mod57Config, picks: Array = [], insight: bool = true, eye: bool = true,
		marks: int = 0, sd: int = -1, entries: Variant = null) -> Dictionary:
	var o := Mod50Flow.open(save, trip, cfg.c50, picks, insight, eye, marks, sd, entries)
	var s := {"v": V, "s50": o["state"], "rec": {}}
	if not bool(o["ok"]):
		return _no(s, String(o["why"]))
	return _ok(s, o["res"])


static func _stage(st: String) -> String:
	match st:
		"none":
			return "done"
		"ransom":
			return "forced"
	return st


## 原选单快照：账本与池的实况 + 本次遭遇事实 [param enc]（kind、fight_why、has_skill、foe_hp、cards、weight…）
static func snap(s: Dictionary, enc: Dictionary = {}) -> Dictionary:
	var L: Variant = Mod50Keys.ledger()
	var s50: Dictionary = s["s50"]
	var led: Dictionary = s50["ledger"]
	var e: Dictionary = L.enc(led)
	var foe: Dictionary = L.enemy(led)
	var th: Dictionary = Mod50Flow.view(s50)
	var d := {"on": true, "role": String(led.get("role", "andreus")), "kind": "battle", "stage": _stage(String(e["stage"])),
		"left": int(led["left"]), "cap": int(led["cap"]), "enemy_hands": int(foe.get("hands", 0)), "stolen": int(e.get("stolen", 0)),
		"cells": int(e.get("cells", 0)), "known_empty": bool(foe.get("known_empty", false)), "tread": int(th.get("case", 0)),
		"insight": 1 if bool(th.get("insight", false)) else 0, "enemy_id": String(e["enemy"]), "enc_no": int(e["no"])}
	for k in enc:
		d[k] = enc[k]
	return d


static func _where(s: Dictionary) -> String:
	var L: Variant = Mod50Keys.ledger()
	var e: Dictionary = L.enc(s["s50"]["ledger"])
	return "%s@%s@%s@%d" % [String(s["s50"]["save"]), String(s["s50"]["trip"]), String(e["enemy"]), int(e["no"])]


## 50 报价里玩家能看的部分
static func shown_of(q: Dictionary) -> Dictionary:
	var out := {}
	for k in SHOWN:
		if q.has(k):
			out[k] = q[k]
	return out


## 整页：原选单（关着的项不列）的行，可选的偷取一行概率换成 50 报价，不能选的一行不报率
static func view(s: Dictionary, cfg: Mod57Config, enc: Dictionary = {}) -> Dictionary:
	var w := _menu_absent(s, cfg)
	if w != "":
		return {"why": w, "rows": []}
	var d := snap(s, enc)
	var rows: Array = []
	var q := Mod50Flow.quote(s["s50"], cfg.c50)
	for r0 in _c().rows(d, cfg.c30):
		var r: Dictionary = (r0 as Dictionary).duplicate(true)
		if String(r["id"]) == ACT_STEAL:
			if String(r["why"]) == "" and String(q["why"]) == "":
				r["pct"] = int(q["pct"])
				r["quote"] = shown_of(q)
			else:
				r["pct"] = -1     # 不能选的一行不报率（模板率与下一手报价都不露）
				if String(r["why"]) == "":
					r["why"] = String(q["why"])
		rows.append(r)
	var L: Variant = Mod50Keys.ledger()
	var led: Dictionary = s["s50"]["ledger"]
	return {"why": "", "rows": rows, "left": int(led["left"]), "cap": int(led["cap"]), "stage": String(L.stage(led))}


## 显示时的方案（不能选 = {"why": 原因}）：原选单凭据（只验资格）+ 本层绑定 + 偷取时的 50 报价
static func look(s: Dictionary, cfg: Mod57Config, act: String, req: String, enc: Dictionary = {}) -> Dictionary:
	var w := _menu_absent(s, cfg)
	if w != "":
		return {"why": w, "id": act}
	var C: Variant = _c()
	var d := snap(s, enc)
	var it30: Dictionary = C.intent(d, cfg.c30, act)
	if it30.is_empty():
		return {"why": String(C.why(d, cfg.c30, act)), "id": act}
	var L: Variant = Mod50Keys.ledger()
	var led: Dictionary = s["s50"]["ledger"]
	var plan := {"why": "", "id": act, "req": req, "where": _where(s), "hand": int(L.next_hand(led)), "ledger_ver": int(led["ver"]),
		"cost": int(it30["cost"]), "it30": it30, "quote": {}, "shown": {}, "stamp": ""}
	if act == ACT_STEAL:
		var q := Mod50Flow.quote(s["s50"], cfg.c50)
		if String(q["why"]) != "":
			return {"why": String(q["why"]), "id": act}
		plan["quote"] = q
		plan["shown"] = shown_of(q)
		plan["stamp"] = String(q["stamp"])
	plan["bind"] = "%s@%d@%d@%s@%s" % [plan["where"], plan["hand"], plan["ledger_ver"], plan["stamp"], req]
	return plan


## 确认 [param plan]（显示时的方案），请求号 [param req]；[param write_ok] 存档写入是否成功
static func go(s0: Dictionary, cfg: Mod57Config, plan: Dictionary, req: String, enc: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	var w := _menu_absent(s0, cfg)
	if w != "":
		return _no(s0, w, {"pay": 0})
	var rec: Dictionary = s0["rec"]
	if rec.has(req):
		var seen: Dictionary = rec[req]
		if String(seen["where"]) != _where(s0):
			return _no(s0, X_STALE, {"pay": 0})
		var again := seen.duplicate(true)
		again["replay"] = true
		return _ok(s0, again)
	if String(plan.get("req", "")) != req:
		return _no(s0, X_REQ, {"pay": 0})
	var act := String(plan.get("id", ""))
	var L: Variant = Mod50Keys.ledger()
	var led: Dictionary = s0["s50"]["ledger"]
	var w30 := String(_c().check(snap(s0, enc), cfg.c30, plan.get("it30", {})))
	if w30 != "":
		return _no(s0, w30, {"pay": 0})
	if String(plan.get("where", "")) != _where(s0) or int(plan.get("hand", -1)) != int(L.next_hand(led)) \
			or int(plan.get("ledger_ver", -1)) != int(led["ver"]):
		return _no(s0, X_STALE, {"pay": 0, "fresh": look(s0, cfg, act, req, enc)})
	var s := s0.duplicate(true)
	var r := {}
	if act == ACT_STEAL:
		r = Mod50Flow.steal(s0["s50"], cfg.c50, plan["quote"], write_ok)
		if not bool(r["ok"]):
			var res0: Dictionary = (r["res"] as Dictionary).duplicate(true)
			if String(r.get("why", "")) == "stale" or String(r.get("why", "")) == Mod50Flow.X_STALE:
				res0["fresh"] = look(s0, cfg, act, req, enc)
			s["s50"] = r["state"]     # 空池：账本与池按原服务记已知空（写失败时原服务已回原状态）
			return _no(s, String(r["why"]), res0)
	elif act in LEDGER_ACTS:
		r = Mod50Flow.act(s0["s50"], act, req)
		if not bool(r["ok"]):
			return _no(s0, String(r["why"]), r["res"])
	else:
		return _no(s0, X_POOL_ACT, {"pay": 0})
	s["s50"] = r["state"]
	var out: Dictionary = (r["res"] as Dictionary).duplicate(true)
	out["act"] = act
	out["req57"] = req
	out["where"] = String(plan["where"])
	out["replay"] = false
	(s["rec"] as Dictionary)[req] = out
	return _ok(s, out)


static func _wrap(s0: Dictionary, r: Dictionary) -> Dictionary:
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r.get("res", {}))
	var s := s0.duplicate(true)
	s["s50"] = r["state"]
	return _ok(s, r["res"])


## 已付之后的选物（不归行动开关）
static func pick(s0: Dictionary, hand: int, uid: int, write_ok: bool = true) -> Dictionary:
	return _wrap(s0, Mod50Flow.pick(s0["s50"], hand, uid, write_ok))


static func tidied(s0: Dictionary) -> Dictionary:
	return _wrap(s0, Mod50Flow.tidied(s0["s50"]))


static func battle_over(s0: Dictionary, won: bool) -> Dictionary:
	return _wrap(s0, Mod50Flow.battle_over(s0["s50"], won))


static func face(s0: Dictionary, which: String) -> Dictionary:
	return _wrap(s0, Mod50Flow.face(s0["s50"], which))


## 没有行动选单时的独立演练：原池照走，但关着（或坏值）的偷取不绕过
static func practice(s0: Dictionary, cfg: Mod57Config, write_ok: bool = true) -> Dictionary:
	var off := cfg.steal_off()
	if off != "":
		return _no(s0, X_STEAL_OFF, {"pay": 0, "off": off})
	var q := Mod50Flow.quote(s0["s50"], cfg.c50)
	var r := Mod50Flow.steal(s0["s50"], cfg.c50, q if String(q.get("why", "")) == "" else {}, write_ok)
	var s := s0.duplicate(true)
	s["s50"] = r["state"]
	return {"ok": bool(r["ok"]), "why": String(r["why"]), "state": s, "res": r["res"]}


## 可比事实：MOD-50 facts + 本层回执数
static func facts(s: Dictionary) -> Dictionary:
	var f := Mod50Flow.facts(s["s50"])
	f["rec57"] = (s["rec"] as Dictionary).keys()
	return f

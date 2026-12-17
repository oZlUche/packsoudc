## MOD-50：一手取物 = 一次判定 + 一笔支出，两边（MOD-42 的池与 L2-14 的共享账本）同一次提交。
## - 份数：升级供选与选牌走 Mod31Ledger（关着的牌只停供选，已持份数不撤），踩点份数取账本 case_count；
## - 报价：MOD-42 报价的余量换成账本余次，另绑存档、趟、敌、遭遇、手序、账本版本与请求号，戳变了拒 [constant X_STALE]；
## - 确认：在隔离副本上调 Mod42Turn.steal 一次（判定只在这里），再按实际命中、失手或空池交 P07ActionLedger.request
##   一次（账本不再掷）。池里的 left 只是同一笔支出的镜像：核对 pay = cost、两边余量与阶段一致后才一起换上；
##   空池按原服务只记已知空，不花次数；写失败两边都回原状态，同一请求可再发；
## - 同号已判定：按首次回执重放，不调服务；换敌或跨遭遇的旧号拒。
## 状态 {v, save, trip, ledger, theft, rec31, receipts, bag}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod50Flow
extends RefCounted

const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const V := 1
const X_STALE := "mod50:stale"
const X_HAND := "mod50:hand_mismatch"
const X_SPLIT := "mod50:split"
const X_WRITE := "write"
const X_NO_TURN := "mod50:no_turn"

const BLOCKED := [
	{"at": "P07ActionLedger.request takes the steal outcome as a fixed input and Mod42Turn.steal keeps its own left",
		"need": "the steal host calls Mod50Flow.steal (one roll in Mod42Turn on a copy, one ledger request) instead of either alone"},
	{"at": "Mod42Turn.fresh takes case copies once",
		"need": "the host re-reads P07ActionLedgerCards.case_count before each quote (Mod50Flow does on the copy)"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func enemy_key(s: Dictionary, which: String) -> String:
	return "%s:%s:%s" % [String(s["save"]), String(s["trip"]), which]


## 新的一趟：账本 3/3，按 [param picks] 依次开升级并选牌（经 Mod31Ledger），然后进 E1 的遭遇。
## [param insight] 目标有洞察，[param eye] 持眼力，[param sd] / [param entries] 同 Mod42Turn.fresh
static func open(save: String, trip: String, cfg: Mod50Config, picks: Array = [], insight: bool = true, eye: bool = true,
		marks: int = 0, sd: int = -1, entries: Variant = null) -> Dictionary:
	var empty := {"v": V, "save": save, "trip": trip, "ledger": {}, "theft": {}, "rec31": {}, "receipts": {}, "bag": []}
	if not Mod50Keys.present() or cfg.c31 == null:
		return _no(empty, Mod50Keys.WHY_ABSENT)
	var L: Variant = Mod50Keys.ledger()
	var M31: Variant = Mod50Keys.m31_ledger()
	var C: Variant = Mod50Keys.cards()
	var led: Dictionary = L.fresh("%s:%s" % [save, trip])
	var ups: Array = []
	for i in picks.size():
		var up_id := "%s:%s:up%d" % [save, trip, i]
		var o: Dictionary = M31.open_up(led, cfg.c31, up_id, {"insight": 1 if insight else 0})
		led = o["state"]
		var p: Dictionary = M31.pick(led, cfg.c31, up_id, String(picks[i]), up_id + ":pick")
		ups.append([String(picks[i]), bool(p["ok"]), String(p["why"]), (o["res"]["offer"] as Array).duplicate()])
		if bool(p["ok"]):
			led = p["state"]
	var s := empty.duplicate(true)
	s["rec31"] = M31.fresh_rec()
	s["ledger"] = led
	var e: Dictionary = L.enter(led, enemy_key(s, Mod39Steal.ENEMY))
	s["ledger"] = e["state"]
	var th := Mod42Turn.fresh(int(C.case_count(s["ledger"])), insight, eye, marks, sd, entries)
	th["left"] = int(s["ledger"]["left"])
	s["theft"] = th
	return _ok(s, {"ups": ups, "case": int(C.case_count(s["ledger"])), "left": int(s["ledger"]["left"])})


## 交给 MOD-42 的副本：余量 = 账本余次，份数 = 账本 case_count
static func view(s: Dictionary) -> Dictionary:
	var th: Dictionary = (s["theft"] as Dictionary).duplicate(true)
	var C: Variant = Mod50Keys.cards()
	th["left"] = int(s["ledger"]["left"])
	th["case"] = clampi(int(C.case_count(s["ledger"])), 0, 3)
	return th


## 下一手的报价（只读）。不含未揭物、下一掷、种子
static func quote(s: Dictionary, cfg: Mod50Config) -> Dictionary:
	if not Mod50Keys.present() or cfg.c31 == null or (s["ledger"] as Dictionary).is_empty():
		return {"why": Mod50Keys.WHY_ABSENT}
	var L: Variant = Mod50Keys.ledger()
	var led: Dictionary = s["ledger"]
	var q42 := Mod42Turn.quote(view(s), cfg.c42)
	if String(q42["why"]) != "":
		return {"why": String(q42["why"])}
	var q := q42.duplicate(true)
	q["q42"] = q42.duplicate(true)
	q["save"] = String(s["save"])
	q["trip"] = String(s["trip"])
	q["ledger_enemy"] = String(L.enc(led)["enemy"])
	q["ledger_enc"] = int(L.enc(led)["no"])
	q["ledger_ver"] = int(led["ver"])
	q["ledger_hand"] = int(L.next_hand(led))
	q["ledger_why"] = String(L.why_not(led, L.A_STEAL))
	q["stage"] = String(L.stage(led))
	q["cap"] = int(led["cap"])
	q["req"] = "m50:%s:%s:%s" % [q["save"], q["trip"], String(q42["req"])]
	q["stamp"] = "%s@%s@%s@%d@%d@%d@%s@%s" % [q["save"], q["trip"], q["ledger_enemy"], q["ledger_enc"], q["ledger_hand"],
		q["ledger_ver"], q["req"], String(q42["stamp"])]
	return q


## 确认这一手。[param qt] 玩家确认时看到的报价（空 = 按当前报价）；[param write_ok] 存档写入是否成功
static func steal(s0: Dictionary, cfg: Mod50Config, qt: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	if not Mod50Keys.present() or cfg.c31 == null or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, Mod50Keys.WHY_ABSENT, {"pay": 0})
	var L: Variant = Mod50Keys.ledger()
	var led0: Dictionary = s0["ledger"]
	var req0 := String(qt.get("req", ""))
	if (s0["receipts"] as Dictionary).has(req0):
		var seen: Dictionary = s0["receipts"][req0]
		if int(seen["ledger_enc"]) != int(L.enc(led0)["no"]) or String(seen["facing"]) != String(s0["theft"]["facing"]):
			return _no(s0, X_STALE, {"pay": 0})     # 换敌或跨遭遇：旧号不借原回执
		var again := seen.duplicate(true)
		again["replay"] = true
		return _ok(s0, again)
	var cur := quote(s0, cfg)
	if String(cur["why"]) != "":
		return _no(s0, String(cur["why"]), {"pay": 0})
	if not qt.is_empty() and String(qt.get("stamp", "")) != String(cur["stamp"]):
		return _no(s0, X_STALE, {"fresh": cur, "pay": 0})
	if String(cur["ledger_why"]) != "":
		return _no(s0, String(cur["ledger_why"]), {"pay": 0, "fresh": cur})
	if int(cur["ledger_hand"]) != int(cur["hand"]):
		return _no(s0, X_HAND, {"pay": 0})
	var r42 := Mod42Turn.steal(view(s0), cfg.c42, cur["q42"])
	var lq := {"req": String(cur["req"]), "enc": int(cur["ledger_enc"]), "ver": int(cur["ledger_ver"]), "act": L.A_STEAL,
		"hand": int(cur["hand"])}
	if String(r42["why"]) == H.X_EMPTY:
		lq["empty"] = true
		var le: Dictionary = L.request(led0, lq)
		if String(le["why"]) != L.X_EMPTY:
			return _no(s0, X_SPLIT, {"pay": 0, "ledger": String(le["why"])})
		if not write_ok:
			return _no(s0, X_WRITE, {"pay": 0})
		var se := s0.duplicate(true)
		se["ledger"] = le["state"]
		se["theft"] = r42["state"]
		return _no(se, L.X_EMPTY, {"pay": 0, "cost": 0, "left": int(se["ledger"]["left"]), "known_empty": true})
	if not bool(r42["ok"]):
		return _no(s0, String(r42["why"]), {"pay": 0})
	var t: Dictionary = r42["res"]
	var hit := bool(t["hit"])
	lq["input"] = L.IN_HIT if hit else L.IN_MISS
	lq["item"] = String(cur["q42"]["req"])
	lq["cells"] = 1
	var lr: Dictionary = L.request(led0, lq)
	if not bool(lr["ok"]):
		return _no(s0, String(lr["why"]), {"pay": 0})
	var lres: Dictionary = lr["res"]
	var th: Dictionary = r42["state"]
	var want: String = L.O_PICK if hit else L.O_FORCED
	if int(lres["cost"]) != int(t["pay"]) or int(lres["left"]) != int(th["left"]) or String(lres["outcome"]) != want:
		return _no(s0, X_SPLIT, {"pay": 0, "cost": int(lres["cost"]), "paid": int(t["pay"])})
	var w: Dictionary = L.attempt(led0, lr, write_ok)
	if not bool(w["ok"]):
		return _no(s0, String(w["why"]), {"pay": 0})
	var s := s0.duplicate(true)
	s["ledger"] = lr["state"]
	s["theft"] = th
	var rec := {"req": String(cur["req"]), "q42": String(cur["q42"]["req"]), "facing": String(cur["facing"]),
		"enemy": String(cur["enemy"]), "batch": String(cur["batch"]), "ledger_enc": int(cur["ledger_enc"]),
		"hand": int(t["hand"]), "pct": int(t["pct"]), "roll": int(t["roll"]), "hit": hit, "pay": int(t["pay"]),
		"cost": int(lres["cost"]), "left": int(lres["left"]), "cap": int(lres["cap"]), "outcome": String(lres["outcome"]),
		"stage": String(L.stage(s["ledger"])), "eye": bool(t["eye"]), "eff_case": int(t["eff_case"]),
		"offer": (t["offer"] as Array).duplicate(), "replay": false}
	(s["receipts"] as Dictionary)[String(cur["req"])] = rec
	return _ok(s, rec)


## 第 [param hand] 手里选实例 [param uid]：池按首次回执的批次拿走这一件（另一件留池），账本同步 took（选物 → 整理）
static func pick(s0: Dictionary, hand: int, uid: int, write_ok: bool = true) -> Dictionary:
	if not Mod50Keys.present() or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, Mod50Keys.WHY_ABSENT)
	var L: Variant = Mod50Keys.ledger()
	var p := Mod42Turn.pick(s0["theft"], hand, uid)
	if not bool(p["ok"]):
		return _no(s0, String(p["why"]), p["res"])
	if bool((p["res"] as Dictionary).get("replay", false)):
		return _ok(s0, p["res"])
	var lt: Dictionary = L.took(s0["ledger"])
	if not bool(lt["ok"]):
		return _no(s0, String(lt["why"]))
	if not write_ok:
		return _no(s0, X_WRITE)
	var s := s0.duplicate(true)
	s["theft"] = p["state"]
	s["ledger"] = lt["state"]
	(s["bag"] as Array).append([String(s["theft"]["facing"]), hand, uid])
	var res: Dictionary = (p["res"] as Dictionary).duplicate(true)
	res["stage"] = String(L.stage(s["ledger"]))
	return _ok(s, res)


## 整理完：账本回到页面（下一手可开）
static func tidied(s0: Dictionary) -> Dictionary:
	if not Mod50Keys.present() or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, Mod50Keys.WHY_ABSENT)
	var L: Variant = Mod50Keys.ledger()
	var r: Dictionary = L.tidied(s0["ledger"])
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	return _ok(s, {"stage": String(L.stage(s["ledger"]))})


## 不碰池的动作（应战、假退等）只交账本一次
static func act(s0: Dictionary, what: String, req: String) -> Dictionary:
	if not Mod50Keys.present() or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, Mod50Keys.WHY_ABSENT)
	var L: Variant = Mod50Keys.ledger()
	var led: Dictionary = s0["ledger"]
	var r: Dictionary = L.request(led, {"req": req, "enc": int(L.enc(led)["no"]), "ver": int(led["ver"]), "act": what})
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	return _ok(s, r["res"])


static func battle_over(s0: Dictionary, won: bool) -> Dictionary:
	if not Mod50Keys.present() or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, Mod50Keys.WHY_ABSENT)
	var L: Variant = Mod50Keys.ledger()
	var r: Dictionary = L.battle_over(s0["ledger"], won)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	return _ok(s, r["res"])


## 换到 [param which]：账本开新遭遇、池换敌，两边都成才换
static func face(s0: Dictionary, which: String) -> Dictionary:
	if not Mod50Keys.present() or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, Mod50Keys.WHY_ABSENT)
	var L: Variant = Mod50Keys.ledger()
	var f := Mod42Turn.face(s0["theft"], which)
	if not bool(f["ok"]):
		return _no(s0, String(f["why"]))
	var e: Dictionary = L.enter(s0["ledger"], enemy_key(s0, which))
	if not bool(e["ok"]):
		return _no(s0, String(e["why"]))
	var s := s0.duplicate(true)
	s["theft"] = f["state"]
	s["ledger"] = e["state"]
	return _ok(s, {"facing": which, "enc": int(L.enc(s["ledger"])["no"])})


## 可比事实：池（MOD-42 facts，余量换成账本）、账本、背包
static func facts(s: Dictionary) -> Dictionary:
	var L: Variant = Mod50Keys.ledger()
	var led: Dictionary = s["ledger"]
	var f := Mod42Turn.facts(s["theft"])
	var foe: Dictionary = L.enemy(led)
	return {"pool": f, "left": int(led["left"]), "cap": int(led["cap"]), "spent": int(led["spent"]), "stage": String(L.stage(led)),
		"enc": int(L.enc(led)["no"]), "ver": int(led["ver"]), "hands": int(foe.get("hands", 0)),
		"known_empty": bool(foe.get("known_empty", false)), "done": (led["done"] as Dictionary).keys(),
		"bag": (s["bag"] as Array).duplicate(true), "receipts": (s["receipts"] as Dictionary).size()}

## MOD-61：开战与背包升级共用一份行动账本。MOD-56 原样负责选单（Mod51Start / MOD-30）、乘机份数（Mod53Seize）与开战
## （MOD-41）；原来 s51.prac.left（演练余量）与 s53.ledger（共享账本）各记各的。本层让账本做唯一付款源：
## - 投影：每次显示 / 确认前，把演练的余量与上限设成账本的（[method project]），演练只是镜像；
## - 确认（[method go]）：在投影副本上调 Mod56Start.go；成功后同一副本里向账本交 P07ActionLedger.request 的 A_AMBUSH /
##   A_FIGHT 一次（账本这一场没开就先 enter 同一个敌人）。核行动、费用、敌人、份数、战斗结果、两边余量都对上才整体写入；
##   任何一步不成 = 零改动。一次开战只扣一次；
## - 结束（[method end]）：Mod56Start.end 解锁背包，同时账本 battle_over 结一次战果；同一场再结 = 拒；
## - 背包供选 / 选牌照走 Mod56Start.offer / pick（MOD-53 → MOD-31 → 同一份账本），战中仍拒；
## - 付款源（账本 / MOD-53）不在：偷袭拒 [constant Mod61Keys.WHY_PAYER]，不让演练余量虚付；普通迎战不花钱，照走、0 份。
## 状态 {v, s56, ends}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod61Battle
extends RefCounted

const V := 1
const X_LEDGER := "mod61:ledger"       # 账本拒收（原因见 ledger_why）
const X_MIRROR := "mod61:mirror"       # 账本与开战回执对不上（费用 / 余量 / 份数 / 结果）
const X_ENEMY := "mod61:enemy"         # 账本这一场的敌人与选单的不是同一个
const X_WRITE := "mod61:write"         # 写入失败，旧状态不动
const X_ABSENT := Mod51Keys.WHY_ABSENT

const BLOCKED := [
	{"at": "Mod56Start keeps s51.prac.left (practice) and s53.ledger (shared) apart; Mod51Start.go charges the practice only",
		"need": "the host confirms only through Mod61Battle.go, which projects the ledger onto the practice and charges the ledger once"},
	{"at": "Mod56Start.end unlocks the pack but the ledger's encounter stays at battle",
		"need": "the fight host closes through Mod61Battle.end(req, won), which also settles P07ActionLedger.battle_over once"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	var r := res.duplicate(true)
	if not r.has("cost"):
		r["cost"] = 0
	return {"ok": false, "why": why, "state": s, "res": r}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func open(save: String, trip: String, cfg: Mod56Config, opts: Dictionary = {}) -> Dictionary:
	var o := Mod56Start.open(save, trip, cfg, opts)
	var st := {"v": V, "s56": o["state"], "ends": {}}
	if not bool(o["ok"]):
		return _no(st, String(o["why"]))
	var res: Dictionary = (o["res"] as Dictionary).duplicate(true)
	res["payer"] = has_payer(st)
	res["left"] = int(project(st["s56"])["s51"]["prac"]["left"])
	return _ok(st, res)


## 共享账本（不在 = {}）
static func ledger_of(s56: Dictionary) -> Dictionary:
	if not Mod61Keys.payer():
		return {}
	return (s56.get("s53", {}) as Dictionary).get("ledger", {})


static func has_payer(st: Dictionary) -> bool:
	return not ledger_of(st.get("s56", {})).is_empty()


## 演练余量 / 上限镜像账本（副本）；付款源不在 = 原样
static func project(s56: Dictionary) -> Dictionary:
	var s := s56.duplicate(true)
	var led := ledger_of(s56)
	if led.is_empty() or (s.get("s51", {}) as Dictionary).get("prac", {}).is_empty():
		return s
	var p: Dictionary = s["s51"]["prac"]
	p["left"] = int(led["left"])
	p["cap"] = int(led["cap"])
	return s


static func enemy_key(s56: Dictionary) -> String:
	var p: Dictionary = s56["s51"]["prac"]
	return "%s@%s@%d" % [String(s56["save"]), String(s56["trip"]), int(p["enemy"]["inst"])]


static func _put(st: Dictionary, s56: Dictionary) -> Dictionary:
	var out := st.duplicate(true)
	out["s56"] = s56
	return out


## 背包：开一次普通升级（Mod56Start.offer，经 MOD-53 / MOD-31 写同一份账本）
static func offer(st: Dictionary, cfg: Mod56Config, up_id: String) -> Dictionary:
	var r := Mod56Start.offer(st["s56"], cfg, up_id)
	return {"ok": r["ok"], "why": r["why"], "state": _put(st, r["state"]) if bool(r["ok"]) else st, "res": r["res"]}


## 背包：选牌（Mod56Start.pick）
static func pick(st: Dictionary, cfg: Mod56Config, up_id: String, card: String, req: String) -> Dictionary:
	var r := Mod56Start.pick(st["s56"], cfg, up_id, card, req)
	return {"ok": r["ok"], "why": r["why"], "state": _put(st, r["state"]) if bool(r["ok"]) else st, "res": r["res"]}


## 显示方案：Mod56Start.look 在投影上 + ledger_left、payer；付款源不在时偷袭 = {"why": payer_absent}
static func look(st: Dictionary, cfg: Mod56Config, act: String, q: Dictionary = {}) -> Dictionary:
	if not has_payer(st) and act == Mod51Start.A_AMBUSH and Mod61Keys.present():
		return {"why": Mod61Keys.WHY_PAYER, "id": act}
	var it := Mod56Start.look(project(st["s56"]), cfg, act, q)
	var led := ledger_of(st["s56"])
	it["payer"] = not led.is_empty()
	it["ledger_left"] = int(led.get("left", -1))
	return it


## 确认 [param it]，请求号 [param req]；[param q] 交 Mod56Start.go（不收 wait）。返回 res = 56 的回执 + ledger_left、ledger_cost
static func go(st: Dictionary, cfg: Mod56Config, it: Dictionary, req: String, q: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	if not Mod61Keys.present():
		return _no(st, X_ABSENT)
	var s56: Dictionary = st["s56"]
	var pre := project(s56)
	if (s56.get("fights", {}) as Dictionary).has(req):
		var again := Mod56Start.go(pre, cfg, it, req, q)
		return {"ok": again["ok"], "why": again["why"], "state": st, "res": again["res"]}
	var act := String(it.get("id", ""))
	var led := ledger_of(s56)
	if led.is_empty():
		if act == Mod51Start.A_AMBUSH:
			return _no(st, Mod61Keys.WHY_PAYER)
		var free := Mod56Start.go(s56, cfg, it, req, q)
		if not bool(free["ok"]):
			return _no(st, String(free["why"]), free["res"])
		if not write_ok:
			return _no(st, X_WRITE)
		return _ok(_put(st, free["state"]), free["res"])
	var r := Mod56Start.go(pre, cfg, it, req, q)
	if not bool(r["ok"]):
		return _no(st, String(r["why"]), r["res"])
	var rec: Dictionary = (r["res"] as Dictionary).duplicate(true)
	var s2: Dictionary = r["state"]
	var L: Variant = Mod61Keys.ledger()
	var key := enemy_key(pre)
	var stage := String(L.stage(led))
	if stage == Mod61Keys.ST_NONE or stage == Mod61Keys.ST_DONE and String(L.enc(led)["outcome"]) == Mod61Keys.O_STAY:
		var en: Dictionary = L.enter(led, key)
		if not bool(en["ok"]):
			return _no(st, X_LEDGER, {"ledger_why": String(en["why"])})
		led = en["state"]
	if String(L.enc(led)["enemy"]) != key:
		return _no(st, X_ENEMY, {"ledger_enemy": String(L.enc(led)["enemy"]), "enemy": key})
	var e: Dictionary = L.enc(led)
	var lq := {"req": "mod61:%d:%s" % [int(e["no"]), req], "enc": int(e["no"]), "ver": int(led["ver"]), "act": String(rec["act"])}
	var lr: Dictionary = L.request(led, lq)
	if not bool(lr["ok"]):
		return _no(st, X_LEDGER, {"ledger_why": String(lr["why"])})
	var led2: Dictionary = lr["state"]
	var lres: Dictionary = lr["res"]
	var after := int(s2["s51"]["prac"]["left"])
	var C: Variant = Mod56Keys.get_script_at(Mod56Keys.M53_SEIZE)
	var held_now := int(C.copies({"ledger": led2}))
	if int(lres["cost"]) != int(rec["cost"]) or String(lres["outcome"]) != String(rec["outcome"]) or int(led2["left"]) != after \
			or held_now != int(rec["held"]):
		return _no(st, X_MIRROR, {"ledger": [int(lres["cost"]), String(lres["outcome"]), int(led2["left"]), held_now],
			"start": [int(rec["cost"]), String(rec["outcome"]), after, int(rec["held"])]})
	if not write_ok:
		return _no(st, X_WRITE)
	(s2["s53"] as Dictionary)["ledger"] = led2
	rec["ledger_left"] = int(led2["left"])
	rec["ledger_cost"] = int(lres["cost"])
	rec["ledger_enc"] = int(e["no"])
	(s2["fights"] as Dictionary)[req] = rec.duplicate(true)
	return _ok(_put(st, s2), rec)


## 战斗结束、回背包：解锁 + 账本结一次战果（[param won]）。同一场再结 = 拒
static func end(st: Dictionary, req: String, won: bool, write_ok: bool = true) -> Dictionary:
	if (st["ends"] as Dictionary).has(req):
		return _no(st, Mod56Start.X_NOT_OPEN, {"first": st["ends"][req]})
	var r := Mod56Start.end(st["s56"], req)
	if not bool(r["ok"]):
		return _no(st, String(r["why"]))
	var s2: Dictionary = r["state"]
	var led := ledger_of(s2)
	if not led.is_empty():
		var L: Variant = Mod61Keys.ledger()
		var b: Dictionary = L.battle_over(led, won)
		if not bool(b["ok"]):
			return _no(st, X_LEDGER, {"ledger_why": String(b["why"])})
		(s2["s53"] as Dictionary)["ledger"] = b["state"]
	if not write_ok:
		return _no(st, X_WRITE)
	var out := _put(st, s2)
	(out["ends"] as Dictionary)[req] = {"won": won}
	return _ok(out, {"req": req, "won": won, "ledger_stage": String(ledger_of(s2).get("enc", {}).get("stage", ""))})


## 演练里换下一个敌人（样例宿主；战中拒）
static func next_enemy(st: Dictionary) -> Dictionary:
	if String(st["s56"].get("battle", "")) != "":
		return _no(st, Mod56Start.X_BATTLE)
	var s56: Dictionary = (st["s56"] as Dictionary).duplicate(true)
	var p: Object = Mod51Start.prac(s56["s51"])
	var why := String(p.call("swap_enemy"))
	if why != "":
		return _no(st, why)
	(s56["s51"] as Dictionary)["prac"] = (p.get("st") as Dictionary).duplicate(true)
	return _ok(_put(st, s56), {"enemy": int(s56["s51"]["prac"]["enemy"]["inst"])})


## 可比事实
static func facts(st: Dictionary) -> Dictionary:
	var f := Mod56Start.facts(project(st["s56"]))
	var led := ledger_of(st["s56"])
	var acts := {}
	for line in led.get("hist", []):
		var k := String((line as Array)[0])
		acts[k] = int(acts.get(k, 0)) + 1
	f["ledger"] = {"left": int(led.get("left", -1)), "cap": int(led.get("cap", -1)), "spent": int(led.get("spent", -1)),
		"first_spend_up": int(led.get("first_spend_up", -1)), "stage": String(led.get("enc", {}).get("stage", "")),
		"enemy": String(led.get("enc", {}).get("enemy", "")), "acts": acts}
	f["prac_left"] = int(st["s56"]["s51"]["prac"].get("left", -1)) if not (st["s56"]["s51"]["prac"] as Dictionary).is_empty() else -1
	f["ends"] = (st["ends"] as Dictionary).duplicate(true)
	return f

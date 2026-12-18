## MOD-53：乘机从升级持牌到首次自主命中。供选、选牌、存读全是原服务（Mod31Ledger / P07ActionLedgerCards），开战后的
## 偷袭、先后手与首击加成全是 MOD-41（Mod41Fight.fight 经 T26）。本层只把两段接上：
## - 升级：[method offer] / [method pick] 原样交 Mod31Ledger（card.seize 关着只挡新供选、选牌拒，已持不撤；同号重开、同请求
##   重发回原记录，不增份）；
## - 开战：[method fight] 在开战这一刻用 P07ActionLedgerCards.copies 读 seize 份数，显式交 Mod41Fight.fight 的 wait
##   （零份也交 0，不落到默认一份）。开战前份数变了按新份数；同一开战号按首次回执，之后再升级或关键都不重算。
## 开战号 = m53:存档:趟:敌:场:请求号；换敌、换场是新的一场。与 MOD-51 的行动凭据无关，抢先只收 rush_ok。
## 状态 {v, save, trip, ledger, rec31, rec41}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod53Seize
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")

const V := 1

const BLOCKED := [
	{"at": "Mod41Fight.fight defaults wait to one copy when the host leaves it out",
		"need": "the fight host passes the held copies (P07ActionLedgerCards.copies(ledger, seize), 0 included) through Mod53Seize.fight"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _absent(s: Dictionary, cfg: Mod53Config) -> bool:
	return not Mod53Keys.present() or cfg.c31 == null or (s.get("ledger", {}) as Dictionary).is_empty()


static func open(save: String, trip: String, cfg: Mod53Config) -> Dictionary:
	var s := {"v": V, "save": save, "trip": trip, "ledger": {}, "rec31": {}, "rec41": Mod41Fight.fresh_rec()}
	if not Mod53Keys.present() or cfg.c31 == null:
		return _no(s, Mod53Keys.WHY_ABSENT)
	var L: Variant = Mod53Keys.get_script_at(Mod53Keys.LEDGER)
	var M: Variant = Mod53Keys.get_script_at(Mod53Keys.M31_LEDGER)
	s["ledger"] = L.fresh("%s:%s" % [save, trip])
	s["rec31"] = M.fresh_rec()
	return _ok(s, {"copies": 0})


## 现在持有的乘机份数
static func copies(s: Dictionary) -> int:
	var C: Variant = Mod53Keys.get_script_at(Mod53Keys.CARDS)
	if C == null or (s.get("ledger", {}) as Dictionary).is_empty():
		return 0
	return int(C.copies(s["ledger"], Mod53Keys.SEIZE))


## 原牌预览（再拿一份）：{now: [敌已出手, 敌未出手], then: [...]}
static func preview(s: Dictionary) -> Dictionary:
	var C: Variant = Mod53Keys.get_script_at(Mod53Keys.CARDS)
	if C == null or (s.get("ledger", {}) as Dictionary).is_empty():
		return {}
	return C.preview(s["ledger"], Mod53Keys.SEIZE)


## 开一次普通升级（同号重开 = 原记录）：交 Mod31Ledger，供选已按 card.* 过滤，另附乘机预览
static func offer(s0: Dictionary, cfg: Mod53Config, up_id: String) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod53Keys.WHY_ABSENT)
	var M: Variant = Mod53Keys.get_script_at(Mod53Keys.M31_LEDGER)
	var r: Dictionary = M.open_up(s0["ledger"], cfg.c31, up_id)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["seize_preview"] = preview(s)
	res["seize_now"] = copies(s)
	return _ok(s, res)


## 选牌：交 Mod31Ledger（关着的牌在原服务前拒；同请求已成功回原结果，不增份）
static func pick(s0: Dictionary, cfg: Mod53Config, up_id: String, card: String, req: String) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod53Keys.WHY_ABSENT)
	var M: Variant = Mod53Keys.get_script_at(Mod53Keys.M31_LEDGER)
	var r: Dictionary = M.pick(s0["ledger"], cfg.c31, up_id, card, req)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["seize_now"] = copies(s)
	return _ok(s, res)


static func fight_id(s: Dictionary, enemy: String, scene: String, req: String) -> String:
	return "m53:%s:%s:%s:%s:%s" % [String(s["save"]), String(s["trip"]), enemy, scene, req]


## 开一场：[param q] {enemy, scene, req, want_rush, rush_ok, resend}。份数在这一刻从账本读，显式交 MOD-41
static func fight(s0: Dictionary, cfg: Mod53Config, q: Dictionary) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod53Keys.WHY_ABSENT)
	var scene := String(q.get("scene", T.SC_MAIN))
	var id := fight_id(s0, String(q.get("enemy", "E1")), scene, String(q.get("req", "f1")))
	var s := s0.duplicate(true)
	var n := copies(s0)
	var f := Mod41Fight.fight(cfg.c41, s["rec41"], {"id": id, "scene": scene, "want_rush": bool(q.get("want_rush", false)),
		"rush_ok": bool(q.get("rush_ok", true)), "wait": n, "resend": q.get("resend", [])})
	if bool(f.get("replay", false)):
		return _ok(s0, f)
	var res := f.duplicate(true)
	res["held"] = n
	return _ok(s, res)


## 可比事实
static func facts(s: Dictionary) -> Dictionary:
	var rows := {}
	for k in s["rec41"]["fights"]:
		var f: Dictionary = s["rec41"]["fights"][k]
		rows[String(k)] = [int(f["copies"]), int(f["eff"]), int(f["left"]), String(f["actual"]), int(f["first_wait"]), int(f["wait_total"])]
	var ups: Array = []
	var L: Dictionary = s["ledger"]
	for id in L.get("up_order", []):
		var r: Dictionary = L["ups"][id]
		ups.append([String(id), String(r["state"]), String(r["pick"]), String(r["req"])])
	return {"seize": copies(s), "left": int(L.get("left", 0)), "cap": int(L.get("cap", 0)), "ups": ups, "fights": rows}

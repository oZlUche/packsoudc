## MOD-42：偷取一手只走一次提交。报价把 MOD-39 的成功率（有效踩点份数）与 MOD-28 的预告、选件资格（有效眼力）
## 并成同一份；确认时核敌人、遭遇、批次、手序、池版本、余量、洞察、有效眼力与有效份数，任一变了拒 [constant X_STALE]，
## 不掷、不扣、不记，附新报价。核过后把这一手原样递给原 request 一次（Mod39Steal.send），按实际 pay 扣一次余量。
## 预告只读（Mod28TheftRules.mark_look），不进戳：只关预告不改抽取或扣费。已判定的同号按首次回执重放，不看开关。
## 选物只用首次回执里的批次与实例（Mod28TheftRules.pick），关键之后同一手仍可选原件。
## 状态 = Mod39Steal 的状态 + {eye 持眼力, marks 暗记来向, hidden 敌情隐藏, turns 本层回执, took 选物}。
## 每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod42Turn
extends RefCounted

const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const X_STALE := "mod42:stale"
const X_NO_TURN := "mod42:no_turn"

const BLOCKED := [
	{"at": "Mod39Steal.steal builds its request with eye = false",
		"need": "one submit per hand: the host calls Mod42Turn.steal (eye from MOD-28, case from MOD-39) instead of Mod39Steal.steal or Mod28TheftRules.submit"},
]


static func fresh(case_n: int, insight: bool, eye: bool, marks: int = 0, sd: int = -1, entries: Variant = null) -> Dictionary:
	var s := Mod39Steal.fresh(case_n, insight, sd, entries)
	s["eye"] = eye
	s["marks"] = maxi(0, marks)
	s["hidden"] = false
	s["turns"] = []
	s["took"] = []
	return s


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _req(s: Dictionary, hand: int) -> String:
	return "m42:%s:%d:%d" % [String(s["facing"]), int(s["enc"]), hand]


## 下一手的报价（只读）。不含未揭物、下一掷、种子
static func quote(s: Dictionary, cfg: Mod42Config) -> Dictionary:
	if not cfg.have28:
		return {"why": Mod42Keys.WHY_ABSENT}
	var R: Variant = Mod42Keys.m28_rules()
	var pool := Mod39Steal.pool_of(s)
	var hand := H.next_hand(pool)
	var req := _req(s, hand)
	var t: Dictionary = R.ticket(cfg.res28, pool, req, int(s["enc"]), bool(s["eye"]))
	var mark: Dictionary = R.mark_look(cfg.res28, pool, int(s["marks"]), bool(s["hidden"]))
	var eff_case := Mod39Steal.case_of(s, cfg.case_cfg)
	var q := {"why": "", "enemy": String(pool["enemy"]), "facing": String(s["facing"]), "batch": String(pool["batch"]),
		"enc": int(s["enc"]), "hand": hand, "ver": int(t["ver"]), "base": H.base_pct(hand),
		"pct": H.pct(hand, eff_case, bool(s["insight"])), "case": int(s["case"]), "eff_case": eff_case,
		"insight": bool(s["insight"]), "eye_held": bool(s["eye"]), "eye": bool(t["eye"]), "shown": H.EYE_SHOWN if bool(t["eye"]) else 1,
		"case_off": cfg.why(Mod42Keys.CASE) if int(s["case"]) > 0 else "",
		"eye_off": cfg.why(Mod42Keys.EYE) if bool(s["eye"]) else "",
		"mark_tier": String(mark["tier"]), "mark_why": String(mark["why"]), "left": int(s["left"]),
		"busy": H.open_hand(pool) > 0, "req": req}
	q["stamp"] = "%s@%s@%s@%d@%d@%d@%d@%s@%s@%d" % [q["facing"], q["enemy"], q["batch"], q["enc"], q["hand"], q["ver"], q["left"],
		str(q["insight"]), str(q["eye"]), eff_case]
	return q


static func _turn_of(s: Dictionary, req: String) -> Dictionary:
	for r in s["turns"]:
		if String((r as Dictionary)["req"]) == req:
			return r
	return {}


## 确认这一手。[param qt] 玩家确认时看到的报价（空 = 按当前报价）
static func steal(s0: Dictionary, cfg: Mod42Config, qt: Dictionary = {}) -> Dictionary:
	if not cfg.have28:
		return _no(s0, Mod42Keys.WHY_ABSENT)
	var seen := _turn_of(s0, String(qt.get("req", "")))
	if not seen.is_empty():
		if String(seen["facing"]) != String(s0["facing"]) or int(seen["enc"]) != int(s0["enc"]):
			return _no(s0, X_STALE, {"pay": 0})     # 换敌或跨遭遇：旧单不能借原回执
		return Mod39Steal.send(s0, seen["q"])     # 已判定：原 request 按首次快照回原结果，不扣
	var cur := quote(s0, cfg)
	if not qt.is_empty() and String(qt.get("stamp", "")) != String(cur["stamp"]):
		return _no(s0, X_STALE, {"fresh": cur, "pay": 0})
	var q := {"req": String(cur["req"]), "enc": int(cur["enc"]), "hand": int(cur["hand"]), "left": int(cur["left"]),
		"eye": bool(cur["eye"]), "case": int(cur["eff_case"]), "insight": bool(cur["insight"])}
	var r := Mod39Steal.send(s0, q)
	if not bool(r["ok"]) or bool((r["res"] as Dictionary).get("replay", false)):
		return r
	var s: Dictionary = r["state"]
	var res: Dictionary = r["res"]
	var rec := {"req": String(q["req"]), "facing": String(cur["facing"]), "enemy": String(cur["enemy"]), "batch": String(cur["batch"]),
		"enc": int(q["enc"]), "hand": int(res["hand"]), "pct": int(res["pct"]), "roll": int(res["roll"]), "hit": bool(res["hit"]),
		"pay": int(res["pay"]), "left": int(s["left"]), "eye": bool(q["eye"]), "shown": (res["offer"] as Array).size(),
		"case": int(cur["case"]), "eff_case": int(q["case"]), "insight": bool(q["insight"]), "offer": (res["offer"] as Array).duplicate(),
		"mark_tier": String(cur["mark_tier"]), "q": q}
	(s["turns"] as Array).append(rec)
	return {"ok": true, "why": "", "state": s, "res": rec}


## 原样重发上一手（不看开关）
static func resend(s0: Dictionary) -> Dictionary:
	return Mod39Steal.resend(s0)


## 第 [param hand] 手（当前面对的敌人）里选实例 [param uid]，批次取自首次回执
static func pick(s0: Dictionary, hand: int, uid: int) -> Dictionary:
	if not Mod42Keys.m28_present():
		return _no(s0, Mod42Keys.WHY_ABSENT)
	var rec := {}
	for r in s0["turns"]:
		if String((r as Dictionary)["facing"]) == String(s0["facing"]) and int((r as Dictionary)["hand"]) == hand:
			rec = r
	if rec.is_empty():
		return _no(s0, X_NO_TURN)
	var R: Variant = Mod42Keys.m28_rules()
	var pool := Mod39Steal.pool_of(s0)
	var got: Dictionary = R.pick(pool, {"enemy": String(rec["enemy"]), "enc": int(s0["enc"])}, hand, String(rec["batch"]), uid)
	if not bool(got["ok"]):
		return _no(s0, String(got["why"]), got["res"])
	if bool((got["res"] as Dictionary).get("replay", false)):
		return {"ok": true, "why": "", "state": s0, "res": got["res"]}
	var s := s0.duplicate(true)
	Mod39Steal._set_pool(s, got["state"])
	(s["took"] as Array).append([String(s["facing"]), hand, String(rec["batch"]), uid])
	return {"ok": true, "why": "", "state": s, "res": got["res"]}


static func face(s0: Dictionary, which: String) -> Dictionary:
	return Mod39Steal.face(s0, which)


## 可比事实：余量、池、已取、各手（手 → [请求, 遭遇, 成功率, 掷, 中否, 眼力, 候选, 选中]）
static func facts(s: Dictionary) -> Dictionary:
	var pool := Mod39Steal.pool_of(s)
	var hands := {}
	for h in pool["offers"]:
		var r: Dictionary = pool["offers"][h]
		hands[int(h)] = [String(r["req"]), int(r["enc"]), int(r["pct"]), int(r["roll"]), bool(r["hit"]), bool(r["eye"]),
			(r["offer"] as Array).duplicate(), String(r["pick"])]
	var taken: Array = []
	for t in pool["taken"]:
		taken.append(String((t as Dictionary)["key"]))
	return {"left": int(s["left"]), "ver": int(pool["ver"]), "pool": (pool["pool"] as Array).duplicate(), "taken": taken,
		"hands": hands, "turns": (s["turns"] as Array).size()}

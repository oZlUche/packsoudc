## MOD-39：踩点第二手修正的开关，套在 L2-15 的原池与按手偷取上（[P07TheftPoolHand] request / pick / snapshot / pct 原样调用，
## 只把递进去的踩点份数在关着时换成 0）。起点同 [P07TheftPoolPractice] 的 E1（同一份战利品、批次与种子），3 次余量，无眼力。
##
## 报价只给成功率与资格（第几手、基础率、份数、洞察、关着的原因、余量、请求号、戳），不给未揭物、下一掷或种子。
## 确认带报价：戳（关着的键 + 池版本 + 遭遇 + 面对的敌人 + 份数 + 洞察 + 余量）变了 = 拒 stale，不掷、不扣、不记，附新报价。
## 确认后照原规则：失手也扣 1 次；同号重发回第一次的回执（已锁定的成功率、选件不受之后切换影响）。
## 状态：{v, seed, insight, case, pool, others, facing, left, enc, q, receipts, picked}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod39Steal
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const V := 1
const ENEMY := "E1"
const LEFT := 3
const X_STALE := "quote_stale"   # 报价之后开关或局面变了
const X_SAMPLE := "sample"

const BLOCKED := [
	{"at": "P07TheftPoolHand.request / snapshot / rate_text take case copies as held; no switch",
		"need": "the steal host passes case = 0 while steal.case_bonus is off (Mod39Steal.case_of); nothing else"},
]


static func fresh(case_n: int = 0, insight: bool = false, sd: int = -1, entries: Variant = null) -> Dictionary:
	var used := sd if sd >= 0 else P07TheftPoolPractice.find_seed(ENEMY)
	var es: Array = entries if entries is Array else P07TheftPoolPractice.entries_of(ENEMY)
	var pool := P.lock(P07TheftPoolPractice.enemy_key(ENEMY), P07TheftPoolPractice.batch_of(ENEMY), es, used)
	return {"v": V, "seed": used, "insight": insight, "case": clampi(case_n, 0, 3), "pool": pool, "others": {}, "facing": ENEMY,
		"left": LEFT, "enc": 1, "q": {}, "receipts": [], "picked": []}


static func pool_of(s: Dictionary) -> Dictionary:
	return s["pool"] if String(s["facing"]) == ENEMY else s["others"][String(s["facing"])]


static func _set_pool(s: Dictionary, pool: Dictionary) -> void:
	if String(s["facing"]) == ENEMY:
		s["pool"] = pool
	else:
		s["others"][String(s["facing"])] = pool


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


## 递给原服务的踩点份数：开着 = 持有份数，关着 = 0
static func case_of(s: Dictionary, cfg: Mod39Config) -> int:
	return int(s["case"]) if cfg.on(Mod39Keys.CASE) else 0


static func stamp(s: Dictionary, cfg: Mod39Config) -> String:
	return "%s@%d@%d@%s@%d@%s@%d" % [",".join(cfg.off_keys()), int(pool_of(s)["ver"]), int(s["enc"]), String(s["facing"]),
		int(s["case"]), str(bool(s["insight"])), int(s["left"])]


## 下一手的报价（只读）：不含未揭物、下一掷、种子
static func quote(s: Dictionary, cfg: Mod39Config) -> Dictionary:
	var pool := pool_of(s)
	var h := H.next_hand(pool)
	var eff := case_of(s, cfg)
	return {"enemy": String(pool["enemy"]), "batch": String(pool["batch"]), "enc": int(s["enc"]), "hand": h, "base": H.base_pct(h),
		"pct": H.pct(h, eff, bool(s["insight"])), "full": H.pct(h, int(s["case"]), bool(s["insight"])), "case": int(s["case"]),
		"eff_case": eff, "insight": bool(s["insight"]), "off": cfg.why_off(Mod39Keys.CASE) if int(s["case"]) > 0 else "",
		"left": int(s["left"]), "busy": H.open_hand(pool) > 0, "req": "m39:%s:%d:%d" % [String(s["facing"]), int(s["enc"]), h],
		"stamp": stamp(s, cfg)}


## 确认偷下一手。[param qt] 确认所依据的报价（可空 = 直接按当前开关）
static func steal(s0: Dictionary, cfg: Mod39Config, qt: Dictionary = {}) -> Dictionary:
	if not qt.is_empty() and String(qt.get("stamp", "")) != stamp(s0, cfg):
		return _no(s0, X_STALE, {"fresh": quote(s0, cfg)})
	var pool := pool_of(s0)
	var q := {"req": String(qt.get("req", "")) if not qt.is_empty() else "m39:%s:%d:%d" % [String(s0["facing"]), int(s0["enc"]), H.next_hand(pool)],
		"enc": int(s0["enc"]), "hand": H.next_hand(pool), "left": int(s0["left"]), "eye": false, "case": case_of(s0, cfg),
		"insight": bool(s0["insight"])}
	return send(s0, q)


## 把 [param q] 原样递给原 request（重发、旧手序都走这里）
static func send(s0: Dictionary, q: Dictionary) -> Dictionary:
	var r := H.request(pool_of(s0), q)
	var res: Dictionary = r["res"]
	var s := s0.duplicate(true)
	if String(r["why"]) == H.X_EMPTY or bool(r["ok"]):
		_set_pool(s, r["state"])
	if not bool(r["ok"]) or bool(res.get("replay", false)):
		return {"ok": bool(r["ok"]), "why": String(r["why"]), "state": s, "res": res}
	s["left"] = int(s["left"]) - int(res.get("pay", 1))
	s["q"] = q.duplicate()
	var rec := {"enemy": String(s["facing"]), "enc": int(q["enc"]), "hand": int(res["hand"]), "pct": int(res["pct"]),
		"roll": int(res["roll"]), "hit": bool(res["hit"]), "pay": int(res.get("pay", 1)), "left": int(s["left"]), "req": String(q["req"]),
		"case": int(q["case"]), "insight": bool(q["insight"]), "offer": (res["offer"] as Array).duplicate()}
	(s["receipts"] as Array).append(rec)
	return _done(s, rec)


static func resend(s0: Dictionary) -> Dictionary:
	if (s0["q"] as Dictionary).is_empty():
		return _no(s0, H.X_NO_HAND)
	return send(s0, s0["q"])


## 开着的那一手里拿 [param k]（原 pick）
static func pick(s0: Dictionary, k: String) -> Dictionary:
	var pool := pool_of(s0)
	var h := H.open_hand(pool)
	if h == 0:
		h = int(pool["hand"])
	var r := H.pick(pool, h, k)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	if bool((r["res"] as Dictionary).get("replay", false)):
		return _done(s0, r["res"])
	var s := s0.duplicate(true)
	_set_pool(s, r["state"])
	(s["picked"] as Array).append([String(s["facing"]), h, k])
	return _done(s, r["res"])


## 换敌（新敌从第一手起，用它自己的池）或回到 E1（手序接着走）；有没选完的一手不能走
static func face(s0: Dictionary, which: String) -> Dictionary:
	if not which in P07TheftPoolPractice.ENEMIES:
		return _no(s0, X_SAMPLE)
	if H.open_hand(pool_of(s0)) > 0:
		return _no(s0, H.X_BUSY)
	var s := s0.duplicate(true)
	if which != ENEMY and not (s["others"] as Dictionary).has(which):
		s["others"][which] = P.lock(P07TheftPoolPractice.enemy_key(which), P07TheftPoolPractice.batch_of(which),
			P07TheftPoolPractice.entries_of(which), P07TheftPoolPractice.find_seed(which))
	s["facing"] = which
	s["enc"] = int(s["enc"]) + 1
	return _done(s, {"facing": which, "next_hand": H.next_hand(pool_of(s))})


## 原 snapshot（给 L1-17 的读数），踩点份数按开关
static func snapshot(s: Dictionary, cfg: Mod39Config) -> Dictionary:
	return H.snapshot(pool_of(s), case_of(s, cfg), bool(s["insight"]))

## MOD-55：轻步实持与假退共用背包开场。背包（T24 试题）、轻步与借势份数（MOD-31 升级账本）、持不持躲藏只在
## [Mod46LightGrowth] 的状态里存一份；开战时从这一份构造 MOD-49 的输入，固定方案与逐击都只走 Mod49Fight（不并行调 46 的
## confirm / hit）。
##
## - 轻步：只把额外份数交 49（held.light），固有一层由原闪避自己加一次；
## - 趟号：46 用字符串，49 用整数。本层按首次出现的先后给每个原始趟号一个整数，凭据另记原始趟号；不同的非数字趟号不会并成同一个数；
## - 没有 MOD-34（或 MOD-49）：保留 46 的普通开战（46 自己的 confirm / hit），假退明确不可用（[constant WHY_NO_FEINT]），
##   绝不把假退请求改成普通开战；
## - 方案在背包里选（[method choose]），开战沿用，不再问；
## - 开战后：升级、选牌、跳过、换包、换趟一律拒（[constant WHY_IN_FIGHT]），账本不动；这期间新到的升级机会记下（同号只记一次），
##   回背包后才能开。
## MOD-31 / 34 / 49 都按路径现取（临时配测），本分支不带。
class_name Mod55PackFeint
extends RefCounted

const G := preload("res://core/run/mod_46/mod46_light_growth.gd")

const FIGHT49 := "res://core/run/mod_49/mod49_fight.gd"
const CONFIG49 := "res://core/run/mod_49/mod49_config.gd"
const KEYS49 := "res://core/run/mod_49/mod49_keys.gd"
const CARDS := "res://core/run/faith/p07_action_ledger_cards.gd"

const PLAIN := "plain"
const FEINT := "feint"
const LEAN_CARD := "momentum"

const WHY_IN_FIGHT := "mod55:in_fight"
const WHY_NO_FEINT := "mod55:no_feint"
const WHY_CHOICE := "mod55:choice"
const WHY_STALE := "mod55:stale"
const WHY_NOT_LOCKED := "mod55:not_locked"
const WHY_NO_49 := "mod55:no_49"


#region 依赖
static func _dep(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


static func has49() -> bool:
	return ResourceLoader.exists(FIGHT49) and ResourceLoader.exists(CONFIG49) and ResourceLoader.exists(KEYS49)


## 四键配置：有 49 = Mod49Config（含 34 是否在场）；没 49 = 只有 MOD-33 两键的 resolve 结果（包在字典里）
static func config(raw: Variant = {}, dev: Variant = {}) -> Variant:
	var c: Variant = _dep(CONFIG49)
	if c != null:
		return c.from(raw, dev)
	var r33 := {}
	if raw is Dictionary:
		for k in raw:
			if String(k) in [G.K.HIDE_KEY, G.K.LIGHT_KEY]:
				r33[String(k)] = raw[k]
	return {"res33": G.K.resolve(r33, dev), "ready34": false}


static func _res33(cfg: Variant) -> Dictionary:
	return cfg["res33"] if cfg is Dictionary else cfg.res33


static func _ready34(cfg: Variant) -> bool:
	return bool(cfg["ready34"]) if cfg is Dictionary else bool(cfg.ready34)
#endregion


#region 状态
## [param feint] 持 01S4；[param base] 其余开场值（耐力等，原样交 49）
static func fresh(save: String, run_id: String, trip: String, feint: bool = true, base: Dictionary = {}, hide_card: bool = true) -> Dictionary:
	var s := {"save": save, "s46": G.fresh(run_id, trip, "base", hide_card), "feint": feint, "base": base.duplicate(true),
		"choice": PLAIN, "scene": 1, "trips": {}, "fight": {}, "path": "", "pending": [], "ready_ups": [], "log": []}
	_trip_no(s, trip)
	return s


## 原始趟号 → 整数（首次出现的先后，从 1 起；写进 trips）
static func _trip_no(s: Dictionary, trip: String) -> int:
	var m: Dictionary = s["trips"]
	if not m.has(trip):
		m[trip] = m.size() + 1
	return int(m[trip])


static func in_fight(s: Dictionary) -> bool:
	return not (s["fight"] as Dictionary).is_empty()


static func light(s: Dictionary) -> int:
	return G.copies(s["s46"])


static func lean(s: Dictionary) -> int:
	var c: Variant = _dep(CARDS)
	var l: Dictionary = s["s46"]["ledger"]
	return 0 if c == null or l.is_empty() else int(c.copies(l, LEAN_CARD))


## 交 49 的持牌：hide 持 01P3、light 额外轻步份数、feint 持 01S4、lean 借势份数
static func held(s: Dictionary) -> Dictionary:
	return {"feint": bool(s["feint"]), "lean": lean(s), "hide": bool(s["s46"]["hide_card"]), "light": light(s)}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _with46(s0: Dictionary, r: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	s["s46"] = r["state"]
	return {"ok": bool(r["ok"]), "why": String(r["why"]), "state": s, "res": r["res"]}
#endregion


#region 背包里（开战前）
static func open_up(s0: Dictionary, cfg31: Variant, up_id: String, ctx: Dictionary = {}) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	var r := _with46(s0, G.open_up(s0["s46"], cfg31, up_id, ctx))
	if bool(r["ok"]):
		(r["state"]["ready_ups"] as Array).erase(up_id)
	return r


static func pick(s0: Dictionary, cfg31: Variant, up_id: String, card: String, req: String) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	return _with46(s0, G.pick(s0["s46"], cfg31, up_id, card, req))


static func skip(s0: Dictionary, up_id: String) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	return _with46(s0, G.skip(s0["s46"], up_id))


static func toggle(s0: Dictionary, uid: String) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	return _with46(s0, G.toggle(s0["s46"], uid))


static func swap_light(s0: Dictionary) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	return _with46(s0, G.swap_light(s0["s46"]))


## 换成 T24 的另一个样本（同重不同件换位）
static func switch(s0: Dictionary, sample: String) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	var r := G.T.switch(s0["s46"]["trial"], sample)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["s46"]["trial"] = r["state"]
	return _ok(s, r["res"])


static func new_trip(s0: Dictionary, trip: String) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	var r := _with46(s0, G.new_trip(s0["s46"], trip))
	if bool(r["ok"]):
		_trip_no(r["state"], trip)
	return r


## 可选方案：普通开战总在；假退要 34（与 49）在场、持 01S4、键开
static func options(s: Dictionary, cfg: Variant) -> Array:
	if not has49() or not _ready34(cfg):
		return [PLAIN]
	return _dep(FIGHT49).options(_st49(s), cfg)


## 在背包里选方案（开战沿用）。没 34 时选假退 = 明确不可用，不改成普通
static func choose(s0: Dictionary, cfg: Variant, choice: String) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	if choice == FEINT and (not has49() or not _ready34(cfg)):
		return _no(s0, WHY_NO_FEINT)
	if not choice in [PLAIN, FEINT] or (choice == FEINT and not choice in options(s0, cfg)):
		return _no(s0, WHY_CHOICE)
	var s := s0.duplicate(true)
	s["choice"] = choice
	return _ok(s, {"choice": choice})
#endregion


#region 开战（只走 49）
static func _st49(s: Dictionary) -> Dictionary:
	var f: Variant = _dep(FIGHT49)
	var s46: Dictionary = s["s46"]
	var st: Dictionary = f.open(String(s["save"]), int((s["trips"] as Dictionary).get(String(s46["trip"]), 0)),
		int(s["scene"]), s46["trial"], held(s), s["base"])
	st["choice"] = String(s["choice"])
	return st


## 开场数值（预览）
static func start_of(s: Dictionary, cfg: Variant) -> Dictionary:
	if has49():
		return _dep(FIGHT49).start_of(_st49(s), cfg)
	return G.start(_res33(cfg), s["s46"])


## 确认凭据：49 的凭据（有 49）或 46 的凭据（无 49），另记原始趟号与本层方案
static func ticket(s: Dictionary, cfg: Variant) -> Dictionary:
	var t := {"trip_raw": String(s["s46"]["trip"]), "choice": String(s["choice"]), "path": "49" if has49() and _ready34(cfg) else "46"}
	if String(t["path"]) == "49":
		t["t49"] = _dep(FIGHT49).ticket(_st49(s), cfg)
	else:
		t["t46"] = G.ticket(_res33(cfg), s["s46"])
	return t


## 固定方案并开场：{ok, why, state, res}
static func fix(s0: Dictionary, cfg: Variant, t: Dictionary) -> Dictionary:
	if in_fight(s0):
		return _no(s0, WHY_IN_FIGHT)
	if String(t.get("trip_raw", "")) != String(s0["s46"]["trip"]) or String(t.get("choice", "")) != String(s0["choice"]):
		return _no(s0, WHY_STALE)
	var path := "49" if has49() and _ready34(cfg) else "46"
	if String(t.get("path", "")) != path:
		return _no(s0, WHY_STALE)
	if path == "46":
		if String(s0["choice"]) == FEINT:
			return _no(s0, WHY_NO_FEINT)
		var r46 := G.confirm(_res33(cfg), s0["s46"], t.get("t46", {}))
		if not bool(r46["ok"]):
			return _no(s0, String(r46["why"]))
		var s := s0.duplicate(true)
		s["s46"] = r46["state"]
		s["fight"] = {"path": "46"}
		s["path"] = "46"
		return _ok(s, r46["res"])
	var r: Dictionary = _dep(FIGHT49).fix(_st49(s0), cfg, t.get("t49", {}))
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s2 := s0.duplicate(true)
	s2["fight"] = r["st"]
	s2["path"] = "49"
	return _ok(s2, r["res"])


## 送一个敌方事件（id, kind, segments, loss, roll）：49 路径交 Mod49Fight.send；46 路径（无 34）交 46 的 hit（只认可闪的出手）
static func send(s0: Dictionary, ev: Dictionary) -> Dictionary:
	if not in_fight(s0):
		return _no(s0, WHY_NOT_LOCKED)
	var s := s0.duplicate(true)
	if String(s0["path"]) == "49":
		var r: Dictionary = _dep(FIGHT49).send(s0["fight"], ev)
		if not bool(r["ok"]):
			return _no(s0, String(r["why"]))
		s["fight"] = r["st"]
		return _ok(s, r["res"])
	var r46 := G.hit(s0["s46"], String(ev.get("id", "")), int(ev.get("roll", -1)), int(ev.get("loss", 0)))
	if not bool(r46["ok"]):
		return _no(s0, String(r46["why"]))
	s["s46"] = r46["state"]
	return _ok(s, r46["res"])


## 战斗中新到的升级机会：记下（同号只记一次），回背包后才能开
static func offer(s0: Dictionary, up_id: String) -> Dictionary:
	var s := s0.duplicate(true)
	var list: Array = s["pending"] if in_fight(s0) else s["ready_ups"]
	var fresh_one := not list.has(up_id) and not (s["ready_ups"] as Array).has(up_id) and not (s["s46"]["ledger"]["ups"] as Dictionary).has(up_id)
	if fresh_one:
		list.append(up_id)
	return _ok(s, {"up": up_id, "kept": fresh_one, "pending": (s["pending"] as Array).size()})


## 回背包：这一场结束，留着的升级机会可以开了，场次 +1
static func end_fight(s0: Dictionary) -> Dictionary:
	if not in_fight(s0):
		return _no(s0, WHY_NOT_LOCKED)
	var s := s0.duplicate(true)
	if String(s0["path"]) == "46":
		s["s46"] = G.end_fight(s0["s46"])["state"]
	s["fight"] = {}
	s["path"] = ""
	s["scene"] = int(s0["scene"]) + 1
	for id in s0["pending"]:
		(s["ready_ups"] as Array).append(id)
	s["pending"] = []
	return _ok(s, {"ready": (s["ready_ups"] as Array).duplicate()})
#endregion

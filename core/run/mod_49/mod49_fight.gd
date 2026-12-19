## MOD-49 A1：背包负重（MOD-33）与假退 / 借势（MOD-34）合成一次开场、一场闪避。
##
## 开场：[Mod33DodgeRules].start 按 T24 背包行（实例、实重、空格、换轻）与两键算出有效常驻值和额外层数（轻步关 = 0），
## 原样交 Mod34FeintRules.fix 的 base.hide / base.light（light 只给额外份数，fresh 自己加固有的一层，不重复）；
## 选项（普通 / 假退）与借势份数归 MOD-34。确认凭据绑存档、趟、场、背包行、空格、实重、换轻、持牌、选项与四键有效值；
## 任一变了 = stale（换货、改方案），假退键关了 = MOD-34 的 feint_off，持牌没了 = no_card；普通开战始终可另选。
## 战中只有一份 [P07AndreusCombosDodge] 状态：每个事件调一次 Mod34FeintRules.send（同号重发回原回执），不再跑第二套受击。
## 存读只存这份状态与快照；读回后改键不回写已锁的一场，下一场重读。
class_name Mod49Fight
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const X_STALE := "mod49:stale"
const X_LOCKED := "mod49:locked"
const X_NOT_LOCKED := "mod49:not_locked"
const X_CHOICE := "mod49:choice"

const PLAIN := "plain"
const FEINT := "feint"


static func _m34() -> Variant:
	return Mod49Keys.m34(Mod49Keys.M34_RULES)


## 一场：bag 是 T24 背包状态；held = {feint 持 01S4, lean 借势份数, hide 持 01P3, light 轻步份数}；base = 其余开场值（stamina 等）
static func open(save: String, trip: int, scene: int, bag: Dictionary, held: Dictionary, base: Dictionary = {}) -> Dictionary:
	return {"save": save, "trip": trip, "scene": scene, "bag": T.copy(bag), "held": held.duplicate(true), "base": base.duplicate(true),
		"choice": PLAIN, "locked": {}, "fight": {}, "log": []}


static func _copy(st: Dictionary) -> Dictionary:
	return st.duplicate(true)


static func _no(st: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "st": st, "res": res}


static func _ok(st: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "st": st, "res": res}


#region 战前
## MOD-33 的开场输入（持牌按 held）
static func input(st: Dictionary) -> Dictionary:
	var bag: Dictionary = st["bag"]
	var held: Dictionary = st["held"]
	return {"hide_card": bool(held.get("hide", false)), "free": T.free_cells(bag), "disabled": [], "weight": T.weight(bag),
		"capacity": T.CAPACITY, "light": int(held.get("light", 0))}


## 开场数值：Mod33DodgeRules.start（常驻、额外层、合计层、概率）
static func start_of(st: Dictionary, cfg: Mod49Config) -> Dictionary:
	return Mod33DodgeRules.start(cfg.res33, input(st))


static func _feint_held(st: Dictionary) -> Dictionary:
	return {"feint": bool(st["held"].get("feint", false)), "lean": int(st["held"].get("lean", 0))}


## 可选方案（MOD-34；不在 = 只有普通开战）
static func options(st: Dictionary, cfg: Mod49Config) -> Array:
	if not cfg.ready34:
		return [PLAIN]
	return _m34().options(cfg.res34, _feint_held(st))


## 改方案（锁定前；普通开战总能选，假退要在 [method options] 里）：{ok, why, st, res}
static func choose(st0: Dictionary, cfg: Mod49Config, choice: String) -> Dictionary:
	if not (st0["locked"] as Dictionary).is_empty():
		return _no(st0, X_LOCKED)
	if choice != PLAIN and not choice in options(st0, cfg):
		return _no(st0, X_CHOICE)
	var st := _copy(st0)
	st["choice"] = choice
	return _ok(st, {"choice": choice})


## 显示时的确认凭据（按当前方案）
static func ticket(st: Dictionary, cfg: Mod49Config) -> Dictionary:
	var choice := String(st.get("choice", PLAIN))
	var bag: Dictionary = st["bag"]
	var t := {"save": String(st["save"]), "trip": int(st["trip"]), "scene": int(st["scene"]), "rows": Mod33DodgeRules.load_rows(bag),
		"free": T.free_cells(bag), "weight": T.weight(bag), "swap": bool(bag["light"]), "held": (st["held"] as Dictionary).duplicate(true),
		"choice": choice, "keys": cfg.keys(), "pct": int(start_of(st, cfg)["pct"])}
	if cfg.ready34:
		t["t34"] = _m34().ticket(cfg.res34, _feint_held(st), choice)
	return t


## 固定方案并开场：{ok, why, st, res}；res = 锁定快照 {choice, hide, extra_layers, layers, pct, sure, lean, keys, rows, ...}
static func fix(st0: Dictionary, cfg: Mod49Config, t: Dictionary) -> Dictionary:
	if not cfg.ready34:
		return _no(st0, Mod49Keys.WHY_ABSENT)
	if not (st0["locked"] as Dictionary).is_empty():
		return _no(st0, X_LOCKED)
	var sv := start_of(st0, cfg)
	var base: Dictionary = (st0["base"] as Dictionary).duplicate()
	base["hide"] = int(sv["hide"])
	base["light"] = int(sv["extra_layers"])
	var f: Dictionary = _m34().fix(cfg.res34, _feint_held(st0), t.get("t34", {}), base)
	if not bool(f["ok"]):
		return _no(st0, String(f["why"]))
	var now := ticket(st0, cfg)
	if now != t:
		return _no(st0, X_STALE, {"fresh": now})
	var plan: Dictionary = f["plan"]
	var fight: Dictionary = _m34().fight(plan)
	var st := _copy(st0)
	var snap := {"choice": String(t["choice"]), "hide": int(sv["hide"]), "hide_raw": int(sv["hide_raw"]), "base_layers": int(sv["base_layers"]),
		"extra_layers": int(sv["extra_layers"]), "layers": int(fight["layers"]), "pct": D.chance(fight), "sure": int(fight["sure"]),
		"lean": int(fight["lean"]), "stamina": int(fight["stamina"]), "stamina_max": int(fight["stamina_max"]), "keys": cfg.keys(),
		"rows": t["rows"], "held": (st0["held"] as Dictionary).duplicate(true), "save": String(st0["save"]), "trip": int(st0["trip"]),
		"scene": int(st0["scene"])}
	st["locked"] = snap
	st["fight"] = fight
	(st["log"] as Array).append(["fix", snap["choice"], snap["pct"]])
	return _ok(st, snap)
#endregion


#region 战中（一份状态）
## 送一个敌方事件（id, kind, segments, loss, roll）：{ok, why, st, res}；res = 原回执 + draws + next（下一击概率）+ stamina_now
static func send(st0: Dictionary, ev: Dictionary) -> Dictionary:
	if (st0["fight"] as Dictionary).is_empty():
		return _no(st0, X_NOT_LOCKED)
	var m: Variant = _m34()
	if m == null:
		return _no(st0, Mod49Keys.WHY_ABSENT)
	var r: Dictionary = m.send(st0["fight"], ev)
	if not bool(r["ok"]):
		return _no(st0, String(r["why"]))
	var st := _copy(st0)
	st["fight"] = r["state"]
	var rec: Dictionary = (r["res"] as Dictionary).duplicate()
	rec["next"] = D.chance(r["state"])
	rec["stamina_now"] = int((r["state"] as Dictionary)["stamina"])
	rec["layers_now"] = int((r["state"] as Dictionary)["layers"])
	(st["log"] as Array).append(["send", String(ev.get("id", "")), String(rec["src"]), int(rec.get("loss", 0))])
	return _ok(st, rec)


## 下一场：同一背包与持牌，场次 +1，重新读键
static func next_scene(st: Dictionary) -> Dictionary:
	return open(String(st["save"]), int(st["trip"]), int(st["scene"]) + 1, st["bag"], st["held"], st["base"])
#endregion

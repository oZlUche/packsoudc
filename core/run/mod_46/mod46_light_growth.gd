## MOD-46：升级持牌到轻步开场。把 MOD-31 普通升级里真拿到的轻步份数，和 T24 的真实背包一起送进 MOD-33 的开场计算。
##
## 三个开关各管一段，互不代替：
## - card.light_step（MOD-31）只管新供选：关着时新开的升级不给轻步，旧选项在原服务前拒，可改选别的或跳过；已持份数不动；
## - dodge.light_step（MOD-33）只管开场额外层：关着时只剩固有一层，牌照常可选、份数照加；
## - dodge.hide（MOD-33）只管常驻百分点。
## 份数只读账本（[method copies]），不另记；T24 的固定四份只作对照（[method compare]）。同一请求重发回原结果，不再加份。
## 确认前记下趟、按实例的携带、实重、空格、换轻、躲藏牌、份数与两个战斗键的有效值；任一项变了旧单就过期。
## 开战后只在锁定的快照上逐击；锁着时升级只认已成交的重放，新开 / 选择 / 跳过都拒，战后再领；改键不回写这一场，下一场重新读。
## 逐击不碰账本（不新增行动）。
## MOD-31 与原账本按路径现取：不在时供选与选牌回 [constant WHY_NO_LEDGER]，开场按零份算。
class_name Mod46LightGrowth
extends RefCounted

const K := preload("res://core/run/mod_33/mod33_dodge_keys.gd")
const R := preload("res://core/run/mod_33/mod33_dodge_rules.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const LEDGER31 := "res://core/run/mod_31/mod31_ledger.gd"
const CONFIG31 := "res://core/run/mod_31/mod31_config.gd"
const LEDGER := "res://core/run/faith/p07_action_ledger.gd"
const CARDS := "res://core/run/faith/p07_action_ledger_cards.gd"
const CARD := "light_step"

const V := 1
const WHY_NO_LEDGER := "mod46:no_ledger"
const WHY_STALE := "mod46:stale"
const WHY_LOCKED := "mod46:locked"
const WHY_NOT_LOCKED := "mod46:not_locked"


#region 依赖
static func present() -> bool:
	return ResourceLoader.exists(LEDGER31) and ResourceLoader.exists(CONFIG31) and ResourceLoader.exists(LEDGER) \
		and ResourceLoader.exists(CARDS)


static func _dep(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


## MOD-31 的开关表（raw 照 MOD-31 的写法；不在 = null）
static func config31(raw: Variant = {}) -> Variant:
	var c: Variant = _dep(CONFIG31)
	return null if c == null else c.from(raw)
#endregion


#region 状态
## 一趟出行：账本（MOD-31 底下的原账本）、MOD-31 小记录、T24 背包、躲藏牌与这一场的锁定
static func fresh(run_id: String, trip: String, sample: String = T.S_BASE, hide_card: bool = true) -> Dictionary:
	var l: Variant = _dep(LEDGER)
	var m: Variant = _dep(LEDGER31)
	return {"v": V, "ledger": {} if l == null else l.fresh(run_id), "rec31": {} if m == null else m.fresh_rec(),
		"trial": T.fresh(sample), "trip": trip, "hide_card": hide_card, "locked": {}, "fight": {}, "fights": 0, "log": []}


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


## 账本里实持的轻步份数
static func copies(s: Dictionary) -> int:
	var c: Variant = _dep(CARDS)
	var l: Dictionary = s["ledger"]
	return 0 if c == null or l.is_empty() else int(c.copies(l, CARD))
#endregion


#region 升级（交 MOD-31）
static func _ctx(ctx: Dictionary) -> Dictionary:
	var out := ctx.duplicate(true)
	out["base"] = D.START_LAYERS
	return out


static func _wrap(s0: Dictionary, r: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	return {"ok": bool(r["ok"]), "why": String(r["why"]), "state": s, "res": r["res"]}


## 这一场锁着（confirm 到 end_fight）：升级三入口只放行原服务认的重放（同号重开、同请求重发已成交的选牌，账本一笔不动），
## 其余新开、选择、跳过都拒（[constant WHY_LOCKED]），账本、待领、快照与记录都不动；本场按锁定的快照打，战后再领。
## QA-Entrust-Coverage#light-lock
static func _locked_up(s0: Dictionary, r: Dictionary) -> Dictionary:
	if (s0["locked"] as Dictionary).is_empty():
		return _wrap(s0, r)
	var res: Variant = r.get("res")
	if bool(r["ok"]) and res is Dictionary and bool((res as Dictionary).get("replay", false)) \
			and JSON.stringify(r["state"]) == JSON.stringify(s0["ledger"]):
		return _done(s0, res)
	return _no(s0, WHY_LOCKED)


## 开一次普通升级：{ok, why, state, res}；res 是 MOD-31 过滤后的供选（off 列出被关的牌）
static func open_up(s0: Dictionary, cfg: Variant, up_id: String, ctx: Dictionary = {}) -> Dictionary:
	var m: Variant = _dep(LEDGER31)
	if m == null or cfg == null or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_LEDGER)
	return _locked_up(s0, m.open_up(s0["ledger"], cfg, up_id, _ctx(ctx)))


## 选牌（[param card] 可为任何供选里的牌）：同一请求重发回原结果、不加份；关着的牌在原服务前拒
static func pick(s0: Dictionary, cfg: Variant, up_id: String, card: String, req: String, ctx: Dictionary = {}) -> Dictionary:
	var m: Variant = _dep(LEDGER31)
	if m == null or cfg == null or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_LEDGER)
	return _locked_up(s0, m.pick(s0["ledger"], cfg, up_id, card, req, _ctx(ctx)))


static func skip(s0: Dictionary, up_id: String) -> Dictionary:
	var m: Variant = _dep(LEDGER31)
	if m == null or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_LEDGER)
	return _locked_up(s0, m.skip(s0["ledger"], up_id))
#endregion


#region 背包与趟（开战前）
static func _trial(s0: Dictionary, r: Dictionary) -> Dictionary:
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["trial"] = r["state"]
	return _done(s, r["res"])


static func toggle(s0: Dictionary, uid: String) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return _no(s0, WHY_LOCKED)
	return _trial(s0, T.toggle(s0["trial"], uid))


static func swap_light(s0: Dictionary) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return _no(s0, WHY_LOCKED)
	return _trial(s0, T.swap_light(s0["trial"]))


## 换一趟（账本与背包照旧，只换趟号；旧单因此过期）
static func new_trip(s0: Dictionary, trip: String) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return _no(s0, WHY_LOCKED)
	var s := s0.duplicate(true)
	s["trip"] = trip
	return _done(s, {"trip": trip})
#endregion


#region 开场
## 送进 MOD-33 start 的输入：真实背包 + 实持份数 + 是否持躲藏牌
static func input(s: Dictionary) -> Dictionary:
	var o := R.trial_input(s["trial"])
	o["hide_card"] = bool(s["hide_card"])
	o["light"] = copies(s)
	return o


static func start(res: Dictionary, s: Dictionary) -> Dictionary:
	return R.start(res, input(s))


## 对照：T24 原试题的固定四份（同一背包）
static func compare(res: Dictionary, s: Dictionary) -> Dictionary:
	var o := R.trial_input(s["trial"])
	o["hide_card"] = bool(s["hide_card"])
	return R.start(res, o)


static func ticket(res: Dictionary, s: Dictionary) -> Dictionary:
	var tri: Dictionary = s["trial"]
	return {"trip": String(s["trip"]), "rows": R.load_rows(tri), "free": T.free_cells(tri), "weight": T.weight(tri),
		"light": bool(tri["light"]), "hide_card": bool(s["hide_card"]), "copies": copies(s),
		"hide_on": K.on(res, K.HIDE_KEY), "light_on": K.on(res, K.LIGHT_KEY), "pct": int(start(res, s)["pct"])}


## 锁定这一场：{ok, why, state, res}；res = 快照
static func confirm(res: Dictionary, s0: Dictionary, t: Dictionary) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return _no(s0, WHY_LOCKED)
	if ticket(res, s0) != t:
		return _no(s0, WHY_STALE)
	var sk := start(res, s0)
	var s := s0.duplicate(true)
	var snap := t.duplicate(true)
	snap["fight_no"] = int(s0["fights"]) + 1
	snap["hide"] = int(sk["hide"])
	snap["base_layers"] = int(sk["base_layers"])
	snap["extra_layers"] = int(sk["extra_layers"])
	snap["layers"] = int(sk["layers"])
	s["locked"] = snap
	s["fight"] = sk["fight"]
	s["fights"] = int(snap["fight_no"])
	(s["log"] as Array).append(["mod46_confirm", int(snap["fight_no"]), int(snap["pct"])])
	return _done(s, snap)


## 在锁定的开战状态上送一次可闪的敌方出手；同一出手身份重发回首次结果。res 加 next（下一击概率）
static func hit(s0: Dictionary, id: String, roll: int = -1, loss: int = 0) -> Dictionary:
	var fight: Dictionary = s0["fight"]
	if fight.is_empty():
		return _no(s0, WHY_NOT_LOCKED)
	var ev := {"id": id, "kind": D.F_HIT, "loss": loss}
	if roll >= 0:
		ev["roll"] = roll
	var r := D.foe(fight, ev)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["fight"] = r["state"]
	var rec: Dictionary = (r["res"] as Dictionary).duplicate()
	rec["next"] = D.chance(r["state"])
	return _done(s, rec)


## 这一场结束：清掉锁定，下一场重新读键与份数
static func end_fight(s0: Dictionary) -> Dictionary:
	if (s0["locked"] as Dictionary).is_empty():
		return _no(s0, WHY_NOT_LOCKED)
	var s := s0.duplicate(true)
	s["locked"] = {}
	s["fight"] = {}
	(s["log"] as Array).append(["mod46_end", int(s0["fights"])])
	return _done(s, {"fight_no": int(s0["fights"])})
#endregion

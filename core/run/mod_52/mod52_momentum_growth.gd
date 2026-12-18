## MOD-52：借势升级供选到实际回耐。MOD-31 普通升级里逐次选到的借势（momentum）份数，就是交给 MOD-34 [method Mod34FeintRules.fix]
## 的 held.lean；本层不另记份数，只读账本。
##
## 两个开关各管一段：card.momentum（MOD-31）只挡新供选，关了不撤已持；dodge.lean（MOD-34）只挡回耐，关了供选照旧、牌照选。
## 战前方案凭据记下当时的份数：之后再升级（份数变了）旧方案被拒，要重开；已开战的这一场按开战时的份数结到底。
## 选牌留在账本，战前自动取值（[method held]），战中逐事件自动结算（MOD-34 原样），不新增玩家操作。
## MOD-31 与原账本按路径现取（临时配测）：不在时份数为零、升级回 [constant WHY_NO_LEDGER]，不伪造持牌，原演练照常。
class_name Mod52MomentumGrowth
extends RefCounted

const R := preload("res://core/run/mod_34/mod34_feint_rules.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const LEDGER31 := "res://core/run/mod_31/mod31_ledger.gd"
const CONFIG31 := "res://core/run/mod_31/mod31_config.gd"
const RUN31 := "res://core/run/mod_31/mod31_run.gd"
const LEDGER := "res://core/run/faith/p07_action_ledger.gd"
const CARDS := "res://core/run/faith/p07_action_ledger_cards.gd"
const CARD := "momentum"

const V := 1
const WHY_NO_LEDGER := "mod52:no_ledger"
const WHY_IN_FIGHT := "mod52:in_fight"
const WHY_NO_FIGHT := "mod52:no_fight"


#region 依赖
static func present() -> bool:
	for p in [LEDGER31, CONFIG31, RUN31, LEDGER, CARDS]:
		if not ResourceLoader.exists(p):
			return false
	return true


static func _dep(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


static func config31(raw: Variant = {}) -> Variant:
	var c: Variant = _dep(CONFIG31)
	return null if c == null else c.from(raw)
#endregion


#region 状态
## 一局：账本（MOD-31 底下的原账本）、MOD-31 小记录、持不持 01S4、这一场（开战后才有）
static func fresh(run_id: String, feint: bool = true) -> Dictionary:
	var l: Variant = _dep(LEDGER)
	var m: Variant = _dep(LEDGER31)
	return {"v": V, "ledger": {} if l == null else l.fresh(run_id), "rec31": {} if m == null else m.fresh_rec(), "feint": feint,
		"plan": {}, "fight": {}, "fights": 0, "rows": []}


## 账本里实持的借势份数（无配套 = 0，不伪造）
static func copies(s: Dictionary) -> int:
	var c: Variant = _dep(CARDS)
	var l: Dictionary = s["ledger"]
	return 0 if c == null or l.is_empty() else int(c.copies(l, CARD))


## 战前自动取值：交 MOD-34 的 held
static func held(s: Dictionary) -> Dictionary:
	return {"feint": bool(s["feint"]), "lean": copies(s)}


static func _wrap(s0: Dictionary, r: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	return {"ok": bool(r["ok"]), "why": String(r["why"]), "state": s, "res": r["res"]}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": {}}
#endregion


#region 升级（交 MOD-31）
## Fight lock (QA-Entrust-Coverage MOD-52): from a successful [method start] to [method end_fight] no upgrade request may
## change what is held. Only what the ledger already settled is answered, read-only: reopening an upgrade that exists, and
## the same request on an upgrade already picked. Everything else is refused with [constant WHY_IN_FIGHT], state untouched
## (held copies, upgrades still waiting, the ledger and the random stream); a waiting upgrade stays waiting for after the fight.
static func _locked(s0: Dictionary) -> bool:
	return not (s0["fight"] as Dictionary).is_empty()


static func open_up(s0: Dictionary, cfg: Variant, up_id: String, ctx: Dictionary = {}) -> Dictionary:
	var m: Variant = _dep(LEDGER31)
	if m == null or cfg == null or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_LEDGER)
	if _locked(s0) and not ((s0["ledger"] as Dictionary).get("ups", {}) as Dictionary).has(up_id):
		return _no(s0, WHY_IN_FIGHT)
	return _wrap(s0, m.open_up(s0["ledger"], cfg, up_id, ctx))


static func pick(s0: Dictionary, cfg: Variant, up_id: String, card: String, req: String, ctx: Dictionary = {}) -> Dictionary:
	var m: Variant = _dep(LEDGER31)
	if m == null or cfg == null or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_LEDGER)
	if _locked(s0):
		var rec: Dictionary = ((s0["ledger"] as Dictionary).get("ups", {}) as Dictionary).get(up_id, {})
		if req == "" or String(rec.get("state", "")) != "picked" or String(rec.get("req", "")) != req:
			return _no(s0, WHY_IN_FIGHT)
	return _wrap(s0, m.pick(s0["ledger"], cfg, up_id, card, req, ctx))


static func skip(s0: Dictionary, up_id: String) -> Dictionary:
	var m: Variant = _dep(LEDGER31)
	if m == null or (s0["ledger"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_LEDGER)
	if _locked(s0):
		return _no(s0, WHY_IN_FIGHT)
	return _wrap(s0, m.skip(s0["ledger"], up_id))


## 读回一轮（MOD-31 的存读）：[状态, 配置]；本层自己的这一场照原样带回
static func round_trip(s0: Dictionary, cfg: Variant) -> Array:
	var r: Variant = _dep(RUN31)
	if r == null or (s0["ledger"] as Dictionary).is_empty():
		return [s0.duplicate(true), cfg]
	var back: Array = r.round_trip(s0["ledger"], cfg, s0["rec31"])
	var s := s0.duplicate(true)
	s["ledger"] = back[0]
	s["rec31"] = back[2]
	return [s, back[1]]
#endregion


#region 开战
## 战前凭据（MOD-34 原样，held 用账本实持）
static func ticket(res: Dictionary, s: Dictionary, choice: String) -> Dictionary:
	return R.ticket(res, held(s), choice)


## 固定方案并开战：{ok, why, state, res}；res = 方案。份数或借势键在凭据之后变了 = MOD-34 的 stale
static func start(res: Dictionary, s0: Dictionary, t: Dictionary, base: Dictionary) -> Dictionary:
	if not (s0["fight"] as Dictionary).is_empty():
		return _no(s0, WHY_IN_FIGHT)
	var r := R.fix(res, held(s0), t, base)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["plan"] = r["plan"]
	s["fight"] = R.fight(r["plan"])
	s["fights"] = int(s0["fights"]) + 1
	s["rows"] = []
	return {"ok": true, "why": "", "state": s, "res": r["plan"]}


## 战中自动结算一个敌方事件；回执加 want（份数 × 3 的应回）、over（被上限截掉的）、next（下一击概率）
static func send(s0: Dictionary, ev: Dictionary) -> Dictionary:
	if (s0["fight"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_FIGHT)
	var r := R.send(s0["fight"], ev)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["fight"] = r["state"]
	var rec: Dictionary = (r["res"] as Dictionary).duplicate()
	var want := D.LEAN_STAMINA * int(s0["plan"].get("lean", 0)) if bool(rec.get("dodged", false)) and not bool(rec.get("replay", false)) else 0
	rec["want"] = want
	rec["over"] = want - int(rec.get("stamina", 0)) if not bool(rec.get("replay", false)) else 0
	rec["next"] = D.chance(r["state"])
	rec["stamina_now"] = int((r["state"] as Dictionary)["stamina"])
	if not bool(rec.get("replay", false)):
		(s["rows"] as Array).append(rec)
	return {"ok": true, "why": "", "state": s, "res": rec}


## 这一场结束：清掉方案，下一场重新取值
static func end_fight(s0: Dictionary) -> Dictionary:
	if (s0["fight"] as Dictionary).is_empty():
		return _no(s0, WHY_NO_FIGHT)
	var s := s0.duplicate(true)
	s["plan"] = {}
	s["fight"] = {}
	return {"ok": true, "why": "", "state": s, "res": {"fights": int(s0["fights"])}}


## 一场的汇总：{dodged, sure, chance, regain, want, over, stamina, layers, next, draws}
static func summary(s: Dictionary) -> Dictionary:
	var out := {"dodged": 0, "sure": 0, "chance": 0, "regain": 0, "want": 0, "over": 0, "draws": 0}
	for rec in s["rows"]:
		if bool(rec.get("dodged", false)):
			out["dodged"] += 1
		if String(rec["src"]) == D.SRC_SURE:
			out["sure"] += 1
		elif String(rec["src"]) == D.SRC_CHANCE:
			out["chance"] += 1
		out["regain"] += int(rec.get("stamina", 0))
		out["want"] += int(rec["want"])
		out["over"] += int(rec["over"])
		out["draws"] += int(rec.get("draws", 0))
	var f: Dictionary = s["fight"]
	out["stamina"] = int(f.get("stamina", 0))
	out["layers"] = int(f.get("layers", 0))
	out["next"] = D.chance(f) if not f.is_empty() else -1
	return out
#endregion

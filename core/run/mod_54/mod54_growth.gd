## MOD-54：游走从普通升级到实付攻击补层。供选、选牌、封顶全是原服务（Mod31Ledger / P07ActionLedgerCards），开战后的计数、
## 补层、冷却全是 MOD-38（Mod38RatRules.start / send / retune，经 L2-17 闪避）。本层只把两段接上：
## - 升级：[method offer] / [method pick] / [method skip] 原样交原服务；card.scurry 关着只挡新供选，已持不撤；满三份后原服务
##   不再供选，过期的供选（别的升级先拿满）原服务拒 gone；
## - 开战：[method start] 用 P07ActionLedgerCards.copies 读 scurry 份数，交 Mod38RatRules.start 的 rat（零份也交 0），
##   dodge.rat 开关按开战时的配置；战中事件 [method send] 原样交 Mod38RatRules.send（同一回执重送 = 原服务重放，不多记）；
## - 开发演练改有效开关：[method retune] 只在有效值真变了时调 Mod38RatRules.retune（清计数，保留层与冷却，不补记）；
##   相同值或别的键不调用。下一场 start 重读键与份数。战中无交互。
## 状态 {v, save, trip, ledger, rec31, fights}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod54Growth
extends RefCounted

const R38 := preload("res://core/run/mod_38/mod38_rat_rules.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const V := 1
const X_NO_FIGHT := "mod54:no_fight"
const X_OPEN := "mod54:fight_open"

const BLOCKED := [
	{"at": "Mod38RatRules.start takes rat copies as an input",
		"need": "the fight host reads P07ActionLedgerCards.copies(ledger, scurry) at start (Mod54Growth.start), 0 included"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _absent(s: Dictionary, cfg: Mod54Config) -> bool:
	return not Mod54Keys.present() or cfg.c31 == null or (s.get("ledger", {}) as Dictionary).is_empty()


static func open(save: String, trip: String, cfg: Mod54Config) -> Dictionary:
	var s := {"v": V, "save": save, "trip": trip, "ledger": {}, "rec31": {}, "fights": {}}
	if not Mod54Keys.present() or cfg.c31 == null:
		return _no(s, Mod54Keys.WHY_ABSENT)
	var L: Variant = Mod54Keys.get_script_at(Mod54Keys.LEDGER)
	var M: Variant = Mod54Keys.get_script_at(Mod54Keys.M31_LEDGER)
	s["ledger"] = L.fresh("%s:%s" % [save, trip])
	s["rec31"] = M.fresh_rec()
	return _ok(s, {"copies": 0})


static func copies(s: Dictionary) -> int:
	var C: Variant = Mod54Keys.get_script_at(Mod54Keys.CARDS)
	if C == null or (s.get("ledger", {}) as Dictionary).is_empty():
		return 0
	return int(C.copies(s["ledger"], Mod54Keys.SCURRY))


## 原牌预览（再拿一份）：{now, then, left 还可再选}
static func preview(s: Dictionary) -> Dictionary:
	var C: Variant = Mod54Keys.get_script_at(Mod54Keys.CARDS)
	if C == null or (s.get("ledger", {}) as Dictionary).is_empty():
		return {}
	return C.preview(s["ledger"], Mod54Keys.SCURRY)


static func _with(s0: Dictionary, r: Dictionary) -> Dictionary:
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["ledger"] = r["state"]
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["scurry_now"] = copies(s)
	res["scurry_preview"] = preview(s)
	return _ok(s, res)


static func offer(s0: Dictionary, cfg: Mod54Config, up_id: String) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod54Keys.WHY_ABSENT)
	var M: Variant = Mod54Keys.get_script_at(Mod54Keys.M31_LEDGER)
	return _with(s0, M.open_up(s0["ledger"], cfg.c31, up_id))


static func pick(s0: Dictionary, cfg: Mod54Config, up_id: String, card: String, req: String) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod54Keys.WHY_ABSENT)
	var M: Variant = Mod54Keys.get_script_at(Mod54Keys.M31_LEDGER)
	return _with(s0, M.pick(s0["ledger"], cfg.c31, up_id, card, req))


## 取消这次升级（什么也不拿，牌留给以后）
static func skip(s0: Dictionary, cfg: Mod54Config, up_id: String) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod54Keys.WHY_ABSENT)
	var M: Variant = Mod54Keys.get_script_at(Mod54Keys.M31_LEDGER)
	return _with(s0, M.skip(s0["ledger"], up_id))


## 开一场：份数此刻从账本读，交 MOD-38；[param o] 其余开局选项照传（light 等）。同号已开 = 原开局
static func start(s0: Dictionary, cfg: Mod54Config, id: String, o: Dictionary = {}) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod54Keys.WHY_ABSENT)
	if (s0["fights"] as Dictionary).has(id):
		var f0: Dictionary = s0["fights"][id]
		return _ok(s0, {"id": id, "held": int(f0["held"]), "rat_on": bool(f0["rat_on"]), "replay": true})
	var held := copies(s0)
	var p := o.duplicate()
	p["rat"] = held
	var st: Dictionary = R38.start(cfg.res38, p)
	var s := s0.duplicate(true)
	(s["fights"] as Dictionary)[id] = {"state": st["state"], "held": held, "rat_on": bool(st["rat_on"]), "rows": [], "retunes": 0}
	return _ok(s, {"id": id, "held": held, "rat_on": bool(st["rat_on"]), "cards": st["cards"], "replay": false})


## 送一个事件（原服务；同一回执重送回原回执，不多记）
static func send(s0: Dictionary, id: String, ev: Dictionary) -> Dictionary:
	if not (s0["fights"] as Dictionary).has(id):
		return _no(s0, X_NO_FIGHT)
	var f: Dictionary = s0["fights"][id]
	var r := R38.send(f["state"], ev)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	var nf: Dictionary = s["fights"][id]
	nf["state"] = r["state"]
	(nf["rows"] as Array).append((r["res"] as Dictionary).duplicate(true))
	return _ok(s, r["res"])


## 开发演练改配置：有效值变了才调原 retune（从下一事件起，清计数、留层与冷却）；相同值或别的键不调
static func retune(s0: Dictionary, id: String, cfg_new: Mod54Config) -> Dictionary:
	if not (s0["fights"] as Dictionary).has(id):
		return _no(s0, X_NO_FIGHT)
	var f: Dictionary = s0["fights"][id]
	if cfg_new.rat_on() == bool(f["rat_on"]):
		return _ok(s0, {"called": false, "rat_on": bool(f["rat_on"])})
	var s := s0.duplicate(true)
	var nf: Dictionary = s["fights"][id]
	nf["state"] = R38.retune(nf["state"], cfg_new.res38, int(nf["held"]))
	nf["rat_on"] = cfg_new.rat_on()
	nf["retunes"] = int(nf["retunes"]) + 1
	return _ok(s, {"called": true, "rat_on": cfg_new.rat_on()})


## 一场的可比事实
static func fight_facts(s: Dictionary, id: String) -> Dictionary:
	if not (s["fights"] as Dictionary).has(id):
		return {}
	var f: Dictionary = s["fights"][id]
	var st: Dictionary = f["state"]
	var loss := 0
	var fired: Array = []
	for r in f["rows"]:
		var row: Dictionary = r
		if bool(row.get("replay", false)):
			continue
		loss += int(row.get("loss", 0))
		if int(row.get("trigger", 0)) > 0:
			fired.append("%s#%d" % [String(row.get("id", "")), int(row["trigger"])])
	return {"held": int(f["held"]), "rat_on": bool(f["rat_on"]), "layers": int(st["layers"]), "count": int(st["rat_count"]),
		"cool": int(st["rat_cool"]), "fired": int(st["rat_fired"]), "loss": loss, "triggers": fired, "retunes": int(f["retunes"]),
		"rows": (f["rows"] as Array).size()}


static func facts(s: Dictionary) -> Dictionary:
	var fs := {}
	for id in s["fights"]:
		fs[String(id)] = fight_facts(s, String(id))
	var ups: Array = []
	var L: Dictionary = s["ledger"]
	for id in L.get("up_order", []):
		var r: Dictionary = L["ups"][id]
		ups.append([String(id), String(r["state"]), String(r["pick"]), String(r["req"])])
	return {"scurry": copies(s), "ups": ups, "fights": fs}

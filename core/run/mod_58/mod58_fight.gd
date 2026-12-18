## MOD-58：游走补层与假退必闪共用一份闪避状态。升级与游走份数全是 MOD-54（Mod54Growth.offer / pick / skip / start / send，
## 经 MOD-31 账本与 MOD-38），假退方案与必闪全是 MOD-34（Mod34FeintRules.options / ticket / fix）。本层只把两段接上：
## - 背包：[method ticket] 用 MOD-34 记下选择；held = {feint: 主机给的 01S4 持有, lean: 账本里的借势份数}；
## - 开战：[method begin] 用 Mod34FeintRules.fix 定方案（关假退的旧选择拒 mod34:feint_off，不改成普通），把方案当 o 交
##   Mod54Growth.start——游走份数由 54 从账本读，方案里的 rat 不带进去；MOD-34 不在时只能普通开战，假退拒 [constant Mod58Keys.WHY_NO34]；
## - 战中：[method send] 逐事件只调 Mod54Growth.send，回执加事件号、判定来源、取样次数、补层触发号、冷却、必闪余量、实损、
##   实回、层数；同一事件重发 = 原服务重放，不多计；Mod34FeintRules.run 只作对照；
## - 开战即锁：到 [method end] 之前，升级、选牌、跳过、新方案均拒 [constant X_BATTLE]；同号再开战 = 原开局，不回满必闪。
## 状态 {v, s54, plans, rows, battle}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod58Fight
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const V := 1
const PLAIN := "plain"
const FEINT := "feint"
const X_BATTLE := "mod58:in_battle"
const X_NOT_OPEN := "mod58:no_battle"

const BLOCKED := [
	{"at": "Mod54Growth.start and Mod34FeintRules.fight both build a dodge state with D.fresh",
		"need": "one state: the fixed feint plan is the o of Mod54Growth.start (Mod58Fight.begin); events only through Mod54Growth.send"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _r34() -> Variant:
	return Mod58Keys.get_script_at(Mod58Keys.M34_RULES)


static func open(save: String, trip: String, cfg: Mod58Config) -> Dictionary:
	var o := Mod54Growth.open(save, trip, cfg.c54)
	var s := {"v": V, "s54": o["state"], "plans": {}, "rows": {}, "battle": ""}
	if not bool(o["ok"]):
		return _no(s, String(o["why"]))
	return _ok(s, o["res"])


static func lean_held(s: Dictionary) -> int:
	var C: Variant = Mod54Keys.get_script_at(Mod54Keys.CARDS)
	if C == null or (s["s54"].get("ledger", {}) as Dictionary).is_empty():
		return 0
	return int(C.copies(s["s54"]["ledger"], Mod58Keys.LEAN))


static func held(s: Dictionary, feint_held: bool) -> Dictionary:
	return {"feint": feint_held, "lean": lean_held(s)}


static func _pack(s0: Dictionary, r: Dictionary) -> Dictionary:
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["s54"] = r["state"]
	return _ok(s, r["res"])


static func offer(s0: Dictionary, cfg: Mod58Config, up_id: String) -> Dictionary:
	if String(s0["battle"]) != "":
		return _no(s0, X_BATTLE)
	return _pack(s0, Mod54Growth.offer(s0["s54"], cfg.c54, up_id))


static func pick(s0: Dictionary, cfg: Mod58Config, up_id: String, card: String, req: String) -> Dictionary:
	if String(s0["battle"]) != "":
		return _no(s0, X_BATTLE)
	return _pack(s0, Mod54Growth.pick(s0["s54"], cfg.c54, up_id, card, req))


static func skip(s0: Dictionary, cfg: Mod58Config, up_id: String) -> Dictionary:
	if String(s0["battle"]) != "":
		return _no(s0, X_BATTLE)
	return _pack(s0, Mod54Growth.skip(s0["s54"], cfg.c54, up_id))


## 背包里的可选方案（普通开战总在；假退要持 01S4、MOD-34 在且键开）
static func options(s: Dictionary, cfg: Mod58Config, feint_held: bool) -> Array:
	if String(s["battle"]) != "":
		return []
	if not Mod58Keys.has34():
		return [PLAIN]
	return _r34().options(cfg.res34, held(s, feint_held))


static func ticket(s: Dictionary, cfg: Mod58Config, feint_held: bool, choice: String) -> Dictionary:
	if String(s["battle"]) != "":
		return {"why": X_BATTLE}
	if not Mod58Keys.has34():
		return {"choice": choice, "feint_on": false, "lean_on": true, "held": held(s, feint_held)}
	return _r34().ticket(cfg.res34, held(s, feint_held), choice)


## 开一场：MOD-34 定方案，交 Mod54Growth.start（游走份数由 54 从账本读）。[param base] 其余开局（stamina、light、seed…）
static func begin(s0: Dictionary, cfg: Mod58Config, id: String, t: Dictionary, feint_held: bool, base: Dictionary = {}) -> Dictionary:
	if (s0["plans"] as Dictionary).has(id):
		var again: Dictionary = Mod54Growth.start(s0["s54"], cfg.c54, id, s0["plans"][id])["res"]
		again["plan"] = (s0["plans"][id] as Dictionary).duplicate(true)
		return _ok(s0, again)
	if String(s0["battle"]) != "":
		return _no(s0, X_BATTLE, {"battle": String(s0["battle"])})
	var h := held(s0, feint_held)
	var plan := {}
	if Mod58Keys.has34():
		var f: Dictionary = _r34().fix(cfg.res34, h, t, base)
		if not bool(f["ok"]):
			return _no(s0, String(f["why"]))
		plan = f["plan"]
	else:
		if String(t.get("choice", "")) != PLAIN:
			return _no(s0, Mod58Keys.WHY_NO34)
		plan = base.duplicate()
		plan["feint"] = false
		plan["lean"] = int(h["lean"])
	plan.erase("rat")     # 游走份数只从账本读
	var r := Mod54Growth.start(s0["s54"], cfg.c54, id, plan)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["s54"] = r["state"]
	(s["plans"] as Dictionary)[id] = plan.duplicate(true)
	(s["rows"] as Dictionary)[id] = []
	s["battle"] = id
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["plan"] = plan.duplicate(true)
	res["sure"] = int(s["s54"]["fights"][id]["state"]["sure"])
	res["layers"] = int(s["s54"]["fights"][id]["state"]["layers"])
	return _ok(s, res)


## 送一个事件（只调 Mod54Growth.send）
static func send(s0: Dictionary, id: String, ev: Dictionary) -> Dictionary:
	var r := Mod54Growth.send(s0["s54"], id, ev)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["s54"] = r["state"]
	var st: Dictionary = s["s54"]["fights"][id]["state"]
	var rec: Dictionary = r["res"]
	var foe := String(rec.get("side", "")) == "foe"
	var replay := bool(rec.get("replay", false))
	var row := {"id": String(rec["id"]), "side": String(rec.get("side", "")), "src": String(rec.get("src", "")) if foe else "",
		"draws": 1 if foe and not replay and String(rec.get("src", "")) in [D.SRC_CHANCE, D.SRC_ROLL_MISS] else 0,
		"pct": int(rec.get("pct", -1)), "roll": int(rec.get("roll", -1)), "trigger": int(rec.get("trigger", 0)),
		"count": int(rec.get("count", 0)), "cool": int(rec.get("cool", -1)), "sure": int(st["sure"]), "loss": int(rec.get("loss", 0)),
		"regain": int(rec.get("stamina", 0)), "layers": int(rec.get("layers_after", st["layers"])), "replay": replay}
	if not replay:
		(s["rows"][id] as Array).append(row)
	return _ok(s, row)


## 战斗结束、回到背包：解锁
static func end(s0: Dictionary, id: String) -> Dictionary:
	if String(s0["battle"]) != id or id == "":
		return _no(s0, X_NOT_OPEN)
	var s := s0.duplicate(true)
	s["battle"] = ""
	return _ok(s, {"id": id})


## MOD-34 单跑对照：同一方案只送敌方事件（[param evs] 里 side = foe 的），回执与本层同号行比来源、取样、实损、实回、必闪
static func contrast(s: Dictionary, id: String, evs: Array) -> Dictionary:
	if not Mod58Keys.has34() or not (s["plans"] as Dictionary).has(id):
		return {}
	var foes: Array = evs.filter(func(e: Dictionary) -> bool: return String(e.get("side", "foe")) == "foe")
	var alone: Dictionary = _r34().run(s["plans"][id], foes)
	var mine := {}
	for r in s["rows"][id]:
		mine[String(r["id"])] = r
	var same := true
	var rows: Array = []
	for a in alone["rows"]:
		var m: Dictionary = mine.get(String(a["id"]), {})
		var ok := not m.is_empty() and String(m["src"]) == String(a["src"]) and int(m["draws"]) == int(a["draws"]) \
			and int(m["loss"]) == int(a["loss"]) and int(m["regain"]) == int(a["stamina"]) and int(m["sure"]) == int(a["sure_after"])
		same = same and ok
		rows.append([String(a["id"]), String(a["src"]), int(a["draws"]), int(a["loss"]), int(a["stamina"]), ok])
	return {"same": same, "rows": rows}


## 一场的可比事实
static func facts(s: Dictionary, id: String) -> Dictionary:
	var f := Mod54Growth.fight_facts(s["s54"], id)
	if f.is_empty():
		return {}
	var st: Dictionary = s["s54"]["fights"][id]["state"]
	var draws := 0
	var regain := 0
	for r in s["rows"][id]:
		draws += int(r["draws"])
		regain += int(r["regain"])
	f["sure"] = int(st["sure"])
	f["draws"] = draws
	f["regain"] = regain
	f["stamina"] = int(st["stamina"])
	f["battle"] = String(s["battle"])
	f["plan"] = (s["plans"][id] as Dictionary).duplicate(true)
	return f

## P07-L2-17 A2 · 三趟可操作对照：同一角色的十张专属牌分三趟用，每趟至多五张，按五个正常位选进来。
##
## 一趟 = 样本地图上走到一个已知固定普通战点，按 L2-13 的战前页行动，接各上游的隔离模块：
## - 走路与探头：[P07AndreusCombosScout]（本卡），步数和探头点数从样本倒计时里扣
## - 战前页：L2-13 [P07ActionChoice]（候选开）；偷袭削血与首动：本卡 A1 [P07AndreusCombos]
## - 偷取与选物：L2-15 [P07TheftPool] / [P07TheftPoolHand]；趁乱脱身：L2-16 [P07EscapeOddsTry]
## - 败后求饶：L2-16 [P07EscapeOddsRansom]（十牌版，无上限）
## - 战斗：只跑本卡的闪避与先手隔离事件（[P07AndreusCombosDodge]），按固定样本来袭；胜负由操作者点（模拟边界，不算战斗）
## 纯状态转换：[method act] 收一份状态、给一份新状态；同一请求号回首次结果，不重扣、不重掷。
class_name P07AndreusCombosTrip
extends RefCounted

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const AC := preload("res://core/run/faith/p07_action_choice.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const V := 1

## 三趟：专属牌（按 6/12/18/24/30 级依次选进来）、普通牌份数、样本地图、开局负重
const TRIPS := {
	1: {"cards": ["01P4", "01S3", "01S1", "01P1"], "normal": {"wait": 1}, "map": "two_ways", "weight": 30, "coins": 30},
	2: {"cards": ["01P4", "01P5", "01S3", "01S5", "01S4"], "normal": {"rat": 1}, "map": "two_ways", "weight": 40, "coins": 30},
	3: {"cards": ["01P3", "01P1", "01S4", "01P2", "01S2"], "normal": {"light": 1, "lean": 1}, "map": "dead_end", "weight": 24,
		"coins": 50},
}
const TRIP_IDS: Array[int] = [1, 2, 3]

const FOE_HP := 200
const FOE_FIRST := 12
const ME_FIRST := 24
const LEFT := 3
const CAPACITY := 48
const COUNTDOWN := 12
const STAMINA := 20
const PRICE := 100
## 敌方样本来袭：每 2 秒一次，第二次三段；每次落地损失 12（已过护甲格挡）；5 秒处一次独立持续伤害 3（不判定）
const FOE_EVERY := 20
const FOE_LOSS := 12
const FOE_UNTIL := 100
const DOT_AT := 50
const DOT_LOSS := 3
## 己方样本出手：每 1 秒一次，共十次，第四次落空
const MY_EVERY := 10
const MY_HITS := 10
const MY_MISS := 3
## 躲藏样本（第三趟）：两只包里的空格，一格重复列出、一格禁用
const FREE_CELLS := [[0, 0], [0, 1], [1, 1], [1, 1], [4, 2], [5, 0], [5, 1], [6, 0]]
const DISABLED := [[6, 0]]
## 偷取样本池：[物品, 编号]（真实定义）；求饶样本托盘：[物品, 键, 样本估价]
const LOOT: Array = [["shortsword", 11], ["salve", 12], ["copper_ingot", 13], ["bandage", 14]]
const TRAY: Array = [["copper_ingot", "t40", 40], ["spyglass", "t70", 70]]
const SEED_FROM := 20261217

# 阶段
const ST_MAP := "map"
const ST_PAGE := "page"
const ST_PICK := "pick"
const ST_FIGHT := "fight"
const ST_RANSOM := "ransom"
const ST_END := "end"

# 动作
const A_WALK := "walk"
const A_PROBE := "probe"
const A_PICK := "pick"
const A_WIN := "win"
const A_LOSE := "lose"
const A_TRAY := "tray"
const A_HAGGLE := "haggle"
const A_PAY := "pay"

# 结果
const O_STAY := "stay"
const O_WON := "won"
const O_PAID := "paid"

const X_OK := ""
const X_BAD := "bad"
const X_STAGE := "stage"
const X_SHORT := "short"
const X_COUNTDOWN := "countdown"
const X_SAME_REQ := "same_req"


#region 开一趟
## 一趟的初始状态。[param seed_value] 决定偷取、脱身和闪避的取样（与正式随机流无关）
static func fresh(trip: int, seed_value: int) -> Dictionary:
	var def: Dictionary = TRIPS.get(trip, TRIPS[1])
	var slots := C.fresh()
	var levels: Array = C.SLOTS.duplicate()
	for id in def["cards"]:
		var r := C.pick(slots, int(levels.pop_front()), String(id), {})
		slots = r["state"]
	var cards: Array = C.chosen(slots)
	var enemy := "s1:R1:m1:E%d" % trip
	var entries: Array = []
	for row in LOOT:
		entries.append(P.entry_of_def(item_def(String(row[0])), int(row[1]), enemy + ":loot"))
	return {"v": V, "trip": trip, "seed": seed_value, "slots": slots, "cards": cards, "normal": (def["normal"] as Dictionary).duplicate(),
		"scout": SC.fresh(String(def["map"]), {"mark": "01P4" in cards, "probe": "01S3" in cards}), "stage": ST_MAP, "enc": 0,
		"left": LEFT, "coins": int(def["coins"]), "countdown": COUNTDOWN, "weight": int(def["weight"]), "capacity": CAPACITY,
		"pool": P.lock(enemy, enemy + ":loot", entries, seed_value), "taken": [], "forced": false, "try": T.fresh(enemy, seed_value),
		"fight": {}, "ransom": {}, "tray": [], "haggle_on": false, "outcome": "", "used": {}, "seen": {}, "log": []}


static func item_def(id: String) -> ItemDef:
	var path := "res://data/items/%s.tres" % id
	return load(path) as ItemDef if ResourceLoader.exists(path) else null


## 第二趟要分别看脱身成功和失败：[param lucky] 取第一个脱身取样 < 30 的种子，否则取第一个 ≥ 90 的
static func seed_for(trip: int, lucky: bool) -> int:
	var sd := SEED_FROM
	var enemy := "s1:R1:m1:E%d" % trip
	while true:
		var roll := T.roll_of(T.fresh(enemy, sd), 1)
		if (lucky and roll < 30) or (not lucky and roll >= 90):
			return sd
		sd += 1
	return sd
#endregion


#region 读
static func held(s: Dictionary, id: String) -> bool:
	return id in (s["cards"] as Array)


static func insight(s: Dictionary) -> int:
	return SC.insight(s["scout"])


static func taken_cells(s: Dictionary) -> int:
	var n := 0
	for row in s["taken"]:
		if int((row as Dictionary)["enc"]) == int(s["enc"]):
			n += int((row as Dictionary)["cells"])
	return n


## 战前页的快照（L2-13）
static func page_snap(s: Dictionary) -> Dictionary:
	var stage := AC.ST_ARRIVE
	if String(s["stage"]) == ST_PICK:
		stage = AC.ST_PICK
	elif bool(s["forced"]):
		stage = AC.ST_FORCED
	elif String(s["stage"]) != ST_PAGE:
		stage = AC.ST_DONE
	var stolen := 0
	for row in s["taken"]:
		if int((row as Dictionary)["enc"]) == int(s["enc"]):
			stolen += 1
	var marks := (s["scout"]["marks"] as Array).size()
	return {"on": true, "kind": AC.K_BATTLE, "stage": stage, "left": int(s["left"]), "cap": LEFT, "cards": (s["cards"] as Array).duplicate(),
		"enemy_hands": int(s["pool"]["hand"]), "stolen": stolen, "cells": taken_cells(s), "weight": int(s["weight"]),
		"capacity": int(s["capacity"]), "insight": insight(s), "probe": int(s["scout"]["probe"]) > 0,
		"known_empty": P.known_empty(s["pool"]), "foe_hp": FOE_HP, "hp_fraction": float(C.raid(FOE_HP, marks, held(s, "01S1"))["pct"]) / 100.0}


static func page_rows(s: Dictionary) -> Array[Dictionary]:
	return AC.actions(page_snap(s))


static func page_row(s: Dictionary, id: String) -> Dictionary:
	for r in page_rows(s):
		if String(r["id"]) == id:
			return r
	return {}


## 这一步能做的动作：{id: why}（地图上的走路按相邻点列出）
static func acts(s: Dictionary) -> Dictionary:
	var out := {}
	match String(s["stage"]):
		ST_MAP:
			var m := SC.map_of(String(s["scout"]["map"]))
			for n in SC.next_to(m, String(s["scout"]["at"])):
				out["%s:%s" % [A_WALK, n]] = X_OK if int(s["countdown"]) >= 1 else X_COUNTDOWN
			for n in range(1, C.PROBE_MAX + 1):
				var why := SC.probe_why(s["scout"], n)
				if why != SC.X_NO_CARD:
					out["%s:%d" % [A_PROBE, n]] = why if why != X_OK or int(s["countdown"]) >= n else X_COUNTDOWN
		ST_PAGE, ST_PICK:
			for r in page_rows(s):
				out[String(r["id"])] = String(r["why"])
			if String(s["stage"]) == ST_PICK:
				var rec := H.hand_rec(s["pool"], int(s["pool"]["hand"]))
				for k in rec.get("offer", []):
					out["%s:%s" % [A_PICK, k]] = X_OK
		ST_FIGHT:
			out[A_WIN] = X_OK
			out[A_LOSE] = X_OK
		ST_RANSOM:
			for row in TRAY:
				out["%s:%s" % [A_TRAY, row[1]]] = X_OK
			out[A_HAGGLE] = String(ransom_plan(s, true)["haggle_why"])
			out[A_PAY] = String(ransom_plan(s, bool(s["haggle_on"]))["why"])
	return out
#endregion


#region 动作
## 一次操作。[param q]：`req` 请求号、`act`（walk / probe / 战前页动作号 / pick / win / lose / tray / haggle / pay）、
## `to` / `n` / `key`。同一请求号回首次结果（replay = true）
static func act(s0: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var what := String(q.get("act", ""))
	if req == "" or what == "":
		return _no(s0, X_BAD)
	if (s0["seen"] as Dictionary).has(req):
		var again: Dictionary = (s0["seen"][req] as Dictionary).duplicate(true)
		if String(again.get("act", "")) != what:
			return _no(s0, X_SAME_REQ)
		again["replay"] = true
		return {"ok": true, "why": X_OK, "state": s0, "res": again}
	var r := _do(s0, what, q)
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["act"] = what
	(s["seen"] as Dictionary)[req] = res.duplicate(true)
	(s["log"] as Array).append([req, what, String(q.get("to", q.get("key", str(q.get("n", "")))))])
	res["replay"] = false
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _do(s0: Dictionary, what: String, q: Dictionary) -> Dictionary:
	match what:
		A_WALK:
			return _walk(s0, String(q.get("to", "")))
		A_PROBE:
			return _probe(s0, int(q.get("n", 0)))
		A_PICK:
			return _pick(s0, String(q.get("key", "")))
		A_WIN, A_LOSE:
			return _end_fight(s0, what == A_WIN)
		A_TRAY:
			return _tray(s0, String(q.get("key", "")))
		A_HAGGLE:
			return _haggle(s0)
		A_PAY:
			return _pay(s0)
	return _page_act(s0, what, String(q.get("req", "")))


static func _walk(s0: Dictionary, to: String) -> Dictionary:
	if String(s0["stage"]) != ST_MAP:
		return _no(s0, X_STAGE)
	if int(s0["countdown"]) < 1:
		return _no(s0, X_COUNTDOWN)
	var r := SC.walk(s0["scout"], to)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["scout"] = r["state"]
	s["countdown"] = int(s["countdown"]) - 1
	if bool(r["res"]["mark"]):
		_use(s, "01P4")
	if bool(r["res"]["contact"]):
		s["stage"] = ST_PAGE
		s["enc"] = int(s["enc"]) + 1
		s["forced"] = false
	return _yes(s, r["res"])


static func _probe(s0: Dictionary, n: int) -> Dictionary:
	if String(s0["stage"]) != ST_MAP:
		return _no(s0, X_STAGE)
	var why := SC.probe_why(s0["scout"], n)
	if why != X_OK:
		return _no(s0, why)
	if int(s0["countdown"]) < n:
		return _no(s0, X_COUNTDOWN)
	var r := SC.probe(s0["scout"], n)
	var s := s0.duplicate(true)
	s["scout"] = r["state"]
	s["countdown"] = int(s["countdown"]) - n
	_use(s, "01S3")
	return _yes(s, r["res"])


## 战前页的动作（按 L2-13 的行）
static func _page_act(s0: Dictionary, id: String, req: String) -> Dictionary:
	if not String(s0["stage"]) in [ST_PAGE, ST_PICK]:
		return _no(s0, X_STAGE)
	var row := page_row(s0, id)
	if row.is_empty():
		return _no(s0, X_BAD)
	if String(row["why"]) != X_OK:
		return _no(s0, String(row["why"]))
	var s := s0.duplicate(true)
	match id:
		AC.A_FREE, AC.A_SLIP:
			s["left"] = int(s["left"]) - int(row["cost"])
			return _leave(s, {"pay": int(row["cost"])})
		AC.A_CHAOS:
			return _chaos(s, req)
		AC.A_STEAL:
			return _steal(s, req)
		AC.A_FIGHT, AC.A_FEINT, AC.A_AMBUSH:
			s["left"] = int(s["left"]) - int(row["cost"])
			return _yes(_start_fight(s, id), {"pay": int(row["cost"])})
	return _no(s0, X_BAD)


## 逃跑留在原点：敌人还在，记录保留
static func _leave(s: Dictionary, res: Dictionary) -> Dictionary:
	s["scout"] = SC.at_enemy(s["scout"], SC.AT_ESCAPE)["state"]
	s["stage"] = ST_MAP
	s["outcome"] = O_STAY
	res["kept"] = (s["taken"] as Array).size()
	return _yes(s, res)


static func _steal(s: Dictionary, req: String) -> Dictionary:
	var eye := held(s, "01P5")
	var r := H.request(s["pool"], {"req": req, "enc": int(s["enc"]), "hand": H.next_hand(s["pool"]), "left": int(s["left"]),
		"eye": eye, "case": 0, "insight": insight(s) > 0})
	if not bool(r["ok"]):
		return _no(s, String(r["why"]))
	s["pool"] = r["state"]
	s["left"] = int(s["left"]) - int(r["res"].get("pay", 0))
	if bool(r["res"]["hit"]):
		s["stage"] = ST_PICK
		if eye and (r["res"]["offer"] as Array).size() > 1:
			_use(s, "01P5")
	else:
		s["forced"] = true
	return _yes(s, r["res"])


static func _pick(s0: Dictionary, key: String) -> Dictionary:
	if String(s0["stage"]) != ST_PICK:
		return _no(s0, X_STAGE)
	var hand := int(s0["pool"]["hand"])
	var r := H.pick(s0["pool"], hand, key)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["pool"] = r["state"]
	var e := P.entry(s["pool"], key)
	(s["taken"] as Array).append({"key": key, "id": String(e["id"]), "cells": int(e["cells"]), "weight": int(e["weight"]),
		"enc": int(s["enc"])})
	s["weight"] = int(s["weight"]) + int(e["weight"])
	s["stage"] = ST_PAGE
	return _yes(s, r["res"])


## 趁乱脱身（L2-16）：成功留在原点带走所偷，失败立即开战（不再回战前页）
static func _chaos(s: Dictionary, req: String) -> Dictionary:
	var ctx := {"card": held(s, "01S5"), "picking": false, "forced": bool(s["forced"]), "fight_why": "", "cells": taken_cells(s),
		"enc": int(s["enc"]), "weight": int(s["weight"]), "capacity": int(s["capacity"]), "rules": null,
		"probe": int(s["scout"]["probe"])}
	var r := T.request(s["try"], ctx, {"req": req, "enc": int(s["enc"])})
	if not bool(r["ok"]):
		return _no(s, String(r["why"]))
	s["try"] = r["state"]
	_use(s, "01S5")
	if bool(r["res"]["ok"]):
		return _leave(s, r["res"])
	return _yes(_start_fight(s, AC.A_FIGHT), r["res"])
#endregion


#region 战斗（隔离事件）
## 进入战斗：按开战时的状态锁定闪避快照，跑完固定样本来袭和己方出手
static func _start_fight(s: Dictionary, mode: String) -> Dictionary:
	var marks := (s["scout"]["marks"] as Array).size()
	var probe := int(s["scout"]["probe"])
	var rush := mode == AC.A_AMBUSH and held(s, "01S1")
	var fs := C.first_strikes(FOE_FIRST, ME_FIRST, marks, probe, rush)
	var start_hp := FOE_HP
	var raid := {}
	if mode == AC.A_AMBUSH:
		raid = C.raid(FOE_HP, marks, rush)
		start_hp = int(raid["left"])
		if marks > 0:
			_use(s, "01P4")
		if rush:
			_use(s, "01S1")
	var hide := {}
	if held(s, "01P3"):
		hide = D.hide_pct(FREE_CELLS, DISABLED, int(s["weight"]), int(s["capacity"]))
	var n: Dictionary = s["normal"]
	var ds := D.fresh({"light": int(n.get("light", 0)), "rat": int(n.get("rat", 0)), "lean": int(n.get("lean", 0)),
		"see": int(n.get("see", 0)), "wait": int(n.get("wait", 0)), "insight": int(fs["insight"]), "feint": mode == AC.A_FEINT,
		"hide": int(hide.get("pct", 0)), "head": held(s, "01P1"), "stamina": STAMINA - 6, "stamina_max": STAMINA,
		"seed": int(s["seed"])})
	var before := _panel_of(ds)
	var rows: Array = []
	for ev in events(int(fs["foe"]), int(fs["me"])):
		var e := ev as Dictionary
		var r: Dictionary
		match String(e["side"]):
			"foe":
				r = D.foe(ds, e)
			"me":
				r = D.mine(ds, e)
			_:
				r = D.other_loss(ds, e)
		ds = r["state"]
		var rec: Dictionary = r["res"]
		rec["same"] = bool(e.get("same", false))
		rows.append(rec)
	var head := D.head_total(ds)
	if head > 0:
		_use(s, "01P1")
	var sure := 0
	var chance_rolls := 0
	for rec in rows:
		if String(rec.get("src", "")) == D.SRC_SURE:
			sure += 1
		if String(rec.get("src", "")) in [D.SRC_CHANCE, D.SRC_ROLL_MISS]:
			chance_rolls += 1
	if sure > 0:
		_use(s, "01S4")
	if int(hide.get("pct", 0)) > 0 and chance_rolls > 0:
		_use(s, "01P3")
	s["fight"] = {"mode": mode, "rush": rush, "raid": raid, "start_hp": start_hp, "foe_first": int(fs["foe"]), "me_first": int(fs["me"]),
		"insight": int(fs["insight"]), "hide": hide, "before": before, "after": _panel_of(ds), "rows": rows,
		"lost": int(ds["lost"]), "head": head, "sure": sure, "dodge": ds}
	s["stage"] = ST_FIGHT
	s["forced"] = false
	return s


## 固定样本：敌方每 2 秒一次（第二次三段）、5 秒处一次独立持续伤害；己方每 1 秒一次共十次、第四次落空。
## 同一时刻敌方在前（沿用原执行顺序；这里只标「同秒」）
static func events(foe_first: int, me_first: int) -> Array:
	var out: Array = []
	var i := 0
	var t := foe_first
	while t <= FOE_UNTIL:
		out.append({"side": "foe", "id": "f%d" % (i + 1), "t": t, "kind": D.F_HIT, "segments": 3 if i == 1 else 1,
			"loss": FOE_LOSS})
		i += 1
		t += FOE_EVERY
	out.append({"side": "loss", "id": "dot1", "t": DOT_AT, "kind": D.F_DOT, "amount": DOT_LOSS})
	for k in MY_HITS:
		out.append({"side": "me", "id": "m%d" % (k + 1), "t": me_first + MY_EVERY * k, "kind": D.M_OWN, "hit": k != MY_MISS})
	var order := {"foe": 0, "loss": 1, "me": 2}
	out.sort_custom(func(a, b): return int(a["t"]) < int(b["t"]) or (int(a["t"]) == int(b["t"]) and order[a["side"]] < order[b["side"]]))
	for k in out.size():
		var e: Dictionary = out[k]
		e["same"] = (k > 0 and int(out[k - 1]["t"]) == int(e["t"])) or (k + 1 < out.size() and int(out[k + 1]["t"]) == int(e["t"]))
	return out


## 面板需要的三项（层数、必闪、躲藏），按语言出字时交给 [method P07AndreusCombosDodge.panel]
static func _panel_of(ds: Dictionary) -> Dictionary:
	return {"sure": int(ds["sure"]), "layers": int(ds["layers"]), "hide": int(ds["hide"])}


static func _end_fight(s0: Dictionary, won: bool) -> Dictionary:
	if String(s0["stage"]) != ST_FIGHT:
		return _no(s0, X_STAGE)
	var s := s0.duplicate(true)
	# 正式战斗结束：这个敌人的侦察记录清除（胜负都一样）
	var sc: Dictionary = s["scout"]
	sc["at"] = String(sc["enemy"])
	s["scout"] = SC.at_enemy(sc, SC.AT_FIGHT)["state"]
	if won:
		s["stage"] = ST_END
		s["outcome"] = O_WON
		return _yes(s, {"won": true})
	s["stage"] = ST_RANSOM
	s["ransom"] = M.fresh(int(s["left"]), int(s["coins"]))
	return _yes(s, {"won": false, "price": PRICE})
#endregion


#region 求饶（L2-16 十牌版）
static func tray_rows(s: Dictionary) -> Array:
	var out: Array = []
	for k in s["tray"]:
		for row in TRAY:
			if String(row[1]) == String(k):
				out.append({"key": String(row[1]), "id": String(row[0]), "value": int(row[2]), "ordinary": true})
	return out


static func ransom_plan(s: Dictionary, haggle_on: bool) -> Dictionary:
	return M.plan(PRICE, tray_rows(s), {"neg": held(s, "01P2"), "haggle": held(s, "01S2")}, haggle_on, int(s["left"]), int(s["coins"]))


static func _tray(s0: Dictionary, key: String) -> Dictionary:
	if String(s0["stage"]) != ST_RANSOM:
		return _no(s0, X_STAGE)
	var known := false
	for row in TRAY:
		known = known or String(row[1]) == key
	if not known:
		return _no(s0, X_BAD)
	var s := s0.duplicate(true)
	if key in (s["tray"] as Array):
		(s["tray"] as Array).erase(key)
	else:
		(s["tray"] as Array).append(key)
	# 托盘变了、讨价没用了：自动关掉（不会自己再打开）
	var off := false
	if bool(s["haggle_on"]) and String(ransom_plan(s, true)["haggle_why"]) != M.H_OK:
		s["haggle_on"] = false
		off = true
	return _yes(s, {"tray": (s["tray"] as Array).duplicate(), "haggle_off": off})


static func _haggle(s0: Dictionary) -> Dictionary:
	if String(s0["stage"]) != ST_RANSOM:
		return _no(s0, X_STAGE)
	var s := s0.duplicate(true)
	if not bool(s["haggle_on"]):
		var why := String(ransom_plan(s, true)["haggle_why"])
		if why != M.H_OK:
			return _no(s0, why)
	s["haggle_on"] = not bool(s["haggle_on"])
	return _yes(s, {"on": bool(s["haggle_on"])})


static func _pay(s0: Dictionary) -> Dictionary:
	if String(s0["stage"]) != ST_RANSOM:
		return _no(s0, X_STAGE)
	var r := M.deal(s0["ransom"], {"req": "d1", "price": PRICE, "tray": tray_rows(s0),
		"cards": {"neg": held(s0, "01P2"), "haggle": held(s0, "01S2")}, "haggle_on": bool(s0["haggle_on"])})
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]))
	var s := s0.duplicate(true)
	s["ransom"] = r["state"]
	s["left"] = int(r["state"]["left"])
	s["coins"] = int(r["state"]["coins"])
	if int(r["res"]["neg_extra"]) > 0:
		_use(s, "01P2")
	if int(r["res"]["use"]) > 0:
		_use(s, "01S2")
	s["stage"] = ST_END
	s["outcome"] = O_PAID
	return _yes(s, r["res"])
#endregion


#region 交接
## 十个应测牌号逐个：没牌 / 持牌未触发 / 实际使用，以及接的是上游事件还是只在本卡演示
const U_NONE := "none"
const U_HELD := "held"
const U_USED := "used"
const SRC_UPSTREAM := "upstream"
const SRC_DEMO := "demo"


static func use_of(s: Dictionary, id: String) -> String:
	if not held(s, id):
		return U_NONE
	return U_USED if (s["used"] as Dictionary).has(id) else U_HELD


## 来源：闪避、先手只在本卡固定样本里演示；其余接上游模块或真实偷袭技能
static func source_of(id: String) -> String:
	return SRC_DEMO if id in ["01P1", "01P3", "01S4"] else SRC_UPSTREAM


## 多趟合起来：应测十个、实测（至少一趟实际使用）、差集
static func id_report(states: Array) -> Dictionary:
	var rows: Array = []
	var tested: Array = []
	for id in C.IDS:
		var per: Array = []
		for s in states:
			var u := use_of(s as Dictionary, id)
			per.append(u)
			if u == U_USED and not id in tested:
				tested.append(id)
		rows.append({"id": id, "per": per, "src": source_of(id), "wired": C.wired_by(id), "upstream": C.upstream_of(id)})
	var missing: Array = C.IDS.filter(func(i): return not i in tested)
	return {"rows": rows, "should": C.IDS.duplicate(), "tested": tested, "missing": missing}


## 给 L1-18：一场里每次独立出手的身份、时刻、层数前后、判定来源、实际损失（固定样本，模拟边界）
static func for_l118(s: Dictionary) -> Array:
	var out: Array = []
	for rec in (s["fight"] as Dictionary).get("rows", []):
		var r := rec as Dictionary
		out.append({"id": String(r["id"]), "side": String(r["side"]), "t": int(r["t"]), "layers_before": int(r["layers_before"]),
			"layers_after": int(r["layers_after"]), "src": String(r.get("src", "")), "loss": int(r.get("loss", 0)),
			"extra": int(r.get("extra", 0)), "same": bool(r.get("same", false))})
	return out
#endregion


static func _use(s: Dictionary, id: String) -> void:
	if held(s, id):
		(s["used"] as Dictionary)[id] = true


static func _yes(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": {}}

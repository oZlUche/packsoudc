## MOD-48：普通逃跑与趁乱脱身同一张选单（演练替身，挂在 L2-16 的 [P07EscapeOddsPractice] 上，不碰正式局）。
##
## 一处取数：本次遭遇已取的实例、实格、整理后负重、本敌探头、阶段、共用余量都只从同一个演练读，两边各自的规则照用：
## - 逃跑三种走法（概率逃、免费逃、付费溜走）与迎战、偷取等行：交 MOD-30 的 Mod30Choice（action.escape 关 = 只拿掉这三行）；
## - 趁乱脱身：L2-13 列的那一行换成 [Mod26ChaosHost] 的预览（encounter.chaos_escape 关 = 只拿掉这一行）；没持 01S5 不补资格。
## 提交只走一条路：趁乱 = 原 Host.submit（只在 L2-16 掷一次）；普通逃跑与迎战 = 本层按原选单的行收口（免费、溜走不掷，
## 其他角色的概率逃按本层自己的取样掷一次），两套演练不会为同一次选择各掷一次。
## 凭据记下请求号、敌人、章、遭遇、阶段、已取实例、实格、负重、探头、余量、费用、概率；确认前任一项变了 = 过期，项关了 = 关闭原因，
## 都不扣、不掷。同一请求号已判定：同一遭遇回原结果（读回也一样），结清每个遭遇只一次。只到离开或转战斗为止，败后求饶归 MOD-44。
## MOD-30 与 L2-13 选单按路径现取（临时配测），不在时选单只剩趁乱一行与迎战，普通逃跑回 [constant WHY_NO_CHOICE]。
class_name Mod48EscapeMenu
extends RefCounted

const H := preload("res://core/run/mod_26/mod26_chaos_host.gd")
const K26 := preload("res://core/run/mod_26/mod26_chaos_keys.gd")

const CHOICE30 := "res://core/run/mod_30/mod30_choice.gd"
const CONFIG30 := "res://core/run/mod_30/mod30_config.gd"
const MENU13 := "res://core/run/faith/p07_action_choice.gd"

const A_FLEE := "flee"
const A_FREE := "free"
const A_SLIP := "slip"
const A_CHAOS := "chaos"
const A_FIGHT := "fight"
const ESCAPES: Array[String] = [A_FLEE, A_FREE, A_SLIP]
const ROLE_ANDREUS := "andreus"
const CARD_CHAOS := "01S5"

const GO_LEAVE := "leave"
const GO_BATTLE := "battle"

const WHY_NO_CHOICE := "mod48:no_choice"
const WHY_STALE := "mod48:stale"
const WHY_NOT_HERE := "mod48:not_here"
const WHY_SETTLED := "mod48:settled"
const WHY_NO_RESULT := "mod48:no_result"
const WHY_DONE := "mod48:done"

## 凭据里要和当前一致的项
const STAMP: Array[String] = ["enemy", "chapter", "enc", "stage", "taken", "cells", "weight", "probe", "left", "cost", "pct"]

var p: P07EscapeOddsPractice
var host26: Mod26ChaosHost
var cfg30: Variant = null
var role := ROLE_ANDREUS
var kind := "battle"
var enemy := 1
var chapter := 1
var flee_base := 0.5
var flee_bonus := 0.0
var done: Dictionary = {}       # 请求号 → 判定（普通逃跑与迎战；趁乱的判定在 L2-16 的 try_state）
var settled: Dictionary = {}    # 遭遇号 → 去向（普通逃跑与迎战）
var draws := 0                  # 本层掷过的次数（只有概率逃）
var events: Array = []


#region 依赖
static func present() -> bool:
	return ResourceLoader.exists(CHOICE30) and ResourceLoader.exists(CONFIG30) and ResourceLoader.exists(MENU13)


static func _dep(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


## MOD-30 的开关表（raw 照 MOD-30 写法；不在 = null）
static func config30(raw: Variant = {}) -> Variant:
	var c: Variant = _dep(CONFIG30)
	return null if c == null else c.from(raw)
#endregion


## [param keys26] 是 [method Mod26ChaosKeys.resolve] 的结果；[param o]：role、kind、enemy、chapter、flee_base、flee_bonus
static func over(practice: P07EscapeOddsPractice, cfg: Variant, keys26: Dictionary, o: Dictionary = {}) -> Mod48EscapeMenu:
	var m := Mod48EscapeMenu.new()
	m.p = practice
	m.host26 = H.over(practice, keys26)
	m.cfg30 = cfg
	m.role = String(o.get("role", ROLE_ANDREUS))
	m.kind = String(o.get("kind", "battle"))
	m.enemy = int(o.get("enemy", 1))
	m.chapter = int(o.get("chapter", 1))
	m.flee_base = float(o.get("flee_base", 0.5))
	m.flee_bonus = float(o.get("flee_bonus", 0.0))
	return m


#region 取数（只读同一个演练）
func andreus() -> bool:
	return role == ROLE_ANDREUS


func stage13() -> String:
	match p.stage:
		"page":
			return "arrive"
		"picking":
			return "pick"
		"forced":
			return "forced"
	return "done"


## 本次遭遇已取的实例（按取的先后）
func taken_now() -> Array:
	var out: Array = []
	for row in p.taken:
		if int(row["enc"]) == p.enc_no:
			out.append(String(row["key"]))
	return out


## 对这个敌人已出的手（偷中与失手都算，跨遭遇累计）
func hands() -> int:
	var n := 0
	for line in p.log_lines:
		if String((line as Array)[0]) in ["steal", "miss"]:
			n += 1
	return n


## 给 L2-13 原选单的快照（同一批事实）
func snapshot() -> Dictionary:
	var cards: Array = [CARD_CHAOS] if p.card else []
	return {"on": true, "role": role, "kind": kind, "stage": stage13(), "fight_why": "sample" if p.fight_block else "",
		"has_skill": false, "left": p.left, "cap": P07EscapeOddsPractice.WITS, "flee_base": flee_base, "flee_bonus": flee_bonus,
		"enemy_hands": hands(), "stolen": taken_now().size(), "cells": p.cells_now(), "weight": p.weight(),
		"capacity": P07EscapeOddsPractice.CAP if p.cap_valid else 0, "load_on": p.load_on, "cards": cards,
		"probe": p.probe > 0, "enemy_id": enemy, "enc_no": p.enc_no}
#endregion


#region 选单
func _chaos_listed() -> bool:
	return andreus() and p.card and kind == "battle" and K26.on(host26.res)


func _chaos_row() -> Dictionary:
	var t := host26.preview()
	var why := String(t["why"])
	return {"id": A_CHAOS, "group": "leave", "why": why, "cost": 0, "pct": int(t["pct"]) if why == "" else -1, "to": "roll",
		"src": "mod26"}


## 选单的行（原顺序）：MOD-30 过滤后的行，L2-13 的趁乱行换成 MOD-26 的；关着的项不列
func rows() -> Array:
	var out: Array = []
	var c: Variant = _dep(CHOICE30)
	var placed := false
	if c != null and cfg30 != null:
		for r in c.rows(snapshot(), cfg30):
			var row: Dictionary = (r as Dictionary).duplicate(true)
			if String(row["id"]) == A_CHAOS:
				if _chaos_listed():
					out.append(_chaos_row())
				placed = true
				continue
			row["src"] = "mod30"
			out.append(row)
	else:
		out.append({"id": A_FIGHT, "group": "fight", "why": "sample" if p.fight_block else "", "cost": 0, "pct": -1,
			"to": "battle", "src": "self"})
	if not placed and _chaos_listed():
		out.insert(0, _chaos_row())
	return out


func row(id: String) -> Dictionary:
	for r in rows():
		if String(r["id"]) == id:
			return r
	return {}


## 关着而没列的项：{id: 原因}
func hidden() -> Dictionary:
	var out := {}
	var c: Variant = _dep(CHOICE30)
	if c != null and cfg30 != null:
		out = c.hidden(snapshot(), cfg30)
	if andreus() and p.card and kind == "battle" and not K26.on(host26.res):
		out[A_CHAOS] = K26.why(host26.res)
	return out


func _stamp(r: Dictionary) -> Dictionary:
	return {"enemy": enemy, "chapter": chapter, "enc": p.enc_no, "stage": p.stage, "taken": taken_now(), "cells": p.cells_now(),
		"weight": p.weight(), "probe": p.probe, "left": p.left, "cost": int(r.get("cost", 0)), "pct": int(r.get("pct", -1))}


## 确认用的凭据（不能选 = {}）：本层的戳 + 趁乱时附 MOD-26 预览凭据
func ticket(id: String) -> Dictionary:
	var r := row(id)
	if r.is_empty() or String(r["why"]) != "":
		return {}
	var t := _stamp(r)
	t["id"] = id
	if id == A_CHAOS:
		t["t26"] = host26.preview()
		t["req"] = String(t["t26"]["req"])
	else:
		t["req"] = "m48:%d:%s:%d" % [p.enc_no, id, done.size()]
	return t
#endregion


#region 提交
func _refused(id: String, why: String) -> Dictionary:
	events.append(["refused", id, why])
	return {"ok": false, "why": why, "act": id, "cost": 0, "pct": -1, "roll": -1, "go": "", "replay": false}


## 本层取样（只给概率逃）：只由种子、敌人、章、遭遇和请求号决定
func roll_of(req: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("mod48|%d|%d|%d|%d|%s" % [p.seed_value, enemy, chapter, p.enc_no, req]).hash()
	return rng.randi_range(0, 99)


## 提交一张凭据：{ok, why, act, cost, pct, roll, go（leave / battle）, replay}
func submit(t: Dictionary) -> Dictionary:
	var id := String(t.get("id", ""))
	var req := String(t.get("req", ""))
	if id == A_CHAOS:
		return _submit_chaos(t)
	if done.has(req):
		var first: Dictionary = done[req]
		if int(first["enc"]) != p.enc_no:
			return _refused(id, WHY_STALE)
		var again := first.duplicate(true)
		again["replay"] = true
		return again
	if t.is_empty() or id == "":
		return _refused(id, WHY_NOT_HERE)
	var off := hidden()
	if off.has(id):
		return _refused(id, String(off[id]))
	var r := row(id)
	if r.is_empty():
		return _refused(id, WHY_NOT_HERE)
	var now := _stamp(r)
	for k in STAMP:
		if str(now[k]) != str(t.get(k, "")):
			return _refused(id, WHY_STALE)
	if String(r["why"]) != "":
		return _refused(id, String(r["why"]))
	var res := {"ok": true, "why": "", "act": id, "cost": int(r["cost"]), "pct": int(r["pct"]), "roll": -1, "go": "",
		"replay": false, "enc": p.enc_no, "req": req}
	match id:
		A_FREE, A_SLIP:
			p.left -= int(r["cost"])
			res["go"] = GO_LEAVE
		A_FLEE:
			var roll := roll_of(req)
			draws += 1
			res["roll"] = roll
			res["go"] = GO_LEAVE if roll < int(r["pct"]) else GO_BATTLE
		_:
			res["go"] = GO_BATTLE
	p.stage = "escaped" if String(res["go"]) == GO_LEAVE else "fight"
	done[req] = res.duplicate(true)
	events.append(["submit", id, req, String(res["go"])])
	return res


func _submit_chaos(t: Dictionary) -> Dictionary:
	var t26: Dictionary = t.get("t26", {})
	var req := String(t.get("req", ""))
	var locked := not Mod26ChaosRules.locked(p.try_state, req).is_empty() if req != "" else false
	if not locked:
		if not K26.on(host26.res):
			return _refused(A_CHAOS, K26.why(host26.res))
		var now := _stamp(_chaos_row())
		for k in ["enemy", "chapter", "taken"]:
			if str(now[k]) != str(t.get(k, "")):
				return _refused(A_CHAOS, WHY_STALE)
	var r := host26.submit(t26)
	if not bool(r["ok"]):
		return _refused(A_CHAOS, String(r["why"]))
	var x: Dictionary = r["res"]
	return {"ok": true, "why": "", "act": A_CHAOS, "cost": 0, "pct": int(x["pct"]), "roll": int(x["roll"]),
		"go": GO_LEAVE if bool(x["ok"]) else GO_BATTLE, "replay": bool(x.get("replay", false)), "enc": int(x["enc"]), "req": req}
#endregion


#region 交接
## 把遭遇 [param enc] 的判定结清一次：{ok, why, go}
func settle(enc: int) -> Dictionary:
	if not P07EscapeOddsTry.try_of(p.try_state, enc).is_empty():
		var r := host26.settle(enc)
		return {"ok": bool(r["ok"]), "why": String(r["why"]), "go": GO_LEAVE if String(r["go"]) == "stay" else GO_BATTLE}
	var go := ""
	for k in done:
		var d: Dictionary = done[k]
		if int(d["enc"]) == enc:
			go = String(d["go"])
	if go == "":
		return {"ok": false, "why": WHY_NO_RESULT, "go": ""}
	if settled.has(str(enc)):
		return {"ok": false, "why": WHY_SETTLED, "go": String(settled[str(enc)])}
	settled[str(enc)] = go
	return {"ok": true, "why": "", "go": go}


func to_dict() -> Dictionary:
	return {"p": p.to_dict(), "done": done.duplicate(true), "settled": settled.duplicate(), "ledger26": host26.ledger.duplicate(true),
		"role": role, "kind": kind, "enemy": enemy, "chapter": chapter, "draws": draws}


## 读回：演练状态、判定与结清都按存档
static func from_dict(d: Dictionary, cfg: Variant, keys26: Dictionary) -> Mod48EscapeMenu:
	var pr := P07EscapeOddsPractice.new()
	pr.from_dict(d["p"])
	var m := over(pr, cfg, keys26, {"role": d["role"], "kind": d["kind"], "enemy": int(d["enemy"]), "chapter": int(d["chapter"])})
	for k in d["done"]:
		var row0: Dictionary = (d["done"][k] as Dictionary).duplicate(true)
		for f in ["cost", "pct", "roll", "enc"]:
			row0[f] = int(row0[f])
		m.done[String(k)] = row0
	m.settled = (d["settled"] as Dictionary).duplicate()
	m.host26.ledger = (d["ledger26"] as Dictionary).duplicate(true)
	m.draws = int(d["draws"])
	return m
#endregion

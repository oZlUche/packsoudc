## MOD-60：逃跑去向交同一趟账本。账本（P07ActionLedger，#1859）管阶段、已偷数、余次与版本；
## 选单与取样仍是 [Mod48EscapeMenu]（挂 L2-16 演练）。提交时先核两边事实，在 48 的副本上走 ticket / submit，
## 再按实际去向给账本 request 一次；写失败则副本作废、账本不变，同一凭据可再发（取样只由种子与请求号决定）。
## 演练里的余次只校验，提交后照账本回写；只有溜走从账本扣 1。账本与 MOD-30 是临时配测，按路径加载，不在只停本层。
class_name Mod60EscapeLedger
extends RefCounted

const M48 := preload("res://core/run/mod_48/mod48_escape_menu.gd")
const LEDGER := "res://core/run/faith/p07_action_ledger.gd"

const WHY_NO_LEDGER := "mod60:no_ledger"
const WHY_MISMATCH := "mod60:mismatch:"
const WHY_STALE := "mod60:stale"
const WHY_OTHER_ACT := "mod60:other_act"
const WHY_NO_RESULT := "mod60:no_result"
const WHY_NOT_PAGE := "mod60:not_page"

## 账本阶段 → 演练应在的阶段
const STAGE_OF := {"arrive": "page", "back": "page", "tidy": "page", "pick": "picking", "forced": "forced"}

var s: Dictionary = {}          # 账本状态
var m: Mod48EscapeMenu          # 选单（同一个演练）
var cfg30: Variant = null
var keys26: Dictionary = {}
var foe := P07EscapeOddsPractice.ENEMY
var receipts: Dictionary = {}   # 账本请求号 → 回执（带 48 的去向与取样）
var judged := 0                 # 记入的判定数
var settles := 0                # 结清次数
var events: Array = []


#region 依赖
static func present() -> bool:
	return ResourceLoader.exists(LEDGER) and M48.present()


static func _l() -> Variant:
	return load(LEDGER) if ResourceLoader.exists(LEDGER) else null
#endregion


## 新的一趟：演练打开并到第一个敌人面前，账本 3/3 并进入同一遭遇。[param o]：role、seed、run、flee_base、flee_bonus
static func open(cfg: Variant, k26: Dictionary, o: Dictionary = {}) -> Mod60EscapeLedger:
	var a := Mod60EscapeLedger.new()
	var p := P07EscapeOddsPractice.open()
	if o.has("seed"):
		p.seed_value = int(o["seed"])
		p.try_state = P07EscapeOddsTry.fresh(P07EscapeOddsPractice.ENEMY, int(o["seed"]))
	p.face()
	a.cfg30 = cfg
	a.keys26 = k26
	a.m = M48.over(p, cfg, k26, o)
	var lg: Variant = _l()
	if lg == null:
		return a
	var st: Dictionary = lg.fresh(String(o.get("run", "run1")), String(o.get("role", M48.ROLE_ANDREUS)))
	a.s = (lg.enter(st, a.foe)["state"] as Dictionary)
	return a


#region 核对
func _taken_cells() -> int:
	var n := 0
	for r in m.p.taken:
		if int(r["enc"]) == m.p.enc_no:
			n += int(r["cells"])
	if m.p.stage == "picking" and not m.p.candidate.is_empty():
		n += int(m.p.candidate["cells"])
	return n


## 两边事实是否一致（"" = 一致）：位置、阶段、已偷实例与格数、余次、角色
func check() -> String:
	if _l() == null:
		return WHY_NO_LEDGER
	var e: Dictionary = s["enc"]
	if String(s["role"]) != m.role:
		return WHY_MISMATCH + "role"
	if String(e["enemy"]) != foe or int(e["no"]) != m.p.enc_no:
		return WHY_MISMATCH + "place"
	var st := String(e["stage"])
	if STAGE_OF.has(st) and String(STAGE_OF[st]) != m.p.stage:
		return WHY_MISMATCH + "stage"
	var picking := 1 if m.p.stage == "picking" else 0
	if int(e["stolen"]) != m.taken_now().size() + picking:
		return WHY_MISMATCH + "stolen"
	if int(e["cells"]) != _taken_cells():
		return WHY_MISMATCH + "cells"
	if int(s["left"]) != m.p.left:
		return WHY_MISMATCH + "left"
	return ""
#endregion


#region 选单
## 48 的行，再叠账本的原因（两边不一致时每行都拒）
func rows() -> Array:
	var out: Array = []
	var bad := check()
	var lg: Variant = _l()
	for r in m.rows():
		var row0: Dictionary = (r as Dictionary).duplicate(true)
		if String(row0["why"]) == "":
			if bad != "":
				row0["why"] = bad
			else:
				var w := String(lg.why_not(s, String(row0["id"])))
				if w != "":
					row0["why"] = w
		out.append(row0)
	return out


func row(id: String) -> Dictionary:
	for r in rows():
		if String(r["id"]) == id:
			return r
	return {}


## 确认用的凭据：48 的凭据 + 账本遭遇号、版本与请求号（不能选 = {}）
func ticket(id: String) -> Dictionary:
	var r := row(id)
	if r.is_empty() or String(r["why"]) != "":
		return {}
	var t := m.ticket(id)
	if t.is_empty():
		return {}
	t["enc60"] = int((s["enc"] as Dictionary)["no"])
	t["ver"] = int(s["ver"])
	t["lreq"] = "m60|%s|%s" % [String(s["run"]), String(t["req"])]
	return t
#endregion


#region 提交
func _refused(id: String, why: String) -> Dictionary:
	events.append(["refused", id, why])
	return {"ok": false, "why": why, "act": id, "cost": 0, "pct": -1, "roll": -1, "go": "", "outcome": "", "left": int(s.get("left", -1)),
		"replay": false}


func _copy48() -> Mod48EscapeMenu:
	var c := M48.from_dict(m.to_dict(), cfg30, keys26)
	c.flee_base = m.flee_base
	c.flee_bonus = m.flee_bonus
	return c


## 提交凭据：[param write_ok] = 账本那次写入是否成功（模拟存档失败）。
## 回执 {ok, why, act, cost, pct, roll, go（leave / battle）, outcome（stay / battle）, left, cap, enc, req, replay}
func submit(t: Dictionary, write_ok: bool = true) -> Dictionary:
	var id := String(t.get("id", ""))
	var lg: Variant = _l()
	if lg == null:
		return _refused(id, WHY_NO_LEDGER)
	var lreq := String(t.get("lreq", ""))
	if receipts.has(lreq):
		var first: Dictionary = receipts[lreq]
		if String(first["act"]) != id:
			return _refused(id, WHY_OTHER_ACT)
		if int(first["enc"]) != int((s["enc"] as Dictionary)["no"]):
			return _refused(id, WHY_STALE)
		var again := first.duplicate(true)
		again["replay"] = true
		events.append(["replay", id, lreq])
		return again
	if lreq == "" or id == "":
		return _refused(id, WHY_STALE)
	var bad := check()
	if bad != "":
		return _refused(id, bad)
	if int(t.get("enc60", -1)) != int((s["enc"] as Dictionary)["no"]) or int(t.get("ver", -1)) != int(s["ver"]):
		return _refused(id, WHY_STALE)
	var w := String(lg.why_not(s, id))
	if w != "":
		return _refused(id, w)
	var c := _copy48()
	var r48 := c.submit(t)
	if not bool(r48["ok"]):
		return _refused(id, String(r48["why"]))
	if bool(r48["replay"]):
		return _refused(id, WHY_MISMATCH + "done")
	var q := {"req": lreq, "enc": int((s["enc"] as Dictionary)["no"]), "ver": int(s["ver"]), "act": id}
	if id in [M48.A_FLEE, M48.A_CHAOS]:
		q["input"] = lg.IN_STAY if String(r48["go"]) == M48.GO_LEAVE else lg.IN_BATTLE
	var step: Dictionary = lg.attempt(s, lg.request(s, q), write_ok)
	if not bool(step["ok"]):
		return _refused(id, String(step["why"]))
	var res: Dictionary = step["res"]
	m = c
	s = step["state"]
	m.p.left = int(s["left"])
	judged += 1
	var rec := {"ok": true, "why": "", "act": id, "cost": int(res["cost"]), "pct": int(r48["pct"]), "roll": int(r48["roll"]),
		"go": String(r48["go"]), "outcome": String(res["outcome"]), "left": int(res["left"]), "cap": int(res["cap"]),
		"enc": int(res["enc"]), "req": lreq, "replay": false}
	receipts[lreq] = rec.duplicate(true)
	events.append(["submit", id, lreq, String(r48["go"]), String(res["outcome"])])
	return rec


## 结清当前遭遇的判定一次：{ok, why, go, outcome}
func settle() -> Dictionary:
	var enc := int((s["enc"] as Dictionary)["no"])
	var rec: Dictionary = {}
	for k in receipts:
		if int((receipts[k] as Dictionary)["enc"]) == enc:
			rec = receipts[k]
	if rec.is_empty():
		return {"ok": false, "why": WHY_NO_RESULT, "go": "", "outcome": ""}
	var r := m.settle(m.p.enc_no)
	if bool(r["ok"]):
		settles += 1
	return {"ok": bool(r["ok"]), "why": String(r["why"]), "go": String(r["go"]), "outcome": String(rec["outcome"])}
#endregion


#region 另路（偷取与整理，两边一起走）
func _step(st: Dictionary, write_ok: bool) -> Dictionary:
	var lg: Variant = _l()
	return lg.attempt(s, st, write_ok)


## 实偷一件：账本出一手（中），演练取同一件进选物
func steal(key: String, write_ok: bool = true) -> Dictionary:
	var lg: Variant = _l()
	if lg == null:
		return {"ok": false, "why": WHY_NO_LEDGER}
	if m.p.stage != "page" or key in m.p.taken_keys():
		return {"ok": false, "why": WHY_NOT_PAGE}
	var row0 := P07EscapeOddsPractice.loot_row(key)
	var q := {"req": "m60steal|%d|%d" % [int((s["enc"] as Dictionary)["no"]), int(lg.next_hand(s))], "act": "steal",
		"enc": int((s["enc"] as Dictionary)["no"]), "ver": int(s["ver"]), "hand": int(lg.next_hand(s)), "input": lg.IN_HIT,
		"item": key, "cells": int(row0["cells"])}
	var st := _step(lg.request(s, q), write_ok)
	if not bool(st["ok"]):
		return {"ok": false, "why": String(st["why"])}
	s = st["state"]
	m.p.steal(key)
	m.p.left = int(s["left"])
	return {"ok": true, "why": ""}


## 取下并整理完，回到页面
func take(write_ok: bool = true) -> Dictionary:
	var lg: Variant = _l()
	if lg == null or m.p.stage != "picking":
		return {"ok": false, "why": WHY_NO_LEDGER if lg == null else WHY_NOT_PAGE}
	var a := _step(lg.took(s), write_ok)
	if not bool(a["ok"]):
		return {"ok": false, "why": String(a["why"])}
	var b: Dictionary = lg.tidied(a["state"])
	if not bool(b["ok"]):
		return {"ok": false, "why": String(b["why"])}
	s = b["state"]
	m.p.take()
	return {"ok": true, "why": ""}


## 只取下、还在整理（账本 tidy，演练已回页）
func took_only() -> Dictionary:
	var lg: Variant = _l()
	var a: Dictionary = lg.took(s)
	if bool(a["ok"]):
		s = a["state"]
		m.p.take()
	return {"ok": bool(a["ok"]), "why": String(a["why"])}


func tidied() -> Dictionary:
	var lg: Variant = _l()
	var a: Dictionary = lg.tidied(s)
	if bool(a["ok"]):
		s = a["state"]
	return {"ok": bool(a["ok"]), "why": String(a["why"])}


## 丢一件（负重变了，已偷记号与格数不退）
func drop(key: String) -> Dictionary:
	var lg: Variant = _l()
	var a: Dictionary = lg.dropped(s, key)
	if not bool(a["ok"]):
		return {"ok": false, "why": String(a["why"])}
	if not bool(m.p.drop(key)["ok"]):
		return {"ok": false, "why": WHY_NOT_PAGE}
	s = a["state"]
	return {"ok": true, "why": ""}
#endregion


#region 存读
func to_dict() -> Dictionary:
	var lg: Variant = _l()
	return {"ledger": lg.to_text(s) if lg != null else "", "m48": m.to_dict(), "receipts": receipts.duplicate(true), "judged": judged,
		"settles": settles, "foe": foe, "flee_base": m.flee_base, "flee_bonus": m.flee_bonus}


## 读回；[param cfg] 与 [param k26] 可与存前不同（读回改键）
static func from_dict(d: Dictionary, cfg: Variant, k26: Dictionary) -> Mod60EscapeLedger:
	var a := Mod60EscapeLedger.new()
	a.cfg30 = cfg
	a.keys26 = k26
	a.m = M48.from_dict(d["m48"], cfg, k26)
	a.m.flee_base = float(d.get("flee_base", 0.5))
	a.m.flee_bonus = float(d.get("flee_bonus", 0.0))
	var lg: Variant = _l()
	if lg != null:
		a.s = lg.from_text(String(d["ledger"]))
	for k in d["receipts"]:
		var r0: Dictionary = (d["receipts"][k] as Dictionary).duplicate(true)
		for f in ["cost", "pct", "roll", "left", "cap", "enc"]:
			r0[f] = int(r0[f])
		a.receipts[String(k)] = r0
	a.judged = int(d["judged"])
	a.settles = int(d["settles"])
	a.foe = String(d["foe"])
	return a
#endregion

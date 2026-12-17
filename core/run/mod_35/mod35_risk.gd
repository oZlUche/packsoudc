## MOD-35：预查后的搜索风险开关层。预查、鉴定、记录与余次全是原服务（[P07AppraiserCheckPractice] 调 [P07AppraiserCheck]）；
## 本层只做：
## - 修正：开着 = 原 p4_cut；关着 = 0（遇敌率回到基值），本章已查的事实与余次不动，再开立即按原记录算；
## - 新预查资格（MOD-22 的输入 gate.check = false）：在原服务前拒（check_off），本章已查的件照算修正；
## - 预览只读：不推进搜索序号、不抽敌；
## - 一次搜索结算（[method settle]）按当时的率与给定掷点记一次，同号重发回原结果，之后改开关不重掷。
class_name Mod35Risk
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const X_CHECK_OFF := "check_off"

const BLOCKED := [
	{"at": "P07AppraiserCheck.p4_cut reads held 08P4 only; chance(k, cut) takes the cut (core/run/faith/p07_appraiser_check.gd)", "need": "the search host passes cut = 0 while search.p4_cut is off (Mod35Risk.cut), nothing else"},
]


## 现在的修正点数
static func cut(p: P07AppraiserCheckPractice, cfg: Mod35Config) -> int:
	return R.p4_cut(p.record, p.held()) if cfg.on(Mod35Keys.CUT) else 0


## 本章计入修正的不同件（不含回看）
static func counted(p: P07AppraiserCheckPractice) -> Array:
	var ch := p.chapter()
	var seen: Array = []
	for c in p.record.get("checks", []):
		var row: Dictionary = c
		if int(row["ch"]) == ch and not bool(row.get("again", false)) and not seen.has(int(row["uid"])):
			seen.append(int(row["uid"]))
	return seen


## 第 k 次普通搜索的遇敌率预览（只读）：{k, ch, left, held, counted, base, cut, now, fall, off}
static func preview(p: P07AppraiserCheckPractice, cfg: Mod35Config, k: int) -> Dictionary:
	var c := cut(p, cfg)
	var base := R.chance(k, 0)
	var now := R.chance(k, c)
	return {"k": k, "ch": p.chapter(), "left": p.left(), "held": p.holds(R.P4), "counted": counted(p).size(),
		"base": base, "cut": c, "now": now, "fall": base - now, "off": cfg.why_off(Mod35Keys.CUT)}


## 预查预览：原 check_look，修正关着时 p4 改读 0 → 0；新预查资格关着 = check_off
static func check_look(p: P07AppraiserCheckPractice, cfg: Mod35Config, uid: int, slots: Array, gate: Dictionary = {}) -> Dictionary:
	var out := p.check_look(uid, slots)
	if not bool(gate.get("check", true)) and not bool(out.get("again", false)):
		out = {"why": X_CHECK_OFF, "again": false, "cost": 0, "rows": [], "s4": {}, "p4": {}}
	elif not cfg.on(Mod35Keys.CUT) and String(out["why"]) == R.X_OK:
		out["p4"] = {"from": 0, "to": 0}
	return out


## 预查：新预查资格关着在原服务前拒（回看照原，不是新预查）；其余交原服务
static func check(p: P07AppraiserCheckPractice, uid: int, slots: Array, gate: Dictionary = {}) -> String:
	if not bool(gate.get("check", true)) and not R.is_again(p.record, uid, slots):
		return X_CHECK_OFF
	return p.check(uid, slots)


static func fresh_rec() -> Dictionary:
	return {"searches": {}}


## 结算一次搜索 [param sid]（第 k 次，掷点 [param roll] 0..99 由宿主给）：{ok, replay, rec, res {k, ch, pct, roll, met, cut}}
static func settle(rec0: Dictionary, p: P07AppraiserCheckPractice, cfg: Mod35Config, sid: String, k: int, roll: int) -> Dictionary:
	var done: Dictionary = rec0["searches"]
	if done.has(sid):
		return {"ok": true, "replay": true, "rec": rec0, "res": (done[sid] as Dictionary).duplicate(true)}
	var rec := rec0.duplicate(true)
	var pct := R.chance(k, cut(p, cfg))
	var res := {"k": k, "ch": p.chapter(), "pct": pct, "roll": roll, "met": float(roll) < pct, "cut": cut(p, cfg)}
	(rec["searches"] as Dictionary)[sid] = res
	return {"ok": true, "replay": false, "rec": rec, "res": res.duplicate(true)}

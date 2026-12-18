## MOD-79：章末移交的预览与提交（套在 L2-11 原演练上）。
##
## 预览 [method look]：带件（uid > 0）先看本键，关 = 原因（disabled / invalid / absent），不再往下；开 = 原 hand_on_look
## （本章自然亲采、仍持有、是作物、不是上次交过的那件、非末章）。不带件（uid = 0）不看本键，只看非末章。
## 提交 [method end]：按「章 @ 日志条数」的页面戳与请求号各提交一次。旧页（换过章或之后又有动作）= stale，什么都不变；
## 带件而本键关 = 拒，不换章（不会悄悄变成不带件换章）；开 = 原 end_chapter（它自己按原规则再查一遍）。
## 已成功的移交照原样记在演练的 s2 里，下一章开始计入，再下一章到期不续；本键之后再关也不撤回（[method carried]）。
class_name Mod79Carry
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")

const X_STALE := "stale"
const X_NO_REQ := "no_request"

const BLOCKED := [
	{"at": "P07GardenerSeedPractice.end_chapter(uid) / hand_on_look have no switch for a new 06S2 hand-on (core/run/faith/p07_gardener_seed_practice.gd)",
		"need": "the chapter-end confirm goes through Mod79Carry.end: a request with a piece is refused while crop.hand_on is off, never turned into an end without one"},
]


static func fresh_rec() -> Dictionary:
	return {"done": {}}


static func stamp(p: P07GardenerSeedPractice) -> String:
	return "c%d@l%d" % [p.chapter(), (p.record["log"] as Array).size()]


## 带件的原因（"" = 能交）
static func why(p: P07GardenerSeedPractice, cfg: Mod79Config, uid: int) -> String:
	if p.chapter() >= PT.CHAPTERS:
		return P.X_LAST
	if uid <= 0:
		return R.X_OK
	if not p.holds(Mod79Keys.CARD):
		return R.X_NOT_HELD
	if not cfg.on(Mod79Keys.HAND_ON):
		return cfg.why_off(Mod79Keys.HAND_ON)
	return String(p.hand_on_look(uid)["why"])


## 章末预览（什么都不变）：{why, uid, ch, stamp, next（下一章开头计入的百草囊，带件时含这件）}
static func look(p: P07GardenerSeedPractice, cfg: Mod79Config, uid: int = 0) -> Dictionary:
	var w := why(p, cfg, uid)
	var next := {}
	if w == R.X_OK:
		if uid > 0:
			next = p.hand_on_look(uid)["next"]
		else:
			var copy := p.record.duplicate(true)
			P._turn(copy, 0)
			next = R.pouch(copy, p.held())
	return {"why": w, "uid": uid, "ch": p.chapter(), "stamp": stamp(p), "next": next}


## 章末提交。[param q]：req、stamp（预览戳）、uid（0 = 不带件）。返回 {ok, why, req, replay, from, to, uid, s2}
static func end(p: P07GardenerSeedPractice, cfg: Mod79Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var uid := int(q.get("uid", 0))
	var out := {"ok": false, "why": R.X_OK, "req": req, "replay": false, "from": p.chapter(), "to": p.chapter(), "uid": uid, "s2": {}}
	if req == "":
		out["why"] = X_NO_REQ
		return out
	var done: Dictionary = rec["done"]
	if done.has(req):
		var again: Dictionary = (done[req] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	if String(q.get("stamp", "")) != stamp(p):
		out["why"] = X_STALE
		return out
	var w := why(p, cfg, uid)
	if w == R.X_OK:
		w = p.end_chapter(uid)
	out["why"] = w
	if w != R.X_OK:
		return out
	out["ok"] = true
	out["to"] = p.chapter()
	out["s2"] = (p.record.get("s2", {}) as Dictionary).duplicate(true)
	done[req] = out.duplicate(true)
	return out


## 现在记着的移交：{uid, from, id, counts（本章开头计入、仍持有）, expired（已过下一章）}
static func carried(p: P07GardenerSeedPractice) -> Dictionary:
	var s2: Dictionary = p.record.get("s2", {})
	var uid := int(s2.get("uid", 0))
	if uid <= 0:
		return {}
	var from := int(s2.get("from", 0))
	var counts := false
	for row in p.pouch()["rows"]:
		if String(row["why"]) == R.R_S2:
			counts = true
	return {"uid": uid, "from": from, "id": String(p.piece(uid).get("id", "")), "counts": counts, "expired": p.chapter() > from + 1}

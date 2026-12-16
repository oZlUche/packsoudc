## P07-L2-15 A2：按手偷取 —— 在 [P07TheftPool] 的原池上，一手一手地判定和选物。
##
## - **先核有物和余量**：池空回「没有可偷的」，不付、不计手、不掷；第一次查空记下已知无货与历史、版本推进一次
##   （交给 L2-14 同样记「已知无货」）；余量不足回「次数不够」，不付、不改
## - **判定**：第 n 手的成功率首手 100%，之后 70%、40%，以后每手 10%。踩点只修正第二手：每份 +5 个百分点，
##   目标有洞察时每份 +10，最高 95%。以 0～99 取样，低于成功率为成功。取样只由敌人、批次、种子、手序决定，
##   所以读档、重发、换页都不会重掷
## - **选物**：成功时无眼力给一件，有眼力至多两件（第一件与给几件无关，暗记预告的就是它）。只移出选中的一件，
##   另一件留池，下一手仍可能出现；失手不取物
## - **重复**：同一请求号在同一遭遇、同一手序内原样重发才回原结果（眼力、踩点等按第一次的快照，不重算候选）；
##   同号却换了遭遇或手序一律过期（QA-Action-Ledger#theft-hand）；新号手序不对也过期；一手还没选物时不能开下一手
## 每个操作收一份状态、给一份新状态（`{ok, why, state, res}`），传进来的状态从不改动。
class_name P07TheftPoolHand
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")

## 第 1～3 手的基础成功率，之后每手 [constant FLOOR]
const BASE: Array[int] = [100, 70, 40]
const FLOOR := 10
const CASE_STEP := 5
const CASE_STEP_INSIGHT := 10
const CASE_CAP := 95
## 有眼力时一手给几件
const EYE_SHOWN := 2

## 一手的状态
const ST_PICK := "pick"
const ST_DONE := "done"
const ST_MISS := "miss"

const IN_HIT := "hit"
const IN_MISS := "miss"

const X_OK := ""
const X_BAD := "bad"
const X_STALE := "stale"
const X_BUSY := "busy"
const X_LEFT := "left"
const X_EMPTY := P.X_EMPTY
const X_NO_HAND := "no_hand"
const X_MISSED := "missed"
const X_PICKED := "picked"
const X_NOT_OFFERED := "not_offered"
const X_HOLD := P.X_HOLD
const REASONS: Array[String] = [X_BAD, X_STALE, X_BUSY, X_LEFT, X_EMPTY, X_NO_HAND, X_MISSED, X_PICKED, X_NOT_OFFERED, X_HOLD]


#region rates
## 第 [param hand] 手的基础成功率（没有踩点）
static func base_pct(hand: int) -> int:
	if hand <= 0:
		return 0
	return BASE[hand - 1] if hand <= BASE.size() else FLOOR


## 第 [param hand] 手的成功率：[param case_n] 份踩点只修正第二手，[param insight] 目标有洞察
static func pct(hand: int, case_n: int, insight: bool) -> int:
	var p := base_pct(hand)
	if hand == 2 and case_n > 0:
		p = mini(CASE_CAP, p + case_n * (CASE_STEP_INSIGHT if insight else CASE_STEP))
	return p


## 取样 [param roll]（0～99）在成功率 [param p] 下是否成功
static func lands(p: int, roll: int) -> bool:
	return roll < p


## 第 [param hand] 手的取样（0～99），只由敌人、批次、种子、手序决定
static func roll_of(s: Dictionary, hand: int) -> int:
	return P.rng(s, "hit", hand).randi_range(0, 99)
#endregion


#region state
static func next_hand(s: Dictionary) -> int:
	return int(s["hand"]) + 1


## 还在等选物的那一手（0 = 没有）
static func open_hand(s: Dictionary) -> int:
	var h := int(s["hand"])
	var rec := hand_rec(s, h)
	return h if not rec.is_empty() and String(rec["state"]) == ST_PICK else 0


static func hand_rec(s: Dictionary, hand: int) -> Dictionary:
	return (s["offers"] as Dictionary).get(str(hand), {})


## 第 [param enc] 次遭遇里拿到的件数
static func taken_in(s: Dictionary, enc: int) -> int:
	var n := 0
	for raw in s["taken"]:
		if int((raw as Dictionary)["enc"]) == enc:
			n += 1
	return n
#endregion


#region request
## 偷一手。[param q]：`req` 请求号，`enc` 遭遇号，`hand` 手序（须是 [method next_hand]），`left` 当时的共享余量，
## `eye` 有无眼力，`case` 踩点份数，`insight` 目标有无洞察
static func request(s0: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	if req == "":
		return P._no(s0, X_BAD)
	# 批次身份不明：停在这里，不付、不计手、不掷，什么都不记
	if P.held(s0):
		return P._no(s0, X_HOLD, {"hold": true, "hand": next_hand(s0), "pay": 0})
	var enc := int(q.get("enc", -1))
	for h in s0["offers"]:
		var seen: Dictionary = s0["offers"][h]
		if String(seen["req"]) == req:
			# 原封重发才回首次回执：遭遇号和手序都要是第一次那份。同号换手不能借到上一手的成功
			if int(seen["enc"]) != enc or int(q.get("hand", -1)) != int(seen["hand"]):
				return P._no(s0, X_STALE)
			var again := seen.duplicate(true)
			again["replay"] = true
			again["input"] = IN_HIT if bool(seen["hit"]) else IN_MISS
			return P._done(s0, again)
	if int(q.get("hand", -1)) != next_hand(s0):
		return P._no(s0, X_STALE)
	if open_hand(s0) > 0:
		return P._no(s0, X_BUSY, {"hand": open_hand(s0)})
	if P.pool_size(s0) == 0:
		var res_empty := {"empty": true, "hand": next_hand(s0), "pay": 0}
		if P.known_empty(s0):
			return P._no(s0, X_EMPTY, res_empty)
		# 第一次查空：不付、不计手、不掷，但记下已知无货、历史，版本推进一次（之后旧页的确认就过期了）
		var se := s0.duplicate(true)
		se["known_empty"] = true
		se["ver"] = int(se["ver"]) + 1
		P._log(se, ["empty", next_hand(s0), enc])
		return P._no(se, X_EMPTY, res_empty)
	if int(q.get("left", 0)) < 1:
		return P._no(s0, X_LEFT, {"pay": 0})
	var hand := next_hand(s0)
	var p := pct(hand, int(q.get("case", 0)), bool(q.get("insight", false)))
	var r := roll_of(s0, hand)
	var ok := lands(p, r)
	var eye := bool(q.get("eye", false))
	var rec := {"req": req, "enc": enc, "hand": hand, "pct": p, "roll": r, "hit": ok, "eye": eye,
		"offer": P.draw(s0, hand, EYE_SHOWN if eye else 1) if ok else [], "pick": "", "state": ST_PICK if ok else ST_MISS}
	var s := s0.duplicate(true)
	s["hand"] = hand
	(s["offers"] as Dictionary)[str(hand)] = rec
	s["ver"] = int(s["ver"]) + 1
	P._log(s, ["hand", hand, enc, p, r, ok, (rec["offer"] as Array).duplicate()])
	var res := rec.duplicate(true)
	res["replay"] = false
	res["input"] = IN_HIT if ok else IN_MISS
	res["pay"] = 1
	return P._done(s, res)


## 选物：第 [param hand] 手的候选里拿 [param k]。只移出这一件，另一件留池。同一件再选回原结果
static func pick(s0: Dictionary, hand: int, k: String) -> Dictionary:
	var rec := hand_rec(s0, hand)
	if rec.is_empty():
		return P._no(s0, X_NO_HAND)
	match String(rec["state"]):
		ST_MISS:
			return P._no(s0, X_MISSED)
		ST_DONE:
			if String(rec["pick"]) == k:
				return P._done(s0, {"hand": hand, "key": k, "replay": true})
			return P._no(s0, X_PICKED, {"key": String(rec["pick"])})
	if not k in (rec["offer"] as Array):
		return P._no(s0, X_NOT_OFFERED)
	var got := P.take(s0, k, hand, int(rec["enc"]))
	if not bool(got["ok"]):
		return got
	var s: Dictionary = got["state"]
	var r: Dictionary = (s["offers"] as Dictionary)[str(hand)]
	r["pick"] = k
	r["state"] = ST_DONE
	var res: Dictionary = (got["res"] as Dictionary).duplicate()
	res["replay"] = false
	res["left_in_pool"] = (rec["offer"] as Array).filter(func(o): return o != k)
	return P._done(s, res)
#endregion


#region hand-offs
## 给 L2-14 的 request：本手判定（手序、命中与否、是否空池）
static func for_ledger(res: Dictionary) -> Dictionary:
	return {"hand": int(res.get("hand", 0)), "input": String(res.get("input", "")), "empty": bool(res.get("empty", false))}


## 选物之后给 L2-14 / L2-16 的：拿到的是哪件、原始实格
static func for_pick(s: Dictionary, res: Dictionary) -> Dictionary:
	var k := String(res.get("key", ""))
	return {"item": k, "cells": int(P.entry(s, k).get("cells", 0))}


## 给 L1-17：剩余池、下一手、下一手的成功率（按给的踩点和洞察）
static func snapshot(s: Dictionary, case_n: int = 0, insight: bool = false) -> Dictionary:
	var hands: Array = []
	for i in range(1, int(s["hand"]) + 1):
		var rec := hand_rec(s, i)
		hands.append({"hand": i, "enc": int(rec["enc"]), "pct": int(rec["pct"]), "roll": int(rec["roll"]), "hit": bool(rec["hit"]),
			"offer": (rec["offer"] as Array).duplicate(), "pick": String(rec["pick"]), "state": String(rec["state"])})
	return {"enemy": String(s["enemy"]), "batch": String(s["batch"]), "next_hand": next_hand(s),
		"next_pct": pct(next_hand(s), case_n, insight), "remaining": P.remaining(s), "hands": hands,
		"dropped": (s["dropped"] as Array).duplicate(), "mark_seen": bool(s["mark_seen"]), "known_empty": P.known_empty(s),
		"hold": P.held(s)}
#endregion


#region text
const TEXT := {
	"zh": {
		X_BAD: "请求不完整",
		X_STALE: "这个确认已经过期了",
		X_BUSY: "先把这一手的东西选好",
		X_LEFT: "随机应变次数不够",
		X_EMPTY: "没有可偷的东西了",
		X_NO_HAND: "没有这一手",
		X_MISSED: "这一手失手了，没东西可选",
		X_PICKED: "这一手已经选过了",
		X_NOT_OFFERED: "这件不在这一手的候选里",
		X_HOLD: "这一批现在偷不了",
		"rate": "再偷 %d%%",
		"rate_first": "偷取 %d%%",
		"rate_case": "（踩点 %d 份%s：%d%% → %d%%）",
		"insight": "，有洞察",
	},
	"en": {
		X_BAD: "Incomplete request",
		X_STALE: "That confirm is out of date",
		X_BUSY: "Pick from this steal first",
		X_LEFT: "Not enough Wits",
		X_EMPTY: "Nothing left to steal",
		X_NO_HAND: "No such steal",
		X_MISSED: "That steal was caught, nothing to pick",
		X_PICKED: "Already picked for that steal",
		X_NOT_OFFERED: "That item wasn't offered in that steal",
		X_HOLD: "This loot can't be stolen right now",
		"rate": "Steal again %d%%",
		"rate_first": "Steal %d%%",
		"rate_case": " (Case the Mark ×%d%s: %d%% → %d%%)",
		"insight": ", insight",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	if t.has(key):
		return String(t[key])
	return P.text(key, lang)


## 战前页上「偷取 / 再偷」那一行：第几手、成功率，有踩点时写出修正
static func rate_text(s: Dictionary, case_n: int, insight: bool, lang: String = "zh") -> String:
	var h := next_hand(s)
	var p := pct(h, case_n, insight)
	var line := text("rate_first" if h == 1 else "rate", lang) % p
	if h == 2 and case_n > 0:
		line += text("rate_case", lang) % [case_n, text("insight", lang) if insight else "", base_pct(h), p]
	return line
#endregion

## MOD-26：趁乱脱身的取数、资格与凭据（纯函数，只读 L2-16 的 [P07EscapeOdds] 与 [P07EscapeOddsTry]，不复制概率表）。
##
## 取数：本次遭遇偷到的原始实格（[method P07EscapeOdds.stolen_cells]，整理、旋转、丢弃都不退）、整理后的真实负重
## （旧物照算）、本敌已付探头（1、2、3 点都只加 10，暗记不加）。选物时只是预估，不改实取记录。
## 资格先后：本键 → 原服务（持牌、在选物、失手、能否开战、本次遭遇有没有偷到、是否已试）。共用余量为零也能试。
## 凭据：[method preview] 记下当时的遭遇号、状态版本、请求号和取数；[method submit] 时键关、版本、遭遇或取数变了都拒，不掷、不占机会。
## 已锁定的结果（同一请求号已有判定）在同一遭遇里不管键开关都回原结果，换了遭遇一律过期；结清只能一次（[method settle]）。
class_name Mod26ChaosRules
extends RefCounted

const K := preload("res://core/run/mod_26/mod26_chaos_keys.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")

const WHY_OFF := "mod26:off"
const WHY_STALE := "mod26:stale"
const WHY_SETTLED := "mod26:settled"
const WHY_NO_RESULT := "mod26:no_result"


#region 取数
## 实际（整理回页后）概率：ctx 同 [method P07EscapeOddsTry.why_not]，另带 weight / capacity / rules / probe
static func odds(ctx: Dictionary) -> Dictionary:
	return T.odds_of(ctx)


## 选物时的预估：把候选（`{cells, weight}`）加上看一眼，不写任何记录
static func estimate(ctx: Dictionary, candidate: Dictionary) -> Dictionary:
	return O.estimate({"cells": int(ctx.get("cells", 0)), "weight": int(ctx.get("weight", 0)),
		"capacity": int(ctx.get("capacity", 0)), "rules": ctx.get("rules", null), "probe": int(ctx.get("probe", 0))}, candidate)
#endregion


#region 资格
static func why_not(res: Dictionary, s: Dictionary, ctx: Dictionary) -> String:
	if not K.on(res):
		return WHY_OFF
	return T.why_not(s, ctx)


## 这个请求号已经锁定的判定（没有 = 空）
static func locked(s: Dictionary, req: String) -> Dictionary:
	for k in s["tries"]:
		var row: Dictionary = s["tries"][k]
		if String(row["req"]) == req:
			return row
	return {}
#endregion


#region 凭据
## 预览凭据：{req, enc, ver, pct, cells, weight, bonus, why}（概率与取数一起记下，提交时变了就过期）
static func preview(res: Dictionary, s: Dictionary, ctx: Dictionary, req: String) -> Dictionary:
	var od := odds(ctx)
	return {"req": req, "enc": int(ctx.get("enc", -1)), "ver": int(s["ver"]), "pct": int(od["pct"]), "cells": int(od["cells"]),
		"weight": int(od["weight"]), "bonus": int(od["bonus"]), "why": why_not(res, s, ctx)}


static func _same_odds(ticket: Dictionary, ctx: Dictionary) -> bool:
	var od := odds(ctx)
	for f in ["pct", "cells", "weight", "bonus"]:
		if int(ticket.get(f, -1)) != int(od[f]):
			return false
	return true


## 提交一张凭据：返回 [method P07EscapeOddsTry.request] 同形的 `{ok, why, state, res}`
static func submit(res: Dictionary, s0: Dictionary, ctx: Dictionary, ticket: Dictionary) -> Dictionary:
	var req := String(ticket.get("req", ""))
	if req != "" and not locked(s0, req).is_empty():
		if int(ticket.get("enc", -1)) != int(ctx.get("enc", -2)):
			return {"ok": false, "why": WHY_STALE, "state": s0, "res": {"pay": 0}}
		return T.request(s0, ctx, {"req": req, "enc": int(ticket.get("enc", -1))})
	if not K.on(res):
		return {"ok": false, "why": WHY_OFF, "state": s0, "res": {"pay": 0}}
	if int(ticket.get("ver", -1)) != int(s0["ver"]) or int(ticket.get("enc", -1)) != int(ctx.get("enc", -2)) or not _same_odds(ticket, ctx):
		return {"ok": false, "why": WHY_STALE, "state": s0, "res": {"pay": 0}}
	return T.request(s0, ctx, {"req": req, "enc": int(ticket.get("enc", -1))})
#endregion


#region 结清
## 新账：{settled: {遭遇号: 去向}}
static func fresh_ledger() -> Dictionary:
	return {"settled": {}}


## 把遭遇 [param enc] 已锁定的结果结清一次（不看键）：{ok, why, ledger, go}
static func settle(ledger0: Dictionary, s: Dictionary, enc: int) -> Dictionary:
	var row := T.try_of(s, enc)
	if row.is_empty():
		return {"ok": false, "why": WHY_NO_RESULT, "ledger": ledger0, "go": ""}
	if (ledger0["settled"] as Dictionary).has(str(enc)):
		return {"ok": false, "why": WHY_SETTLED, "ledger": ledger0, "go": String(ledger0["settled"][str(enc)])}
	var ledger := ledger0.duplicate(true)
	(ledger["settled"] as Dictionary)[str(enc)] = String(row["go"])
	return {"ok": true, "why": "", "ledger": ledger, "go": String(row["go"])}
#endregion


## 可比的事实：{tries（遭遇号 → pct/roll/ok/go）, draws（取样次数）, ver}
static func facts(s: Dictionary) -> Dictionary:
	var tries := {}
	for k in s["tries"]:
		var r: Dictionary = s["tries"][k]
		tries[int(k)] = [int(r["pct"]), int(r["roll"]), bool(r["ok"]), String(r["go"])]
	var draws := 0
	for h in s["hist"]:
		if String((h as Array)[0]) == "chaos":
			draws += 1
	return {"tries": tries, "draws": draws, "ver": int(s["ver"])}

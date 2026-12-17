## MOD-33：躲藏与轻步分开生效（纯函数，只用 [P07AndreusCombosDodge] 的 hide_pct、fresh、chance、foe 复算，不复制公式）。
##
## [method start] 给开战时的闪避：躲藏键关或没有 01P3 = 常驻 0；轻步键关 = 额外层数 0，只剩固有的一层。
## 结果分列常驻百分点与可消耗层数，不只给合计。牌不删：持有的份数原样列出。
## 确认：[method ticket] 记下按实例的携带、实重、空格、换轻与两键；[method confirm] 时任一项变了就过期（换货后旧单失效），
## 否则锁定快照和开战状态。之后改键或改货都不回写这一场；下一场重新读键。
class_name Mod33DodgeRules
extends RefCounted

const K := preload("res://core/run/mod_33/mod33_dodge_keys.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const WHY_STALE := "mod33:stale"
const WHY_LOCKED := "mod33:locked"


#region 开战数值
## [param o]：`hide_card` 持 01P3、`free` 空格、`disabled` 禁用格、`weight`、`capacity`、`light` 轻步份数。
## 返回 {hide（常驻）, hide_raw（不看键时的躲藏）, by_cells, by_load, base_layers, extra_layers, layers, pct, cards, fight}
static func start(res: Dictionary, o: Dictionary) -> Dictionary:
	var h := D.hide_pct(o.get("free", []), o.get("disabled", []), int(o.get("weight", 0)), int(o.get("capacity", 0)))
	var raw := int(h["pct"]) if bool(o.get("hide_card", false)) else 0
	var hide := raw if K.on(res, K.HIDE_KEY) else 0
	var light := int(o.get("light", 0)) if K.on(res, K.LIGHT_KEY) else 0
	var fight := D.fresh({"light": light, "hide": hide})
	return {"hide": hide, "hide_raw": raw, "by_cells": int(h["by_cells"]), "by_load": int(h["by_load"]), "cells": int(h["cells"]),
		"base_layers": D.START_LAYERS, "extra_layers": int(fight["layers"]) - D.START_LAYERS, "layers": int(fight["layers"]),
		"pct": D.chance(fight), "cards": {"hide": bool(o.get("hide_card", false)), "light": int(o.get("light", 0))}, "fight": fight}


## T24 样本的输入（持 01P3、四份轻步）
static func trial_input(s: Dictionary) -> Dictionary:
	return {"hide_card": true, "free": T.free_cells(s), "disabled": [], "weight": T.weight(s), "capacity": T.CAPACITY, "light": T.LIGHT}
#endregion


#region 确认
## 按实例的携带清单：[[uid, name, goods, 实重, 格子]]
static func load_rows(s: Dictionary) -> Array:
	var out: Array = []
	for uid in s["held"]:
		var it: Dictionary = s["items"][uid]
		out.append([String(uid), String(it["name"]), bool(it["goods"]), T.weight_of(s, String(uid)), (it["cells"] as Array).duplicate()])
	return out


static func ticket(res: Dictionary, s: Dictionary) -> Dictionary:
	return {"rows": load_rows(s), "free": T.free_cells(s), "weight": T.weight(s), "light": bool(s["light"]),
		"hide_on": K.on(res, K.HIDE_KEY), "light_on": K.on(res, K.LIGHT_KEY), "pct": int(start(res, trial_input(s))["pct"])}


## 锁定这一场：{ok, why, state, res}。state = T24 状态加 `mod33`（快照）；res = 快照
static func confirm(res: Dictionary, s0: Dictionary, t: Dictionary) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return T._no(s0, WHY_LOCKED)
	if ticket(res, s0) != t:
		return T._no(s0, WHY_STALE)
	var st := start(res, trial_input(s0))
	var s := T.copy(s0)
	var snap := {"rows": load_rows(s0), "free": T.free_cells(s0), "weight": T.weight(s0), "light": bool(s0["light"]),
		"goods": T.held(s0, T.U_A), "hide": int(st["hide"]), "base_layers": int(st["base_layers"]),
		"extra_layers": int(st["extra_layers"]), "pct": int(st["pct"]), "keys": [bool(t["hide_on"]), bool(t["light_on"])],
		"cards": st["cards"], "held": (s0["held"] as Array).duplicate()}
	s["locked"] = snap
	s["fight"] = st["fight"]
	(s["log"] as Array).append(["mod33_confirm", int(st["pct"])])
	return T._done(s, snap)


## 达标：A 这一件在、概率至少 45（只看锁定的快照）
static func met(s: Dictionary) -> Dictionary:
	var snap: Dictionary = s["locked"]
	if snap.is_empty():
		return {"met": false, "tried": false}
	var goods := (snap["held"] as Array).has(T.U_A)
	return {"met": goods and int(snap["pct"]) >= T.GOAL_PCT, "tried": true, "goods": goods, "pct": int(snap["pct"])}
#endregion


#region 逐击
## 在锁定的开战状态上送一次可闪的敌方出手（取样可给），返回 {ok, why, state, res}；res 加 `next`（下一击概率）
static func hit(s0: Dictionary, id: String, roll: int = -1, loss: int = 0) -> Dictionary:
	var fight: Dictionary = s0["fight"]
	if fight.is_empty():
		return T._no(s0, T.X_NOT_LOCKED)
	var ev := {"id": id, "kind": D.F_HIT, "loss": loss}
	if roll >= 0:
		ev["roll"] = roll
	var r := D.foe(fight, ev)
	if not bool(r["ok"]):
		return T._no(s0, String(r["why"]))
	var s := T.copy(s0)
	s["fight"] = r["state"]
	var rec: Dictionary = (r["res"] as Dictionary).duplicate()
	rec["next"] = D.chance(r["state"])
	rec["hide"] = int((r["state"] as Dictionary)["hide"])
	return T._done(s, rec)
#endregion

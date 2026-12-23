## P07-T24 A1: a challenge on L2-17's dodge, "keep the commission goods, open at 45%". Andreus holds Hide (01P3) and
## four Light Step, no feint. One 4x3 sample bag, (0, 0) top left: a fixed piece (weight 19) fills the first row; the
## goods A and a same-name B sit at (0, 1) and (1, 1), weight 2 each; the last piece at (2, 1) weighs 2, can be swapped
## for a light one of the same cell (weight 1) or unloaded. A and B can each be kept or unloaded. Capacity 48, nothing
## else adds to it. All are local practice identities: no real item, uid or bag is touched.
##
## Goal: A (this instance) still carried, and the first-round dodge at the confirmed fight at least 45%. The free
## cells and the weight come from the live sample list; Hide's standing percent is
## [method P07AndreusCombosDodge.hide_pct], then [method P07AndreusCombosDodge.fresh] with light 4 and that percent
## and [method P07AndreusCombosDodge.chance]. Nothing is judged before the fight is confirmed; the confirm locks a
## snapshot that later loading changes can never write back.
##
## A state: {"v", "sample", "items" (uid → {uid, name, cells, weight, kind, goods}), "held" (uids carried), "light"
## (the last piece swapped), "locked" (the confirmed snapshot, {} before), "fight" (the dodge state after the confirm),
## "log"}. Every operation answers {"ok", "why", "state", "res"} and never changes the state it was given.
class_name P07TrialLoadHide
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const V := 1
const W := 4
const H := 3
const CAPACITY := 48
const LIGHT := 4
const GOAL_PCT := 45
const U_FIXED := "t24:fixed"
const U_A := "t24:A"
const U_B := "t24:B"
const U_LAST := "t24:last"
const ORDER: Array[String] = [U_FIXED, U_A, U_B, U_LAST]
const LOADABLE: Array[String] = [U_A, U_B, U_LAST]
const LAST_WEIGHT := 2
const LIGHT_WEIGHT := 1

#region samples
const S_BASE := "base"          # the trial
const S_SWAPPED := "swapped"    # A and B change places: the goods is at (1, 1), the same-name one at (0, 1)
const ORDER_SAMPLES: Array[String] = [S_BASE, S_SWAPPED]
#endregion

const X_OK := ""
const X_LOCKED := "locked"      # the fight is confirmed: the load can no longer change
const X_FIXED := "fixed"        # the fixed piece stays
const X_NO_ITEM := "no_item"
const X_SAMPLE := "sample"
const X_NOT_LOCKED := "not_locked"
const X_HELD := "held"          # the last piece is unloaded: nothing to swap

const G_NONE := ""
const G_UNTRIED := "untried"    # not confirmed yet
const G_GOODS := "goods"        # A is not carried
const G_PCT := "pct"            # short of 45
const HINT_MAX := 2


#region state
static func fresh(sample: String = S_BASE) -> Dictionary:
	var at := sample if sample in ORDER_SAMPLES else S_BASE
	var a_cell := Vector2i(0, 1) if at == S_BASE else Vector2i(1, 1)
	var b_cell := Vector2i(1, 1) if at == S_BASE else Vector2i(0, 1)
	var items := {
		U_FIXED: {"uid": U_FIXED, "name": "fixed", "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], "weight": 19, "goods": false},
		U_A: {"uid": U_A, "name": "goods", "cells": [a_cell], "weight": 2, "goods": true},
		U_B: {"uid": U_B, "name": "goods", "cells": [b_cell], "weight": 2, "goods": false},
		U_LAST: {"uid": U_LAST, "name": "last", "cells": [Vector2i(2, 1)], "weight": LAST_WEIGHT, "goods": false},
	}
	return {"v": V, "sample": at, "items": items, "held": ORDER.duplicate(), "light": false, "locked": {}, "fight": {},
		"log": []}


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": {}}


static func weight_of(s: Dictionary, uid: String) -> int:
	if uid == U_LAST and bool(s["light"]):
		return LIGHT_WEIGHT
	return int(s["items"][uid]["weight"])


static func held(s: Dictionary, uid: String) -> bool:
	return (s["held"] as Array).has(uid)


## Every cell of the bag (inside the 4x3 sample)
static func bag_cells() -> Array:
	var out: Array = []
	for y in H:
		for x in W:
			out.append(Vector2i(x, y))
	return out


## The bag's empty cells, by the live list of what is carried
static func free_cells(s: Dictionary) -> Array:
	var used := {}
	for uid in s["held"]:
		for c in s["items"][uid]["cells"]:
			used[c] = true
	var out: Array = []
	for c in bag_cells():
		if not used.has(c):
			out.append(c)
	return out


static func weight(s: Dictionary) -> int:
	var n := 0
	for uid in s["held"]:
		n += weight_of(s, String(uid))
	return n
#endregion


#region the load (before the fight)
## Keep or unload [param uid] (A, B or the last piece)
static func toggle(s0: Dictionary, uid: String) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return _no(s0, X_LOCKED)
	if uid == U_FIXED:
		return _no(s0, X_FIXED)
	if not uid in LOADABLE:
		return _no(s0, X_NO_ITEM)
	var s := copy(s0)
	var list: Array = s["held"]
	if list.has(uid):
		list.erase(uid)
	else:
		var out: Array = []
		for u in ORDER:     # back in its own place in the list
			if u == uid or list.has(u):
				out.append(u)
		s["held"] = out
	(s["log"] as Array).append(["toggle", uid, held(s, uid)])
	return _done(s, {"uid": uid, "held": held(s, uid)})


## Swap the last piece for the light one of the same cell, or back
static func swap_light(s0: Dictionary) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return _no(s0, X_LOCKED)
	if not held(s0, U_LAST):
		return _no(s0, X_HELD)
	var s := copy(s0)
	s["light"] = not bool(s["light"])
	(s["log"] as Array).append(["light", bool(s["light"])])
	return _done(s, {"light": bool(s["light"])})


## What the current load gives (a preview: nothing judged): {weight, capacity, cells, by_cells, by_load, hide, layers,
## pct, goods}
static func preview(s: Dictionary) -> Dictionary:
	return measure(free_cells(s), [], weight(s), CAPACITY, LIGHT, held(s, U_A))


## The same numbers for any bag: [param cells] = empty cells (board positions, may repeat), [param disabled]
static func measure(cells: Array, disabled: Array, wt: int, capacity: int, light: int, goods: bool = true) -> Dictionary:
	var h := D.hide_pct(cells, disabled, wt, capacity)
	var fight := D.fresh({"light": light, "hide": int(h["pct"])})
	return {"weight": wt, "capacity": capacity, "cells": int(h["cells"]), "by_cells": int(h["by_cells"]),
		"by_load": int(h["by_load"]), "hide": int(h["pct"]), "layers": int(fight["layers"]), "pct": D.chance(fight),
		"goods": goods}


## Confirm the fight: lock the load and the numbers; build the dodge state the fight starts with
static func confirm(s0: Dictionary) -> Dictionary:
	if not (s0["locked"] as Dictionary).is_empty():
		return _no(s0, X_LOCKED)
	var s := copy(s0)
	var pv := preview(s)
	var snap := pv.duplicate()
	snap["held"] = (s["held"] as Array).duplicate()
	snap["light"] = bool(s["light"])
	snap["free"] = free_cells(s)
	s["locked"] = snap
	s["fight"] = D.fresh({"light": LIGHT, "hide": int(pv["hide"])})
	(s["log"] as Array).append(["confirm", int(pv["pct"])])
	return _done(s, snap)


## Back to choosing (leave the fight before it starts): the snapshot goes, the load stays as it was
static func back_out(s0: Dictionary) -> Dictionary:
	if (s0["locked"] as Dictionary).is_empty():
		return _no(s0, X_NOT_LOCKED)
	var s := copy(s0)
	s["locked"] = {}
	s["fight"] = {}
	(s["log"] as Array).append(["back_out"])
	return _done(s)


static func reset(s0: Dictionary) -> Dictionary:
	return _done(fresh(String(s0["sample"])))


static func switch(s0: Dictionary, sample: String) -> Dictionary:
	if not sample in ORDER_SAMPLES:
		return _no(s0, X_SAMPLE)
	return _done(fresh(sample))
#endregion


#region judging
## Judged on the confirmed snapshot only: {met, gap, short, pct, goods, tried}
static func judge(s: Dictionary) -> Dictionary:
	var snap: Dictionary = s["locked"]
	if snap.is_empty():
		return {"met": false, "gap": G_UNTRIED, "short": 0, "pct": -1, "goods": held(s, U_A), "tried": false}
	var goods := (snap["held"] as Array).has(U_A)
	var pct := int(snap["pct"])
	var gap := G_NONE
	if not goods:
		gap = G_GOODS
	elif pct < GOAL_PCT:
		gap = G_PCT
	return {"met": gap == G_NONE, "gap": gap, "short": maxi(0, GOAL_PCT - pct), "pct": pct, "goods": goods, "tried": true}


## The gap line: what is missing first (the goods, or how many points short)
static func gap_text(s: Dictionary, lang: String = "zh") -> String:
	var j := judge(s)
	match String(j["gap"]):
		G_UNTRIED:
			return text("untried", lang)
		G_GOODS:
			return text("g_goods", lang)
		G_PCT:
			return text("g_pct", lang) % [int(j["pct"]), int(j["short"])]
	return text("met", lang) % int(j["pct"])


## Level 1: the key condition (the standing percent counts empty cells and the load left, both rounded down); level 2:
## the two loads that differ by one unit (23/48 and 24/48)
static func hint(s: Dictionary, level: int, lang: String = "zh") -> String:
	if level <= 0 or bool(judge(s)["met"]):
		return ""
	if level == 1:
		return text("h_rule", lang)
	var a := D.hide_pct([], [], CAPACITY - 23, CAPACITY)
	var b := D.hide_pct([], [], CAPACITY - 24, CAPACITY)
	return text("h_floor", lang) % [int(a["by_load"]), int(b["by_load"])]
#endregion


#region A2: after the fight starts
## Replay the first incoming hit on the locked snapshot with a fixed sample [param roll] (0..99) and a loss of
## [param loss]: {dodged, layers_before, layers_after, next, loss, replay}. Each call starts from the snapshot; [param id]
## sent twice on the same branch answers the first result
static func first_hit(s: Dictionary, roll: int, loss: int = 6, id: String = "t24:foe1", fight: Dictionary = {}) -> Dictionary:
	if (s["locked"] as Dictionary).is_empty():
		return _no(s, X_NOT_LOCKED)
	var f: Dictionary = fight if not fight.is_empty() else s["fight"]
	var r := D.foe(f, {"id": id, "kind": D.F_HIT, "loss": loss, "roll": roll})
	var rec: Dictionary = r["res"]
	var after: Dictionary = r["state"]
	return {"ok": true, "why": X_OK, "state": after, "res": {"dodged": bool(rec["dodged"]), "pct": int(rec["pct"]),
		"roll": int(rec["roll"]), "layers_before": int(rec["layers_before"]), "layers_after": int(rec["layers_after"]),
		"next": D.chance(after), "loss": int(rec["loss"]), "replay": bool(rec.get("replay", false))}}


## Bag cells for the boundary samples: keep only positions inside a bag (by board position) and not disabled, then
## count each once. [param bags] = [{"at": Vector2i, "size": Vector2i}], [param cells] = board positions
static func bag_free(bags: Array, cells: Array, disabled: Array) -> Array:
	var out: Array = []
	for c in cells:
		var p := c as Vector2i
		if p in disabled or out.has(p):
			continue
		for b in bags:
			if Rect2i(b["at"], b["size"]).has_point(p):
				out.append(p)
				break
	return out


## The boundary samples (kept apart from the trial): cells across two bags with a repeat, a disabled cell and a spot
## outside every bag; more empty cells than count; no capacity; an empty bag, no weight and seven Light Step
static func boundary() -> Array:
	var two := [{"at": Vector2i(0, 0), "size": Vector2i(2, 2)}, {"at": Vector2i(2, 0), "size": Vector2i(2, 2)}]
	var raw := [Vector2i(0, 0), Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(3, 1), Vector2i(5, 5), Vector2i(1, 0)]
	var cross := bag_free(two, raw, [Vector2i(1, 0)])
	var wide := [{"at": Vector2i(0, 0), "size": Vector2i(7, 2)}]
	var many: Array = []
	for x in 7:
		for y in 2:
			many.append(Vector2i(x, y))
	var rows: Array = []
	rows.append({"name": "cross", "cells_in": raw.size(), "m": measure(cross, [], 25, CAPACITY, LIGHT)})
	rows.append({"name": "many", "cells_in": many.size(), "m": measure(bag_free(wide, many, []), [], 25, CAPACITY, LIGHT)})
	rows.append({"name": "no_cap", "cells_in": 5, "m": measure([Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 1)], [], 25, 0, LIGHT)})
	rows.append({"name": "seven", "cells_in": 12, "m": measure(bag_cells(), [], 0, CAPACITY, 7)})
	return rows
#endregion


#region text
const TEXT := {
	"zh": {
		"goal": "留着委托货 A，确认开战时首轮闪避至少 45%",
		"untried": "还没确认开战：只是预览",
		"met": "达成：留着 A，首轮闪避 %d%%",
		"g_goods": "委托货 A 没带上",
		"g_pct": "首轮闪避 %d%%，还差 %d 个百分点",
		"h_rule": "躲藏常驻 = 10 ＋ 包内空格（最多 10）＋ 剩余负重每满 10%（最多 10），都向下取整",
		"h_floor": "剩余负重 23/48 取 %d，24/48 取 %d：轻一点或空一格都可能多 1 点",
		"fixed": "固定装备", "goods": "货物", "last": "普通件", "light": "轻件",
	},
	"en": {
		"goal": "Keep commission goods A and open the fight with at least 45% first-round dodge",
		"untried": "Fight not confirmed yet: a preview only",
		"met": "Done: A kept, first-round dodge %d%%",
		"g_goods": "Commission goods A is not carried",
		"g_pct": "First-round dodge %d%%, %d points short",
		"h_rule": "Hide = 10 + empty bag cells (up to 10) + every full 10% of load left (up to 10), rounded down",
		"h_floor": "Load left 23/48 gives %d, 24/48 gives %d: one unit lighter or one more empty cell may add a point",
		"fixed": "Fixed gear", "goods": "Goods", "last": "Common piece", "light": "Light piece",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion

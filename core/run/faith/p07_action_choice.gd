## P07-L2-13 escape at a fixed battle point and the choice before a fight (A1: what each one may do, why not, what it
## costs and where it leads). Pure rules over a read-only snapshot: no run, map, save or skill counter is touched.
##
## Design: main's third P07 batch (the escape section and 2.1). The candidate switch is off by
## default ([member on] in the snapshot): off keeps the old page (retreat one step back, needs a previous step).
## On, at an ordinary or elite fixed battle point the old retreat becomes an escape that leaves the hero standing on
## the enemy's point:
## - other heroes: one free try at the chapter's flee chance plus the current flee bonus, final 0..95 %; fail = fight;
## - Andreus, nothing stolen this encounter: 100 %, free, even with no chances left;
## - Andreus, something stolen this encounter: slip away 100 % for 1 chance (greyed at 0), dropping the item does not
##   give the free escape back; with 01S5 a separate try by the stolen cells and the load, free, fail = fight.
## Core and forced story fights refuse it; search, ambush and hunter fights keep their own flee and get no new button.
## Stealing: Andreus, ordinary fixed points only, 1 chance a hand, 100/70/40/10 then 10 % per hand against the same
## enemy (the second hand +5 a copy of 踩点, +10 with insight, at most 95). Ambush keeps exactly its old reach.
##
## Codex's nine answers (acceptance action-a1): a blocked fight closes every try whose failure is a fight (steal, flee,
## 01S5) and every fight key, with the caller's own reason in "block"; the free escape and slipping away stay. 01S4 is
## listed where a normal pre-battle page exists (ordinary, elite, core), never for a forced story fight or search,
## ambush and hunter fights. 01S5 is listed at ordinary fixed points only, greyed with no rate until something is stolen.
##
## Nothing about the enemy's items or a hidden enemy leaves this module: the snapshot carries no item, an unknown pool
## looks exactly like a non-empty one, and the ambush preview gives the remaining health only for a shown enemy.
class_name P07ActionChoice
extends RefCounted

const ANDREUS := "andreus"

# Encounters
const K_BATTLE := "battle"
const K_ELITE := "elite"
const K_CORE := "core"
const K_STORY := "story"
const K_SEARCH := "search"
const K_AMBUSHED := "ambushed"
const K_HUNTER := "hunter"
const KINDS: Array[String] = [K_BATTLE, K_ELITE, K_CORE, K_STORY, K_SEARCH, K_AMBUSHED, K_HUNTER]
## The fixed points the old retreat covered (now without the previous step)
const FIXED: Array[String] = [K_BATTLE, K_ELITE]
## Fixed points shown with an escape refused (the hero met them on the map)
const SHOWN_REFUSED: Array[String] = [K_CORE, K_STORY]
## Fights that keep their own flow: no new button at all
const OWN_FLOW: Array[String] = [K_SEARCH, K_AMBUSHED, K_HUNTER]
## Encounters with a normal pre-battle page, where 01S4 may stand (the forced story fight starts at once)
const FEINT_KINDS: Array[String] = [K_BATTLE, K_ELITE, K_CORE]

# Stages of one encounter
const ST_ARRIVE := "arrive"
const ST_PICK := "pick"
const ST_TIDY := "tidy"
const ST_BACK := "back"
const ST_FORCED := "forced"
const ST_DONE := "done"
const STAGES: Array[String] = [ST_ARRIVE, ST_PICK, ST_TIDY, ST_BACK, ST_FORCED, ST_DONE]

# Actions, in the order the page lists them
const A_FLEE := "flee"
const A_FREE := "free"
const A_SLIP := "slip"
const A_CHAOS := "chaos"
const A_RETREAT := "retreat"
const A_FIGHT := "fight"
const A_FEINT := "feint"
const A_AMBUSH := "ambush"
const A_STEAL := "steal"
const ORDER: Array[String] = [A_FLEE, A_FREE, A_SLIP, A_CHAOS, A_RETREAT, A_FIGHT, A_FEINT, A_AMBUSH, A_STEAL]

# Groups (a narrow page keeps the leave group and folds the act group into one 「行动」 menu)
const G_LEAVE := "leave"
const G_FIGHT := "fight"
const G_ACT := "act"

# Where a choice leads
const TO_BATTLE := "battle"
const TO_STAY := "stay"
const TO_ROLL := "roll"
const TO_STEAL := "steal"
const TO_STEP := "step"

# Why not ("" = may)
const X_OK := ""
const X_ENDED := "ended"
const X_PICKING := "picking"
const X_TIDYING := "tidying"
const X_FORCED := "forced"
const X_CORE := "core"
const X_STORY := "story"
const X_ELITE := "elite"
const X_NO_STEAL := "no_steal"
const X_STOLEN := "stolen"
const X_NOT_STOLEN := "not_stolen"
const X_EMPTY := "empty"
const X_CANT_FIGHT := "cant_fight"
const X_SKILL := "skill"
const X_LEFT := "left"
const REASONS: Array[String] = [X_ENDED, X_PICKING, X_TIDYING, X_FORCED, X_CORE, X_STORY, X_ELITE, X_NO_STEAL, X_STOLEN,
	X_NOT_STOLEN, X_EMPTY, X_CANT_FIGHT, X_SKILL, X_LEFT]

## Final flee chance cap for the probability escape (percent)
const FLEE_CAP := 95
## Steal chance by the hand against the same enemy (1st, 2nd, 3rd, 4th); every later hand is the last one
const STEAL_BASE: Array[int] = [100, 70, 40, 10]
const STEAL_CAP := 95
const TREAD_MAX := 3
## 01S5 by the stolen raw cells (1, 2-3, 4+), the load row's change, the probe's +10 and the cap
const CHAOS_BASE: Array[int] = [65, 50, 35]
const CHAOS_LIGHT := 10
const CHAOS_HEAVY := -15
const CHAOS_PROBE := 10
const CHAOS_CAP := 85
const CHAOS_CARD := "01S5"
const FEINT_CARD := "01S4"

const DEFAULT := {"on": false, "role": ANDREUS, "kind": K_BATTLE, "stage": ST_ARRIVE, "prev_step": true,
	"fight_why": "", "has_skill": true, "skill_why": "", "left": 3, "cap": 3, "flee_base": 0.5, "flee_bonus": 0.0,
	"enemy_hands": 0, "stolen": 0, "cells": 0, "known_empty": false, "weight": 0, "capacity": 48, "load_on": true,
	"cards": [], "tread": 0, "insight": 0, "probe": false, "foe_shown": true, "foe_hp": 200, "hp_fraction": 0.3}


## A full snapshot from [param d] (missing keys take [constant DEFAULT]); the caller's dictionary is never changed
static func snap(d: Dictionary = {}) -> Dictionary:
	var s := DEFAULT.duplicate(true)
	for k in d:
		s[k] = d[k].duplicate(true) if (d[k] is Array or d[k] is Dictionary) else d[k]
	return s


static func is_andreus(s: Dictionary) -> bool:
	return String(s["role"]) == ANDREUS


static func held(s: Dictionary, card: String) -> bool:
	return card in (s["cards"] as Array)


## Other heroes' escape in whole percent: the chapter's base plus the current bonus, kept in 0..95
static func flee_pct(base: float, bonus: float) -> int:
	return clampi(roundi((base + bonus) * 100.0), 0, FLEE_CAP)


## The chance of hand [param hand] (1 = first) against one enemy; 踩点 only lifts the second hand
static func steal_pct(hand: int, tread: int = 0, insight: bool = false) -> int:
	var pct: int = STEAL_BASE[clampi(hand, 1, STEAL_BASE.size()) - 1]
	if hand == 2 and tread > 0:
		pct = mini(STEAL_CAP, pct + mini(tread, TREAD_MAX) * (10 if insight else 5))
	return pct


## The load row for 01S5 by the standard levels: 0 light, 1 strained (also: load off or no capacity), 2 heavy
static func load_row(weight: int, capacity: int, load_on: bool) -> int:
	if not load_on or capacity <= 0:
		return 1
	return mini(2, EncumbranceRules.standard().level_of(weight, capacity))


static func cells_col(cells: int) -> int:
	return 0 if cells <= 1 else (1 if cells <= 3 else 2)


## 01S5 in whole percent: by every cell stolen this encounter, the load after tidying and a paid probe
static func chaos_pct(cells: int, weight: int, capacity: int, load_on: bool, probe: bool) -> int:
	var row := load_row(weight, capacity, load_on)
	var shift: Array[int] = [CHAOS_LIGHT, 0, CHAOS_HEAVY]
	var pct: int = CHAOS_BASE[cells_col(cells)] + shift[row]
	if probe:
		pct += CHAOS_PROBE
	return clampi(pct, 0, CHAOS_CAP)


## A roll in 0..99 succeeds below the percent (49 passes at 50, 50 fails)
static func passes(pct: int, roll: int) -> bool:
	return roll < pct


## The health a shown enemy starts the fight with after the ambush (the real skill's own cut, through a spec)
static func ambush_left(max_hp: int, skill: RunSkill = null) -> int:
	var spec := CombatantSpec.new()
	spec.max_hp = max_hp * StatMath.ONE
	if skill == null:
		skill = andreus_ambush()
	skill.prepare_battle(null, spec)
	return spec.max_hp_int()


## Andreus' real ambush skill (read only)
static func andreus_ambush() -> RunSkill:
	var def := load("res://data/characters/andreus.tres") as CharacterDef
	for sk in def.skills:
		if sk != null and sk.is_active() and sk.show_prebattle:
			return sk
	return null


## The chapter's base flee chance from the real node rules (read only)
static func chapter_flee(rules_id: String = "standard") -> float:
	var rules := load("res://data/node_rules/%s.tres" % rules_id) as NodeRules
	return rules.flee_chance() if rules != null else 0.5


## The stage-wide refusal every page action shares, before its own checks
static func _stage_why(s: Dictionary) -> String:
	match String(s["stage"]):
		ST_DONE:
			return X_ENDED
		ST_PICK:
			return X_PICKING
		ST_TIDY:
			return X_TIDYING
	return X_OK


static func _kind_why(kind: String) -> String:
	if kind == K_CORE:
		return X_CORE
	if kind == K_STORY:
		return X_STORY
	return X_OK


static func _row(id: String, group: String, why: String, cost: int, pct: int, to: String) -> Dictionary:
	return {"id": id, "group": group, "why": why, "cost": cost, "time": 0, "pct": pct, "to": to}


## Every action the page lists for snapshot [param d], in [constant ORDER]. A row: id, group, why ("" = may), cost
## (shared chances), time (always 0: the choice itself takes no step), pct (-1 = no roll), to (where it leads), and for
## the ambush of a shown enemy "left_hp", and for a row closed by a blocked fight "block" (the caller's own reason).
## Actions a hero or an encounter does not have are not listed at all.
static func actions(d: Dictionary) -> Array[Dictionary]:
	var s := snap(d)
	var out: Array[Dictionary] = []
	var kind := String(s["kind"])
	var stage_why := _stage_why(s)
	var forced := String(s["stage"]) == ST_FORCED
	var fight_why := X_CANT_FIGHT if String(s["fight_why"]) != "" else X_OK
	var andreus := is_andreus(s)
	var left := int(s["left"])
	var stolen := int(s["stolen"]) > 0
	if not bool(s["on"]):
		return _old(s)
	if kind in FIXED or kind in SHOWN_REFUSED:
		var head := _first([stage_why, X_FORCED if forced else X_OK, _kind_why(kind)])
		if not andreus:
			out.append(_row(A_FLEE, G_LEAVE, _first([head, fight_why]), 0,
				flee_pct(float(s["flee_base"]), float(s["flee_bonus"])), TO_ROLL))
		elif not stolen:
			out.append(_row(A_FREE, G_LEAVE, head, 0, 100, TO_STAY))
		else:
			out.append(_row(A_SLIP, G_LEAVE, _first([head, X_LEFT if left <= 0 else X_OK]), 1, 100, TO_STAY))
		if andreus and held(s, CHAOS_CARD) and kind == K_BATTLE:
			# Before anything is stolen: greyed, no cells and no rate told ahead
			var chance := chaos_pct(int(s["cells"]), int(s["weight"]), int(s["capacity"]), bool(s["load_on"]),
				bool(s["probe"])) if stolen else -1
			out.append(_row(A_CHAOS, G_LEAVE, _first([head, X_NOT_STOLEN if not stolen else X_OK, fight_why]), 0,
				chance, TO_ROLL))
	out.append(_row(A_FIGHT, G_FIGHT, _first([stage_why, fight_why]), 0, -1, TO_BATTLE))
	if andreus and held(s, FEINT_CARD) and kind in FEINT_KINDS:
		out.append(_row(A_FEINT, G_FIGHT, _first([stage_why, fight_why]), 0, -1, TO_BATTLE))
	if bool(s["has_skill"]):
		out.append(_ambush(s, _first([stage_why, X_FORCED if forced else X_OK, X_STOLEN if stolen else X_OK, fight_why,
			X_SKILL if String(s["skill_why"]) != "" else X_OK, X_LEFT if left <= 0 else X_OK])))
	if andreus and not kind in OWN_FLOW:
		var kw := X_ELITE if kind == K_ELITE else (X_NO_STEAL if kind in SHOWN_REFUSED else X_OK)
		# The fight is checked before anything else of the steal's own: a miss must have a fight to go to
		out.append(_row(A_STEAL, G_ACT, _first([kw, stage_why, X_FORCED if forced else X_OK, fight_why,
			X_EMPTY if bool(s["known_empty"]) else X_OK, X_LEFT if left <= 0 else X_OK]), 1,
			steal_pct(int(s["enemy_hands"]) + 1, int(s["tread"]), int(s["insight"]) > 0), TO_STEAL))
	return _with_block(out, s)


## Rows closed because the fight cannot start carry the caller's own reason under "block", to show it as given
static func _with_block(out: Array[Dictionary], s: Dictionary) -> Array[Dictionary]:
	for r in out:
		if String(r["why"]) == X_CANT_FIGHT:
			r["block"] = String(s["fight_why"])
	return out


## The old page (switch off): retreat one step back where the old rule allowed it (and only then listed), fight, ambush
static func _old(s: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind := String(s["kind"])
	if kind in FIXED and bool(s["prev_step"]):
		out.append(_row(A_RETREAT, G_LEAVE, X_OK, 0, -1, TO_STEP))
	var fight_why := X_CANT_FIGHT if String(s["fight_why"]) != "" else X_OK
	out.append(_row(A_FIGHT, G_FIGHT, fight_why, 0, -1, TO_BATTLE))
	if bool(s["has_skill"]):
		out.append(_ambush(s, _first([fight_why, X_SKILL if String(s["skill_why"]) != "" else X_OK,
			X_LEFT if int(s["left"]) <= 0 else X_OK])))
	return _with_block(out, s)


static func _ambush(s: Dictionary, why: String) -> Dictionary:
	var row := _row(A_AMBUSH, G_ACT, why, 1, -1, TO_BATTLE)
	if bool(s["foe_shown"]):
		row["left_hp"] = ambush_left(int(s["foe_hp"]))
	return row


static func _first(whys: Array) -> String:
	for w in whys:
		if String(w) != X_OK:
			return String(w)
	return X_OK


## One action's row from [method actions] (empty = not listed)
static func action(d: Dictionary, id: String) -> Dictionary:
	for r in actions(d):
		if String(r["id"]) == id:
			return r
	return {}


## The page in one go: the rows, the chances line, the act menu's count and the line under a leave choice
static func view(d: Dictionary) -> Dictionary:
	var s := snap(d)
	var rows := actions(s)
	var acts := 0
	for r in rows:
		if String(r["group"]) == G_ACT:
			acts += 1
	return {"rows": rows, "left": int(s["left"]), "cap": int(s["cap"]), "acts": acts,
		"chances": is_andreus(s) and bool(s["on"])}


## The line shown beside a leave choice: a roll can still end in a fight, a sure one cannot
static func note_of(row: Dictionary) -> String:
	match String(row.get("to", "")):
		TO_ROLL:
			return "note_roll"
		TO_STAY:
			return "note_stay"
		TO_STEP:
			return "note_step"
	return ""


## What closes after what: [after, the actions it closes, the reason they show]. Checked by the tests against
## [method actions]; the table tool prints it
const MUTEX: Array = [
	["stolen", [A_AMBUSH, A_FREE], X_STOLEN],
	["steal_miss", [A_STEAL, A_AMBUSH, A_FREE, A_SLIP, A_CHAOS, A_FLEE], X_FORCED],
	["picking", [A_FLEE, A_FREE, A_SLIP, A_CHAOS, A_FIGHT, A_FEINT, A_AMBUSH, A_STEAL], X_PICKING],
	["tidying", [A_FLEE, A_FREE, A_SLIP, A_CHAOS, A_FIGHT, A_FEINT, A_AMBUSH, A_STEAL], X_TIDYING],
	["no_chances", [A_AMBUSH, A_STEAL, A_SLIP], X_LEFT],
	["cant_fight", [A_FLEE, A_CHAOS, A_FIGHT, A_FEINT, A_AMBUSH, A_STEAL], X_CANT_FIGHT],
	["known_empty", [A_STEAL], X_EMPTY],
	["ended", [A_FLEE, A_FREE, A_SLIP, A_CHAOS, A_FIGHT, A_FEINT, A_AMBUSH, A_STEAL], X_ENDED],
]

## Texts for the window and the tables (zh / en). No internal process is named to the player
const TEXT := {
	"zh": {
		"flee": "逃跑", "free": "逃跑", "slip": "溜走", "chaos": "趁乱脱身", "retreat": "退回", "fight": "开战",
		"feint": "假退迎战", "ambush": "偷袭", "steal": "偷取",
		"ended": "这一场已经结束", "picking": "先选好这一件", "tidying": "整理完回到这一页再选",
		"forced": "失手了，只能迎战", "core": "核心的敌人不能逃", "story": "这一战躲不开", "elite": "精英身上偷不到东西", "no_steal": "这一战偷不到东西",
		"stolen": "这次已经偷到东西了", "not_stolen": "这次还没偷到东西", "empty": "已知它身上没有能偷的",
		"cant_fight": "现在还不能开战", "skill": "偷袭现在用不了", "left": "随机应变已用完",
		"note_roll": "成功后可继续移动，敌人仍在。失败立即开战", "note_stay": "成功后可继续移动，敌人仍在",
		"note_step": "退回上一个点，照走一步",
		"battle": "开战", "stay": "留在原点", "roll": "成功留在原点，失败开战", "steal_to": "成功选一件，失手只能迎战",
		"step": "退回上一个点",
		"chances": "随机应变 %d/%d", "acts": "行动 %d/%d", "free_cost": "免费", "cost": "耗 %d 次", "pct": "%d%%",
		"left_hp": "敌人开战剩 %d 生命", "cut": "敌人开战先失去三成生命",
	},
	"en": {
		"flee": "Flee", "free": "Flee", "slip": "Slip away", "chaos": "Vanish in the Fuss", "retreat": "Step back",
		"fight": "Fight", "feint": "Fight, feint back", "ambush": "Ambush", "steal": "Steal",
		"ended": "This encounter is over", "picking": "Pick this one first", "tidying": "Finish tidying and come back",
		"forced": "Caught: you must fight", "core": "No fleeing from the core", "story": "This fight cannot be avoided",
		"elite": "Nothing to steal from an elite", "no_steal": "Nothing to steal in this fight", "stolen": "You already stole this time",
		"not_stolen": "You have not stolen anything this time", "empty": "Known: nothing left to steal",
		"cant_fight": "You cannot start this fight yet", "skill": "Ambush is not ready", "left": "No Wits left",
		"note_roll": "On success you may move on; the enemy stays. On failure the fight starts",
		"note_stay": "On success you may move on; the enemy stays", "note_step": "Back to the last point, one step",
		"battle": "Fight", "stay": "Stay on this point", "roll": "Success: stay here. Failure: fight",
		"steal_to": "Success: pick one. Caught: fight", "step": "Back to the last point",
		"chances": "Wits %d/%d", "acts": "Actions %d/%d", "free_cost": "Free", "cost": "%d use", "pct": "%d%%",
		"left_hp": "The enemy starts on %d Health", "cut": "The enemy starts three tenths down",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var table: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(table.get(key, key))

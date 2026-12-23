## P07-L2-20 A1: where Marcus's phalera ([code]legion_phalera[/code]) would stand, and what that changes. Given a board
## snapshot, the phalera on it, the honor points and a cell, this compares the phalera where it is with the phalera on
## that cell, on a copy of the board ([method GridInventory.layout_copy]): the stage the points reach, the next
## threshold or full, the cells the circle actually covers, the free bag cells, and per instance the weapons that gain,
## keep and lose the circle. Nothing here spends honor, moves the real phalera or writes a run, the account or a save.
##
## Read from the real config and the real rules: the stage is the last one whose cumulative [member GrowthStage.after]
## the points reach ([method GrowthProfile.add_honor] counts the same way); the circle is [method
## GrowthProfile.adjacency_of] (the stage's cells and gains replace the bronze ones, they never add up); the lit
## weapons are [method BattleCompiler._lit_neighbors] (the compiler's own test: weapon tag, one entry per instance,
## benched or faith-inert ones left out); the gains are scaled by [method BattleCompiler.give_mult_of]. Bronze has no
## gains, so the compiler gives nothing there: the preview still shows the cells, as "position only".
## Marcus's drill (weapons cost and weigh a fifth less, wherever they stand) comes from the character's passives and is
## listed on its own, apart from the circle.
##
## A view: {"ok", "why", "at", "points", "stage", "name", "next_after" (-1 = full), "next_name", "left",
##   "position_only", "give", "mods": [{stat, mode, amount}], "cells" (covered, absolute, sorted), "clipped" (cells of
##   the circle off the board or missing), "lit": [{uid, id, hits}], "skipped": [{uid, id, why}], "free", "free_cells"}.
## A comparison: {"ok", "why", "before", "after", "gained", "kept", "lost" (rows {uid, id}), "free_delta",
##   "stage_delta"}; a refused trial gives "after" = "before" (never the last legal trial).
class_name P07MarcusHonorPreview
extends RefCounted

const PIN_ID := &"legion_phalera"
## "Not given": the phalera's own cell
const HERE := Vector2i(-9999, -9999)

const WHY_NO_PIN := "no_pin"
const WHY_BAD_ORIGIN := "bad_origin"
const WHY_BAD_POINTS := "bad_points"
const WHY_FIXED := "fixed"
const WHY_OUT := "out"
const WHY_MISSING := "missing"
const WHY_SAME := "same"
const WHY_TAKEN := "taken"
const WHY_BAG := "bag_refuses"
const WHY_CANT := "cant"
const WHYS := [WHY_NO_PIN, WHY_BAD_ORIGIN, WHY_BAD_POINTS, WHY_FIXED, WHY_OUT, WHY_MISSING, WHY_SAME, WHY_TAKEN,
	WHY_BAG, WHY_CANT]

## Why something in the circle is not a beneficiary
const SKIP_NOT_WEAPON := "not_weapon"
const SKIP_BENCHED := "benched"
const SKIP_INERT := "inert"

const TEXT := {
	"zh": {
		"no_pin": "棋盘上没有这枚军功牌",
		"bad_origin": "军功牌现在的位置不合规，先不比较",
		"bad_points": "军功点数不对",
		"fixed": "这枚军功牌钉死了，挪不动",
		"out": "出了棋盘",
		"missing": "这一格是缺格",
		"same": "就是现在的位置",
		"taken": "这一格已经有东西",
		"bag_refuses": "这个包不收军功牌",
		"cant": "放不下",
		"position_only": "铜阶只有位置，圈内武器暂无加成",
		"full": "已满",
		"not_weapon": "不是武器",
		"benched": "不参战",
		"inert": "休眠",
		"stat_damage": "伤害",
		"stat_haste": "急速",
		"stat_stamina_cost": "耗耐",
		"weight": "重量",
	},
	"en": {
		"no_pin": "This Phalera is not on the board",
		"bad_origin": "The Phalera's current spot is not valid; nothing to compare",
		"bad_points": "Invalid Honor points",
		"fixed": "This Phalera is fixed in place",
		"out": "Off the board",
		"missing": "That cell is missing",
		"same": "That is where it is now",
		"taken": "That cell is taken",
		"bag_refuses": "That bag does not take the Phalera",
		"cant": "It does not fit there",
		"position_only": "Bronze shows cells only; weapons there gain nothing yet",
		"full": "Full",
		"not_weapon": "Not a weapon",
		"benched": "Benched",
		"inert": "Dormant",
		"stat_damage": "Damage",
		"stat_haste": "Haste",
		"stat_stamina_cost": "Stamina cost",
		"weight": "Weight",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, TEXT["zh"].get(key, key)))


#region stages
## The stage [param points] reach: 0 = bronze, then each stage whose cumulative threshold is reached
static func stage_for(growth: GrowthProfile, points: int) -> int:
	if growth == null:
		return 0
	var s := 0
	while s < growth.stages.size() and points >= growth.stages[s].after:
		s += 1
	return s


static func stage_name(growth: GrowthProfile, s: int, lang: String = "zh") -> String:
	if growth == null:
		return ""
	if s <= 0:
		return Names.pick(growth.stage0_names, growth.stage0_name, lang)
	return growth.stages[mini(s, growth.stages.size()) - 1].name_in(lang)


## The circle at stage [param s]: the definition's for bronze, else the stage's laid over it
static func profile_at(def: ItemDef, s: int) -> AdjacencyProfile:
	if def == null:
		return null
	if def.growth == null or s <= 0:
		return def.adjacency
	return def.growth.stages[mini(s, def.growth.stages.size()) - 1].adjacency_over(def.adjacency)


## {points, stage, name, next_after (-1 = full), next_name, left, position_only, cells (relative), mods}
static func stage_row(def: ItemDef, points: int, lang: String = "zh") -> Dictionary:
	var g := def.growth if def != null else null
	var s := stage_for(g, points)
	var full := g == null or s >= g.stages.size()
	var prof := profile_at(def, s)
	var nxt := -1 if full else g.stages[s].after
	return {"points": points, "stage": s, "name": stage_name(g, s, lang), "next_after": nxt,
		"next_name": "" if full else stage_name(g, s + 1, lang), "left": 0 if full else nxt - points,
		"position_only": prof == null or not prof.has_grant(),
		"cells": (prof.grant_cells.duplicate() if prof != null else []), "mods": mod_rows(prof, 1.0)}


## Winning one fight of [param type] from [param points]: only the next fight is previewed, nothing is written.
## {before, gain, after, stage_before, stage_after, up}
static func after_win(def: ItemDef, points: int, type: StringName) -> Dictionary:
	var g := def.growth if def != null else null
	var gain := g.honor_for(type) if g != null and g.runs_on_honor() else 0
	var s0 := stage_for(g, points)
	var s1 := stage_for(g, points + gain)
	return {"before": points, "gain": gain, "after": points + gain, "stage_before": s0, "stage_after": s1,
		"up": s1 > s0}


## The circle's gains as plain rows, scaled by the bag's give multiplier like the compiler does
static func mod_rows(prof: AdjacencyProfile, give: float) -> Array:
	var out: Array = []
	if prof == null:
		return out
	for raw in prof.grant_mods:
		var m := BattleCompiler.scaled_mod(raw as StatModifier, give)
		if m != null:
			out.append({"stat": String(m.stat), "mode": "mult" if m.mode == StatModifier.Mode.MULT else "add",
				"amount": m.amount})
	return out
#endregion


#region the copy
static func pin_of(board: GridInventory, pin_uid: int) -> ItemInstance:
	if board == null:
		return null
	var inst := board.get_item(pin_uid)
	if inst == null or inst.def == null or inst.def.growth == null or not inst.def.growth.runs_on_honor():
		return null
	return inst


## Whether the phalera stands where its own record says, and would fit there again
static func origin_ok(board: GridInventory, pin_uid: int) -> bool:
	var pin := pin_of(board, pin_uid)
	if pin == null:
		return false
	for c in pin.def.cells_rotated(pin.rotation):
		if board.cell_uid(pin.origin + c) != pin_uid:
			return false
	var copy := board.layout_copy()
	var p := copy.remove(pin_uid)
	return p != null and copy.can_place_item(p, pin.origin, pin.rotation)


## Why the phalera cannot go to [param at] ("" = it can; the phalera's own cell is not refused here)
static func refusal(board: GridInventory, pin_uid: int, at: Vector2i) -> String:
	var pin := pin_of(board, pin_uid)
	if pin == null:
		return WHY_NO_PIN
	if not origin_ok(board, pin_uid):
		return WHY_BAD_ORIGIN
	if at == HERE or at == pin.origin:
		return ""
	if pin.is_anchored():
		return WHY_FIXED
	if not board.in_bounds(at):
		return WHY_OUT
	if board.is_blocked(at):
		return WHY_MISSING
	var copy := board.layout_copy()
	var p := copy.remove(pin_uid)
	if p == null:
		return WHY_CANT
	for c in p.def.cells_rotated(pin.rotation):
		var o := copy.cell_uid(at + c)
		if o != GridInventory.EMPTY_UID:
			return WHY_TAKEN
	if copy.can_place_item(p, at, pin.rotation):
		return ""
	for c in p.def.cells_rotated(pin.rotation):
		if copy.bag_at(at + c) != GridInventory.EMPTY_UID:
			return WHY_BAG
	return WHY_CANT


## The board copy with the phalera on [param at] (HERE = where it is) and its stage set from [param points]
## (a stage left in the instance's record is overridden). null when refused.
static func trial_board(board: GridInventory, pin_uid: int, points: int, at: Vector2i = HERE) -> GridInventory:
	if points < 0 or refusal(board, pin_uid, at) != "":
		return null
	var copy := board.layout_copy()
	var p := copy.get_item(pin_uid)
	if at != HERE and at != p.origin:
		var rot := p.rotation
		copy.remove(pin_uid)
		if not copy.place(p, at, rot):
			return null
	var s := stage_for(p.def.growth, points)
	p.state[GrowthProfile.HONOR_KEY] = points
	if s > 0:
		p.state[GrowthProfile.STAGE_KEY] = s
	else:
		p.state.erase(GrowthProfile.STAGE_KEY)
	return copy
#endregion


#region views
## Free bag cells: on a bag, not missing, nothing on them (the phalera on a bag takes one)
static func free_cells(board: GridInventory) -> Array:
	var out: Array = []
	for y in board.size.y:
		for x in board.size.x:
			var c := Vector2i(x, y)
			if not board.is_blocked(c) and board.bag_at(c) != GridInventory.EMPTY_UID \
					and board.cell_uid(c) == GridInventory.EMPTY_UID:
				out.append(c)
	return out


static func _refused(why: String, points: int, at: Vector2i) -> Dictionary:
	return {"ok": false, "why": why, "at": at, "points": points, "stage": 0, "name": "", "next_after": -1,
		"next_name": "", "left": 0, "position_only": true, "give": 1.0, "mods": [], "cells": [], "clipped": [],
		"lit": [], "skipped": [], "free": 0, "free_cells": []}


## The phalera with [param points] on [param at] (HERE = where it stands)
static func view(board: GridInventory, pin_uid: int, points: int, at: Vector2i = HERE, lang: String = "zh") -> Dictionary:
	if points < 0:
		return _refused(WHY_BAD_POINTS, points, at)
	var why := refusal(board, pin_uid, at)
	if why != "":
		return _refused(why, points, at)
	var copy := trial_board(board, pin_uid, points, at)
	var p := copy.get_item(pin_uid)
	var row := stage_row(p.def, points, lang)
	var prof := profile_at(p.def, int(row["stage"]))
	var out := row.duplicate()
	out["ok"] = true
	out["why"] = ""
	out["at"] = p.origin
	var give := BattleCompiler.give_mult_of(copy, pin_uid)
	out["give"] = give
	out["mods"] = mod_rows(prof, give)
	var cells: Array = []
	var clipped: Array = []
	var marks: Array[Vector2i] = []
	if prof != null:
		marks = prof.grant_cells
	for c in p.absolute_cells(marks):
		if copy.is_blocked(c):
			clipped.append(c)
		else:
			cells.append(c)
	cells.sort()
	clipped.sort()
	out["cells"] = cells
	out["clipped"] = clipped
	var lit_ids: Array[int] = []
	if prof != null:
		lit_ids = BattleCompiler._lit_neighbors(copy, p, prof.grant_cells, prof.grant_filter, prof.grant_filter_all, &"?")
	var hits := {}
	for c in cells:
		var o := copy.cell_uid(c)
		if o != GridInventory.EMPTY_UID and o != pin_uid:
			hits[o] = int(hits.get(o, 0)) + 1
	var lit: Array = []
	for uid in lit_ids:
		lit.append({"uid": uid, "id": String(copy.get_item(uid).def.id), "hits": int(hits.get(uid, 0))})
	var skipped: Array = []
	var others: Array = hits.keys()
	others.sort()
	for uid in others:
		if lit_ids.has(uid):
			continue
		var inst := copy.get_item(uid)
		var w := SKIP_NOT_WEAPON
		if inst.is_benched():
			w = SKIP_BENCHED
		elif prof != null and AdjacencyProfile.accepts(prof.grant_filter, inst.def):
			w = SKIP_INERT
		skipped.append({"uid": uid, "id": String(inst.def.id), "why": w})
	out["lit"] = lit
	out["skipped"] = skipped
	var spare := free_cells(copy)
	out["free"] = spare.size()
	out["free_cells"] = spare
	return out


static func lit_uids(v: Dictionary) -> Array:
	var out: Array = []
	for e in v.get("lit", []):
		out.append(int(e["uid"]))
	return out


## The phalera where it is with [param cur_points], against it on [param at] with [param trial_points].
## A refused trial keeps "after" = "before" and names the reason; the same spot with the same points is "same".
static func compare(board: GridInventory, pin_uid: int, cur_points: int, trial_points: int, at: Vector2i = HERE,
		lang: String = "zh") -> Dictionary:
	var before := view(board, pin_uid, cur_points, HERE, lang)
	if not bool(before["ok"]):
		return _diff(before, before, false, String(before["why"]))
	var pin := pin_of(board, pin_uid)
	var spot := pin.origin if at == HERE else at
	if spot == pin.origin and trial_points == cur_points:
		return _diff(before, before, false, WHY_SAME)
	var after := view(board, pin_uid, trial_points, spot, lang)
	if not bool(after["ok"]):
		return _diff(before, before, false, String(after["why"]))
	return _diff(before, after, true, "")


## Moving the phalera to [param at] with the same points
static func preview(board: GridInventory, pin_uid: int, points: int, at: Vector2i, lang: String = "zh") -> Dictionary:
	return compare(board, pin_uid, points, points, at, lang)


## The next fight after winning one of [param type]: the phalera stays put, only the stage may change
static func win_preview(board: GridInventory, pin_uid: int, points: int, type: StringName, lang: String = "zh") -> Dictionary:
	var pin := pin_of(board, pin_uid)
	if pin == null:
		return compare(board, pin_uid, points, points, HERE, lang)
	var w := after_win(pin.def, points, type)
	var out := compare(board, pin_uid, points, int(w["after"]), HERE, lang)
	out["win"] = w
	return out


static func _diff(before: Dictionary, after: Dictionary, ok: bool, why: String) -> Dictionary:
	var a := lit_uids(before)
	var b := lit_uids(after)
	var gained: Array = []
	var kept: Array = []
	var lost: Array = []
	for e in after["lit"]:
		(kept if a.has(int(e["uid"])) else gained).append({"uid": int(e["uid"]), "id": e["id"]})
	for e in before["lit"]:
		if not b.has(int(e["uid"])):
			lost.append({"uid": int(e["uid"]), "id": e["id"]})
	return {"ok": ok, "why": why, "before": before, "after": after, "gained": gained, "kept": kept, "lost": lost,
		"free_delta": int(after["free"]) - int(before["free"]), "stage_delta": int(after["stage"]) - int(before["stage"])}
#endregion


#region drill
## Marcus's drill, apart from the circle: every item on the board that the character's tag passives reach, with the
## modifiers and the weight percent they get wherever they stand. [{uid, id, mods, weight_pct}], by uid
static func drill_rows(board: GridInventory, character: CharacterDef) -> Array:
	var out: Array = []
	if board == null or character == null:
		return out
	var mods_by: Array = []     # [[tags, mods]]
	var weight_by: Array = []     # [[tags, percent]]
	for sk in character.skills:
		if sk == null:
			continue
		for eff in sk.passive:
			if eff is TagMods:
				mods_by.append([(eff as TagMods).tags, (eff as TagMods).mods])
			elif eff is TagWeightMult:
				weight_by.append([(eff as TagWeightMult).tags, (eff as TagWeightMult).percent])
	var uids: Array = []
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst != null and inst.def != null and not board.acts_as_bag(inst.def):
			uids.append(inst.uid)
	uids.sort()
	for uid in uids:
		var inst := board.get_item(uid)
		var mods: Array = []
		var pct := 0
		for pair in mods_by:
			if _tags_hit(inst.def, pair[0]):
				for m in pair[1]:
					var sm := m as StatModifier
					mods.append({"stat": String(sm.stat), "mode": "mult" if sm.mode == StatModifier.Mode.MULT else "add",
						"amount": sm.amount})
		for pair in weight_by:
			if _tags_hit(inst.def, pair[0]):
				pct += int(pair[1])
		if not mods.is_empty() or pct != 0:
			out.append({"uid": uid, "id": String(inst.def.id), "mods": mods, "weight_pct": pct})
	return out


static func _tags_hit(def: ItemDef, tags: Array) -> bool:
	if tags.is_empty():
		return true
	for t in tags:
		if def.has_tag(StringName(t)):
			return true
	return false
#endregion


#region text
## "伤害 +5%" / "Damage +5%"
static func mod_text(m: Dictionary, lang: String = "zh") -> String:
	var a := float(m["amount"])
	var n := ("%+d" % int(a)) if is_equal_approx(a, roundf(a)) else ("%+.1f" % a)
	return "%s %s%s" % [text("stat_" + String(m["stat"]), lang), n, "%" if String(m["mode"]) == "mult" else ""]


static func mods_text(mods: Array, lang: String = "zh") -> String:
	var bits: Array[String] = []
	for m in mods:
		bits.append(mod_text(m, lang))
	return ("，" if lang == "zh" else ", ").join(bits)
#endregion

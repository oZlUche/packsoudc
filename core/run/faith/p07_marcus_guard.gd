## P07-L2-19 Marcus' own passive Guard ("协防"), as a pure calculation for L1-20 (default off; nothing here is wired
## into a battle).
##
## The rule (design docs/plans/2026-12-16-marcus.md, the Guard section): only Marcus himself, from the start of a
## run. Every valid shield that takes part and has a positive block of its own forms one group, deduplicated by
## instance. The highest shield counts in full (the main shield), every other one with 40% of its own block. The
## group then competes with the other independent sources (innate, temporary, faith layers: never secondary shields)
## and the highest wins. Every other character and every enemy keep the old rule: the highest single layer.
##
## Values are fixed point ([StatMath], ONE = 10000) and stay fixed point: the secondaries are added up first and
## multiplied once, nothing is rounded here; the old resolution rounds at the end. Only the block before the
## character's modifiers (reinforce / weak spot axes) is computed: no hit points, armour or aegis are taken off or
## compared here.
##
## Ties keep the existing stable order of block layers (higher value first; equal values by the given order, else by
## the lower uid). Between the group and an independent source of the same value the independent one wins, as it
## did before (its uid is 0 or below and sorts first).
class_name P07MarcusGuard
extends RefCounted

const ONE := 10_000
## Each secondary shield counts with this percent of its own block
const SECOND_PCT := 40
const MARCUS := &"marcus"

## Why a reported shield is left out of the group
const DROP_BAD := "bad_uid"
const DROP_INACTIVE := "inactive"
const DROP_ABSENT := "absent"
const DROP_NOT_POSITIVE := "not_positive"
const DROP_DUP := "dup"
const DROPS := [DROP_BAD, DROP_INACTIVE, DROP_ABSENT, DROP_NOT_POSITIVE, DROP_DUP]

## Who gives the block in the end
const WIN_NONE := "none"
const WIN_GROUP := "group"
const WIN_OTHER := "other"

## Kinds of an independent source
const SRC_INNATE := "innate"
const SRC_TEMP := "temp"
const SRC_FAITH := "faith"
const SRC_ITEM := "item_layer"

const TEXT := {
	"zh": {
		"bad_uid": "不是一件物品", "inactive": "已失效", "absent": "没有参战", "not_positive": "没有正格挡",
		"dup": "同一件重复上报", "none": "没有格挡", "group": "盾组", "other": "其他来源",
		"innate": "天生格挡", "temp": "临时格挡", "faith": "信仰格挡", "item_layer": "非盾物品的格挡",
		"other_wins": "当前由其他来源提供格挡", "main": "主盾", "second": "副盾",
		"guard": "协防", "old_rule": "原规则：只取最高一层",
	},
	"en": {
		"bad_uid": "Not an item", "inactive": "No longer working", "absent": "Not in this fight",
		"not_positive": "No positive block", "dup": "The same piece reported twice", "none": "No block",
		"group": "Shield group", "other": "Another source", "innate": "Innate block", "temp": "Temporary block",
		"faith": "Faith block", "item_layer": "Block on a non-shield item",
		"other_wins": "Block currently comes from another source", "main": "Main shield", "second": "Second shield",
		"guard": "Guard", "old_rule": "Usual rule: only the highest layer",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))


## Guard is on for Marcus himself only
static func on_for(character_id: StringName) -> bool:
	return character_id == MARCUS


## MARCUS-02 [Discipline]: with a shield touching the medal every secondary counts with this percent instead
const DISCIPLINE_PCT := 80
## ... and the group is at least this percent of the strongest such shield's own block
const DISCIPLINE_FLOOR_PCT := 120


## 40% (or [param pct]) of a fixed-point block, kept in fixed point (rounded half away from zero like [StatMath])
static func part_of(value: int, pct: int = SECOND_PCT) -> int:
	var p := value * pct
	@warning_ignore("integer_division")
	return (p + 50) / 100 if p >= 0 else -((-p + 50) / 100)


## The calculation. [param input]:
##   on: bool — Marcus' own Guard
##   shields: [{uid: int (> 0), value: int (fixed), id?: StringName, order?: int (the existing stable order),
##              active?: bool = true, present?: bool = true}]
##   others: [{uid: int (0 innate, < 0 temporary / faith, > 0 a non-shield item layer), value: int (fixed),
##             id?: StringName, kind?: String, order?: int}]
##   discipline?: {uid: true} — MARCUS-02: shields touching the medal. When one of them is kept, secondaries count with
##             [const DISCIPLINE_PCT] and the group is at least [const DISCIPLINE_FLOOR_PCT] of the strongest of them
## Returns {on, main, main_id, main_value, seconds: [{uid, id, value, part}], second_sum, second_part, group,
##   other_value, other_uid, other_id, other_kind, win, win_from, win_uid, win_id, kept: [uids in order],
##   dropped: [{uid, id, why}]}. Every value is fixed point; win_uid is -999 with no block at all.
static func compute(input: Dictionary) -> Dictionary:
	var on := bool(input.get("on", false))
	var kept: Array = []
	var dropped: Array = []
	var seen := {}
	var raw: Array = input.get("shields", [])
	for i in raw.size():
		var s: Dictionary = raw[i]
		var uid := int(s.get("uid", 0))
		var row := {"uid": uid, "id": StringName(s.get("id", &"")), "value": int(s.get("value", 0)),
			"order": int(s.get("order", i))}
		var why := ""
		if uid <= 0:
			why = DROP_BAD
		elif seen.has(uid):
			why = DROP_DUP
		elif not bool(s.get("active", true)):
			why = DROP_INACTIVE
		elif not bool(s.get("present", true)):
			why = DROP_ABSENT
		elif int(row["value"]) <= 0:
			why = DROP_NOT_POSITIVE
		if uid > 0:
			seen[uid] = true
		if why != "":
			dropped.append({"uid": uid, "id": row["id"], "why": why})
			continue
		kept.append(row)
	kept.sort_custom(_before)
	var out := {"on": on, "main": -1, "main_id": &"", "main_value": 0, "seconds": [], "second_sum": 0, "second_part": 0,
		"group": 0, "other_value": 0, "other_uid": -999, "other_id": &"", "other_kind": "", "win": 0,
		"win_from": WIN_NONE, "win_uid": -999, "win_id": &"", "kept": kept.map(func(r): return int(r["uid"])),
		"dropped": dropped}
	var heads: Dictionary = input.get("discipline", {})
	var pct := SECOND_PCT
	var floor_v := 0
	var floor_uid := -1
	if on and not heads.is_empty():
		for r in kept:
			if heads.has(int(r["uid"])):
				pct = DISCIPLINE_PCT
				var f := part_of(int(r["value"]), DISCIPLINE_FLOOR_PCT)
				if f > floor_v:
					floor_v = f
					floor_uid = int(r["uid"])
	out["pct"] = pct
	out["floor"] = floor_v
	out["floor_uid"] = floor_uid
	if not kept.is_empty():
		var top: Dictionary = kept[0]
		out["main"] = int(top["uid"])
		out["main_id"] = top["id"]
		out["main_value"] = int(top["value"])
		var sum := 0
		for i in range(1, kept.size()):
			var r: Dictionary = kept[i]
			sum += int(r["value"])
			(out["seconds"] as Array).append({"uid": int(r["uid"]), "id": r["id"], "value": int(r["value"]),
				"part": part_of(int(r["value"]), pct) if on else 0})
		out["second_sum"] = sum
		out["second_part"] = part_of(sum, pct) if on else 0     # added up first, multiplied once
		out["group"] = int(top["value"]) + int(out["second_part"])
		if floor_v > int(out["group"]):     # MARCUS-02: the floor and the group are compared, never added
			out["group"] = floor_v
			out["floored"] = true
	var others: Array = []
	var raw_o: Array = input.get("others", [])
	for i in raw_o.size():
		var o: Dictionary = raw_o[i]
		if int(o.get("value", 0)) <= 0:
			continue
		others.append({"uid": int(o.get("uid", 0)), "id": StringName(o.get("id", &"")), "value": int(o.get("value", 0)),
			"kind": String(o.get("kind", _kind_of(int(o.get("uid", 0))))), "order": int(o.get("order", i))})
	others.sort_custom(_before)
	if not others.is_empty():
		var best: Dictionary = others[0]
		out["other_value"] = int(best["value"])
		out["other_uid"] = int(best["uid"])
		out["other_id"] = best["id"]
		out["other_kind"] = String(best["kind"])
	var g := int(out["group"])
	var ov := int(out["other_value"])
	if g <= 0 and ov <= 0:
		return out
	if ov >= g:
		out["win"] = ov
		out["win_from"] = WIN_OTHER
		out["win_uid"] = int(out["other_uid"])
		out["win_id"] = out["other_id"]
	else:
		out["win"] = g
		out["win_from"] = WIN_GROUP
		out["win_uid"] = int(out["main"])
		out["win_id"] = out["main_id"]
		if bool(out.get("floored", false)) and floor_uid > 0:
			out["win_uid"] = floor_uid
			for r in kept:
				if int(r["uid"]) == floor_uid:
					out["win_id"] = r["id"]
	return out


static func _kind_of(uid: int) -> String:
	if uid == 0:
		return SRC_INNATE
	return SRC_TEMP if uid < 0 else SRC_ITEM


## The existing stable order: higher value first, then the given order, then the lower uid
static func _before(a: Dictionary, b: Dictionary) -> bool:
	if int(a["value"]) != int(b["value"]):
		return int(a["value"]) > int(b["value"])
	if int(a["order"]) != int(b["order"]):
		return int(a["order"]) < int(b["order"])
	return int(a["uid"]) < int(b["uid"])


## The input from a unit's block layers as [CombatantRuntime] keeps them ([{uid, id, value}], already in the stable
## order). An item layer joins the shields only when [param is_shield] names its uid true (the caller judges it by the
## item definition and the source that gives the block); a missing or unknown uid is never taken for a shield from a
## positive uid: it stays an independent source with its own uid, like a non-shield item that got block from a bag
## (Codex A1 ruling 2). Innate (0) and effect layers (< 0) are independent sources. [param inactive] / [param absent]
## list uids that no longer work / are not in this fight (neither gives block).
static func input_from_layers(layers: Array, on: bool, is_shield: Dictionary = {}, inactive: Dictionary = {},
		absent: Dictionary = {}, discipline: Dictionary = {}) -> Dictionary:
	var shields: Array = []
	var others: Array = []
	for i in layers.size():
		var l: Dictionary = layers[i]
		var uid := int(l.get("uid", 0))
		if uid > 0 and bool(is_shield.get(uid, false)):
			shields.append({"uid": uid, "id": StringName(l.get("id", &"")), "value": int(l.get("value", 0)), "order": i,
				"active": not inactive.has(uid), "present": not absent.has(uid)})
		elif not inactive.has(uid) and not absent.has(uid):
			others.append({"uid": uid, "id": StringName(l.get("id", &"")), "value": int(l.get("value", 0)), "order": i})
	return {"on": on, "shields": shields, "others": others, "discipline": discipline}


## Whole points for a line of text (fixed → "7" / "7.2" / "3.2"), no rounding of the value itself
static func shown(value: int) -> String:
	if value % ONE == 0:
		@warning_ignore("integer_division")
		return str(value / ONE)
	var s := "%.4f" % (float(value) / ONE)
	while s.ends_with("0"):
		s = s.left(s.length() - 1)
	return s

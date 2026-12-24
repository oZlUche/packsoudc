## P07-T09 trial "leave one shield place free and still hold" (Marcus' Guard, a practice: nothing here is saved, no
## real run, battle, faith or reward is touched).
##
## Three constructed equipment places hold candidate shield instances. The places only say how many shields can be
## carried; they are not a board and say nothing about real shapes. The block values come from the real item
## definitions (quality 0) and the result from L2-19's [P07MarcusGuard] (read only): the shields of the chosen places
## become block layers in the unit's stable order (higher value first, then the lower uid), the caller names which
## uids are shields ([method is_shield_of], by the item definition), and [method P07MarcusGuard.input_from_layers]
## keeps every unknown layer an independent source of its own (A1 ruling 2: no shield identity, no group).
##
## Goal of the first sample: leave at least one place empty while the shield group still gives the block and gives at
## least 11. Judged only from the guard result and the places themselves: never from names, how many are held, or the
## total of the block values. A shield that no longer works still takes its place (it is not "left out").
class_name P07TrialGuard
extends RefCounted

const G := preload("res://core/run/faith/p07_marcus_guard.gd")

const ONE := 10_000
const PLACES := 3
## The block the group has to give
const NEED := 11 * ONE
## Constructed instance uids (never drawn from [member ItemInstance._next_uid]): UID0 + n, n = the original order
const UID0 := (1 << 29) + 9000
const KITE := &"kite_shield"
const ROUND := &"round_shield"
const MARCUS := "marcus"
## The other character for the comparison (any other keeps the usual rule; Marcus' own Guard is not lent)
const OTHER_CH := "andreus"
## The independent layer of the contrast samples (temporary, arrives before the shields: uid -1)
const OTHER_ID := &"p07_trial_guard_other"

## The non-shield layer of the edge sample (constructed): a chain mail inside a studded satchel, whose bag gives armour
## and shields block; the mail is no shield, so its block stays an independent source with its own uid
const PIECE := &"chain_mail"
const PIECE_BAG := &"studded_satchel"
const PIECE_UID := UID0 + 10
## The range of the contrast sample's independent source, whole points
const OTHER_MIN := 0
const OTHER_MAX := 12

## Samples: three = the puzzle; tied = the same shields with an independent block 11 that came first (a contrast:
## leaving a place makes the group 11, the old source keeps the tie); edge = the same shields with a non-shield layer
const S_THREE := "three"
const S_TIED := "tied"
const S_EDGE := "edge"
const SAMPLES := {
	S_THREE: {"shields": [KITE, ROUND, ROUND], "other": 0, "piece": false},
	S_TIED: {"shields": [KITE, ROUND, ROUND], "other": 11, "piece": false},
	S_EDGE: {"shields": [KITE, ROUND, ROUND], "other": 0, "piece": true},
}
const ORDER := [S_THREE, S_TIED, S_EDGE]

## Hint levels
const HINT_MAX := 2

## Why an action is refused (nothing changes)
const W_BAD_PLACE := "bad_place"
const W_EMPTY := "empty_place"
const W_UNKNOWN := "unknown_shield"
const W_WORN := "already_on"
const W_NO_ROOM := "no_room"
const W_TAKEN := "place_taken"
const W_SAME := "same_place"
const W_BAD_CH := "bad_character"
const W_BAD_VALUE := "bad_value"
const W_NOT_ON := "not_on"

## Gaps to the goal, in this order
const G_NO_ROOM := "no_room"
const G_NO_GUARD := "no_guard"
const G_NO_SHIELD := "no_shield"
const G_OTHER := "other_wins"
const G_LOW := "low"
const GAPS := [G_NO_ROOM, G_NO_GUARD, G_NO_SHIELD, G_OTHER, G_LOW]

## Role of a place in a result
const R_MAIN := "main"
const R_SECOND := "second"
const R_DROPPED := "dropped"
const R_EMPTY := "empty"

static var _defs := {}


#region facts
static func def_of(id: StringName) -> ItemDef:
	if not _defs.has(id):
		_defs[id] = load("res://data/items/%s.tres" % id) as ItemDef
	return _defs[id]


## The real block of a definition at quality 0, fixed point (0 when it has none)
static func block_of(id: StringName) -> int:
	var d := def_of(id)
	if d == null or d.combat == null or not d.combat.base_stats.has(String(BattleStats.BLOCK)):
		return 0
	return StatMath.from_float(float(d.combat.base_stats[String(BattleStats.BLOCK)]))


## The candidate shields of a sample: [{uid, id, n, value}] in the original order (n from 1)
static func shields_of(sample: String) -> Array:
	var out: Array = []
	var ids: Array = SAMPLES.get(sample, SAMPLES[S_THREE])["shields"]
	for i in ids.size():
		out.append({"uid": UID0 + i + 1, "id": StringName(ids[i]), "n": i + 1, "value": block_of(StringName(ids[i]))})
	return out


static func shield_row(sample: String, uid: int) -> Dictionary:
	for r in shields_of(sample):
		if int(r["uid"]) == uid:
			return r
	return {}


## "Kite Shield 1": the name of the definition and the original order (two shields of one kind stay apart)
static func shield_name(sample: String, uid: int, lang: String = "zh") -> String:
	var r := shield_row(sample, uid)
	if r.is_empty():
		return "#%d" % uid
	var d := def_of(StringName(r["id"]))
	return "%s %d" % [Names.of(d, lang) if d != null else String(r["id"]), int(r["n"])]


## Shield identity by the item definition, passed explicitly; an unknown uid is never a shield
static func is_shield_of(sample: String) -> Dictionary:
	var out := {}
	for r in shields_of(sample):
		var d := def_of(StringName(r["id"]))
		out[int(r["uid"])] = d != null and d.has_tag(&"shield")
	var p := piece_of(sample)
	if not p.is_empty():
		var pd := def_of(PIECE)
		out[PIECE_UID] = pd != null and pd.has_tag(&"shield")
	return out


## The block the studded satchel gives the chain mail inside it (its own bag rule: flat block for armour and shields)
static func piece_block() -> int:
	var bag := def_of(PIECE_BAG)
	var mail := def_of(PIECE)
	if bag == null or mail == null or not bag.bag_targets(mail):
		return 0
	var sum := 0.0
	for m in bag.bag_mods:
		var mod := m as StatModifier
		if mod.stat == BattleStats.BLOCK and mod.mode == StatModifier.Mode.ADD:
			sum += mod.amount
	return StatMath.from_float(sum)


## The edge sample's non-shield layer: {uid, id, bag, value} ({} for the other samples)
static func piece_of(sample: String) -> Dictionary:
	if not bool(SAMPLES.get(sample, {}).get("piece", false)):
		return {}
	return {"uid": PIECE_UID, "id": PIECE, "bag": PIECE_BAG, "value": piece_block()}
#endregion


#region state
## A fresh choice: every shield on, in its own place, the sample's independent source, Marcus
static func fresh(sample: String) -> Dictionary:
	var s := sample if SAMPLES.has(sample) else S_THREE
	var places: Array = []
	for r in shields_of(s):
		places.append(int(r["uid"]))
	while places.size() < PLACES:
		places.append(0)
	return {"v": 1, "sample": s, "ch": MARCUS, "places": places, "other": int(SAMPLES[s]["other"]) * ONE, "off": []}


## Two choices are the same (sample, character, places, independent source, shields that stopped working)
static func same(a: Dictionary, b: Dictionary) -> bool:
	return String(a["sample"]) == String(b["sample"]) and String(a["ch"]) == String(b["ch"]) and a["places"] == b["places"] \
		and int(a["other"]) == int(b["other"]) and _sorted(a["off"]) == _sorted(b["off"])


static func _sorted(xs: Array) -> Array:
	var out := xs.duplicate()
	out.sort()
	return out


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func place_of(s: Dictionary, uid: int) -> int:
	return (s["places"] as Array).find(uid)


## Shields not in any place
static func spares(s: Dictionary) -> Array:
	var out: Array = []
	for r in shields_of(String(s["sample"])):
		if place_of(s, int(r["uid"])) < 0:
			out.append(int(r["uid"]))
	return out


static func empty_places(s: Dictionary) -> Array:
	var out: Array = []
	for i in (s["places"] as Array).size():
		if int(s["places"][i]) == 0:
			out.append(i)
	return out


static func _done(s: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s}


static func _refuse(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s}


## Take the shield off place [param at] (it goes back to the spares)
static func take(s: Dictionary, at: int) -> Dictionary:
	if at < 0 or at >= (s["places"] as Array).size():
		return _refuse(s, W_BAD_PLACE)
	if int(s["places"][at]) == 0:
		return _refuse(s, W_EMPTY)
	var n := copy(s)
	var uid := int(n["places"][at])
	n["places"][at] = 0
	if place_of(n, uid) < 0:
		(n["off"] as Array).erase(uid)
	return _done(n)


## Put a spare shield on place [param at] (-1: the first empty place)
static func put(s: Dictionary, uid: int, at: int = -1) -> Dictionary:
	if shield_row(String(s["sample"]), uid).is_empty():
		return _refuse(s, W_UNKNOWN)
	if place_of(s, uid) >= 0:
		return _refuse(s, W_WORN)
	var free := empty_places(s)
	if at < 0:
		if free.is_empty():
			return _refuse(s, W_NO_ROOM)
		at = int(free[0])
	if at >= (s["places"] as Array).size():
		return _refuse(s, W_BAD_PLACE)
	if int(s["places"][at]) != 0:
		return _refuse(s, W_TAKEN)
	var n := copy(s)
	n["places"][at] = uid
	return _done(n)


## Swap what two places hold (either may be empty); the shields keep their own identity and original order
static func swap(s: Dictionary, a: int, b: int) -> Dictionary:
	var size := (s["places"] as Array).size()
	if a < 0 or b < 0 or a >= size or b >= size:
		return _refuse(s, W_BAD_PLACE)
	if a == b:
		return _refuse(s, W_SAME)
	var n := copy(s)
	var keep: int = n["places"][a]
	n["places"][a] = n["places"][b]
	n["places"][b] = keep
	return _done(n)


## The same choice for another character (only Marcus has Guard)
static func set_ch(s: Dictionary, ch: String) -> Dictionary:
	if ch != MARCUS and ch != OTHER_CH:
		return _refuse(s, W_BAD_CH)
	var n := copy(s)
	n["ch"] = ch
	return _done(n)


## The independent source, whole points (0: none)
static func set_other(s: Dictionary, points: int) -> Dictionary:
	if points < OTHER_MIN or points > OTHER_MAX:
		return _refuse(s, W_BAD_VALUE)
	var n := copy(s)
	n["other"] = points * ONE
	return _done(n)


## A shield on a place stops / starts working again (it keeps its place either way)
static func set_off(s: Dictionary, uid: int, on: bool) -> Dictionary:
	if place_of(s, uid) < 0:
		return _refuse(s, W_NOT_ON)
	var n := copy(s)
	var off: Array = n["off"]
	if on and not off.has(uid):
		off.append(uid)
	elif not on:
		off.erase(uid)
	return _done(n)
#endregion


#region result
## The unit's block layers for the places (every place as reported, a repeated uid stays repeated), plus the
## independent source; in the unit's stable order: higher value first, then the lower uid
static func layers(s: Dictionary) -> Array:
	var out: Array = []
	var sample := String(s["sample"])
	for uid in s["places"]:
		if int(uid) == 0:
			continue
		var r := shield_row(sample, int(uid))
		out.append({"uid": int(uid), "id": r.get("id", &""), "value": int(r.get("value", 0))})
	if int(s["other"]) > 0:
		out.append({"uid": -1, "id": OTHER_ID, "value": int(s["other"])})
	var p := piece_of(sample)
	if not p.is_empty() and int(p["value"]) > 0:
		out.append({"uid": PIECE_UID, "id": PIECE, "value": int(p["value"])})
	out.sort_custom(_stable)
	return out


static func _stable(a: Dictionary, b: Dictionary) -> bool:
	return int(a["value"]) > int(b["value"]) or (int(a["value"]) == int(b["value"]) and int(a["uid"]) < int(b["uid"]))


static func _guard(s: Dictionary, on: bool, is_shield: Dictionary) -> Dictionary:
	var off := {}
	for uid in s["off"]:
		off[int(uid)] = true
	var input := G.input_from_layers(layers(s), on, is_shield, off)
	for o in input["others"]:
		if StringName(o.get("id", &"")) == OTHER_ID:
			o["kind"] = G.SRC_TEMP
	return G.compute(input)


## The result of a choice:
##   guard: [method P07MarcusGuard.compute] for the chosen character; marcus / plain: the same places with and
##   without Guard; places: [{at, uid, id, n, value, role, part, why}] (part = what it adds to the group; why = the
##   drop reason); empty: places left free (a shield that stopped working still takes its place); gaps; met
static func look(s: Dictionary, is_shield: Dictionary = {}) -> Dictionary:
	var sample := String(s["sample"])
	var shield := is_shield if not is_shield.is_empty() else is_shield_of(sample)
	var marcus := _guard(s, true, shield)
	var plain := _guard(s, false, shield)
	var guard := marcus if String(s["ch"]) == MARCUS else plain
	var parts := {}
	for r in guard["seconds"]:
		parts[int(r["uid"])] = int(r["part"])
	var why_of := {}
	for d in guard["dropped"]:
		if not why_of.has(int(d["uid"])):
			why_of[int(d["uid"])] = String(d["why"])
	var rows: Array = []
	var seen := {}
	for i in (s["places"] as Array).size():
		var uid := int(s["places"][i])
		var r := shield_row(sample, uid) if uid != 0 else {}
		var row := {"at": i, "uid": uid, "id": r.get("id", &""), "n": int(r.get("n", 0)), "value": int(r.get("value", 0)),
			"role": R_EMPTY, "part": 0, "why": ""}
		if uid != 0:
			if seen.has(uid):
				row["role"] = R_DROPPED
				row["why"] = G.DROP_DUP
			elif uid == int(guard["main"]):
				row["role"] = R_MAIN
				row["part"] = int(guard["main_value"])
			elif parts.has(uid):
				row["role"] = R_SECOND
				row["part"] = int(parts[uid])
			else:
				row["role"] = R_DROPPED
				row["why"] = String(why_of.get(uid, "not_shield" if not bool(shield.get(uid, false)) else ""))
			seen[uid] = true
		rows.append(row)
	var piece := piece_of(sample)
	if not piece.is_empty():
		piece["shield"] = bool(shield.get(PIECE_UID, false))
		piece["wins"] = String(guard["win_from"]) == G.WIN_OTHER and int(guard["other_uid"]) == PIECE_UID
	var res := {"sample": sample, "ch": String(s["ch"]), "guard": guard, "marcus": marcus, "plain": plain, "places": rows,
		"empty": empty_places(s), "other": int(s["other"]), "off": (s["off"] as Array).duplicate(), "piece": piece}
	res["gaps"] = gaps_of(res)
	res["met"] = (res["gaps"] as Array).is_empty()
	return res


## What is still missing, in [constant GAPS] order (an empty list: the goal is met)
static func gaps_of(r: Dictionary) -> Array:
	var out: Array = []
	var g: Dictionary = r["guard"]
	if (r["empty"] as Array).is_empty():
		out.append(G_NO_ROOM)
	if String(r["ch"]) != MARCUS:
		out.append(G_NO_GUARD)
	if int(g["main"]) < 0:
		out.append(G_NO_SHIELD)
	elif String(g["win_from"]) != G.WIN_GROUP:
		out.append(G_OTHER)
	if int(g["group"]) < NEED:
		out.append(G_LOW)
	return out


## What the chosen places changed against the start (shown only once the player confirms): group, winner and block
## before / after; the places left empty; every shield taken off (by identity, wherever it was) and what it had added
## (its part as main or second); shields that changed place; shields that stopped working (they keep their place);
## places holding an instance reported twice (ignored: no free place, no contribution); the main shield before /
## after; block lost in all. Taken off / moved by instance, free by place (Codex T09 #3)
static func compare(before: Dictionary, after: Dictionary) -> Dictionary:
	var gb: Dictionary = before["guard"]
	var ga: Dictionary = after["guard"]
	var where_after := {}
	for p in after["places"]:
		if int(p["uid"]) != 0 and not where_after.has(int(p["uid"])):
			where_after[int(p["uid"])] = int(p["at"])
	var removed: Array = []
	var moved: Array = []
	var seen := {}
	for p in before["places"]:
		var uid := int(p["uid"])
		if uid == 0 or seen.has(uid):
			continue
		seen[uid] = true
		if not where_after.has(uid):
			removed.append({"uid": uid, "at": int(p["at"]), "role": String(p["role"]), "part": int(p["part"])})
		elif int(where_after[uid]) != int(p["at"]):
			moved.append({"uid": uid, "from": int(p["at"]), "to": int(where_after[uid])})
	var stopped: Array = []
	for p in before["places"]:
		var uid := int(p["uid"])
		if uid != 0 and (after["off"] as Array).has(uid) and not (before["off"] as Array).has(uid) and where_after.has(uid) \
				and not stopped.any(func(x): return int(x["uid"]) == uid):
			stopped.append({"uid": uid, "at": int(where_after[uid]), "role": String(p["role"]), "part": int(p["part"])})
	var dups: Array = []
	for p in after["places"]:
		if String(p["role"]) == R_DROPPED and String(p["why"]) == G.DROP_DUP:
			dups.append({"uid": int(p["uid"]), "at": int(p["at"])})
	var freed: Array = []
	for i in after["empty"]:
		if not (before["empty"] as Array).has(i):
			freed.append(int(i))
	return {"group": [int(gb["group"]), int(ga["group"])], "win": [int(gb["win"]), int(ga["win"])],
		"win_from": [String(gb["win_from"]), String(ga["win_from"])], "main": [int(gb["main"]), int(ga["main"])],
		"same_main": int(gb["main"]) == int(ga["main"]), "freed": freed, "removed": removed, "moved": moved, "stopped": stopped, "dups": dups,
		"lost": int(gb["win"]) - int(ga["win"]), "met": [bool(before["met"]), bool(after["met"])]}


## Hints, never the answer: level 1 says what is missing (a free place, the guard, a usable shield, the source that
## wins, the group's value), one line per gap; level 2 adds how the group is made (the highest shield in full, the
## others added up then 40%, a tie goes to the independent source that was there first) and that a shield that stopped
## working still takes its place. Lines are {key, ...} for the window to word. Nothing once the goal is met, and
## nothing for another character (a comparison outside the puzzle: no Guard, no goal to keep trying; Codex T09 #2).
static func hint(r: Dictionary, level: int) -> Array:
	var out: Array = []
	if r.is_empty() or bool(r.get("met", false)) or level <= 0 or (r["gaps"] as Array).has(G_NO_GUARD):
		return out
	var g: Dictionary = r["guard"]
	for gap in r["gaps"]:
		match String(gap):
			G_NO_ROOM:
				out.append({"key": "room", "level": 1, "off": (r["off"] as Array).size()})
			G_NO_GUARD:
				out.append({"key": "guard", "level": 1})
			G_NO_SHIELD:
				out.append({"key": "shield", "level": 1})
			G_OTHER:
				out.append({"key": "source", "level": 1, "other": int(g["other_value"]), "kind": String(g["other_kind"]),
					"uid": int(g["other_uid"]), "group": int(g["group"])})
			G_LOW:
				out.append({"key": "value", "level": 1, "group": int(g["group"]), "need": NEED})
	if level < 2:
		return out
	if int(g["main"]) > 0:
		out.append({"key": "main", "level": 2, "uid": int(g["main"]), "value": int(g["main_value"])})
		var seconds: Array = []
		for x in g["seconds"]:
			seconds.append({"uid": int(x["uid"]), "value": int(x["value"])})
		out.append({"key": "seconds", "level": 2, "on": bool(g["on"]), "seconds": seconds, "sum": int(g["second_sum"]),
			"part": int(g["second_part"])})
	if (r["gaps"] as Array).has(G_OTHER) or (int(g["other_value"]) > 0 and int(g["other_value"]) == int(g["group"])):
		out.append({"key": "tie", "level": 2, "other": int(g["other_value"]), "group": int(g["group"])})
	if (r["gaps"] as Array).has(G_NO_ROOM) and not (r["off"] as Array).is_empty():
		out.append({"key": "off_place", "level": 2, "uids": (r["off"] as Array).duplicate()})
	return out


## A short readable signature of a result (who, what, the gaps), for tests and the replay
static func sig(r: Dictionary) -> String:
	var g: Dictionary = r["guard"]
	var parts: Array = []
	for p in r["places"]:
		parts.append("%d:%d:%s:%d" % [int(p["at"]), int(p["uid"]) - UID0 if int(p["uid"]) != 0 else 0, String(p["role"]),
			int(p["part"])])
	return "%s|%s|main %d|group %d|win %d %s|%s|%s" % [r["sample"], r["ch"], int(g["main"]) - UID0 if int(g["main"]) > 0 else -1,
		int(g["group"]), int(g["win"]), g["win_from"], ",".join(PackedStringArray(parts)), ",".join(PackedStringArray(r["gaps"]))]
#endregion


#region example
## The card's A1 rows: [label, places (n per place, 0 empty), character, group, met]
const A1 := [
	["all three", [1, 2, 3], MARCUS, 13, false],
	["take off round 2", [1, 0, 3], MARCUS, 11, true],
	["take off round 3", [1, 2, 0], MARCUS, 11, true],
	["take off the kite", [0, 2, 3], MARCUS, 7, false],
	["only the kite", [1, 0, 0], MARCUS, 9, false],
	["rounds swapped, round 3 off", [1, 0, 2], MARCUS, 11, true],
	["round 2 reported twice", [1, 2, 2], MARCUS, 11, false],
	["another character, all three", [1, 2, 3], OTHER_CH, 9, false],
	["another character, round 3 off", [1, 2, 0], OTHER_CH, 9, false],
]


## The state of an [constant A1] row (places by original number; a repeated number = the same instance twice)
static func state_of(row: Array, sample: String = S_THREE) -> Dictionary:
	var s := fresh(sample)
	var places: Array = []
	for n in row[1]:
		places.append(UID0 + int(n) if int(n) > 0 else 0)
	s["places"] = places
	s["ch"] = String(row[2])
	return s
#endregion

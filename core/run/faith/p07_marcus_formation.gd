## P07-L2-09: Marcus's phalera cards, the rules without a fight. Pure: reads a board or a compiled side, never changes
## them, never rolls.
##
## The eight cards (one each, picked on the normal quality slots 6 / 12 / 18 / 24 / 30 of a run declared faithless):
## - 02P1 (formation): two different weapons land autonomous hits one after the other -> 3 stamina back, the pair is
##   cleared; at most 4 times a fight. A weapon hitting again only keeps waiting for the other one.
## - 02P2 (discipline): each different shield touching the phalera gives 6 opening shield, two shields at most. With a
##   weapon touching it as well, block +2 for the first 5 seconds.
## - 02P3 (change of rank): the first 3 successful autonomous payments made by a weapon other than the last payer give
##   2 stamina back each; the very first payer is only noted; the same weapon twice in a row gives nothing.
## - 02P4 (cross cover): left and right of the phalera (or up and down) each a different weapon -> those two deal +10%
##   autonomous direct damage for the first 6 seconds; the two axes on their own, one weapon never twice.
## - 02S1 (in step): before a fight, two different weapons touching the phalera; each one's first autonomous hit +5.
## - 02S2 (hold the line): before a fight, one shield touching the phalera; the first direct damage that would take
##   Health loses twice the shield's base block (16 at most, never below 0).
## - 02S3 (stagger): before a fight, one normal timed weapon starts 0.5 or 1 second later; its first autonomous payment
##   gives up to 4 stamina back (never more than was paid).
## - 02S4 (relay): before a fight, two different weapons in an order A -> B; the first two autonomous hits A then B ->
##   the second one +8 direct damage; anything else (A, A, B / B first / a third weapon) and it is gone.
##
## Contact: only the four cells straight up / down / left / right of the phalera, as the items really lie (rotation
## included). A multi-cell item touching through two of them is still one item; a diagonal never counts. The phalera's
## own growth (its stage mods for weapons next to it) stays the game's and is not part of these cards.
class_name P07MarcusFormation
extends RefCounted

const KEY := "p07_marcus_formation"
const CHAR := &"marcus"
const PHALERA := &"legion_phalera"
const WEAPON := &"weapon"
const SHIELD := &"shield"

const P1 := "02P1"
const P2 := "02P2"
const P3 := "02P3"
const P4 := "02P4"
const S1 := "02S1"
const S2 := "02S2"
const S3 := "02S3"
const S4 := "02S4"
const CARDS: Array[String] = [P1, P2, P3, P4, S1, S2, S3, S4]
const PASSIVES: Array[String] = [P1, P2, P3, P4]
const SPECIALS: Array[String] = [S1, S2, S3, S4]
## The cards that look at the layout (A1) and the ones that tune the order (A2)
const LAYOUT_CARDS: Array[String] = [P2, P4, S1, S2]
const ORDER_CARDS: Array[String] = [P1, P3, S3, S4]

#region numbers (first-test suggestions, not balanced)
const P1_BACK := 3
const P1_MAX := 4
const P2_SHIELD := 6
const P2_MAX := 2
const P2_BLOCK := 2
const P2_SEC := 5.0
const P3_BACK := 2
const P3_MAX := 3
const P4_PCT := 10
const P4_SEC := 6.0
const S1_ADD := 5
const S2_MULT := 2
const S2_CAP := 16
const S3_BACK := 4
const S3_DELAYS: Array[float] = [0.5, 1.0]
const S4_ADD := 8
#endregion

#region directions
const UP := "up"
const DOWN := "down"
const LEFT := "left"
const RIGHT := "right"
const DIRS: Array[String] = [UP, DOWN, LEFT, RIGHT]
const OFFSET := {UP: Vector2i(0, -1), DOWN: Vector2i(0, 1), LEFT: Vector2i(-1, 0), RIGHT: Vector2i(1, 0)}
const DIAGONALS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const AXIS_H := "h"
const AXIS_V := "v"
const AXES := {AXIS_H: [LEFT, RIGHT], AXIS_V: [UP, DOWN]}
const AXIS_ORDER: Array[String] = [AXIS_H, AXIS_V]
#endregion

#region why keys (&"" = fine)
const W_OK := &""
const W_NO_PHALERA := &"no_phalera"     # no phalera on the board
const W_NONE := &"none"                 # nothing picked / not on the board
const W_NOT_NEXT := &"not_next"         # not touching the phalera up / down / left / right
const W_NOT_WEAPON := &"not_weapon"
const W_NOT_SHIELD := &"not_shield"
const W_SAME := &"same"                 # the two picks are one item
const W_NOT_TIMED := &"not_timed"       # not a normal timed weapon (02S3)
const W_NO_BLOCK := &"no_block"         # a shield without base block (02S2)
const W_HALF := &"half"                 # 02P4: one side of the axis is empty or not a weapon
const W_ONE_ITEM := &"one_item"         # 02P4: both sides are one item
const W_NO_SHIELD := &"no_shield"       # 02P2: no shield touching the phalera
#endregion

static var _char: CharacterDef = null


static func character() -> CharacterDef:
	if _char == null:
		for c in ContentPaths.load_typed(ContentPaths.CHARACTERS, CharacterDef):
			if c != null and (c as CharacterDef).id == CHAR:
				_char = c as CharacterDef
				break
	return _char


static func is_weapon(def: ItemDef) -> bool:
	return def != null and def.tags.has(WEAPON)


static func is_shield(def: ItemDef) -> bool:
	return def != null and def.tags.has(SHIELD)


## A shield's base block (the item's own number, before any bonus; 0 = none)
static func base_block(def: ItemDef) -> int:
	if def == null or def.combat == null:
		return 0
	return int(floor(float(def.combat.base_stats.get(BattleStats.BLOCK, 0.0)) + 0.0001))


#region contact
## The phalera on [param board] (null = none)
static func phalera_of(board: GridInventory) -> ItemInstance:
	if board == null:
		return null
	var best: ItemInstance = null
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst != null and inst.def != null and inst.def.id == PHALERA and (best == null or inst.uid < best.uid):
			best = inst
	return best


## What touches the phalera: {phalera (uid, 0 = none), at (its cell), dirs {dir: uid (0 = empty)}, items {uid: [dirs]}
## (each item once, its directions in [constant DIRS] order), diag [uids only touching a corner]}
static func contacts(board: GridInventory) -> Dictionary:
	var out := {"phalera": 0, "at": Vector2i(-1, -1), "dirs": {}, "items": {}, "diag": []}
	var ph := phalera_of(board)
	if ph == null:
		for d in DIRS:
			out["dirs"][d] = 0
		return out
	var at := ph.origin
	out["phalera"] = ph.uid
	out["at"] = at
	for d in DIRS:
		var c: Vector2i = at + (OFFSET[d] as Vector2i)
		var uid := board.cell_uid(c) if board.in_bounds(c) else 0
		if uid == ph.uid or uid < 0:
			uid = 0
		out["dirs"][d] = uid
		if uid != 0:
			if not (out["items"] as Dictionary).has(uid):
				out["items"][uid] = []
			(out["items"][uid] as Array).append(d)
	for o in DIAGONALS:
		var c := at + o
		var uid := board.cell_uid(c) if board.in_bounds(c) else 0
		if uid > 0 and uid != ph.uid and not (out["items"] as Dictionary).has(uid) and not (out["diag"] as Array).has(uid):
			(out["diag"] as Array).append(uid)
	return out


static func def_of(board: GridInventory, uid: int) -> ItemDef:
	var inst := board.get_item(uid) if board != null and uid != 0 else null
	return inst.def if inst != null else null


## The weapons / shields touching the phalera, each once, in the order of their first direction
static func next_of(board: GridInventory, c: Dictionary, tag: StringName) -> Array[int]:
	var out: Array[int] = []
	for d in DIRS:
		var uid := int((c["dirs"] as Dictionary).get(d, 0))
		if uid == 0 or out.has(uid):
			continue
		var def := def_of(board, uid)
		if def != null and def.tags.has(tag):
			out.append(uid)
	return out
#endregion


#region layout cards (A1)
## 02P2: {why, shields [uids counted, 2 at most], extra [shields past the cap], shield (opening shield), weapon_next,
## block (the bonus for the first 5 s: 2 with a weapon next to it as well, else 0)}
static func discipline(board: GridInventory, c: Dictionary) -> Dictionary:
	var out := {"why": W_OK, "shields": [], "extra": [], "shield": 0, "weapon_next": false, "block": 0}
	if int(c.get("phalera", 0)) == 0:
		out["why"] = W_NO_PHALERA
		return out
	var all := next_of(board, c, SHIELD)
	for uid in all:
		if (out["shields"] as Array).size() < P2_MAX:
			(out["shields"] as Array).append(uid)
		else:
			(out["extra"] as Array).append(uid)
	out["weapon_next"] = not next_of(board, c, WEAPON).is_empty()
	var n := (out["shields"] as Array).size()
	if n == 0:
		out["why"] = W_NO_SHIELD
		return out
	out["shield"] = P2_SHIELD * n
	out["block"] = P2_BLOCK if bool(out["weapon_next"]) else 0
	return out


## One axis of 02P4: {why, ends [uid, uid] (the two sides as they lie), uids (the two weapons when it holds)}
static func axis_of(board: GridInventory, c: Dictionary, axis: String) -> Dictionary:
	var sides: Array = AXES[axis]
	var a := int((c["dirs"] as Dictionary).get(sides[0], 0))
	var b := int((c["dirs"] as Dictionary).get(sides[1], 0))
	var out := {"why": W_OK, "ends": [a, b], "uids": []}
	if int(c.get("phalera", 0)) == 0:
		out["why"] = W_NO_PHALERA
	elif a == 0 or b == 0 or not is_weapon(def_of(board, a)) or not is_weapon(def_of(board, b)):
		out["why"] = W_HALF
	elif a == b:
		out["why"] = W_ONE_ITEM
	else:
		out["uids"] = [a, b]
	return out


## 02P4: {h, v (each [method axis_of]), uids (every boosted weapon once, h first)}
static func cover(board: GridInventory, c: Dictionary) -> Dictionary:
	var out := {"uids": []}
	for axis in AXIS_ORDER:
		var row := axis_of(board, c, axis)
		out[axis] = row
		for uid in row["uids"]:
			if not (out["uids"] as Array).has(uid):
				(out["uids"] as Array).append(uid)
	return out


## 02S1: why [param a] + [param b] cannot be the pair (&"" = they can)
static func step_why(board: GridInventory, c: Dictionary, a: int, b: int) -> StringName:
	if int(c.get("phalera", 0)) == 0:
		return W_NO_PHALERA
	for uid in [a, b]:
		var why := _next_weapon_why(board, c, uid)
		if why != W_OK:
			return why
	if a == b:
		return W_SAME
	return W_OK


static func _next_weapon_why(board: GridInventory, c: Dictionary, uid: int) -> StringName:
	var def := def_of(board, uid)
	if def == null:
		return W_NONE
	if not is_weapon(def):
		return W_NOT_WEAPON
	if not (c["items"] as Dictionary).has(uid):
		return W_NOT_NEXT
	return W_OK


## 02S2: why [param uid] cannot be the held shield (&"" = it can)
static func hold_why(board: GridInventory, c: Dictionary, uid: int) -> StringName:
	if int(c.get("phalera", 0)) == 0:
		return W_NO_PHALERA
	var def := def_of(board, uid)
	if def == null:
		return W_NONE
	if not is_shield(def):
		return W_NOT_SHIELD
	if not (c["items"] as Dictionary).has(uid):
		return W_NOT_NEXT
	if base_block(def) <= 0:
		return W_NO_BLOCK
	return W_OK


## 02S2: how much the first direct damage that would take Health loses with [param def] (twice its base block, 16 at
## most)
static func hold_cut(def: ItemDef) -> int:
	return mini(S2_CAP, S2_MULT * base_block(def))
#endregion


#region order cards (A2)
## A normal timed weapon: its own fire runs on a cooldown (bows and staves that cycle are not)
static func timed_rule(def: ItemDef) -> AbilityRule:
	if def == null or def.combat == null:
		return null
	for r in def.combat.rules:
		var rule := r as AbilityRule
		if rule != null and rule.trigger != null and rule.trigger.is_self_driven():
			return rule
	return null


## 02S3: why [param uid] cannot be staggered (&"" = it can)
static func stagger_why(board: GridInventory, uid: int) -> StringName:
	var def := def_of(board, uid)
	if def == null:
		return W_NONE
	if not is_weapon(def):
		return W_NOT_WEAPON
	var rule := timed_rule(def)
	if rule == null or not (rule.cadence is CooldownCadence):
		return W_NOT_TIMED
	return W_OK


## 02S4: why [param a] -> [param b] cannot be the order (&"" = it can)
static func relay_why(board: GridInventory, a: int, b: int) -> StringName:
	for uid in [a, b]:
		var def := def_of(board, uid)
		if def == null:
			return W_NONE
		if not is_weapon(def):
			return W_NOT_WEAPON
	if a == b:
		return W_SAME
	return W_OK


## 02P1, one autonomous hit by [param uid] on the running [param st] {wait (uid waiting for a partner, 0 = none), n
## (pairs done)}. Returns {pair (a pair is made now), with (the partner), waited (the same weapon hit again)}; [param st]
## is updated
static func pair_step(st: Dictionary, uid: int) -> Dictionary:
	var out := {"pair": false, "with": 0, "waited": false}
	if int(st.get("n", 0)) >= P1_MAX:
		return out
	var wait := int(st.get("wait", 0))
	if wait == 0:
		st["wait"] = uid
	elif wait == uid:
		out["waited"] = true
	else:
		out["pair"] = true
		out["with"] = wait
		st["wait"] = 0
		st["n"] = int(st.get("n", 0)) + 1
	return out


## 02P3, one successful autonomous payment by [param uid] on the running [param st] {last (the last payer, 0 =
## none), n (gifts done)}. Returns {back (2 comes back now), first (only noted), same (the last payer again)}
static func swap_step(st: Dictionary, uid: int) -> Dictionary:
	var out := {"back": false, "first": false, "same": false}
	var last := int(st.get("last", 0))
	if last == 0:
		out["first"] = true
	elif last == uid:
		out["same"] = true
	elif int(st.get("n", 0)) < P3_MAX:
		out["back"] = true
		st["n"] = int(st.get("n", 0)) + 1
	st["last"] = uid
	return out


## 02S4, the first two autonomous hits: [param seen] the weapons of the hits so far (at most 2). Returns whether the
## hit by [param uid] now is the second one and matches A -> B
static func relay_hit(order: Array, seen: Array, uid: int) -> bool:
	if seen.size() >= 2 or order.size() != 2:
		return false
	seen.append(uid)
	return seen.size() == 2 and int(seen[0]) == int(order[0]) and int(seen[1]) == int(order[1])


## Stamina given back: {want, got} (what can still fit under the cap; both whole points)
static func back_of(want: int, current: int, cap: int) -> Dictionary:
	return {"want": want, "got": clampi(cap - current, 0, want)}
#endregion


#region damage
## The +[param pct]% of a hit added in the same term as the item's other damage percent: [param base] (fixed point,
## the item's base damage) x pct (fixed point, as the game keeps damage: no rounding to whole points)
static func pct_extra(base: int, pct: int) -> int:
	return StatMath.mul(base, StatMath.from_percent(pct))
#endregion


## The cards' lines in a fight log: [{act, ..., t}] in order
static func lines_of(events: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in events:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == KEY:
			var row := e.payload.duplicate()
			row["t"] = e.time
			out.append(row)
	return out

## P07-L2-19 A2: an equipment copy for trying Marcus's guard ([P07MarcusGuard]) by hand. The copy holds a board
## (bags, the phalera, shields on it and spare shields beside it), who carries it, the independent sources
## (innate, temporary, faith) and a deduced aegis. Every look at it builds a real [GridInventory], compiles it with
## [BattleCompiler] and takes the block layers of a real [CombatantRuntime]; the guard is then [method
## P07MarcusGuard.compute] over those layers. Nothing reaches a run, the account or a save: instances are made here
## with their own uids (from 1 << 29), never through [method ItemInstance.create].
##
## State: {"v", "ch" (marcus | andreus | brutus), "size", "mask", "layout" (loan | scatter),
##   "bags": [{uid, id, slot, at, rot}], "pin": {uid, id, at},
##   "shields": [{uid, id, n (short number shown to the player), on (on the board), at, rot}],
##   "fail": [uid] (shields that stopped working in this deduction), "others": {innate, temp, faith} (fixed point),
##   "aegis" (fixed point)}
## A step returns {ok, why, state, before, after}: a refused step gives the state back unchanged.
class_name P07MarcusGuardBoard
extends RefCounted

const G := preload("res://core/run/faith/p07_marcus_guard.gd")

const BOARD_ID := 7191
const UID0 := 1 << 29
const PIN_ID := &"legion_phalera"
const CHARS := ["marcus", "andreus", "brutus"]
const KINDS := [G.SRC_INNATE, G.SRC_TEMP, G.SRC_FAITH]
## The ids the copy's temporary and faith layers carry on the real unit (set_block_layer keeps them as uid -1)
const LAYER_ID := {"temp": &"p07_guard_temp", "faith": &"p07_guard_faith"}
const AEGIS_ID := &"p07_guard_aegis"

## LOAN: the 17 cells of this trip's lent bags rearranged as in #1636 (leather bag in the middle, one long bag
## standing on the right, one lying along the bottom, the phalera moved to the left on its own base); four 2x2 round
## shields fill 16 cells and leave the bottom-left cell. SCATTER: a constructed board (four small 2x2 bags apart from
## each other, not the lent set) so that four round shields can stand with no shield touching another.
const LOAN := "loan"
const SCATTER := "scatter"
const LAYOUTS := {
	LOAN: {"bags": [["A", &"bag_leather", Vector2i(1, 1), 0], ["B", &"bag_long", Vector2i(4, 1), 1],
		["C", &"bag_long", Vector2i(0, 4), 0]], "pin": Vector2i(0, 2),
		"four": [Vector2i(1, 1), Vector2i(3, 1), Vector2i(1, 3), Vector2i(3, 3)]},
	SCATTER: {"bags": [["A", &"bag_small", Vector2i(0, 0), 0], ["B", &"bag_small", Vector2i(3, 0), 0],
		["C", &"bag_small", Vector2i(6, 0), 0], ["D", &"bag_small", Vector2i(3, 3), 0]], "pin": Vector2i(0, 5),
		"four": [Vector2i(0, 0), Vector2i(3, 0), Vector2i(6, 0), Vector2i(3, 3)]},
}

const WHY_NO_SHIELD := "no_shield"
const WHY_NOT_SPARE := "not_spare"
const WHY_NOT_ON := "not_on_board"
const WHY_NO_ROOM := "no_room"
const WHY_FAILED := "already_failed"
const WHY_NOT_FAILED := "not_failed"
const WHY_SAME := "same"
const WHY_BAD := "bad_value"
const WHY_PIN := "pin_no_room"
const WHY_FOUR := "needs_four"
const WHYS := [WHY_NO_SHIELD, WHY_NOT_SPARE, WHY_NOT_ON, WHY_NO_ROOM, WHY_FAILED, WHY_NOT_FAILED, WHY_SAME,
	WHY_BAD, WHY_PIN, WHY_FOUR]


#region the copy
## A fresh copy. [param shields] = [[id, at or null (a spare), rot]], numbered 1, 2, ... in that order;
## [param others] = {innate, temp, faith} in whole points; [param aegis] in whole points.
static func fresh(ch: String, layout: String, shields: Array, others: Dictionary = {}, aegis: float = 0.0,
		character: CharacterDef = null) -> Dictionary:
	var def := character if character != null else load("res://data/characters/marcus.tres") as CharacterDef
	var plan: Dictionary = LAYOUTS.get(layout, LAYOUTS[LOAN])
	var s := {"v": 1, "ch": ch if CHARS.has(ch) else "marcus", "size": def.board_size, "mask": def.board_mask.duplicate(),
		"layout": layout if LAYOUTS.has(layout) else LOAN, "bags": [], "pin": {"uid": UID0 + 10, "id": PIN_ID,
		"at": plan["pin"]}, "shields": [], "fail": [], "others": {}, "aegis": StatMath.from_float(aegis)}
	for i in (plan["bags"] as Array).size():
		var b: Array = plan["bags"][i]
		(s["bags"] as Array).append({"uid": UID0 + 1 + i, "slot": String(b[0]), "id": b[1], "at": b[2], "rot": int(b[3])})
	for i in shields.size():
		var row: Array = shields[i]
		var on := row.size() > 1 and row[1] != null
		(s["shields"] as Array).append({"uid": UID0 + 100 + i + 1, "id": StringName(row[0]), "n": i + 1, "on": on,
			"at": row[1] if on else Vector2i(-1, -1), "rot": int(row[2]) if row.size() > 2 else 0})
	for k in KINDS:
		s["others"][k] = StatMath.from_float(float(others.get(k, 0.0)))
	return s


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func shield(s: Dictionary, n: int) -> Dictionary:
	for e in s["shields"]:
		if int(e["n"]) == n:
			return e
	return {}


static func on_board(s: Dictionary) -> Array:
	return (s["shields"] as Array).filter(func(e): return bool(e["on"]))


static func spares(s: Dictionary) -> Array:
	return (s["shields"] as Array).filter(func(e): return not bool(e["on"]))


static func failed(s: Dictionary, uid: int) -> bool:
	return (s["fail"] as Array).has(uid)
#endregion


#region the real board and the real unit
## A real board for the copy: the phalera on its own base, the bags, the phalera on a bag, then the shields on the
## board. {"board", "insts": {uid: ItemInstance}, "bad": [uid]}; [param skip] leaves one uid out (to try a spot).
static func board_of(s: Dictionary, db: ItemDatabase, skip: int = -1) -> Dictionary:
	var b := GridInventory.new(s["size"], BOARD_ID, true)
	var insts := {}
	var bad: Array = []
	b.begin_batch()
	for c in s["mask"]:
		b.set_blocked(c, true)
	var bag_cells := {}
	for e in s["bags"]:
		var d := db.get_def(StringName(e["id"]))
		if d != null:
			for c in d.cells_rotated(int(e["rot"])):
				bag_cells[(e["at"] as Vector2i) + c] = true
	var pin: Dictionary = s["pin"]
	var pin_on_bag := bag_cells.has(pin["at"])
	if not pin_on_bag and int(pin["uid"]) != skip:
		_put(b, pin, db, insts, bad, true)
	for e in s["bags"]:
		_put(b, e, db, insts, bad, false)
	if pin_on_bag and int(pin["uid"]) != skip:
		_put(b, pin, db, insts, bad, true)
	for e in on_board(s):
		if int(e["uid"]) != skip:
			_put(b, e, db, insts, bad, false)
	b.end_batch()
	return {"board": b, "insts": insts, "bad": bad}


static func _inst(e: Dictionary, db: ItemDatabase, pinned: bool) -> ItemInstance:
	var d := db.get_def(StringName(e["id"]))
	if d == null:
		return null
	var inst := ItemInstance.new()
	inst.uid = int(e["uid"])
	inst.def = d
	inst.rotation = int(e.get("rot", 0))
	if pinned:
		inst.set_pinned(true, true)
	return inst


static func _put(b: GridInventory, e: Dictionary, db: ItemDatabase, insts: Dictionary, bad: Array, pinned: bool) -> void:
	var inst := _inst(e, db, pinned)
	if inst == null or not b.place(inst, e["at"], int(e.get("rot", 0))):
		bad.append(int(e["uid"]))
		return
	insts[inst.uid] = inst


## Whether a shield of the copy fits at [param at] / [param rot] with everything else where it is
static func fits(s: Dictionary, db: ItemDatabase, uid: int, at: Vector2i, rot: int) -> bool:
	var e := _by_uid(s, uid)
	if e.is_empty():
		return false
	var real := board_of(s, db, uid)
	var inst := _inst(e, db, false)
	return inst != null and (real["board"] as GridInventory).can_place_item(inst, at, rot)


## The first spot a shield fits in, row by row, upright first; Vector3i(x, y, rot), or z = -1 with none
static func spot_for(s: Dictionary, db: ItemDatabase, uid: int) -> Vector3i:
	var e := _by_uid(s, uid)
	if e.is_empty():
		return Vector3i(-1, -1, -1)
	var real := board_of(s, db, uid)
	var inst := _inst(e, db, false)
	var size: Vector2i = s["size"]
	for rot in [0, 1]:
		for y in size.y:
			for x in size.x:
				if inst != null and (real["board"] as GridInventory).can_place_item(inst, Vector2i(x, y), rot):
					return Vector3i(x, y, rot)
	return Vector3i(-1, -1, -1)


static func _by_uid(s: Dictionary, uid: int) -> Dictionary:
	for e in s["shields"]:
		if int(e["uid"]) == uid:
			return e
	return {}


## Everything the copy gives in one look:
## {"guard" (compute for who carries it), "off" (compute with the usual rule, for comparing), "today" (the real
##  unit's block now, usual rule), "today_uid", "same_today" (off agrees with the real unit; false only while a
##  shield is marked as failed, which the real unit does not know), "aegis", "cut" ({block, aegis, use, value}: the
##  existing comparison of a physical attack, deduced), "adj" (uids of shields touching the phalera), "layers",
##  "is_shield" (uid → whether the item definition is a shield, the whole table), "bad" (pieces the real board refused)}
static func look(s: Dictionary, db: ItemDatabase) -> Dictionary:
	var real := board_of(s, db)
	var spec := BattleCompiler.compile_board(real["board"])
	var innate := int(s["others"].get(G.SRC_INNATE, 0))
	if innate > 0:
		spec.baseline.set_base(BattleStats.BLOCK, innate)
	var rt := CombatantRuntime.from_spec(spec, 0)
	for k in LAYER_ID:
		rt.set_block_layer(LAYER_ID[k], int(s["others"].get(k, 0)))
	rt.set_aegis_layer(AEGIS_ID, int(s["aegis"]))
	var layers: Array = []
	for l in rt.block_layers:
		layers.append((l as Dictionary).duplicate())
	var is_shield := {}
	for l in layers:
		var uid := int(l["uid"])
		if uid > 0:
			var inst: ItemInstance = real["insts"].get(uid, null)
			is_shield[uid] = inst != null and inst.def.has_tag(&"shield")
	var inactive := {}
	for uid in s["fail"]:
		inactive[int(uid)] = true
	var on := G.on_for(StringName(s["ch"]))
	var guard := G.compute(_kinds(G.input_from_layers(layers, on, is_shield, inactive)))
	var off := G.compute(_kinds(G.input_from_layers(layers, false, is_shield, inactive)))
	var today := rt.stat(BattleStats.BLOCK, 0)
	var today_uid := int(layers[0]["uid"]) if not layers.is_empty() else -999
	var same_today := int(off["win"]) == today and (today == 0 or int(off["win_uid"]) == today_uid)
	var aegis := rt.aegis_value()
	var block := int(guard["win"])
	var use := "none"
	if aegis > maxi(0, block):
		use = "aegis"
	elif block > 0:
		use = "block"
	return {"guard": guard, "off": off, "today": today, "today_uid": today_uid, "same_today": same_today,
		"aegis": aegis, "cut": {"block": block, "aegis": aegis, "use": use, "value": aegis if use == "aegis" else maxi(0, block)},
		"adj": adjacent(s, db), "layers": layers, "is_shield": is_shield, "bad": real["bad"]}


## The kind of each independent layer by the id it carries on the unit (temporary and faith are both uid -1)
static func _kinds(input: Dictionary) -> Dictionary:
	for o in input["others"]:
		var id := StringName(o.get("id", &""))
		if int(o["uid"]) == 0:
			o["kind"] = G.SRC_INNATE
		elif id == LAYER_ID[G.SRC_FAITH]:
			o["kind"] = G.SRC_FAITH
		elif id == LAYER_ID[G.SRC_TEMP]:
			o["kind"] = G.SRC_TEMP
	return input


## Shields on the board sharing an edge with the phalera (adjacency gives the guard nothing; shown to compare)
static func adjacent(s: Dictionary, db: ItemDatabase) -> Array:
	var res: Array = []
	var p: Vector2i = s["pin"]["at"]
	var around := [p + Vector2i.LEFT, p + Vector2i.RIGHT, p + Vector2i.UP, p + Vector2i.DOWN]
	for e in on_board(s):
		var d := db.get_def(StringName(e["id"]))
		if d == null:
			continue
		for c in d.cells_rotated(int(e["rot"])):
			if around.has((e["at"] as Vector2i) + c):
				res.append(int(e["uid"]))
				break
	return res


## The board as rows of text: "#" missing, "." no bag, a small slot letter for a free bag cell, "M" the phalera,
## the shield's short number for its cells
static func diagram(s: Dictionary, db: ItemDatabase) -> Array:
	var size: Vector2i = s["size"]
	var grid: Array = []
	for y in size.y:
		var row: Array = []
		row.resize(size.x)
		row.fill(".")
		grid.append(row)
	for c in s["mask"]:
		grid[c.y][c.x] = "#"
	for e in s["bags"]:
		var d := db.get_def(StringName(e["id"]))
		if d != null:
			for c in d.cells_rotated(int(e["rot"])):
				var at: Vector2i = (e["at"] as Vector2i) + c
				grid[at.y][at.x] = String(e["slot"]).to_lower()
	for e in on_board(s):
		var d := db.get_def(StringName(e["id"]))
		if d != null:
			for c in d.cells_rotated(int(e["rot"])):
				var at: Vector2i = (e["at"] as Vector2i) + c
				grid[at.y][at.x] = str(int(e["n"]))
	var p: Vector2i = s["pin"]["at"]
	grid[p.y][p.x] = "M"
	return grid.map(func(r): return "".join(PackedStringArray(r)))
#endregion


#region steps
static func _done(_s: Dictionary, db: ItemDatabase, before: Dictionary, after_state: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": after_state, "before": before, "after": look(after_state, db)}


static func _refuse(s: Dictionary, why: String, before: Dictionary) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "before": before, "after": before}


## Move a spare shield onto the board; with no spot given it takes the first one that fits
static func put(s: Dictionary, db: ItemDatabase, n: int, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> Dictionary:
	var before := look(s, db)
	var e := shield(s, n)
	if e.is_empty():
		return _refuse(s, WHY_NO_SHIELD, before)
	if bool(e["on"]):
		return _refuse(s, WHY_NOT_SPARE, before)
	var where := Vector3i(at.x, at.y, rot)
	if at.x < 0:
		where = spot_for(s, db, int(e["uid"]))
	if where.z < 0 or not fits(s, db, int(e["uid"]), Vector2i(where.x, where.y), where.z):
		return _refuse(s, WHY_NO_ROOM, before)
	var t := copy(s)
	var te := shield(t, n)
	te["on"] = true
	te["at"] = Vector2i(where.x, where.y)
	te["rot"] = where.z
	return _done(s, db, before, t)


## Take a shield off the board; it stays beside the board as a spare (a failed mark goes with it)
static func take(s: Dictionary, db: ItemDatabase, n: int) -> Dictionary:
	var before := look(s, db)
	var e := shield(s, n)
	if e.is_empty():
		return _refuse(s, WHY_NO_SHIELD, before)
	if not bool(e["on"]):
		return _refuse(s, WHY_NOT_ON, before)
	var t := copy(s)
	var te := shield(t, n)
	te["on"] = false
	te["at"] = Vector2i(-1, -1)
	te["rot"] = 0
	(t["fail"] as Array).erase(int(te["uid"]))
	return _done(s, db, before, t)


## Move a shield already on the board
static func move(s: Dictionary, db: ItemDatabase, n: int, at: Vector2i, rot: int = 0) -> Dictionary:
	var before := look(s, db)
	var e := shield(s, n)
	if e.is_empty():
		return _refuse(s, WHY_NO_SHIELD, before)
	if not bool(e["on"]):
		return _refuse(s, WHY_NOT_ON, before)
	if (e["at"] as Vector2i) == at and int(e["rot"]) == rot:
		return _refuse(s, WHY_SAME, before)
	if not fits(s, db, int(e["uid"]), at, rot):
		return _refuse(s, WHY_NO_ROOM, before)
	var t := copy(s)
	var te := shield(t, n)
	te["at"] = at
	te["rot"] = rot
	return _done(s, db, before, t)


## Move the phalera (on its own base or onto a bag), to compare touching and not touching it
static func move_pin(s: Dictionary, db: ItemDatabase, at: Vector2i) -> Dictionary:
	var before := look(s, db)
	var pin: Dictionary = s["pin"]
	if (pin["at"] as Vector2i) == at:
		return _refuse(s, WHY_SAME, before)
	var real := board_of(s, db, int(pin["uid"]))
	var inst := _inst(pin, db, true)
	if inst == null or not (real["board"] as GridInventory).can_place_item(inst, at, 0):
		return _refuse(s, WHY_PIN, before)
	var t := copy(s)
	t["pin"]["at"] = at
	return _done(s, db, before, t)


## Mark a shield on the board as no longer working (deduced: the copy does not break anything), or working again
static func set_failed(s: Dictionary, db: ItemDatabase, n: int, on: bool) -> Dictionary:
	var before := look(s, db)
	var e := shield(s, n)
	if e.is_empty():
		return _refuse(s, WHY_NO_SHIELD, before)
	if not bool(e["on"]):
		return _refuse(s, WHY_NOT_ON, before)
	var uid := int(e["uid"])
	if on and failed(s, uid):
		return _refuse(s, WHY_FAILED, before)
	if not on and not failed(s, uid):
		return _refuse(s, WHY_NOT_FAILED, before)
	var t := copy(s)
	if on:
		(t["fail"] as Array).append(uid)
	else:
		(t["fail"] as Array).erase(uid)
	return _done(s, db, before, t)


## Give the same equipment to another character (only Marcus has the guard)
static func switch_to(s: Dictionary, db: ItemDatabase, ch: String) -> Dictionary:
	var before := look(s, db)
	if not CHARS.has(ch):
		return _refuse(s, WHY_BAD, before)
	if String(s["ch"]) == ch:
		return _refuse(s, WHY_SAME, before)
	var t := copy(s)
	t["ch"] = ch
	return _done(s, db, before, t)


## Set an independent source (innate, temporary or faith) in whole points; 0 takes it away
static func set_other(s: Dictionary, db: ItemDatabase, kind: String, points: float) -> Dictionary:
	var before := look(s, db)
	if not KINDS.has(kind) or points < 0.0:
		return _refuse(s, WHY_BAD, before)
	var value := StatMath.from_float(points)
	if int(s["others"].get(kind, 0)) == value:
		return _refuse(s, WHY_SAME, before)
	var t := copy(s)
	t["others"][kind] = value
	return _done(s, db, before, t)


## Set the deduced aegis in whole points; 0 takes it away
static func set_aegis(s: Dictionary, db: ItemDatabase, points: float) -> Dictionary:
	var before := look(s, db)
	if points < 0.0:
		return _refuse(s, WHY_BAD, before)
	var value := StatMath.from_float(points)
	if int(s["aegis"]) == value:
		return _refuse(s, WHY_SAME, before)
	var t := copy(s)
	t["aegis"] = value
	return _done(s, db, before, t)


## Lay the same first four shields (by number) out in another layout; the others go beside the board, failed marks
## are cleared. Refused with fewer than four shields in the copy.
static func relayout(s: Dictionary, db: ItemDatabase, layout: String) -> Dictionary:
	var before := look(s, db)
	if not LAYOUTS.has(layout):
		return _refuse(s, WHY_BAD, before)
	if String(s["layout"]) == layout:
		return _refuse(s, WHY_SAME, before)
	if (s["shields"] as Array).size() < 4:
		return _refuse(s, WHY_FOUR, before)
	var plan: Dictionary = LAYOUTS[layout]
	var t := copy(s)
	t["layout"] = layout
	t["bags"] = []
	for i in (plan["bags"] as Array).size():
		var b: Array = plan["bags"][i]
		(t["bags"] as Array).append({"uid": UID0 + 1 + i, "slot": String(b[0]), "id": b[1], "at": b[2], "rot": int(b[3])})
	t["pin"]["at"] = plan["pin"]
	t["fail"] = []
	var spots: Array = plan["four"]
	for e in t["shields"]:
		var i := int(e["n"]) - 1
		e["on"] = i < spots.size()
		e["at"] = spots[i] if i < spots.size() else Vector2i(-1, -1)
		e["rot"] = 0
	var real := board_of(t, db)
	if not (real["bad"] as Array).is_empty():
		return _refuse(s, WHY_NO_ROOM, before)
	return _done(s, db, before, t)
#endregion


#region comparing
## What differs between two copies, key by key (an empty list = the same copy)
static func diff(a: Dictionary, b: Dictionary) -> Array:
	var res: Array = []
	for k in a:
		if not b.has(k) or str(a[k]) != str(b[k]):
			res.append(String(k))
	for k in b:
		if not a.has(k):
			res.append(String(k))
	return res
#endregion

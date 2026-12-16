## P07-L2-18 A1: the three base characters' per-trip loan bags, laid out on a copy of the preparation board.
##
## The plan (design P07-财富行动与借包.md#bags, zero-based, anchor = the bag's top-left cell, no rotation):
##   Andreus 7x6  leather (0,1), small (3,1), small (5,1)         = 17 cells
##   Marcus  8x6  leather (0,1), long (3,1), long (3,3)           = 17 cells; the phalera keeps its own base at (3,2),
##                                                                  the long bags lie above and below it; moved into a bag
##                                                                  once the run starts it takes one bag cell -> 16
##   Brutus  9x6  leather (0,1), leather (3,1), small (6,1)       = 22 cells
##
## Everything here works on a plain state dictionary (the copy), never on presets, the warehouse, the bag rack or an
## expedition. A board is rebuilt from the state for each check or step, items get uids from [constant LOAN_UID] up and
## never from the global item counter, and nothing random is drawn.
##
## State: {"v", "ch", "trip", "phase" (prep | run), "size", "mask",
##   "bags":  [{uid, id, at, rot, slot, kind (loan | own), loan}]   on the board,
##   "off":   [{uid, id, slot, kind, loan}]                         loan bags taken off (not carried this trip),
##   "own":   [{uid, id, kind}]                                     the player's own bags offered for a swap (a copy),
##   "items": [{uid, id, at, rot, src (pin | kit), movable}]         fixed items and sample start items,
##   "hist":  [state without hist]                                   for undo, "next": the next free uid}
##
## Each step returns {"ok", "why", "state", "note"}. A refused step returns the state it was given, unchanged.
class_name P07LoanLayout
extends RefCounted

const BOARD_ID := 7180
## Loan bags and sample items are numbered from here (the real run and meta counters never reach it; room_for uses 1 << 30)
const LOAN_UID := 1 << 29
const HIST_MAX := 30
## Each trip numbers its loan bags from its own block, so the same trip always gets the same uids (reopening the
## preparation page adds nothing) and two trips never share one
const TRIP_SPAN := 1000

const LOAN := "loan"
const OWN := "own"
const PIN := "pin"
const KIT := "kit"
## Item sources kept through the trip (A2): carried in from the warehouse, found on the way
const SRC_OWN := "own"
const SRC_FIELD := "field"
const PREP := "prep"
const RUN := "run"

const ORDER := ["andreus", "marcus", "brutus"]
## slot, item id, anchor, expected size of the bag, expected cell count
const PLANS := {
	"andreus": {"size": Vector2i(7, 6), "cap": 17, "bags": [
		["A", &"bag_leather", Vector2i(0, 1), Vector2i(3, 3), 9],
		["B", &"bag_small", Vector2i(3, 1), Vector2i(2, 2), 4],
		["C", &"bag_small", Vector2i(5, 1), Vector2i(2, 2), 4]]},
	"marcus": {"size": Vector2i(8, 6), "cap": 17, "cap_moved": 16, "pin": &"legion_phalera", "pin_at": Vector2i(3, 2),
		"move_to": Vector2i(1, 2), "bags": [
		["A", &"bag_leather", Vector2i(0, 1), Vector2i(3, 3), 9],
		["B", &"bag_long", Vector2i(3, 1), Vector2i(4, 1), 4],
		["C", &"bag_long", Vector2i(3, 3), Vector2i(4, 1), 4]]},
	"brutus": {"size": Vector2i(9, 6), "cap": 22, "bags": [
		["A", &"bag_leather", Vector2i(0, 1), Vector2i(3, 3), 9],
		["B", &"bag_leather", Vector2i(3, 1), Vector2i(3, 3), 9],
		["C", &"bag_small", Vector2i(6, 1), Vector2i(2, 2), 4]]},
}

## Why a bag or a step is refused. Layout checks first, then the steps.
const WHY_OUT := "out"
const WHY_BLOCKED := "blocked"
const WHY_OVERLAP := "overlap"
const WHY_PINNED := "pinned"
const WHY_NO_DEF := "no_def"
const WHY_NOT_BAG := "not_bag"
const WHY_SHAPE := "shape"
const WHY_DUP := "dup_uid"
const WHY_IDENTITY := "identity"
const WHY_NO_ROOM := "no_room"
const WHY_NO_SLOT := "no_slot"
const WHY_NOT_OFF := "not_off"
const WHY_NO_OWN := "no_own"
const WHY_OTHER_DEF := "other_def"
const WHY_NOT_LOAN := "not_loan"
const WHY_FIXED := "fixed_now"
const WHY_NOT_PREP := "not_prep"
const WHY_NO_ITEM := "no_item"
const WHY_CANT := "cant_place"
const WHY_NOTHING := "nothing"
const WHY_NOT_RUN := "not_run"
const WHY_NOT_EMPTY := "not_empty"
const LAYOUT_WHYS := [WHY_OUT, WHY_BLOCKED, WHY_OVERLAP, WHY_PINNED, WHY_NO_DEF, WHY_NOT_BAG, WHY_SHAPE, WHY_DUP,
	WHY_IDENTITY]
const STEP_WHYS := [WHY_NO_ROOM, WHY_NO_SLOT, WHY_NOT_OFF, WHY_NO_OWN, WHY_OTHER_DEF, WHY_NOT_LOAN, WHY_FIXED,
	WHY_NOT_PREP, WHY_NO_ITEM, WHY_CANT, WHY_NOTHING, WHY_NOT_RUN, WHY_NOT_EMPTY]

const TEXT := {
	"zh": {
		"out": "超出棋盘", "blocked": "压到缺格", "overlap": "和别的包重叠", "pinned": "压到随身之物",
		"no_def": "找不到这件", "not_bag": "不是包", "shape": "形状和推荐不符", "dup_uid": "编号重复",
		"identity": "借用标记不符", "no_room": "包里的东西没处放", "no_slot": "没有这只包", "not_off": "这只包没有卸下",
		"no_own": "包架上没有这只", "other_def": "只能换同款的包", "not_loan": "这里已经是自己的包",
		"fixed_now": "出发前不能挪", "not_prep": "只能在出发前改", "no_item": "没有这件",
		"cant_place": "这里放不下", "nothing": "没有可撤销的", "not_run": "出发后才能这样做",
		"not_empty": "包里还有东西",
		"andreus": "安德烈乌斯", "marcus": "马库斯", "brutus": "布鲁图斯",
		"loan": "借", "own": "自有", "kit": "样例", "pin": "随身",
	},
	"en": {
		"out": "Off the board", "blocked": "On a missing cell", "overlap": "Overlaps another bag",
		"pinned": "Covers a fixed item", "no_def": "Unknown item", "not_bag": "Not a bag",
		"shape": "Shape differs from the plan", "dup_uid": "Duplicate id", "identity": "Loan tag doesn't match",
		"no_room": "No room for what's inside", "no_slot": "No such bag", "not_off": "That bag isn't off the board",
		"no_own": "Not on your bag rack", "other_def": "Only the same kind of bag",
		"not_loan": "That spot already holds your own bag", "fixed_now": "Can't move before setting out",
		"not_prep": "Only before setting out", "no_item": "No such item", "cant_place": "Doesn't fit here",
		"nothing": "Nothing to undo", "not_run": "Only after setting out", "not_empty": "The bag isn't empty",
		"andreus": "Andreus", "marcus": "Marcus", "brutus": "Brutus",
		"loan": "loan", "own": "own", "kit": "sample", "pin": "fixed",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))


static func plan_of(ch_id: String) -> Dictionary:
	return PLANS.get(ch_id, {})


static func loan_tag(trip: int, slot: String) -> String:
	return "t%d:%s" % [trip, slot]


#region building the copy
## The recommended layout for [param ch] on trip [param trip]: three loan bags, the character's fixed items at their
## own spots, the board mask. [param owned] = the player's own bags offered for a swap, [{uid, id}] (a copy; never
## written back). Unknown characters give an empty dictionary.
static func fresh(ch: CharacterDef, trip: int = 1, owned: Array = []) -> Dictionary:
	if ch == null or not PLANS.has(String(ch.id)):
		return {}
	var s := {"v": 1, "ch": String(ch.id), "trip": trip, "phase": PREP, "size": ch.board_size,
		"mask": ch.board_mask.duplicate(), "bags": [], "off": [], "own": [], "items": [], "hist": [],
		"next": LOAN_UID + 1 + maxi(0, trip - 1) * TRIP_SPAN}
	for row in PLANS[String(ch.id)]["bags"]:
		(s["bags"] as Array).append({"uid": _take_uid(s), "id": row[1], "at": row[2], "rot": 0, "slot": row[0],
			"kind": LOAN, "loan": loan_tag(trip, row[0])})
	for f in ch.fixed_items:
		if f == null:
			continue
		(s["items"] as Array).append({"uid": _take_uid(s), "id": f.id, "at": f.origin, "rot": f.rot, "src": PIN,
			"movable": f.movable, "home": f.origin})
	for o in owned:
		(s["own"] as Array).append({"uid": int(o["uid"]), "id": StringName(o["id"]), "kind": OWN})
	return s


static func _take_uid(s: Dictionary) -> int:
	var n := int(s["next"])
	s["next"] = n + 1
	return n


## Everything but the undo history, for a snapshot or a comparison.
static func core_of(s: Dictionary) -> Dictionary:
	var c := s.duplicate(true)
	c.erase("hist")
	return c


## A real board for the state: mask, fixed items standing on their own base, bags, fixed items standing on bags (only
## after the run starts), sample items. {"board", "insts": {uid: ItemInstance}, "bad": [{uid, kind}]} — a bad entry is
## one the real board would not take.
static func board_of(s: Dictionary, db: ItemDatabase) -> Dictionary:
	var size: Vector2i = s["size"]
	var b := GridInventory.new(size, BOARD_ID, true)
	var insts := {}
	var bad: Array = []
	b.begin_batch()
	for c in s["mask"]:
		b.set_blocked(c, true)
	var bag_cells := {}
	for e in s["bags"]:
		var d := db.get_def(StringName(e["id"])) if db != null else null
		if d != null:
			for c in d.cells_rotated(int(e["rot"])):
				bag_cells[(e["at"] as Vector2i) + c] = true
	var late: Array = []
	for e in s["items"]:
		if String(e["src"]) != PIN:
			continue
		var on_bag := false
		var d := db.get_def(StringName(e["id"])) if db != null else null
		if d != null:
			for c in d.cells_rotated(int(e["rot"])):
				on_bag = on_bag or bag_cells.has((e["at"] as Vector2i) + c)
		if on_bag:
			late.append(e)
		else:
			_put(b, e, db, insts, bad, s)
	for e in s["bags"]:
		_put(b, e, db, insts, bad, s)
	for e in late:
		_put(b, e, db, insts, bad, s)
	for e in s["items"]:
		if String(e["src"]) != PIN:
			_put(b, e, db, insts, bad, s)
	b.end_batch()
	return {"board": b, "insts": insts, "bad": bad}


static func _put(b: GridInventory, e: Dictionary, db: ItemDatabase, insts: Dictionary, bad: Array, s: Dictionary) -> void:
	var d := db.get_def(StringName(e["id"])) if db != null else null
	if d == null:
		bad.append({"uid": int(e["uid"]), "kind": WHY_NO_DEF})
		return
	var inst := ItemInstance.new()
	inst.uid = int(e["uid"])
	inst.def = d
	inst.rotation = int(e["rot"])
	if e.get("src", "") == PIN:
		inst.set_pinned(true, bool(e.get("movable", false)) and String(s["phase"]) == RUN)
	if insts.has(inst.uid) or not b.place(inst, e["at"], int(e["rot"])):
		bad.append({"uid": inst.uid, "kind": WHY_CANT})
		return
	insts[inst.uid] = inst
#endregion


#region checking a layout cell by cell
## The hand check of every bag in the state, without the real board: each cell in bounds, not a missing cell, not under
## another bag, not on a fixed item's own base; the definition a bag of the planned size and cell count; the uid used
## once; a loan bag tagged for this trip and slot, an own bag one of the offered own bags. Then the same state on the
## real board, so the two can be compared.
## {"ok", "rows": [{slot, id, kind, loan, at, rot, cells, problems: [{why, cell, with}]}], "covered", "real_ok", "real_bad"}
static func audit(s: Dictionary, db: ItemDatabase) -> Dictionary:
	var size: Vector2i = s["size"]
	var mask := {}
	for c in s["mask"]:
		mask[c] = true
	var plan := plan_of(String(s["ch"]))
	var plan_rows := {}
	for row in plan.get("bags", []):
		plan_rows[row[0]] = row
	var pin_cells := {}
	for e in s["items"]:
		if String(e["src"]) != PIN:
			continue
		var d := db.get_def(StringName(e["id"])) if db != null else null
		if d == null:
			continue
		var on_bag := String(s["phase"]) == RUN and _pin_on_bag(s, e, db)
		if not on_bag:
			for c in d.cells_rotated(int(e["rot"])):
				pin_cells[(e["at"] as Vector2i) + c] = true
	var seen_uid := {}
	for list in [s["bags"], s["off"], s["own"], s["items"]]:
		for e in list:
			seen_uid[int(e["uid"])] = int(seen_uid.get(int(e["uid"]), 0)) + 1
	var own_uids := {}
	for e in s["own"]:
		own_uids[int(e["uid"])] = true
	var taken := {}
	var rows: Array = []
	var ok := true
	for e in s["bags"]:
		var problems: Array = []
		var cells: Array = []
		var d := db.get_def(StringName(e["id"])) if db != null else null
		if d == null:
			problems.append({"why": WHY_NO_DEF})
		elif not d.is_bag:
			problems.append({"why": WHY_NOT_BAG})
		else:
			var row: Array = plan_rows.get(String(e["slot"]), [])
			if not row.is_empty() and (d.shape.size_rotated(0) != row[3] or d.cell_count() != int(row[4])):
				problems.append({"why": WHY_SHAPE})
			for c in d.cells_rotated(int(e["rot"])):
				var p: Vector2i = (e["at"] as Vector2i) + c
				cells.append(p)
				if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y:
					problems.append({"why": WHY_OUT, "cell": p})
				elif mask.has(p):
					problems.append({"why": WHY_BLOCKED, "cell": p})
				elif taken.has(p):
					problems.append({"why": WHY_OVERLAP, "cell": p, "with": taken[p]})
				elif pin_cells.has(p):
					problems.append({"why": WHY_PINNED, "cell": p})
				if not taken.has(p):
					taken[p] = String(e["slot"])
		if int(seen_uid.get(int(e["uid"]), 0)) > 1:
			problems.append({"why": WHY_DUP})
		if String(e["kind"]) == LOAN and String(e.get("loan", "")) != loan_tag(int(s["trip"]), String(e["slot"])):
			problems.append({"why": WHY_IDENTITY})
		elif String(e["kind"]) == OWN and (String(e.get("loan", "")) != "" or not _own_known(s, int(e["uid"]))):
			problems.append({"why": WHY_IDENTITY})
		elif not String(e["kind"]) in [LOAN, OWN]:
			problems.append({"why": WHY_IDENTITY})
		ok = ok and problems.is_empty()
		rows.append({"slot": String(e["slot"]), "id": StringName(e["id"]), "kind": String(e["kind"]),
			"loan": String(e.get("loan", "")), "at": e["at"], "rot": int(e["rot"]), "cells": cells, "problems": problems})
	var covered := 0
	for p in taken:
		var v: Vector2i = p
		if v.x >= 0 and v.y >= 0 and v.x < size.x and v.y < size.y and not mask.has(v):
			covered += 1
	var real := board_of(s, db)
	var real_bad: Array = real["bad"]
	return {"ok": ok, "rows": rows, "covered": covered, "real_ok": real_bad.is_empty(), "real_bad": real_bad}


## An own bag is one the copy was offered (still in the pool or already swapped in), never a loan uid.
static func _own_known(s: Dictionary, uid: int) -> bool:
	for e in s.get("own_seen", []):
		if int(e) == uid:
			return true
	for e in s["own"]:
		if int(e["uid"]) == uid:
			return true
	return false


static func _pin_on_bag(s: Dictionary, pin: Dictionary, db: ItemDatabase) -> bool:
	var d := db.get_def(StringName(pin["id"]))
	if d == null:
		return false
	var mine := {}
	for c in d.cells_rotated(int(pin["rot"])):
		mine[(pin["at"] as Vector2i) + c] = true
	for e in s["bags"]:
		var bd := db.get_def(StringName(e["id"]))
		if bd == null:
			continue
		for c in bd.cells_rotated(int(e["rot"])):
			if mine.has((e["at"] as Vector2i) + c):
				return true
	return false
#endregion


#region room
## What the bags hold, counted by hand and on the real board. raw = cells under a bag (each counted once), used = of
## those, cells an item sits on, free = raw - used (the cells Hide counts; they need not touch), board = the whole
## board, base = cells a fixed item stands on by its own base (not bag room). per_bag = {slot: [raw, free]}.
## real_free = the real board's free bag cells, which must equal free.
static func room(s: Dictionary, db: ItemDatabase) -> Dictionary:
	var size: Vector2i = s["size"]
	var under := {}
	var per_bag := {}
	for e in s["bags"]:
		var d := db.get_def(StringName(e["id"]))
		if d == null or not d.is_bag:
			continue
		var n := 0
		for c in d.cells_rotated(int(e["rot"])):
			var p: Vector2i = (e["at"] as Vector2i) + c
			if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y or (s["mask"] as Array).has(p) or under.has(p):
				continue
			under[p] = String(e["slot"])
			n += 1
		per_bag[String(e["slot"])] = [n, n]
	var used := {}
	var base := 0
	for e in s["items"]:
		var d := db.get_def(StringName(e["id"]))
		if d == null:
			continue
		for c in d.cells_rotated(int(e["rot"])):
			var p: Vector2i = (e["at"] as Vector2i) + c
			if under.has(p) and not used.has(p):
				used[p] = true
				var pb: Array = per_bag[under[p]]
				pb[1] = int(pb[1]) - 1
			elif not under.has(p):
				base += 1
	var free_cells: Array = []
	for y in size.y:
		for x in size.x:
			var p := Vector2i(x, y)
			if under.has(p) and not used.has(p):
				free_cells.append(p)
	var real := board_of(s, db)
	var rb: GridInventory = real["board"]
	return {"raw": under.size(), "used": used.size(), "free": free_cells.size(), "free_cells": free_cells,
		"board": size.x * size.y, "base": base, "per_bag": per_bag, "real_free": rb.free_cell_count()}
#endregion


#region steps on the copy
static func _refuse(s: Dictionary, why: String, note: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "note": note}


static func _done(before: Dictionary, after: Dictionary, note: Dictionary = {}) -> Dictionary:
	var hist: Array = (before.get("hist", []) as Array).duplicate(true)
	hist.append(core_of(before))
	while hist.size() > HIST_MAX:
		hist.pop_front()
	after["hist"] = hist
	return {"ok": true, "why": "", "state": after, "note": note}


static func _slot_at(s: Dictionary, list: String, slot: String) -> int:
	var arr: Array = s[list]
	for i in arr.size():
		if String((arr[i] as Dictionary).get("slot", "")) == slot:
			return i
	return -1


static func _item_at(s: Dictionary, uid: int) -> int:
	var arr: Array = s["items"]
	for i in arr.size():
		if int((arr[i] as Dictionary)["uid"]) == uid:
			return i
	return -1


## Write the real board's positions back into a copy of the state (bags and items that moved).
static func _read_back(s: Dictionary, real: Dictionary) -> Dictionary:
	var out := core_of(s)
	var insts: Dictionary = real["insts"]
	for list in ["bags", "items"]:
		for e in out[list]:
			var inst: ItemInstance = insts.get(int(e["uid"]), null)
			if inst != null:
				e["at"] = inst.origin
				e["rot"] = inst.rotation
	return out


## Find new spots, on the board as it is, for [param uids] (taken off already). Rows in uid order, first fit, own
## rotation first. {"moves": [{uid, id, from, to, rot}], "stuck": [{uid, id}]}; the board keeps what fitted.
static func _rehome(b: GridInventory, insts: Dictionary, uids: Array) -> Dictionary:
	var moves: Array = []
	var stuck: Array = []
	var order := uids.duplicate()
	order.sort()
	for uid in order:
		var inst: ItemInstance = insts[uid]
		var from := inst.origin
		var fit := b.find_first_fit(inst.def, true)
		if fit["found"] and b.place(inst, fit["origin"], int(fit["rotation"])):
			moves.append({"uid": uid, "id": inst.def.id, "from": from, "to": inst.origin, "rot": inst.rotation})
		else:
			stuck.append({"uid": uid, "id": inst.def.id})
	return {"moves": moves, "stuck": stuck}


## What taking bag [param slot] off the board would do: where each thing inside it (and anything lying across it)
## would go. Nothing changes. {"ok", "why", "moves", "stuck"}.
static func unload_preview(s: Dictionary, db: ItemDatabase, slot: String) -> Dictionary:
	var r := _unload(s, db, slot)
	return {"ok": r["ok"], "why": r["why"], "moves": r["note"].get("moves", []), "stuck": r["note"].get("stuck", [])}


## Take bag [param slot] off the copy. What was inside must find another spot on the board first; if anything has no
## spot the step is refused (no_room, with the stuck items) and the layout and contents stay as they were. A loan bag
## goes to "off" (not carried this trip), an own bag back to the offered own bags.
static func unload(s: Dictionary, db: ItemDatabase, slot: String) -> Dictionary:
	return _unload(s, db, slot)


static func _unload(s: Dictionary, db: ItemDatabase, slot: String) -> Dictionary:
	if String(s["phase"]) != PREP:
		return _refuse(s, WHY_NOT_PREP)
	var i := _slot_at(s, "bags", slot)
	if i < 0:
		return _refuse(s, WHY_NO_SLOT)
	var real := board_of(s, db)
	var b: GridInventory = real["board"]
	var bag_uid := int((s["bags"][i] as Dictionary)["uid"])
	var payload := b.detach_bag(bag_uid)
	if payload.is_empty():
		return _refuse(s, WHY_NO_SLOT)
	var loose: Array = []
	for inst in payload["contents"]:
		loose.append((inst as ItemInstance).uid)
	for st in payload["straddlers"]:
		loose.append((st["inst"] as ItemInstance).uid)
	var r := _rehome(b, real["insts"], loose)
	if not (r["stuck"] as Array).is_empty():
		return _refuse(s, WHY_NO_ROOM, r)
	var after := _read_back(s, real)
	var e: Dictionary = after["bags"][i]
	(after["bags"] as Array).remove_at(i)
	if String(e["kind"]) == LOAN:
		(after["off"] as Array).append({"uid": e["uid"], "id": e["id"], "slot": e["slot"], "kind": LOAN, "loan": e["loan"]})
	else:
		(after["own"] as Array).append({"uid": e["uid"], "id": e["id"], "kind": OWN})
	return _done(s, after, r)


## Put an unloaded loan bag back, at [param at] / [param rot] or, with at null, at its planned spot.
static func put_back(s: Dictionary, db: ItemDatabase, slot: String, at = null, rot: int = 0) -> Dictionary:
	if String(s["phase"]) != PREP:
		return _refuse(s, WHY_NOT_PREP)
	var i := _slot_at(s, "off", slot)
	if i < 0:
		return _refuse(s, WHY_NOT_OFF)
	var e: Dictionary = (s["off"][i] as Dictionary).duplicate(true)
	var spot: Vector2i = at if at != null else _plan_spot(String(s["ch"]), slot)
	var after := core_of(s)
	(after["off"] as Array).remove_at(i)
	e["at"] = spot
	e["rot"] = rot
	(after["bags"] as Array).append(e)
	return _check_step(s, after, db, {"slot": slot, "at": spot})


static func _plan_spot(ch: String, slot: String) -> Vector2i:
	for row in plan_of(ch).get("bags", []):
		if String(row[0]) == slot:
			return row[2]
	return Vector2i(-1, -1)


## A finished candidate state is taken only if every bag passes the hand check and the real board takes everything.
static func _check_step(before: Dictionary, after: Dictionary, db: ItemDatabase, note: Dictionary) -> Dictionary:
	var a := audit(after, db)
	if not a["ok"] or not a["real_ok"]:
		note["audit"] = a["rows"]
		return _refuse(before, _first_why(a), note)
	return _done(before, after, note)


## The first reason the hand check gives, or cant_place when only the real board refused.
static func _first_why(a: Dictionary) -> String:
	for row in a["rows"]:
		for p in row["problems"]:
			return String(p["why"])
	return WHY_CANT


## Swap the loan bag in [param slot] for one of the player's own bags of the same kind: same spot, same turn, the
## contents stay where they are. The loan bag goes to "off". Only a loan can be swapped out this way, and only for an
## offered own bag of the same item id.
static func swap_own(s: Dictionary, db: ItemDatabase, slot: String, own_uid: int) -> Dictionary:
	if String(s["phase"]) != PREP:
		return _refuse(s, WHY_NOT_PREP)
	var i := _slot_at(s, "bags", slot)
	if i < 0:
		return _refuse(s, WHY_NO_SLOT)
	var loan: Dictionary = s["bags"][i]
	if String(loan["kind"]) != LOAN:
		return _refuse(s, WHY_NOT_LOAN)
	var j := -1
	for k in (s["own"] as Array).size():
		if int((s["own"][k] as Dictionary)["uid"]) == own_uid:
			j = k
	if j < 0:
		return _refuse(s, WHY_NO_OWN)
	var own: Dictionary = s["own"][j]
	if StringName(own["id"]) != StringName(loan["id"]):
		return _refuse(s, WHY_OTHER_DEF)
	var after := core_of(s)
	(after["own"] as Array).remove_at(j)
	var seen: Array = after.get("own_seen", [])
	seen.append(own_uid)
	after["own_seen"] = seen
	(after["off"] as Array).append({"uid": loan["uid"], "id": loan["id"], "slot": loan["slot"], "kind": LOAN,
		"loan": loan["loan"]})
	after["bags"][i] = {"uid": own_uid, "id": own["id"], "at": loan["at"], "rot": loan["rot"], "slot": loan["slot"],
		"kind": OWN, "loan": ""}
	return _check_step(s, after, db, {"slot": slot, "own": own_uid, "loan": loan["uid"]})


## Move a bag (with what is inside it) to [param at] / [param rot]. Things lying across it must find a new spot.
static func move_bag(s: Dictionary, db: ItemDatabase, slot: String, at: Vector2i, rot: int = 0) -> Dictionary:
	if String(s["phase"]) != PREP:
		return _refuse(s, WHY_NOT_PREP)
	var i := _slot_at(s, "bags", slot)
	if i < 0:
		return _refuse(s, WHY_NO_SLOT)
	var real := board_of(s, db)
	var b: GridInventory = real["board"]
	var payload := b.detach_bag(int((s["bags"][i] as Dictionary)["uid"]))
	if payload.is_empty():
		return _refuse(s, WHY_NO_SLOT)
	var rep := b.attach_bag_shedding(payload, at, rot)
	if not rep["ok"]:
		var probe := core_of(s)
		probe["bags"][i]["at"] = at
		probe["bags"][i]["rot"] = rot
		return _refuse(s, _first_why(audit(probe, db)), {"slot": slot, "at": at})
	var fallen: Array = []
	for inst in rep["fallen"]:
		fallen.append((inst as ItemInstance).uid)
	var r := _rehome(b, real["insts"], fallen)
	if not (r["stuck"] as Array).is_empty():
		return _refuse(s, WHY_NO_ROOM, r)
	return _done(s, _read_back(s, real), r)


## Move an item. A fixed item stays where it is before setting out; once the run starts a movable one may stand on a
## bag (then it takes one of that bag's cells). Sample items go wherever the board takes them.
static func move_item(s: Dictionary, db: ItemDatabase, uid: int, at: Vector2i, rot: int = 0) -> Dictionary:
	var i := _item_at(s, uid)
	if i < 0:
		return _refuse(s, WHY_NO_ITEM)
	var e: Dictionary = s["items"][i]
	if String(e["src"]) == PIN and (String(s["phase"]) != RUN or not bool(e.get("movable", false))):
		return _refuse(s, WHY_FIXED)
	var real := board_of(s, db)
	var b: GridInventory = real["board"]
	var inst: ItemInstance = real["insts"].get(uid, null)
	if inst == null or not b.can_place_item(inst, at, rot):
		return _refuse(s, WHY_CANT, {"uid": uid, "at": at})
	b.remove(uid)
	b.place(inst, at, rot)
	return _done(s, _read_back(s, real), {"uid": uid, "from": e["at"], "to": at})


## Add a sample start item (practice only: a stand-in for supplies or a preset, never read from either). [param src]
## is kept on the item (kit, own = carried in, field = found on the way); [param uid] > 0 keeps a given uid.
static func add_kit(s: Dictionary, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0, src: String = KIT,
		uid: int = 0) -> Dictionary:
	if db == null or db.get_def(id) == null:
		return _refuse(s, WHY_NO_DEF)
	var after := core_of(s)
	if uid <= 0:
		uid = _take_uid(after)
	(after["items"] as Array).append({"uid": uid, "id": id, "at": at, "rot": rot, "src": src, "movable": true})
	var real := board_of(after, db)
	if not (real["bad"] as Array).is_empty():
		return _refuse(s, WHY_CANT, {"id": id, "at": at})
	return _done(s, after, {"uid": uid})


## Back to the planned layout: every loan bag of this trip at its spot, own bags back to the offered pool. Items stay
## where they are when that spot is still a free bag cell; otherwise they find a new spot; if any has none the step is
## refused (no_room) and nothing changes. Fixed items are not touched.
static func restore(s: Dictionary, db: ItemDatabase) -> Dictionary:
	if String(s["phase"]) != PREP:
		return _refuse(s, WHY_NOT_PREP)
	var after := core_of(s)
	var loans := {}
	for list in ["bags", "off"]:
		for e in after[list]:
			if String(e["kind"]) == LOAN:
				loans[String(e["slot"])] = e
			elif list == "bags":
				(after["own"] as Array).append({"uid": e["uid"], "id": e["id"], "kind": OWN})
	var bags: Array = []
	for row in plan_of(String(s["ch"]))["bags"]:
		var e: Dictionary = loans.get(String(row[0]), {})
		if e.is_empty():
			continue
		bags.append({"uid": e["uid"], "id": e["id"], "at": row[2], "rot": 0, "slot": row[0], "kind": LOAN,
			"loan": e["loan"]})
	after["bags"] = bags
	after["off"] = []
	var kept: Array = []
	var loose: Array = []
	for e in after["items"]:
		if String(e["src"]) == PIN:
			kept.append(e)
	for e in after["items"]:
		if String(e["src"]) != PIN:
			loose.append(e)
	after["items"] = kept
	var stay: Array = []
	var move: Array = []
	for e in loose:
		var probe := after.duplicate(true)
		(probe["items"] as Array).append(e)
		for x in stay:
			(probe["items"] as Array).append(x)
		if (board_of(probe, db)["bad"] as Array).is_empty():
			stay.append(e)
		else:
			move.append(e)
	for e in stay:
		(after["items"] as Array).append(e)
	var real := board_of(after, db)
	var b: GridInventory = real["board"]
	var uids: Array = []
	for e in move:
		var inst := ItemInstance.new()
		inst.uid = int(e["uid"])
		inst.def = db.get_def(StringName(e["id"]))
		inst.rotation = int(e["rot"])
		inst.origin = e["at"]
		real["insts"][inst.uid] = inst
		uids.append(inst.uid)
		var copy: Dictionary = e.duplicate(true)
		(after["items"] as Array).append(copy)
	var r := _rehome(b, real["insts"], uids)
	if not (r["stuck"] as Array).is_empty():
		return _refuse(s, WHY_NO_ROOM, r)
	var done := _read_back(after, real)
	return _check_step(s, done, db, r)


## Put [param id] at the first spot the board takes (rows first, own turn first), keeping [param src].
static func add_fit(s: Dictionary, db: ItemDatabase, id: StringName, src: String, uid: int = 0) -> Dictionary:
	var d := db.get_def(id) if db != null else null
	if d == null:
		return _refuse(s, WHY_NO_DEF)
	var real := board_of(s, db)
	var fit := (real["board"] as GridInventory).find_first_fit(d, true)
	if not fit["found"]:
		return _refuse(s, WHY_CANT, {"id": id})
	return add_kit(s, db, id, fit["origin"], int(fit["rotation"]), src, uid)


## Take an item off the copy (sent home, used up): {"ok", "state", "note": {"item": the entry}}. Fixed items stay.
static func take_item(s: Dictionary, uid: int) -> Dictionary:
	var i := _item_at(s, uid)
	if i < 0:
		return _refuse(s, WHY_NO_ITEM)
	if String((s["items"][i] as Dictionary)["src"]) == PIN:
		return _refuse(s, WHY_FIXED)
	var after := core_of(s)
	var e: Dictionary = (after["items"] as Array).pop_at(i)
	return _done(s, after, {"item": e})


## On the way: leave an empty bag on the map. It is gone for this trip ("ground"); a bag with anything in it or across
## it stays on.
static func drop_bag(s: Dictionary, db: ItemDatabase, slot: String) -> Dictionary:
	if String(s["phase"]) != RUN:
		return _refuse(s, WHY_NOT_RUN)
	var i := _slot_at(s, "bags", slot)
	if i < 0:
		return _refuse(s, WHY_NO_SLOT)
	var real := board_of(s, db)
	var b: GridInventory = real["board"]
	if b.is_bag_with_contents(int((s["bags"][i] as Dictionary)["uid"])):
		return _refuse(s, WHY_NOT_EMPTY)
	var after := core_of(s)
	var e: Dictionary = (after["bags"] as Array).pop_at(i)
	var ground: Array = after.get("ground", [])
	ground.append(e)
	after["ground"] = ground
	return _done(s, after, {"bag": e})


## The run starts on this copy: fixed items that may move can now move (Marcus' phalera onto a bag). Bag steps close.
static func enter_run(s: Dictionary) -> Dictionary:
	if String(s["phase"]) != PREP:
		return _refuse(s, WHY_NOT_PREP)
	var after := core_of(s)
	after["phase"] = RUN
	return _done(s, after)


static func undo(s: Dictionary) -> Dictionary:
	var hist: Array = s.get("hist", [])
	if hist.is_empty():
		return _refuse(s, WHY_NOTHING)
	var back: Dictionary = (hist.back() as Dictionary).duplicate(true)
	var rest := hist.duplicate(true)
	rest.pop_back()
	back["hist"] = rest
	return {"ok": true, "why": "", "state": back, "note": {}}
#endregion


#region reading
## The grid as text, one row per board row: a bag's slot letter on its free cells, lower case where an item sits in
## it, M for a fixed item, # for a missing cell, . for a cell no bag covers.
static func diagram(s: Dictionary, db: ItemDatabase) -> PackedStringArray:
	var size: Vector2i = s["size"]
	var grid: Array = []
	for y in size.y:
		var row: Array = []
		for x in size.x:
			row.append("#" if (s["mask"] as Array).has(Vector2i(x, y)) else ".")
		grid.append(row)
	for e in s["bags"]:
		var d := db.get_def(StringName(e["id"]))
		if d == null:
			continue
		for c in d.cells_rotated(int(e["rot"])):
			var p: Vector2i = (e["at"] as Vector2i) + c
			if p.x >= 0 and p.y >= 0 and p.x < size.x and p.y < size.y:
				grid[p.y][p.x] = String(e["slot"])
	for e in s["items"]:
		var d := db.get_def(StringName(e["id"]))
		if d == null:
			continue
		for c in d.cells_rotated(int(e["rot"])):
			var p: Vector2i = (e["at"] as Vector2i) + c
			if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y:
				continue
			if String(e["src"]) == PIN:
				grid[p.y][p.x] = "M"
			else:
				grid[p.y][p.x] = String(grid[p.y][p.x]).to_lower() if String(grid[p.y][p.x]) != "." else "?"
	var out := PackedStringArray()
	for row in grid:
		out.append("".join(PackedStringArray(row)))
	return out


## Which bags leave with the player and which are returned at once, by identity: loan bags by their loan tag, own bags
## by uid. Never by item id (an own bag of the same kind is not a loan).
static func carried(s: Dictionary) -> Dictionary:
	var loans: Array = []
	var owns: Array = []
	var left: Array = []
	for e in s["bags"]:
		if String(e["kind"]) == LOAN:
			loans.append({"uid": e["uid"], "loan": e["loan"], "slot": e["slot"]})
		else:
			owns.append({"uid": e["uid"], "id": e["id"]})
	for e in s["off"]:
		left.append({"uid": e["uid"], "loan": e["loan"], "slot": e["slot"]})
	var ground: Array = []
	for e in s.get("ground", []):
		ground.append({"uid": e["uid"], "loan": e.get("loan", ""), "slot": e["slot"], "kind": e["kind"]})
	return {"loans": loans, "owns": owns, "left": left, "ground": ground}
#endregion

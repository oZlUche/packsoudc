## P07-T11 A1: swap back to your own bag and keep the same goods (an optional challenge on the L2-18 loan bags).
##
## Brutus, an old save copied ([P07LoanLayoutTrip] account, first trip opened): a 9x6 board with three lent bags of
## this trip, leather A at (0,1), leather B at (3,1), small C at (6,1) (22 cells); his bag rack holds the old save's two
## first-gift leather bags (own bags, numbered 1 and 2 in rack order). Built for the challenge (constructed input, said
## so on the page): the warehouse's shortsword lies across A and B from (2,1) to (4,1), the warehouse's salve sits in C
## at (6,1). 22 - 4 = 18 free cells, counted by hand and on the real board.
##
## Goal: B becomes one of the own leather bags, A and C stay lent, the same goods stay on the board (the same
## instances, the same count), the shortsword lies across A and B in the end, and the free cells do not drop below 18.
## Either own bag passes; swapping in place passes, and so does moving the sword into A, swapping B, then laying it
## across again.
##
## Every step goes through [P07LoanLayout] (swap_own, move_item, unload, put_back, restore, undo) on the copy; the
## check reads its audit (slots, loan tags, ownership, the real board) and room. Nothing here writes the original
## modules, presets, the warehouse, the rack, saves or the item counter; nothing random is drawn. The lent B swapped
## out goes back to the preparation page this trip (not carried); it is not a bag taken back on leaving.
##
## Each step returns {"ok", "why", "state", "note"}; a refused step returns the state it was given, unchanged.
class_name P07TrialPacking
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")

const CH := "brutus"
const SWORD := &"shortsword"
const SALVE := &"salve"
## Warehouse numbers in the old-save account (P07LoanLayoutTrip.account: two first-gift bags 9001 and 9002, then the
## sample warehouse items in order: shortsword 9003, salve 9004, bandage 9005, ration 9006)
const SWORD_UID := 9003
const SALVE_UID := 9004
const SWORD_AT := Vector2i(2, 1)
## Turn 1 lays the shortsword flat (three cells in a row)
const SWORD_ROT := 1
const SALVE_AT := Vector2i(6, 1)
const NEED_FREE := 18
const TARGET := "B"
const KEEP := ["A", "C"]
const SLOTS := ["A", "B", "C"]
## The sword's spot inside A alone (turned flat on A's top row) and its spot inside B alone
const SWORD_IN_A := Vector2i(0, 1)
const SWORD_IN_B := Vector2i(3, 1)

const S_SWAP := "swap"
## A2: the same start with every bag cell taken (constructed warehouse goods fill A, B and C; a bought small bag waits
## on the rack as own bag 3). Taking a bag off finds no spot for what is inside; swapping in place still works.
const S_FULL := "full"
const ORDER := [S_SWAP, S_FULL]
## The full sample's fillers: [id, anchor, turn]. Bandage 9005 and ration 9006 are the account's own warehouse items;
## the others are added to the warehouse copy first (constructed, numbered on from the account's counter), so leaving
## brings back exactly what set out.
const FILL := [[&"copper_ingot", Vector2i(0, 1), 0], [&"beast_hide", Vector2i(0, 2), 0], [&"ration", Vector2i(5, 1), 0],
	[&"chain_mail", Vector2i(3, 2), 0], [&"bandage", Vector2i(7, 1), 0], [&"copper_ingot", Vector2i(6, 2), 0]]
const BOUGHT := &"bag_small"

## What still keeps the goal from being met, in this order
const G_LAYOUT := "layout"
const G_GOODS := "goods"
const G_B_OFF := "b_off"
const G_B_LOAN := "b_loan"
const G_KEEP := "keep"
const G_SWORD := "sword"
const G_ROOM := "room"
const GAPS := [G_LAYOUT, G_GOODS, G_B_OFF, G_B_LOAN, G_KEEP, G_SWORD, G_ROOM]
const HINT_MAX := 2

static var _db: ItemDatabase = null


#region facts
static func db() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


static func character() -> CharacterDef:
	return load("res://data/characters/%s.tres" % CH) as CharacterDef


## The cells a thing covers on the board: its definition's cells turned by [param rot], from [param at].
static func cells_of(id: StringName, at: Vector2i, rot: int, items: ItemDatabase = null) -> Array:
	var d := (items if items != null else db()).get_def(id)
	var out: Array = []
	if d == null:
		return out
	for c in d.cells_rotated(rot):
		out.append(at + c)
	return out
#endregion


#region state
## The sample's start: the old-save account copy with the first trip's preparation page open, and the two constructed
## goods placed. The undo history starts empty (the construction is not a step of the player's).
static func fresh(sample: String = S_SWAP, items: ItemDatabase = null) -> Dictionary:
	if not sample in ORDER:
		return {}
	var d := items if items != null else db()
	var acc: Dictionary = T.account(character(), true)
	var made: Array = [{"uid": SWORD_UID, "id": SWORD, "at": SWORD_AT, "rot": SWORD_ROT, "src": "store"},
		{"uid": SALVE_UID, "id": SALVE, "at": SALVE_AT, "rot": 0, "src": "store"}]
	if sample == S_FULL:
		var bag_uid := _next_own(acc)
		(acc["rack"] as Array).append({"uid": bag_uid, "id": BOUGHT, "src": "bought"})
		(acc["bought"] as Array).append(bag_uid)
		for f in FILL:
			var uid := _store_uid(acc, StringName(f[0]), made)
			var src := "store"
			if uid == 0:
				uid = _next_own(acc)
				(acc["store"] as Array).append({"uid": uid, "id": StringName(f[0]), "src": L.SRC_OWN})
				src = "made"
			made.append({"uid": uid, "id": StringName(f[0]), "at": f[1], "rot": int(f[2]), "src": src})
	acc = T.open(acc)["acc"]
	var lay: Dictionary = acc["trip"]["lay"]
	for m in made:
		lay = L.add_kit(lay, d, StringName(m["id"]), m["at"], int(m["rot"]), L.SRC_OWN, int(m["uid"]))["state"]
	lay["hist"] = []
	acc["trip"]["lay"] = lay
	var s := {"v": 1, "sample": sample, "acc": acc, "made": made, "need": 0}
	s["need"] = int(L.room(lay, d)["free"])
	return s


static func _next_own(acc: Dictionary) -> int:
	var n := int(acc["next"])
	acc["next"] = n + 1
	return n


## The warehouse copy's item of [param id] not yet used by [param made] (0 = none left)
static func _store_uid(acc: Dictionary, id: StringName, made: Array) -> int:
	for e in acc["store"]:
		if StringName(e["id"]) == id and not made.any(func(m): return int(m["uid"]) == int(e["uid"])):
			return int(e["uid"])
	return 0


static func lay_of(s: Dictionary) -> Dictionary:
	return s["acc"]["trip"]["lay"]


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


## The same choice: the same bags, loan tags, goods and spots (the undo history aside).
static func same(a: Dictionary, b: Dictionary) -> bool:
	return L.core_of(lay_of(a)) == L.core_of(lay_of(b))


## The own bags on the rack copy, in rack order, each with its number: 1, 2 ... by instance number among the account's
## own bags (first gifts and bought ones), so a bag keeps its number however often it leaves and comes back.
static func rack(s: Dictionary) -> Array:
	var out: Array = []
	for e in s["acc"]["rack"]:
		out.append({"uid": int(e["uid"]), "id": StringName(e["id"]), "no": own_no(s, int(e["uid"]))})
	return out


static func _owns(s: Dictionary) -> Array:
	var all: Array = (s["acc"]["gift"] as Array) + (s["acc"].get("bought", []) as Array)
	all.sort()
	return all


static func own_no(s: Dictionary, uid: int) -> int:
	return _owns(s).find(uid) + 1


static func uid_of_no(s: Dictionary, no: int) -> int:
	var all := _owns(s)
	return int(all[no - 1]) if no >= 1 and no <= all.size() else 0
#endregion


#region steps
static func _wrap(s: Dictionary, r: Dictionary) -> Dictionary:
	if not r["ok"]:
		return {"ok": false, "why": String(r["why"]), "state": s, "note": r.get("note", {})}
	var out := copy(s)
	out["acc"]["trip"]["lay"] = r["state"]
	return {"ok": true, "why": "", "state": out, "note": r.get("note", {})}


## Swap the lent bag in [param slot] for own bag [param own_uid] (same kind only; the contents stay put).
static func swap(s: Dictionary, slot: String, own_uid: int, items: ItemDatabase = null) -> Dictionary:
	return _wrap(s, L.swap_own(lay_of(s), items if items != null else db(), slot, own_uid))


static func move(s: Dictionary, uid: int, at: Vector2i, rot: int, items: ItemDatabase = null) -> Dictionary:
	return _wrap(s, L.move_item(lay_of(s), items if items != null else db(), uid, at, rot))


static func unload(s: Dictionary, slot: String, items: ItemDatabase = null) -> Dictionary:
	return _wrap(s, L.unload(lay_of(s), items if items != null else db(), slot))


static func put_back(s: Dictionary, slot: String, items: ItemDatabase = null) -> Dictionary:
	return _wrap(s, L.put_back(lay_of(s), items if items != null else db(), slot))


static func restore(s: Dictionary, items: ItemDatabase = null) -> Dictionary:
	return _wrap(s, L.restore(lay_of(s), items if items != null else db()))


static func undo(s: Dictionary) -> Dictionary:
	return _wrap(s, L.undo(lay_of(s)))


## What swapping [param slot] for [param own_uid] would do, without doing it: refused with the reason, or which goods
## stay where they are, the other bags under them, and that the lent bag goes back to the preparation page.
static func swap_preview(s: Dictionary, slot: String, own_uid: int, items: ItemDatabase = null) -> Dictionary:
	var d := items if items != null else db()
	var r := swap(s, slot, own_uid, d)
	if not r["ok"]:
		return {"ok": false, "why": r["why"], "slot": slot, "own": own_uid}
	var lit := highlight(look(s, d), slot)
	var loan := _slot_entry(lay_of(s), slot)
	return {"ok": true, "why": "", "slot": slot, "own": own_uid, "no": own_no(s, own_uid), "stays": lit["items"],
		"carriers": lit["carriers"], "loan": int(loan.get("uid", 0)), "loan_tag": String(loan.get("loan", ""))}


## What taking [param slot] off would do (where each thing would go, or what has no spot). Nothing changes.
static func unload_preview(s: Dictionary, slot: String, items: ItemDatabase = null) -> Dictionary:
	return L.unload_preview(lay_of(s), items if items != null else db(), slot)


static func _slot_entry(lay: Dictionary, slot: String) -> Dictionary:
	for e in lay["bags"]:
		if String(e["slot"]) == slot:
			return e
	return {}
#endregion


#region the result
## Everything the page shows and the goal checks, read from the copy: each slot's bag (kind, uid, own number, loan
## tag, cells, the goods on it), the lent bags taken off (back to the preparation page), the rack, the goods with the
## bags under them, room by hand and on the real board, the audit (slots, tags, ownership, real board), the goods
## against the start, the gaps and whether the goal is met.
static func look(s: Dictionary, items: ItemDatabase = null) -> Dictionary:
	if s.is_empty():
		return {}
	var d := items if items != null else db()
	var lay := lay_of(s)
	var under := {}
	var slots: Array = []
	for slot in SLOTS:
		var e := _slot_entry(lay, slot)
		var row := {"slot": slot, "kind": "", "uid": 0, "id": &"", "no": 0, "loan": "", "at": Vector2i(-1, -1),
			"cells": [], "holds": []}
		if not e.is_empty():
			row["kind"] = String(e["kind"])
			row["uid"] = int(e["uid"])
			row["id"] = StringName(e["id"])
			row["no"] = own_no(s, int(e["uid"])) if String(e["kind"]) == L.OWN else 0
			row["loan"] = String(e.get("loan", ""))
			row["at"] = e["at"]
			row["cells"] = cells_of(StringName(e["id"]), e["at"], int(e["rot"]), d)
			for c in row["cells"]:
				under[c] = slot
		slots.append(row)
	var goods: Array = []
	for e in lay["items"]:
		if String(e["src"]) == L.PIN:
			continue
		var cells := cells_of(StringName(e["id"]), e["at"], int(e["rot"]), d)
		var on := PackedStringArray()
		for c in cells:
			var sl := String(under.get(c, ""))
			if sl != "" and not on.has(sl):
				on.append(sl)
		on.sort()
		goods.append({"uid": int(e["uid"]), "id": StringName(e["id"]), "at": e["at"], "rot": int(e["rot"]),
			"cells": cells, "on": on})
	goods.sort_custom(_by_uid)
	for row in slots:
		for g in goods:
			if (g["on"] as PackedStringArray).has(String(row["slot"])):
				(row["holds"] as Array).append(int(g["uid"]))
	var off: Array = []
	for e in lay["off"]:
		off.append({"slot": String(e["slot"]), "uid": int(e["uid"]), "loan": String(e["loan"])})
	var on_board := {}
	for e in lay["bags"]:
		on_board[int(e["uid"])] = String(e["slot"])
	var racks: Array = []
	for e in rack(s):
		racks.append({"uid": e["uid"], "id": e["id"], "no": e["no"], "on": String(on_board.get(int(e["uid"]), ""))})
	var rm := L.room(lay, d)
	var a := L.audit(lay, d)
	var start_goods := _goods_key(s["made"])
	var now_goods := _goods_key(goods)
	var r := {"sample": String(s["sample"]), "slots": slots, "off": off, "rack": racks, "goods": goods,
		"room": {"raw": int(rm["raw"]), "used": int(rm["used"]), "free": int(rm["free"]), "real_free": int(rm["real_free"])},
		"legal": bool(a["ok"]) and bool(a["real_ok"]), "audit": a["rows"], "real_bad": a["real_bad"],
		"goods_ok": start_goods == now_goods, "missing": _minus(start_goods, now_goods), "extra": _minus(now_goods, start_goods),
		"sword_on": _sword_on(goods), "need": int(s.get("need", NEED_FREE))}
	r["gaps"] = gaps_of(r)
	r["met"] = (r["gaps"] as Array).is_empty()
	return r


static func _by_uid(a: Dictionary, b: Dictionary) -> bool:
	return int(a["uid"]) < int(b["uid"])


## The goods as sorted "uid:id" keys (instances and count)
static func _goods_key(list: Array) -> Array:
	var out: Array = []
	for e in list:
		out.append("%d:%s" % [int(e["uid"]), String(e["id"])])
	out.sort()
	return out


static func _minus(a: Array, b: Array) -> Array:
	var out: Array = []
	for k in a:
		if not b.has(k):
			out.append(int(String(k).split(":")[0]))
	return out


static func _sword_on(goods: Array) -> String:
	for g in goods:
		if int(g["uid"]) == SWORD_UID:
			return "+".join(g["on"])
	return ""


static func slot_row(r: Dictionary, slot: String) -> Dictionary:
	for row in r["slots"]:
		if String(row["slot"]) == slot:
			return row
	return {}


## What keeps the goal from being met, in [constant GAPS] order: the layout the real board refuses, goods changed,
## B has no bag, B is still lent, A or C no longer lent, the sword not across A and B, fewer than 18 free cells.
static func gaps_of(r: Dictionary) -> Array:
	var out: Array = []
	if not bool(r["legal"]):
		out.append(G_LAYOUT)
	if not bool(r["goods_ok"]):
		out.append(G_GOODS)
	var b := slot_row(r, TARGET)
	if String(b["kind"]) == "":
		out.append(G_B_OFF)
	elif String(b["kind"]) == L.LOAN:
		out.append(G_B_LOAN)
	for slot in KEEP:
		if String(slot_row(r, slot)["kind"]) != L.LOAN:
			out.append(G_KEEP)
			break
	if String(r["sword_on"]) != "A+B":
		out.append(G_SWORD)
	if int(r["room"]["free"]) < int(r["need"]):
		out.append(G_ROOM)
	return out


## The slots among A and C that are no longer lent
static func keep_off(r: Dictionary) -> Array:
	var out: Array = []
	for slot in KEEP:
		if String(slot_row(r, slot)["kind"]) != L.LOAN:
			out.append(slot)
	return out


## Choosing [param slot] on the page lights the goods lying on it and the other bags that carry them too.
static func highlight(r: Dictionary, slot: String) -> Dictionary:
	var lit: Array = []
	var carriers := PackedStringArray()
	for g in r.get("goods", []):
		var on: PackedStringArray = g["on"]
		if not on.has(slot):
			continue
		lit.append(int(g["uid"]))
		for o in on:
			if o != slot and not carriers.has(o):
				carriers.append(o)
	carriers.sort()
	return {"slot": slot, "items": lit, "carriers": carriers}


## What the chosen layout changed against the start (shown once the player confirms): each slot's bag before / after;
## lent bags newly taken off (back to the preparation page this trip, never counted as taken back on leaving); own
## bags newly on the board; the goods (same instances and count?), the ones moved with the bags under them before /
## after; free cells before / after; legality; goal before / after.
static func compare(before: Dictionary, after: Dictionary) -> Dictionary:
	var slots: Array = []
	for slot in SLOTS:
		var b := slot_row(before, slot)
		var a := slot_row(after, slot)
		slots.append({"slot": slot, "from": _bag_brief(b), "to": _bag_brief(a),
			"changed": int(b["uid"]) != int(a["uid"])})
	var was_off := {}
	for e in before["off"]:
		was_off[int(e["uid"])] = true
	var back: Array = []
	for e in after["off"]:
		if not was_off.has(int(e["uid"])):
			back.append(e)
	var own_in: Array = []
	for e in after["rack"]:
		if String(e["on"]) != "" and not _rack_on(before, int(e["uid"])):
			own_in.append({"uid": e["uid"], "no": e["no"], "slot": e["on"]})
	var moved: Array = []
	var was := {}
	for g in before["goods"]:
		was[int(g["uid"])] = g
	for g in after["goods"]:
		var p: Dictionary = was.get(int(g["uid"]), {})
		if p.is_empty():
			continue
		if p["at"] != g["at"] or int(p["rot"]) != int(g["rot"]):
			moved.append({"uid": int(g["uid"]), "id": g["id"], "from": "+".join(p["on"]), "to": "+".join(g["on"]),
				"from_at": p["at"], "to_at": g["at"]})
	return {"slots": slots, "back": back, "own_in": own_in, "goods_same": _goods_key(before["goods"]) == _goods_key(after["goods"]),
		"missing": _minus(_goods_key(before["goods"]), _goods_key(after["goods"])),
		"extra": _minus(_goods_key(after["goods"]), _goods_key(before["goods"])), "moved": moved,
		"free": [int(before["room"]["free"]), int(after["room"]["free"])], "legal": bool(after["legal"]),
		"met": [bool(before["met"]), bool(after["met"])]}


static func _bag_brief(row: Dictionary) -> Dictionary:
	return {"kind": String(row["kind"]), "uid": int(row["uid"]), "no": int(row["no"]), "loan": String(row["loan"])}


static func _rack_on(r: Dictionary, uid: int) -> bool:
	for e in r["rack"]:
		if int(e["uid"]) == uid:
			return String(e["on"]) != ""
	return false


## Hints, never the answer and never a step: level 1 points at the bag or the item that does not fit the goal, one
## line per gap; level 2 adds how an in-place swap of the same kind differs from taking a bag off and placing things
## again (and, when the sword is the gap, that it must lie on two bags). Lines are {key, ...} for the page to word.
## Nothing once the goal is met.
static func hint(r: Dictionary, level: int) -> Array:
	var out: Array = []
	if r.is_empty() or bool(r.get("met", false)) or level <= 0:
		return out
	var gaps: Array = r["gaps"]
	for gap in gaps:
		match String(gap):
			G_LAYOUT:
				out.append({"key": "layout", "level": 1})
			G_GOODS:
				out.append({"key": "goods", "level": 1, "missing": r["missing"], "extra": r["extra"]})
			G_B_OFF:
				out.append({"key": "b_off", "level": 1, "slot": TARGET})
			G_B_LOAN:
				out.append({"key": "b_loan", "level": 1, "slot": TARGET, "uid": int(slot_row(r, TARGET)["uid"])})
			G_KEEP:
				out.append({"key": "keep", "level": 1, "slots": keep_off(r)})
			G_SWORD:
				out.append({"key": "sword", "level": 1, "uid": SWORD_UID, "on": String(r["sword_on"])})
			G_ROOM:
				out.append({"key": "room", "level": 1, "free": int(r["room"]["free"]), "need": int(r["need"])})
	if level < 2:
		return out
	if gaps.has(G_B_LOAN) or gaps.has(G_B_OFF) or gaps.has(G_KEEP) or gaps.has(G_ROOM):
		out.append({"key": "in_place", "level": 2})
		out.append({"key": "unload", "level": 2})
	if gaps.has(G_SWORD):
		out.append({"key": "bridge", "level": 2, "uid": SWORD_UID})
	return out


## A short signature of a look (for tests and the replay): "B=own1 sword=A+B free=18 met".
static func sig(r: Dictionary) -> String:
	var parts := PackedStringArray()
	for row in r["slots"]:
		var k := String(row["kind"])
		parts.append("%s=%s" % [row["slot"], "-" if k == "" else (k + (str(row["no"]) if k == L.OWN else ""))])
	parts.append("sword=" + String(r["sword_on"]))
	parts.append("free=%d" % int(r["room"]["free"]))
	parts.append("met" if bool(r["met"]) else ",".join(PackedStringArray(r["gaps"])))
	return " ".join(parts)
#endregion


#region the A1 table
## Each row: a name, the steps from the start ([op, ...]: swap slot own_no, move "sword" at rot, unload slot,
## put_back slot, undo, restore), the expected refusal of the last step ("" = all accepted), and the expected gaps.
const A1 := [
	{"name": "start", "steps": [], "refuse": "", "gaps": [G_B_LOAN]},
	{"name": "swap_b_1", "steps": [["swap", "B", 1]], "refuse": "", "gaps": []},
	{"name": "swap_b_2", "steps": [["swap", "B", 2]], "refuse": "", "gaps": []},
	{"name": "via_a", "steps": [["move", "sword", Vector2i(0, 1), 1], ["swap", "B", 1], ["move", "sword", Vector2i(2, 1), 1]],
		"refuse": "", "gaps": []},
	{"name": "swap_a", "steps": [["swap", "A", 1]], "refuse": "", "gaps": [G_B_LOAN, G_KEEP]},
	{"name": "sword_only", "steps": [["move", "sword", Vector2i(0, 1), 1]], "refuse": "", "gaps": [G_B_LOAN, G_SWORD]},
	{"name": "sword_left_a", "steps": [["move", "sword", Vector2i(0, 1), 1], ["swap", "B", 1]], "refuse": "",
		"gaps": [G_SWORD]},
	{"name": "sword_in_b", "steps": [["swap", "B", 2], ["move", "sword", Vector2i(3, 1), 1]], "refuse": "",
		"gaps": [G_SWORD]},
	{"name": "unload_b", "steps": [["unload", "B"]], "refuse": "", "gaps": [G_B_OFF, G_SWORD, G_ROOM]},
	{"name": "swap_c", "steps": [["swap", "C", 1]], "refuse": L.WHY_OTHER_DEF, "gaps": [G_B_LOAN]},
	{"name": "swap_b_then_a", "steps": [["swap", "B", 1], ["swap", "A", 2]], "refuse": "", "gaps": [G_KEEP]},
]


## Run [param steps] from the sample's start. {"state", "look", "refused": the last refusal's reason or "", "trail":
## [{step, ok, why}]}. A refused step leaves the state as it was and the run goes on.
static func run_steps(steps: Array, sample: String = S_SWAP, items: ItemDatabase = null) -> Dictionary:
	var d := items if items != null else db()
	var s := fresh(sample, d)
	var refused := ""
	var trail: Array = []
	for st in steps:
		var r := do_step(s, st, d)
		trail.append({"step": st, "ok": bool(r["ok"]), "why": String(r["why"])})
		refused = "" if r["ok"] else String(r["why"])
		s = r["state"]
	return {"state": s, "look": look(s, d), "refused": refused, "trail": trail}


static func do_step(s: Dictionary, st: Array, items: ItemDatabase = null) -> Dictionary:
	var d := items if items != null else db()
	match String(st[0]):
		"swap":
			return swap(s, String(st[1]), uid_of_no(s, int(st[2])), d)
		"move":
			var uid := SWORD_UID if String(st[1]) == "sword" else (SALVE_UID if String(st[1]) == "salve" else int(st[1]))
			return move(s, uid, st[2], int(st[3]), d)
		"unload":
			return unload(s, String(st[1]), d)
		"put_back":
			return put_back(s, String(st[1]), d)
		"undo":
			return undo(s)
		"restore":
			return restore(s, d)
	return {"ok": false, "why": L.WHY_NOTHING, "state": s, "note": {}}
#endregion

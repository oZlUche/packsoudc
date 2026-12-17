## P07-T12 A2: every legal landing cell of a start, worked out twice. The expected side is written by hand from the
## board alone (no circle data, no compiler): a cell is legal when it is on the board, not missing, and empty (the
## phalera stands on its own base, so a bag cell takes a free cell and a cell off the bags takes none); silver reaches
## the four neighbours, gold adds the four diagonals; a neighbour lights when a weapon-tagged piece that is not benched
## lies there (one entry per piece). The actual side is [method P07TrialHonor.point] (L2-20's view and the compiler's
## own lighting). [method diff] lists what one side has and the other has not.
class_name P07TrialHonorCells
extends RefCounted

const H := preload("res://core/run/faith/p07_trial_honor.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")

const FOUR := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
const DIAG := [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const GOLD_AT := 8


static func _empty_bag_cells(b: GridInventory) -> int:
	var n := 0
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			if not b.is_blocked(c) and b.bag_at(c) != GridInventory.EMPTY_UID and b.cell_uid(c) == GridInventory.EMPTY_UID:
				n += 1
	return n


## {cell: {"lit": [shorts, by uid], "free": n}} for every cell the phalera may move to (its own start left out)
static func expected(sample: String) -> Dictionary:
	var b := H.board(sample)
	var pin := H.pin_uid()
	var pts := int(H.POINTS[sample])
	var offs: Array = FOUR + (DIAG if pts >= GOLD_AT else [])
	var free0 := _empty_bag_cells(b)
	var home_on_bag := b.bag_at(S.PIN_AT) != GridInventory.EMPTY_UID
	var out := {}
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			if c == S.PIN_AT or b.is_blocked(c):
				continue
			var here := b.cell_uid(c)
			if here != GridInventory.EMPTY_UID and here != pin:
				continue
			var uids: Array = []
			for o in offs:
				var n: Vector2i = c + o
				if not b.in_bounds(n) or b.is_blocked(n):
					continue
				var u := b.cell_uid(n)
				if u == GridInventory.EMPTY_UID or u == pin or uids.has(u):
					continue
				var inst := b.get_item(u)
				if inst.def.has_tag(&"weapon") and not inst.is_benched():
					uids.append(u)
			uids.sort()
			var lit: Array = []
			for u in uids:
				lit.append(H.short_of(int(u), sample))
			var free := free0 - (1 if b.bag_at(c) != GridInventory.EMPTY_UID else 0) + (1 if home_on_bag else 0)
			out[c] = {"lit": lit, "free": free}
	return out


## The same cells from the trial itself: every cell [method P07TrialHonor.point] takes, with its lit shorts and free
static func actual(sample: String) -> Dictionary:
	var s := H.fresh(sample)
	var b := H.board(sample)
	var out := {}
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			if c == S.PIN_AT:
				continue
			var v := H.point(s, c)
			if not bool(v["ok"]):
				continue
			var uids: Array = H.P.lit_uids(v)
			uids.sort()
			var lit: Array = []
			for u in uids:
				lit.append(H.short_of(int(u), sample))
			out[c] = {"lit": lit, "free": int(v["free"])}
	return out


## {"cells": n expected, "only_expected": [cells], "only_actual": [cells], "differ": [{cell, want, got}]}
static func diff(sample: String) -> Dictionary:
	var want := expected(sample)
	var got := actual(sample)
	var only_e: Array = []
	var only_a: Array = []
	var differ: Array = []
	for c in want:
		if not got.has(c):
			only_e.append(c)
		elif str(want[c]) != str(got[c]):
			differ.append({"cell": c, "want": want[c], "got": got[c]})
	for c in got:
		if not want.has(c):
			only_a.append(c)
	only_e.sort()
	only_a.sort()
	return {"cells": want.size(), "only_expected": only_e, "only_actual": only_a, "differ": differ}


## The cells where both targets light and enough cells stay free (the expected side)
static func solutions(sample: String) -> Array:
	var out: Array = []
	var want := expected(sample)
	for c in want:
		var e: Dictionary = want[c]
		if (e["lit"] as Array).has("K3") and (e["lit"] as Array).has("K4") and int(e["free"]) >= H.NEED_FREE \
				and int(H.POINTS[sample]) > 0:
			out.append(c)
	out.sort()
	return out

## P07-T12 A1: a challenge on L2-20's phalera preview. Marcus wants two chosen daggers, K3 and K4, to gain from his
## phalera at the same time, while the bags keep at least four free cells for loot. The board is L2-20's constructed
## [code]loan_items[/code] sample ([P07MarcusHonorPreviewSamples]); the weapons never move, only the phalera does. Two
## starts with their own points: 7 (silver) and 8 (gold). The player points a cell (a preview of the circle and the free
## cells, nothing changes) and confirms it; the confirmed spot is compared with the phalera where it stood, on the same
## original board and with the same points, by [method P07MarcusHonorPreview.compare]. Nothing here spends honor, moves a
## real item or writes a run, the account or a save.
##
## Met when all hold: the spot is legal; the circle gives real gains (bronze shows positions only); K3 and K4, by
## instance, are both among the lit weapons (an instance over two cells counts once; another dagger never stands in
## for them; a shield or a benched weapon is never lit); at least [constant NEED_FREE] free bag cells are left.
##
## A state: {"v", "sample", "points", "at" (where the phalera stands now), "history" (earlier confirmed spots)}.
## A result: {"ok", "why", "target", "points", "compare" (the L2-20 comparison), "look" (a judgement), "moved"}.
## A judgement: {"met", "gaps", "missing" (target shorts not lit), "lit" (shorts), "free", "short", "position_only",
##   "mods"}.
class_name P07TrialHonor
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")

const BOARD := "loan_items"
const S_SILVER := "silver"
const S_GOLD := "gold"
## A2 contrasts: bronze (0 points, positions only), K4 benched, only 3 free cells, L2-20's masked board (no daggers)
const S_BRONZE := "bronze"
const S_BENCH := "bench"
const S_TIGHT := "tight"
const S_MASKED := "masked"
const ORDER := [S_SILVER, S_GOLD, S_BRONZE, S_BENCH, S_TIGHT, S_MASKED]
## The two starts of the goal; the others are contrasts
const MAIN := [S_SILVER, S_GOLD]
const POINTS := {S_SILVER: 7, S_GOLD: 8, S_BRONZE: 0, S_BENCH: 8, S_TIGHT: 8, S_MASKED: 8}
## Which board each start uses (the first three share one board, so switching among them keeps the phalera's spot)
const BOARD_OF := {S_SILVER: BOARD, S_GOLD: BOARD, S_BRONZE: BOARD, S_BENCH: S_BENCH, S_TIGHT: S_TIGHT,
	S_MASKED: S_MASKED}
## The tight board: a copper ingot (two cells) on B's two free cells, so only A's three cells stay free
const TIGHT_FILL := [["X1", &"copper_ingot", Vector2i(5, 1), 0]]
const TIGHT_UID0 := S.UID0 + 200
const TARGETS := ["K3", "K4"]
const NEED_FREE := 4
const HINT_MAX := 2

const G_LAYOUT := "layout"
const G_INERT := "position_only"
const G_MISS := "miss"
const G_ROOM := "room"
const GAPS := [G_LAYOUT, G_INERT, G_MISS, G_ROOM]

## A spot that is where the phalera already stands
const WHY_SAME := P.WHY_SAME

## Directions by circle cell (relative), for the second hint
const DIR_FOUR := "four"
const DIR_DIAG := "diag"
const DIR_TWO := "two"


static var _db: ItemDatabase = null
static var _boards := {}


static func db() -> ItemDatabase:
	if _db == null:
		_db = S.items_db()
	return _db


## The board of a start (or of a board name), built once and never changed (every trial works on copies).
## bench: loan_items with K4 benched; tight: loan_items with B's two free cells filled; masked: L2-20's own.
static func sample_of(sample: String = S_GOLD) -> Dictionary:
	var name := String(BOARD_OF.get(sample, sample))
	if not _boards.has(name):
		var built := S.build(BOARD if name in [S_BENCH, S_TIGHT] else name, db())
		var b: GridInventory = built["board"]
		if name == S_BENCH:
			b.get_item(int(built["uids"]["K4"])).set_benched(true)
		elif name == S_TIGHT:
			for i in TIGHT_FILL.size():
				var row: Array = TIGHT_FILL[i]
				var inst := ItemInstance.new()
				inst.uid = TIGHT_UID0 + i + 1
				inst.def = db().get_def(row[1])
				built["uids"][String(row[0])] = inst.uid
				if inst.def == null or not b.place(inst, row[2], int(row[3])):
					(built["bad"] as Array).append(String(row[0]))
			built["kind"] = S.BUILT
		_boards[name] = built
	return _boards[name]


static func board(sample: String = S_GOLD) -> GridInventory:
	return sample_of(sample)["board"]


static func pin_uid() -> int:
	return S.PIN_UID


static func uid_of(short: String, sample: String = S_GOLD) -> int:
	return int(sample_of(sample)["uids"].get(short, 0))


static func short_of(uid: int, sample: String = S_GOLD) -> String:
	return S.short_of(sample_of(sample), uid)


#region state
static func fresh(sample: String = S_GOLD) -> Dictionary:
	var at := sample if sample in ORDER else S_GOLD
	return {"v": 1, "sample": at, "points": int(POINTS[at]), "at": S.PIN_AT, "history": []}


static func same_board(a: String, b: String) -> bool:
	return String(BOARD_OF.get(a, a)) == String(BOARD_OF.get(b, b))


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


## The other start. On the same board the phalera stays where it stands (nothing moves by itself) and earlier spots
## stay undoable; another board starts afresh.
static func switch(s: Dictionary, sample: String) -> Dictionary:
	if not sample in ORDER:
		return s
	if not same_board(String(s["sample"]), sample):
		return fresh(sample)
	var out := copy(s)
	out["sample"] = sample
	out["points"] = int(POINTS[sample])
	return out


## The board as the player sees it now: the phalera on [code]at[/code], with the start's points
static func board_now(s: Dictionary) -> GridInventory:
	return P.trial_board(board(String(s["sample"])), pin_uid(), int(s["points"]), s["at"])
#endregion


#region targets
## K3 and K4 as they lie: {short, uid, id, origin, rot, cells (absolute, sorted), benched}; a board without them
## (masked) gives uid 0 and no cells
static func targets(sample: String = S_GOLD) -> Array:
	var out: Array = []
	for short in TARGETS:
		var inst := board(sample).get_item(uid_of(short, sample))
		if inst == null:
			out.append({"short": short, "uid": 0, "id": "", "origin": Vector2i.ZERO, "rot": 0, "cells": [], "benched": false})
			continue
		out.append({"short": short, "uid": inst.uid, "id": String(inst.def.id), "origin": inst.origin, "rot": inst.rotation,
			"cells": cells_of(inst.uid, board(sample)), "benched": inst.is_benched()})
	return out


## Every weapon and other piece on the sample (not bags, not the phalera): {short, uid, id, cells}
static func pieces(sample: String = S_GOLD) -> Array:
	var out: Array = []
	var b := board(sample)
	var uids: Array = []
	for raw in b.items():
		var inst := raw as ItemInstance
		if inst != null and not b.acts_as_bag(inst.def) and inst.uid != pin_uid():
			uids.append(inst.uid)
	uids.sort()
	for uid in uids:
		out.append({"short": short_of(uid, sample), "uid": uid, "id": String(b.get_item(uid).def.id), "cells": cells_of(uid, b)})
	return out


## The cells [param uid] takes on [param on] (the sample board when null), sorted
static func cells_of(uid: int, on: GridInventory = null) -> Array:
	var b := on if on != null else board()
	var out: Array = []
	for y in b.size.y:
		for x in b.size.x:
			if b.cell_uid(Vector2i(x, y)) == uid:
				out.append(Vector2i(x, y))
	return out
#endregion


#region pointing and confirming
## Why the phalera cannot go to [param target] from where it stands now ("" = it can)
static func refusal(s: Dictionary, target: Vector2i) -> String:
	if target == s["at"]:
		return WHY_SAME
	if target == S.PIN_AT:
		return ""
	return P.refusal(board(String(s["sample"])), pin_uid(), target)


## Pointing at a cell: the circle and the free cells there, nothing changes. A view of L2-20 ([method
## P07MarcusHonorPreview.view]) with "targets_lit" (the target shorts it lights); a refused cell carries the reason.
static func point(s: Dictionary, target: Vector2i) -> Dictionary:
	var sample := String(s["sample"])
	var why := refusal(s, target)
	if why != "" and why != WHY_SAME:
		var bad := P.view(board(sample), pin_uid(), int(s["points"]), target)
		bad["why"] = why
		bad["ok"] = false
		bad["targets_lit"] = []
		return bad
	var v := P.view(board(sample), pin_uid(), int(s["points"]), target)
	v["targets_lit"] = _targets_in(P.lit_uids(v), sample)
	return v


static func _targets_in(uids: Array, sample: String) -> Array:
	var out: Array = []
	for short in TARGETS:
		var u := uid_of(short, sample)
		if u != 0 and uids.has(u):
			out.append(short)
	return out


## Confirming [param target]: the comparison on the original board with the same points both sides, and the judgement.
## {ok, why, state (moved there when ok), result}. A refusal changes nothing and carries no earlier verdict.
static func confirm(s: Dictionary, target: Vector2i) -> Dictionary:
	var pts := int(s["points"])
	var why := refusal(s, target)
	if why != "":
		return {"ok": false, "why": why, "state": s, "result": {"ok": false, "why": why, "target": target, "points": pts,
			"compare": {}, "look": {}, "moved": false}}
	var cmp := _compare(String(s["sample"]), target, pts)
	var out := copy(s)
	if target != s["at"]:
		(out["history"] as Array).append(s["at"])
		out["at"] = target
	return {"ok": true, "why": "", "state": out, "result": {"ok": true, "why": "", "target": target, "points": pts,
		"compare": cmp, "look": judge(cmp["after"], String(s["sample"])), "moved": true}}


## The phalera where it stood against it on [param target], both with [param pts]. Back on its own spot it is the start
## on both sides (L2-20 calls that "same"; here it is a legal move back).
static func _compare(sample: String, target: Vector2i, pts: int) -> Dictionary:
	if target == S.PIN_AT:
		var v := P.view(board(sample), pin_uid(), pts)
		var kept: Array = []
		for e in v["lit"]:
			kept.append({"uid": int(e["uid"]), "id": e["id"]})
		return {"ok": true, "why": "", "before": v, "after": v, "gained": [], "kept": kept, "lost": [], "free_delta": 0,
			"stage_delta": 0}
	return P.compare(board(sample), pin_uid(), pts, pts, target)


## The confirmed view against the goal (targets by instance on [param sample]'s board)
static func judge(v: Dictionary, sample: String = S_GOLD) -> Dictionary:
	var gaps: Array = []
	if not bool(v.get("ok", false)):
		return {"met": false, "gaps": [G_LAYOUT], "missing": TARGETS.duplicate(), "lit": [], "free": 0, "short": NEED_FREE,
			"position_only": true, "mods": []}
	var uids := P.lit_uids(v)
	var lit: Array = []
	for u in uids:
		lit.append(short_of(int(u), sample))
	var missing: Array = []
	for short in TARGETS:
		var u := uid_of(short, sample)
		if u == 0 or not uids.has(u):
			missing.append(short)
	var inert := bool(v["position_only"]) or (v["mods"] as Array).is_empty()
	if inert:
		gaps.append(G_INERT)
	if not missing.is_empty():
		gaps.append(G_MISS)
	var free := int(v["free"])
	if free < NEED_FREE:
		gaps.append(G_ROOM)
	return {"met": gaps.is_empty(), "gaps": gaps, "missing": missing, "lit": lit, "free": free,
		"short": maxi(0, NEED_FREE - free), "position_only": inert, "mods": v["mods"]}


static func undo(s: Dictionary) -> Dictionary:
	var h: Array = s["history"]
	if h.is_empty():
		return {"ok": false, "why": "nothing", "state": s}
	var out := copy(s)
	out["at"] = (out["history"] as Array).pop_back()
	return {"ok": true, "why": "", "state": out}


## Back to where the phalera stood, with this start's points; nothing to undo
static func restore(s: Dictionary) -> Dictionary:
	return fresh(String(s["sample"]))
#endregion


#region hints
## Level 1: one row per gap (which target is missing, how many cells short, why refused, bronze). Level 2 adds what the
## current stage's circle reaches (four neighbours, diagonals, two away) and, below gold, that gold reaches the
## diagonals; the phalera is never moved for the player. Rows: {key, level, ...}
static func hint(r: Dictionary, level: int) -> Array:
	var out: Array = []
	if level <= 0 or r.is_empty():
		return out
	var look: Dictionary = r.get("look", {})
	if not bool(r.get("ok", false)):
		out.append({"key": "layout", "level": 1, "why": String(r.get("why", ""))})
	elif bool(look.get("met", false)):
		return out
	else:
		for g in look["gaps"]:
			match String(g):
				G_INERT:
					out.append({"key": "inert", "level": 1})
				G_MISS:
					out.append({"key": "miss", "level": 1, "items": look["missing"]})
				G_ROOM:
					out.append({"key": "room", "level": 1, "free": int(look["free"]), "need": NEED_FREE})
	if level < 2:
		return out
	var pts := int(r.get("points", 0))
	var dirs := reach(pts)
	out.append({"key": "reach", "level": 2, "points": pts, "stage": stage_of(pts), "dirs": dirs})
	if not dirs.has(DIR_DIAG):
		out.append({"key": "gold", "level": 2, "points": int(POINTS[S_GOLD])})
	if bool(r.get("ok", false)) and (look.get("gaps", []) as Array).has(G_ROOM):
		out.append({"key": "room_why", "level": 2})
	return out


static func stage_of(pts: int) -> int:
	var d := db().get_def(P.PIN_ID)
	return P.stage_for(d.growth if d != null else null, pts)


## Which kinds of cells the circle reaches with [param pts]: four neighbours, diagonals, two away
static func reach(pts: int) -> Array:
	var d := db().get_def(P.PIN_ID)
	var prof := P.profile_at(d, stage_of(pts))
	var out: Array = []
	if prof == null:
		return out
	for c in prof.grant_cells:
		var k := DIR_FOUR
		if absi(c.x) == 1 and absi(c.y) == 1:
			k = DIR_DIAG
		elif absi(c.x) + absi(c.y) == 2:
			k = DIR_TWO
		if not out.has(k):
			out.append(k)
	return out
#endregion


#region A1 table
## The checked choices: confirm the cells in order on a start; "want" = what the last confirm gives
const A1 := [
	{"name": "gold_start", "sample": S_GOLD, "steps": [Vector2i(3, 2)], "refuse": WHY_SAME},
	{"name": "gold_0_2", "sample": S_GOLD, "steps": [Vector2i(0, 2)], "refuse": "", "lit": ["K3", "K4"], "free": 4,
		"gaps": [], "gained": ["K4"], "kept": ["K3"], "lost": ["K1", "K2"]},
	{"name": "gold_0_1", "sample": S_GOLD, "steps": [Vector2i(0, 1)], "refuse": "", "lit": ["K3", "K4"], "free": 4,
		"gaps": []},
	{"name": "gold_0_3", "sample": S_GOLD, "steps": [Vector2i(0, 3)], "refuse": "", "lit": ["K4"], "free": 4,
		"gaps": [G_MISS], "missing": ["K3"]},
	{"name": "gold_1_4", "sample": S_GOLD, "steps": [Vector2i(1, 4)], "refuse": "", "lit": ["K2", "K4"], "free": 5,
		"gaps": [G_MISS], "missing": ["K3"]},
	{"name": "gold_2_0", "sample": S_GOLD, "steps": [Vector2i(2, 0)], "refuse": "", "lit": ["K1", "K3"], "free": 5,
		"gaps": [G_MISS], "missing": ["K4"]},
	{"name": "gold_4_2_other_daggers", "sample": S_GOLD, "steps": [Vector2i(4, 2)], "refuse": "", "lit": ["K1", "K5"],
		"free": 5, "gaps": [G_MISS], "missing": ["K3", "K4"]},
	{"name": "gold_back_home", "sample": S_GOLD, "steps": [Vector2i(0, 2), Vector2i(3, 2)], "refuse": "",
		"lit": ["K1", "K2", "K3"], "free": 5, "gaps": [G_MISS], "missing": ["K4"]},
	{"name": "silver_0_2", "sample": S_SILVER, "steps": [Vector2i(0, 2)], "refuse": "", "lit": ["K4"], "free": 4,
		"gaps": [G_MISS], "missing": ["K3"], "gained": ["K4"], "kept": [], "lost": ["K1", "K2"]},
	{"name": "silver_0_1", "sample": S_SILVER, "steps": [Vector2i(0, 1)], "refuse": "", "lit": ["K3"], "free": 4,
		"gaps": [G_MISS], "missing": ["K4"]},
	{"name": "silver_4_2", "sample": S_SILVER, "steps": [Vector2i(4, 2)], "refuse": "", "lit": ["K1"], "free": 5,
		"gaps": [G_MISS], "missing": ["K3", "K4"]},
	{"name": "taken_k4", "sample": S_GOLD, "steps": [Vector2i(1, 2)], "refuse": P.WHY_TAKEN},
	{"name": "off_board", "sample": S_GOLD, "steps": [Vector2i(8, 2)], "refuse": P.WHY_OUT},
	{"name": "after_ok_then_taken", "sample": S_GOLD, "steps": [Vector2i(0, 2), Vector2i(2, 2)], "refuse": P.WHY_TAKEN},
]


## Confirms each cell of [param steps] in order; {"state", "result" (the last), "refused" (the first refusal or "")}
static func run_steps(steps: Array, sample: String = S_GOLD) -> Dictionary:
	var s := fresh(sample)
	var last := {}
	for at in steps:
		var r := confirm(s, at)
		last = r["result"]
		if not bool(r["ok"]):
			return {"state": s, "result": last, "refused": String(r["why"])}
		s = r["state"]
	return {"state": s, "result": last, "refused": ""}


## The A1 row against a run: [] = matches
static func misses(row: Dictionary) -> Array:
	var out: Array = []
	var run := run_steps(row["steps"], String(row["sample"]))
	if String(run["refused"]) != String(row["refuse"]):
		out.append("refused %s, want %s" % [run["refused"], row["refuse"]])
		return out
	if String(row["refuse"]) != "":
		return out
	var r: Dictionary = run["result"]
	var look: Dictionary = r["look"]
	var cmp: Dictionary = r["compare"]
	for k in ["lit", "free", "gaps", "missing"]:
		if row.has(k) and str(look[k]) != str(row[k]):
			out.append("%s: want %s, got %s" % [k, str(row[k]), str(look[k])])
	for k in ["gained", "kept", "lost"]:
		if row.has(k):
			var got: Array = []
			for e in cmp[k]:
				got.append(short_of(int(e["uid"]), String(row["sample"])))
			if str(got) != str(row[k]):
				out.append("%s: want %s, got %s" % [k, str(row[k]), str(got)])
	return out


## "at=(0, 2) pts=8 lit=K3+K4 free=4 gaps=" (for the table and replays)
static func sig(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return "refused %s at %s" % [r.get("why", ""), r.get("target", "")]
	var look: Dictionary = r["look"]
	return "at=%s pts=%d lit=%s free=%d gaps=%s" % [r["target"], int(r["points"]), "+".join(PackedStringArray(look["lit"])),
		int(look["free"]), ",".join(PackedStringArray(look["gaps"]))]
#endregion

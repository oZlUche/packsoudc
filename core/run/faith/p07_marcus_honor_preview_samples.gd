## P07-L2-20: the labelled sample boards for [P07MarcusHonorPreview]. No lending interface exists yet, so every board
## is built here with its own uids (from 1 << 29, never [method ItemInstance.create]): nothing is handed out, nothing
## enters a run.
## - [code]loan_empty[/code] (from the real layout): Marcus's recommended lent bags (leather bag A on the left, long
##   bags B above and C below the phalera, which stands on its own base at column 4, row 3); 17 free bag cells.
## - [code]loan_items[/code] (constructed): the same bags with five daggers and a buckler, so that the four
##   neighbours, the diagonals and the distance-two cells each hold a weapon; one dagger is out of every circle.
## - [code]masked[/code], [code]belt[/code], [code]anchored[/code] (constructed): one missing cell, a potion belt that
##   does not take the phalera, and a phalera fixed in place, for the refusals.
class_name P07MarcusHonorPreviewSamples
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")

const BOARD_ID := 7201
const UID0 := 1 << 29
const PIN_UID := UID0 + 10

const REAL := "real"
const BUILT := "constructed"

## [short name, id, at, rot]; bags first
const BAGS := [["A", &"bag_leather", Vector2i(0, 1), 0], ["B", &"bag_long", Vector2i(3, 1), 0],
	["C", &"bag_long", Vector2i(3, 3), 0]]
const PIN_AT := Vector2i(3, 2)
## K1: above (four-neighbour) and up-right (diagonal); K2: left and down-left; K3: up-left only (diagonal);
## K4: two to the left only (distance two); S1: a buckler below (never a beneficiary); K5: in no circle
const ITEMS := [["K1", &"knife", Vector2i(3, 1), 1], ["K2", &"knife", Vector2i(2, 2), 0],
	["K3", &"knife", Vector2i(1, 1), 1], ["K4", &"knife", Vector2i(1, 2), 0],
	["S1", &"riposte_buckler", Vector2i(3, 3), 1], ["K5", &"knife", Vector2i(5, 3), 1]]
const MASK_AT := Vector2i(7, 2)
const BELT := ["D", &"belt_potion", Vector2i(4, 4), 1]

const SAMPLES := {
	"loan_empty": REAL,
	"loan_items": BUILT,
	"masked": BUILT,
	"belt": BUILT,
	"anchored": BUILT,
}


static var _db: ItemDatabase = null


static func items_db() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


static func marcus() -> CharacterDef:
	return load("res://data/characters/marcus.tres") as CharacterDef


## {"board", "pin_uid", "uids": {short name: uid}, "kind": real | constructed, "bad": [short names that did not fit]}
static func build(name: String, db: ItemDatabase = null) -> Dictionary:
	var items := db if db != null else items_db()
	var ch := marcus()
	var b := GridInventory.new(ch.board_size if ch != null else Vector2i(8, 6), BOARD_ID, true)
	var uids := {}
	var bad: Array = []
	b.begin_batch()
	if ch != null:
		for c in ch.board_mask:
			b.set_blocked(c, true)
	if name == "masked":
		b.set_blocked(MASK_AT, true)
	var pin := _make(items, PIN_UID, P.PIN_ID)
	if pin != null:
		pin.set_pinned(true, name != "anchored")
	if pin == null or not b.place(pin, PIN_AT, 0):
		bad.append("M")
	uids["M"] = PIN_UID
	var bags: Array = BAGS.duplicate()
	if name == "belt":
		bags.append(BELT)
	for i in bags.size():
		_put(b, items, UID0 + 1 + i, bags[i], uids, bad)
	if name == "loan_items":
		for i in ITEMS.size():
			_put(b, items, UID0 + 100 + i + 1, ITEMS[i], uids, bad)
	b.end_batch()
	return {"board": b, "pin_uid": PIN_UID, "uids": uids, "kind": SAMPLES.get(name, BUILT), "bad": bad}


static func _make(items: ItemDatabase, uid: int, id: StringName) -> ItemInstance:
	var d := items.get_def(id)
	if d == null:
		return null
	var inst := ItemInstance.new()
	inst.uid = uid
	inst.def = d
	return inst


static func _put(b: GridInventory, items: ItemDatabase, uid: int, row: Array, uids: Dictionary, bad: Array) -> void:
	var inst := _make(items, uid, row[1])
	uids[String(row[0])] = uid
	if inst == null or not b.place(inst, row[2], int(row[3])):
		bad.append(String(row[0]))


## Short name of a uid in a sample ("" when none)
static func short_of(sample: Dictionary, uid: int) -> String:
	for k in sample["uids"]:
		if int(sample["uids"][k]) == uid:
			return String(k)
	return ""


static func shorts(sample: Dictionary, rows: Array) -> Array:
	var out: Array = []
	for e in rows:
		out.append(short_of(sample, int(e["uid"])))
	return out


## The checked cases. kind: move (same points, a new cell), stage (same cell, new points), win (same cell, after
## one win of [code]type[/code]), back (move, then move back to where it stood). "want" holds what the A1 table
## checks; missing keys are not checked.
const CASES := [
	{"id": "into_a", "sample": "loan_empty", "kind": "move", "points": 0, "at": Vector2i(1, 2),
		"want": {"ok": true, "free": [17, 16], "lit": [[], []], "stage": [0, 0], "position_only": true}},
	{"id": "back_out", "sample": "loan_empty", "kind": "back", "points": 0, "at": Vector2i(1, 2),
		"want": {"ok": true, "free": [16, 17], "at": [Vector2i(1, 2), Vector2i(3, 2)]}},
	{"id": "bronze_here", "sample": "loan_items", "kind": "view", "points": 0,
		"want": {"lit": ["K1", "K2"], "skipped": ["S1"], "free": 5, "position_only": true, "mods": 0}},
	{"id": "silver_here", "sample": "loan_items", "kind": "view", "points": 3,
		"want": {"lit": ["K1", "K2"], "skipped": ["S1"], "free": 5, "position_only": false, "mods": 3}},
	{"id": "gold_here", "sample": "loan_items", "kind": "view", "points": 8,
		"want": {"lit": ["K1", "K2", "K3"], "skipped": ["S1"], "free": 5, "hits_k1": 2}},
	{"id": "gilded_here", "sample": "loan_items", "kind": "view", "points": 15,
		"want": {"lit": ["K1", "K2", "K3", "K4"], "skipped": ["S1"], "free": 5}},
	{"id": "laurel_here", "sample": "loan_items", "kind": "view", "points": 25,
		"want": {"lit": ["K1", "K2", "K3", "K4"], "skipped": ["S1"], "free": 5, "full": true}},
	{"id": "gold_to_edge", "sample": "loan_items", "kind": "move", "points": 8, "at": Vector2i(0, 2),
		"want": {"ok": true, "gained": ["K4"], "kept": ["K3"], "lost": ["K1", "K2"], "clipped": 3, "free": [5, 4]}},
	{"id": "gilded_to_edge", "sample": "loan_items", "kind": "move", "points": 15, "at": Vector2i(0, 2),
		"want": {"ok": true, "gained": [], "kept": ["K2", "K3", "K4"], "lost": ["K1"], "free": [5, 4]}},
	{"id": "2_to_3", "sample": "loan_items", "kind": "stage", "points": 2, "to": 3,
		"want": {"ok": true, "stage": [0, 1], "gained": [], "kept": ["K1", "K2"], "lost": []}},
	{"id": "7_to_8", "sample": "loan_items", "kind": "stage", "points": 7, "to": 8,
		"want": {"ok": true, "stage": [1, 2], "gained": ["K3"], "kept": ["K1", "K2"], "lost": []}},
	{"id": "14_to_15", "sample": "loan_items", "kind": "stage", "points": 14, "to": 15,
		"want": {"ok": true, "stage": [2, 3], "gained": ["K4"], "kept": ["K1", "K2", "K3"], "lost": []}},
	{"id": "24_to_25", "sample": "loan_items", "kind": "stage", "points": 24, "to": 25,
		"want": {"ok": true, "stage": [3, 4], "gained": [], "kept": ["K1", "K2", "K3", "K4"], "lost": []}},
	{"id": "7_elite_win", "sample": "loan_items", "kind": "win", "points": 7, "type": &"elite",
		"want": {"ok": true, "stage": [1, 2], "points": [7, 10], "gained": ["K3"]}},
	{"id": "taken", "sample": "loan_items", "kind": "move", "points": 8, "at": Vector2i(2, 2),
		"want": {"ok": false, "why": P.WHY_TAKEN}},
	{"id": "off_board", "sample": "loan_items", "kind": "move", "points": 8, "at": Vector2i(8, 2),
		"want": {"ok": false, "why": P.WHY_OUT}},
	{"id": "same_spot", "sample": "loan_items", "kind": "move", "points": 8, "at": Vector2i(3, 2),
		"want": {"ok": false, "why": P.WHY_SAME}},
	{"id": "missing_cell", "sample": "masked", "kind": "move", "points": 8, "at": MASK_AT,
		"want": {"ok": false, "why": P.WHY_MISSING}},
	{"id": "belt_refuses", "sample": "belt", "kind": "move", "points": 8, "at": Vector2i(5, 4),
		"want": {"ok": false, "why": P.WHY_BAG}},
	{"id": "fixed_pin", "sample": "anchored", "kind": "move", "points": 8, "at": Vector2i(4, 2),
		"want": {"ok": false, "why": P.WHY_FIXED}},
]


## Runs one case: {"case", "sample", "res" (a comparison, or a view for kind view), "first" (kind back)}
static func run(c: Dictionary, lang: String = "zh") -> Dictionary:
	var s := build(String(c["sample"]))
	var b: GridInventory = s["board"]
	var pin := int(s["pin_uid"])
	var pts := int(c.get("points", 0))
	var res := {}
	var first := {}
	match String(c["kind"]):
		"view":
			res = P.view(b, pin, pts, P.HERE, lang)
		"move":
			res = P.preview(b, pin, pts, c["at"], lang)
		"stage":
			res = P.compare(b, pin, pts, int(c["to"]), P.HERE, lang)
		"win":
			res = P.win_preview(b, pin, pts, c["type"], lang)
		"back":
			first = P.preview(b, pin, pts, c["at"], lang)
			var moved := P.trial_board(b, pin, pts, c["at"])
			res = P.preview(moved, pin, pts, PIN_AT, lang)
	return {"case": c, "sample": s, "res": res, "first": first}


## What a run of a case does not match in its "want" ([] = all match)
static func misses(r: Dictionary) -> Array:
	var out: Array = []
	var c: Dictionary = r["case"]
	var s: Dictionary = r["sample"]
	var res: Dictionary = r["res"]
	var want: Dictionary = c["want"]
	if not (s["bad"] as Array).is_empty():
		out.append("sample did not fit: %s" % [s["bad"]])
	var is_view := String(c["kind"]) == "view"
	var v: Dictionary = res if is_view else res.get("after", {})
	var v0: Dictionary = res if is_view else res.get("before", {})
	for k in want:
		var w: Variant = want[k]
		var got: Variant = null
		match k:
			"ok":
				got = bool(res["ok"])
			"why":
				got = String(res["why"])
			"free":
				got = _one_or_pair(is_view, int(v0["free"]), int(v["free"]))
			"stage":
				got = _one_or_pair(is_view, int(v0["stage"]), int(v["stage"]))
			"points":
				got = [int(v0["points"]), int(v["points"])]
			"at":
				got = [v0["at"], v["at"]]
			"lit":
				got = shorts(s, v["lit"]) if is_view else [shorts(s, v0["lit"]), shorts(s, v["lit"])]
			"skipped":
				got = shorts(s, v["skipped"])
			"position_only":
				got = bool(v["position_only"])
			"mods":
				got = (v["mods"] as Array).size()
			"full":
				got = int(v["next_after"]) == -1
			"hits_k1":
				got = 0
				for e in v["lit"]:
					if short_of(s, int(e["uid"])) == "K1":
						got = int(e["hits"])
			"clipped":
				got = (v["clipped"] as Array).size()
			"gained", "kept", "lost":
				got = shorts(s, res[k])
		if str(got) != str(w):
			out.append("%s: want %s, got %s" % [k, str(w), str(got)])
	if String(c["kind"]) == "back" and not r["first"].is_empty() and not bool(r["first"]["ok"]):
		out.append("first move refused: %s" % r["first"]["why"])
	return out


static func _one_or_pair(one: bool, a: int, b: int) -> Variant:
	if one:
		return b
	return [a, b]


## The board as text rows: M the phalera, 1-5 the daggers, S the buckler, A-D an empty cell of that bag, "." a board
## cell with no bag, "#" a missing cell; a cell in [param circle] with nothing that gains is "+"
static func diagram(sample: Dictionary, board: GridInventory = null, circle: Array = []) -> Array:
	var b: GridInventory = board if board != null else sample["board"]
	var out: Array = []
	for y in b.size.y:
		var row := ""
		for x in b.size.x:
			var c := Vector2i(x, y)
			var uid := b.cell_uid(c)
			var ch := "."
			if b.is_blocked(c):
				ch = "#"
			elif uid != GridInventory.EMPTY_UID:
				var sn := short_of(sample, uid)
				ch = sn.substr(sn.length() - 1) if sn.begins_with("K") else sn.substr(0, 1)
			elif b.bag_at(c) != GridInventory.EMPTY_UID:
				ch = short_of(sample, b.bag_at(c))
				if circle.has(c):
					ch = "+"
			elif circle.has(c):
				ch = "+"
			row += ch
		out.append(row)
	return out

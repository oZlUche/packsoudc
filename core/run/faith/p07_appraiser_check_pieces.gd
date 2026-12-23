## P07-L2-12: the appraiser's sample pieces and equipment area (practice only).
##
## Real: the item defs, their rarity and shapes, the affix values ([ItemAffixes.value_of]) and every list of rolls
## (each checked with the game's own [ItemAffixes.problems], see [method check_all]); the bags; the board's rules for
## edge and room ([BuildLayers]). Sample: which pieces were found where, the brought-along buckler, the fixed slot on
## the plate, the processing marks, and where each piece sits.
##
## The equipment area: the appraiser's 8 x 6 board, bags required, six real bags covering it. Layouts move pieces:
## "edge" (the sample start), "inner" (the second broadsword moved off the rim: its edge affix sleeps), "crowded" (the
## shortsword in the kite shield's bag: no two free cells, its room affix sleeps).
class_name P07AppraiserCheckPieces
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const UID_BASE := 1_812_000_000
const BOARD := Vector2i(8, 6)

## Bags: key → [def id, x, y]
const BAGS := {
	"bag_a": ["bag_leather", 0, 0], "bag_b": ["bag_leather", 3, 0], "bag_c": ["sack", 6, 0],
	"bag_d": ["bag_leather", 0, 3], "bag_e": ["bag_leather", 3, 3], "bag_f": ["sack", 6, 3],
}

## The sample pieces: key → {id, rolls [[affix, value...]], src, ch, fixed, on, name note}
## Values are read from the rules at build time (see [method roll_rows])
const PIECES := [
	{"key": "sw_a", "id": "bone_broadsword", "rolls": ["flat"], "src": "search", "ch": 1, "on": true},
	{"key": "sw_b", "id": "bone_broadsword", "rolls": ["edge", "pct"], "src": "search", "ch": 1, "on": true},
	{"key": "kite", "id": "kite_shield", "rolls": ["flat", "room"], "src": "search", "ch": 1, "on": true},
	{"key": "mail", "id": "chain_mail", "rolls": ["pct"], "src": "search", "ch": 1, "on": true},
	{"key": "plate", "id": "knight_plate", "rolls": ["flat", "pct"], "src": "search", "ch": 1, "fixed": [0], "on": true},
	{"key": "buckler", "id": "riposte_buckler", "rolls": ["flat", "edge"], "src": "warehouse", "ch": 0, "on": true},
	{"key": "short", "id": "shortsword", "rolls": [], "src": "search", "ch": 1, "on": true},
	{"key": "sw_c", "id": "bone_broadsword", "rolls": ["pct"], "src": "search", "ch": 1, "on": false},
]

## Where each piece sits: key → [x, y, rot]; a layout overrides some
const SPOTS := {
	"sw_a": [0, 0, 0], "sw_b": [2, 0, 0], "mail": [3, 0, 0], "short": [6, 0, 0], "buckler": [7, 0, 0],
	"plate": [0, 3, 0], "kite": [4, 3, 0], "sw_c": [0, 0, 0],
}
const LAYOUTS := {
	"edge": {},
	"inner": {"sw_b": [3, 2, 1]},
	"crowded": {"short": [3, 3, 0]},
}
const LAYOUT_KEYS: Array[String] = ["edge", "inner", "crowded"]

## Pieces a map of the sample can give (08P1's categories are read from these)
const MAP_IDS: Array[String] = ["bone_broadsword", "kite_shield", "chain_mail", "knight_plate", "shortsword"]
## A map that gives no piece with a legal category (08P1 hidden)
const BARE_MAP_IDS: Array[String] = ["shortsword", "knife", "bag_leather"]


## [[affix id, value]...] → the rolls as the game stores them
static func roll_rows(id: String, affs: Array) -> Array:
	var out: Array = []
	var def := R.def_of(id)
	for a in affs:
		out.append({"id": String(a), "value": ItemAffixes.value_of(StringName(String(a)), def)})
	return out


## The sample pieces, practice uids 1, 2, 3 … in [constant PIECES] order
static func start() -> Array:
	var out: Array = []
	var uid := 1
	for raw in PIECES:
		var row: Dictionary = raw
		out.append({"uid": uid, "key": String(row["key"]), "id": String(row["id"]),
			"rolls": roll_rows(String(row["id"]), row["rolls"]), "src": String(row["src"]), "ch": int(row["ch"]),
			"fixed": (row.get("fixed", []) as Array).duplicate(), "proc": 0, "on": bool(row["on"]), "held": true})
		uid += 1
	return out


static func uid_of(pieces: Array, key: String) -> int:
	for p in pieces:
		if String((p as Dictionary)["key"]) == key:
			return int((p as Dictionary)["uid"])
	return 0


## Every sample list of rolls checked by the game's own rules: {key: [problems]} (empty = all legal)
static func check_all() -> Dictionary:
	var bad := {}
	for p in start():
		var rolls: Array = p["rolls"]
		if rolls.is_empty():
			continue
		var probs := R.roll_problems(String(p["id"]), rolls)
		if not probs.is_empty():
			bad[String(p["key"])] = probs
	return bad


static func spot(key: String, layout: String) -> Array:
	var over: Dictionary = LAYOUTS.get(layout, {})
	return (over.get(key, SPOTS.get(key, [0, 0, 0])) as Array)


#region the board
static func _guarded(build: Callable) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## The equipment area with the pieces that are on it: {board, uids {practice uid: instance uid}, placed {practice uid:
## bool}, bags {key: instance uid}}. Instances carry the pieces' affixes, so the battle compiler reads them as it does
## in a real run
static func board_of(pieces: Array, layout: String) -> Dictionary:
	return _guarded(_board.bind(pieces, layout)) as Dictionary


static func _board(pieces: Array, layout: String) -> Dictionary:
	var b := GridInventory.new(BOARD, 1, true)
	var out := {"board": b, "uids": {}, "placed": {}, "bags": {}}
	var bag_keys: Array = BAGS.keys()
	bag_keys.sort()
	for k in bag_keys:
		var row: Array = BAGS[k]
		var bag := ItemInstance.create(R.def_of(String(row[0])))
		if b.place(bag, Vector2i(int(row[1]), int(row[2])), 0):
			out["bags"][k] = bag.uid
	for raw in pieces:
		var p: Dictionary = raw
		if not bool(p.get("on", false)) or not bool(p.get("held", true)):
			continue
		var at := spot(String(p["key"]), layout)
		var rot := int(at[2])
		var inst := ItemInstance.create(R.def_of(String(p["id"])), rot)
		var data := R.affix_data(p)
		if not data.is_empty():
			inst.state[ItemAffixes.KEY] = data
		var ok := b.place(inst, Vector2i(int(at[0]), int(at[1])), rot)
		out["placed"][int(p["uid"])] = ok
		if ok:
			out["uids"][int(p["uid"])] = inst.uid
	return out


## The practice uid sitting in [param key]'s spot under [param layout] on the pieces' board ("" none)
static func spot_taken_by(pieces: Array, key: String, layout: String) -> int:
	var built := board_of(pieces, layout)
	var b := built["board"] as GridInventory
	var at := spot(key, layout)
	var me: Dictionary = {}
	for p in pieces:
		if String((p as Dictionary)["key"]) == key:
			me = p
	if me.is_empty():
		return 0
	var probe := _guarded(func() -> ItemInstance: return ItemInstance.create(R.def_of(String(me["id"])), int(at[2]))) as ItemInstance
	if b.can_place_item(probe, Vector2i(int(at[0]), int(at[1])), int(at[2])):
		return 0
	for u in built["uids"]:
		var inst := b.get_item(int(built["uids"][u]))
		for local in inst.cells():
			for mine in probe.def.cells_rotated(int(at[2])):
				if inst.origin + local == Vector2i(int(at[0]), int(at[1])) + mine:
					return int(u)
	return -1
#endregion

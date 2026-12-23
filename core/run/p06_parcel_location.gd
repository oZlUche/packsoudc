## P06-4A r2: where this run's lost parcel sits on the map. Pure function over plain data that the
## main line (P06-4) hands in: the expedition, the parcel, this run's saved placement and the real
## point list of the map. It never reads the map, saves, items or the global random stream and never
## changes its inputs. Placing, saving and re-checking at open time belong to the main line.
##
## Call: P06ParcelLocation.select(expedition, parcel, placed, points)
##   expedition: {run_id: int or non-blank String, run_seed: int, map_id: non-blank String (the map's
##     stable definition id; size, difficulty, seed and spawn are not part of it)}
##   parcel: {map_id: non-blank String, event_id: int or non-blank String, opened: bool}; null / {} = none
##   placed: this run's saved placement (see [method record]); null / {} = none yet
##   points: Array of {node_id: int or non-blank String (one type for the whole list), reachable: bool,
##     explorable: bool, standalone: bool (the point can host a separate interaction; the main line
##     sets it false for main events, spawn interactions and hidden information)}. Other keys (search
##     charges left, resource kind...) are ignored: a spent search point still qualifies.
## Returns {reason, node_id, candidates, conflicts}:
##   SELECTED + node_id: a fresh pick; RESTORED + node_id: this run's saved spot, still legal;
##   otherwise node_id is null and reason says why (nothing is redrawn behind the caller's back).
##   candidates = the legal point ids, deduplicated and sorted; conflicts = ids given twice with
##   different facts.
##
## The pick is uniform over the sorted legal ids with a private RandomNumberGenerator seeded from
## [method seed_of] (run seed, run id, map id, parcel identity): independent of list order, clock and
## the global stream. A new run draws again on its own and may land on the same point.
##
## Saves come back through JSON, where every number is a float: a whole float (9.0) is read as the int
## 9 everywhere (ids, run seed); 9.5, NaN or text digits are not guessed.
class_name P06ParcelLocation
extends RefCounted

#region reasons
const SELECTED := "selected"
const RESTORED := "restored"
const NO_PARCEL := "no_parcel"
const OTHER_MAP := "other_map"            # the parcel belongs to another map
const OPENED := "opened"                  # the parcel was already opened: nothing to place
const NO_LOCATION := "no_location"        # no legal point on this map
const PLACED_LOST := "placed_lost"        # this run's saved spot is not legal any more: reported, not redrawn
const PLACED_MISMATCH := "placed_mismatch"  # this run's saved record names another map or parcel
const CONFLICT := "conflict"              # a point id came twice with different facts
const INVALID := "invalid"                # missing or mistyped input
#endregion

#region keys
const RUN := "run_id"
const SEED := "run_seed"
const MAP := "map_id"
const EVENT := "event_id"
const OPEN := "opened"
const NODE := "node_id"
const REACHABLE := "reachable"
const EXPLORABLE := "explorable"
const STANDALONE := "standalone"
const FLAGS: Array[String] = [REACHABLE, EXPLORABLE, STANDALONE]
#endregion


static func select(expedition: Variant, parcel: Variant, placed: Variant, points: Variant) -> Dictionary:
	if not _expedition_ok(expedition):
		return _out(INVALID)
	if parcel == null or (parcel is Dictionary and (parcel as Dictionary).is_empty()):
		return _out(NO_PARCEL)
	if not _parcel_ok(parcel):
		return _out(INVALID)
	var ex := _clean(expedition)
	var pc := _clean(parcel)
	if String(pc[MAP]) != String(ex[MAP]):
		return _out(OTHER_MAP)
	if bool(pc[OPEN]):
		return _out(OPENED)
	var table := _points(points)
	if table.is_empty():
		return _out(INVALID)
	var legal: Array = table["legal"]
	if not (table["conflicts"] as Array).is_empty():
		return _out(CONFLICT, null, legal, table["conflicts"])
	var has_placed := placed != null and not (placed is Dictionary and (placed as Dictionary).is_empty())
	if has_placed:
		if not _placed_ok(placed):
			return _out(INVALID, null, legal)
		var pl := _clean(placed)
		if _same(pl[RUN], ex[RUN]):
			if String(pl[MAP]) != String(ex[MAP]) or not _same(pl[EVENT], pc[EVENT]):
				return _out(PLACED_MISMATCH, null, legal)
			if not _has(legal, pl[NODE]):
				return _out(PLACED_LOST, null, legal)
			return _out(RESTORED, pl[NODE], legal)
		# a record from an earlier run: this run draws on its own
	if legal.is_empty():
		return _out(NO_LOCATION, null, legal)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of(ex, pc)
	return _out(SELECTED, legal[rng.randi_range(0, legal.size() - 1)], legal)


## The placement to save for this run (pass it back as `placed` after a reload)
static func record(expedition: Dictionary, parcel: Dictionary, node_id: Variant) -> Dictionary:
	return {RUN: _num(expedition.get(RUN)), MAP: String(expedition.get(MAP, "")), EVENT: _num(parcel.get(EVENT)), NODE: _num(node_id)}


## The private seed of one run's pick: run seed, run id, map id and the parcel's own identity, typed
## (an int id and the same digits as text differ); stable across processes (sha256, not hash()).
static func seed_of(expedition: Dictionary, parcel: Dictionary) -> int:
	var key := "p06_parcel_location|%s|%s|%s|%s|%s" % [var_to_str(_num(expedition.get(SEED))), var_to_str(_text(expedition.get(RUN))),
		var_to_str(String(expedition.get(MAP, ""))), var_to_str(String(parcel.get(MAP, ""))), var_to_str(_text(parcel.get(EVENT)))]
	return key.sha256_text().substr(0, 15).hex_to_int()


#region checks
## A whole float (from JSON) as an int; anything else as given
static func _num(v: Variant) -> Variant:
	if typeof(v) == TYPE_FLOAT and is_finite(float(v)) and float(v) == floorf(float(v)) and absf(float(v)) < 9.0e15:
		return int(v)
	return v


## An id as int or String (StringName folded to String), after [method _num]
static func _text(v: Variant) -> Variant:
	var n: Variant = _num(v)
	return String(n) if n is StringName else n


## A copy with numbers and names folded ([method _text]); the caller's dictionary is not touched
static func _clean(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = _text(d[k])
	return out


static func _id_ok(raw: Variant) -> bool:
	var v: Variant = _num(raw)
	if typeof(v) == TYPE_INT:
		return true
	return (v is String or v is StringName) and not String(v).strip_edges().is_empty()


static func _text_ok(v: Variant) -> bool:
	return (v is String or v is StringName) and not String(v).strip_edges().is_empty()


## Same id: both ints and equal, or both text and equal (an int and its digits as text differ)
static func _same(a: Variant, b: Variant) -> bool:
	if (typeof(a) == TYPE_INT) != (typeof(b) == TYPE_INT):
		return false
	return int(a) == int(b) if typeof(a) == TYPE_INT else String(a) == String(b)


static func _has(ids: Array, v: Variant) -> bool:
	for x in ids:
		if _same(x, v):
			return true
	return false


static func _expedition_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var d: Dictionary = v
	return _id_ok(d.get(RUN)) and typeof(_num(d.get(SEED))) == TYPE_INT and _text_ok(d.get(MAP))


static func _parcel_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var d: Dictionary = v
	return _text_ok(d.get(MAP)) and _id_ok(d.get(EVENT)) and typeof(d.get(OPEN)) == TYPE_BOOL


static func _placed_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var d: Dictionary = v
	return _id_ok(d.get(RUN)) and _text_ok(d.get(MAP)) and _id_ok(d.get(EVENT)) and _id_ok(d.get(NODE))


## {legal: sorted ids, conflicts: sorted ids} or {} when the list is malformed (not an array, a row
## not a dictionary, a missing or mistyped field, int and text ids mixed). Exact repeats collapse.
static func _points(v: Variant) -> Dictionary:
	if not (v is Array):
		return {}
	var facts := {}     # id key -> [reachable, explorable, standalone]
	var ids := {}       # id key -> id as given
	var conflicts := {}
	var kind := -1
	for raw in v:
		if not (raw is Dictionary):
			return {}
		var row: Dictionary = raw
		var id: Variant = _text(row.get(NODE))
		if not _id_ok(id):
			return {}
		var t := TYPE_INT if typeof(id) == TYPE_INT else TYPE_STRING
		if kind != -1 and kind != t:
			return {}
		kind = t
		var f: Array = []
		for k in FLAGS:
			if typeof(row.get(k)) != TYPE_BOOL:
				return {}
			f.append(bool(row[k]))
		var key := str(int(id)) if t == TYPE_INT else String(id)
		if not facts.has(key):
			facts[key] = f
			ids[key] = id
		elif facts[key] != f:
			conflicts[key] = true
	var legal: Array = []
	for key in facts:
		var f: Array = facts[key]
		if not conflicts.has(key) and f[0] and f[1] and f[2]:
			legal.append(ids[key])
	var bad: Array = []
	for key in conflicts:
		bad.append(ids[key])
	legal.sort()
	bad.sort()
	return {"legal": legal, "conflicts": bad}


static func _out(reason: String, node_id: Variant = null, candidates: Array = [], conflicts: Array = []) -> Dictionary:
	return {"reason": reason, NODE: node_id, "candidates": candidates, "conflicts": conflicts}
#endregion

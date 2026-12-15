## P06-4B r2: may the player open this map's lost parcel now, and what happens. Pure decision over
## plain data handed in by the main line (P06-4): it never creates items, writes saves, reads the
## clock or random numbers, marks anything done or changes its inputs. Writing the result in one
## commit (cross-run record gone, run container with all items, receipt, occupancy) and rolling back
## a failed write belong to the main line. A plan is not a save: until the commit lands nothing is
## spent, and the same call gives the same plan again.
##
## Identity is shared with 4A ([P06ParcelLocation]): expedition {run_id, map_id}, parcel {map_id,
## event_id} (the failed run that made it), this run's placement {run_id, map_id, event_id, node_id}.
## The parcel's identity (map + event) and this run's location (node) are kept apart.
##
## Call: P06ParcelOpen.decide(expedition, request, parcel, placed, here, receipts, containers)
##   expedition: {run_id, map_id} of the run in progress (other keys ignored)
##   request: {kind, run_id, map_id, event_id, node_id}: kind is one of KINDS; for CONFIRM and VIEW the
##     identity is the one captured when the offer / window was shown (a stale window keeps the old one)
##   parcel: this map's cross-run record {map_id, event_id, items: [{key: non-blank String}, ...]}
##     (only the keys are read); null / {} = none (never existed, or removed by an earlier opening)
##   placed: this run's 4A placement (P06ParcelLocation.record) or null / {}
##   here: {node_id, operable: bool}: where the player stands and whether that point takes an action now
##     (bag space, pickup counts and search charges left are not inputs: they never block opening)
##   receipts: committed opening receipts the save holds [{run_id, map_id, event_id, node_id, container_id}]
##   containers: ids of the run containers that really exist in this run
## Returns {reason, action, plan, container_id}:
##   KEEP: nothing to do, nothing spent (arrive, discover, search, cancel, leave, a look before opening)
##   REJECT: refused, keep everything as it is (stale or foreign window, wrong place, no parcel...)
##   RESTORE + container_id: this run already opened it; show the same container, inject nothing
##   HOLD: a committed receipt that does not add up (container gone, identities disagree): verify,
##     never rebuild from history
##   OPEN + plan: first opening; the main line checks every key against the record and commits
##   INVALID: malformed input
## Receipts are checked first: once this run committed an opening, no input can yield a second plan.
class_name P06ParcelOpen
extends RefCounted

#region request kinds
const ARRIVE := "arrive"
const DISCOVER := "discover"
const SEARCH := "search"
const VIEW := "view"         # look at the offer / an opened container
const CANCEL := "cancel"     # "Not now"
const LEAVE := "leave"       # leave the map without opening
const CONFIRM := "confirm"   # "Open"
const KINDS: Array[String] = [ARRIVE, DISCOVER, SEARCH, VIEW, CANCEL, LEAVE, CONFIRM]
#endregion

#region actions
const KEEP := "keep"
const REJECT := "reject"
const RESTORE := "restore"
const HOLD := "hold"
const OPEN := "open"
const INVALID := "invalid"
#endregion

#region reasons (KEEP uses the request kind itself)
const FIRST_OPEN := "first_open"
const RESTORED := "restored"
const OTHER_RUN := "other_run"              # a window from another run
const OTHER_MAP := "other_map"              # the request or the parcel belongs to another map
const NO_PARCEL := "no_parcel"              # no record for this map and nothing opened this run
const PARCEL_REPLACED := "parcel_replaced"  # the window points at a parcel this map no longer holds
const NO_LOCATION := "no_location"          # this run placed no spot (4A gave no node)
const LOCATION_MISMATCH := "location_mismatch"  # the placement belongs to another run, map or parcel
const WRONG_NODE := "wrong_node"            # the window, the placement and the player disagree on the node
const NOT_OPERABLE := "not_operable"        # the point cannot take an action right now
const CONTAINER_MISSING := "container_missing"  # receipt committed, container gone
const RECEIPT_MISMATCH := "receipt_mismatch"    # receipt names another node
const RECEIPT_TWICE := "receipt_twice"          # two receipts for one parcel
const RECEIPT_OTHER := "receipt_other"          # this run opened another parcel here, yet the save holds this one
const BAD_ITEMS := "bad_items"                  # record with no item, a blank or a repeated key
#endregion

const RUN := "run_id"
const MAP := "map_id"
const EVENT := "event_id"
const NODE := "node_id"
const KIND := "kind"
const ITEMS := "items"
const KEY := "key"
const OPERABLE := "operable"
const CONTAINER := "container_id"


static func decide(expedition: Variant, request: Variant, parcel: Variant, placed: Variant, here: Variant,
		receipts: Variant, containers: Variant) -> Dictionary:
	if not _expedition_ok(expedition) or not _request_ok(request) or not _here_ok(here):
		return _out(INVALID, INVALID)
	if not (receipts is Array) or not (containers is Array):
		return _out(INVALID, INVALID)
	for r in receipts:
		if not _receipt_ok(r):
			return _out(INVALID, INVALID)
	for c in containers:
		if not _id_ok(c):
			return _out(INVALID, INVALID)
	var ex := _clean(expedition)
	var rq := _clean(request)
	var kind := String(rq[KIND])
	if kind != CONFIRM and kind != VIEW:
		return _out(KEEP, kind)     # arriving, finding, searching, cancelling, leaving spend nothing
	if not _same(rq[RUN], ex[RUN]):
		return _out(REJECT, OTHER_RUN)
	if String(rq[MAP]) != String(ex[MAP]):
		return _out(REJECT, OTHER_MAP)
	var hr := _clean(here)
	# committed receipts first
	var mine: Array = []
	var others: Array = []
	for raw in receipts:
		var r := _clean(raw)
		if not _same(r[RUN], ex[RUN]) or String(r[MAP]) != String(ex[MAP]):
			continue     # another run's or another map's receipt: not this run's container
		(mine if _same(r[EVENT], rq[EVENT]) else others).append(r)
	if mine.size() > 1:
		return _out(HOLD, RECEIPT_TWICE)
	if mine.size() == 1:
		var r: Dictionary = mine[0]
		if not _same(r[NODE], rq[NODE]):
			return _out(HOLD, RECEIPT_MISMATCH)
		if not _has(containers, r[CONTAINER]):
			return _out(HOLD, CONTAINER_MISSING)
		if not _same(hr[NODE], r[NODE]):
			return _out(REJECT, WRONG_NODE)
		if not bool(hr[OPERABLE]):
			return _out(REJECT, NOT_OPERABLE)
		return _out(RESTORE, RESTORED, {}, r[CONTAINER])
	if not others.is_empty():
		# This run already opened another parcel on this map. A record for the requested parcel
		# beside that receipt cannot happen in one run (a new parcel only forms when a run fails):
		# hold. Otherwise the window is just stale: refuse it.
		if _is_empty(parcel):
			return _out(REJECT, PARCEL_REPLACED)
		if not _parcel_ok(parcel):
			return _out(INVALID, INVALID)
		var cur := _clean(parcel)
		if String(cur[MAP]) == String(ex[MAP]) and _same(cur[EVENT], rq[EVENT]):
			return _out(HOLD, RECEIPT_OTHER)
		return _out(REJECT, PARCEL_REPLACED)
	if kind == VIEW:
		return _out(KEEP, VIEW)     # looking at the offer spends nothing
	# first opening
	if _is_empty(parcel):
		return _out(REJECT, NO_PARCEL)
	if not _parcel_ok(parcel):
		return _out(INVALID, INVALID)
	var pc := _clean(parcel)
	if String(pc[MAP]) != String(ex[MAP]):
		return _out(REJECT, OTHER_MAP)
	if not _same(pc[EVENT], rq[EVENT]):
		return _out(REJECT, PARCEL_REPLACED)
	var keys := _keys(pc[ITEMS])
	if keys.is_empty():
		return _out(HOLD, BAD_ITEMS)
	if _is_empty(placed):
		return _out(REJECT, NO_LOCATION)
	if not _placed_ok(placed):
		return _out(INVALID, INVALID)
	var pl := _clean(placed)
	if not _same(pl[RUN], ex[RUN]) or String(pl[MAP]) != String(ex[MAP]) or not _same(pl[EVENT], pc[EVENT]):
		return _out(REJECT, LOCATION_MISMATCH)
	if not _same(pl[NODE], rq[NODE]) or not _same(hr[NODE], pl[NODE]):
		return _out(REJECT, WRONG_NODE)
	if not bool(hr[OPERABLE]):
		return _out(REJECT, NOT_OPERABLE)
	var box := container_of(ex[RUN], ex[MAP], pc[EVENT])
	var plan := {RUN: ex[RUN], MAP: String(ex[MAP]), EVENT: pc[EVENT], NODE: pl[NODE], "keys": keys,
		"receipt": {RUN: ex[RUN], MAP: String(ex[MAP]), EVENT: pc[EVENT], NODE: pl[NODE], CONTAINER: box},
		"drop_record": {MAP: String(ex[MAP]), EVENT: pc[EVENT]}}
	return _out(OPEN, FIRST_OPEN, plan, box)


## The run container's id for one parcel opened in one run (same inputs, same id: a retried plan
## names the same container)
static func container_of(run_id: Variant, map_id: Variant, event_id: Variant) -> String:
	return "p06_parcel|%s|%s|%s" % [var_to_str(_text(run_id)), String(map_id), var_to_str(_text(event_id))]


## What the identity records look like once the main line committed [param result] (pure: a new
## dictionary; KEEP / REJECT / RESTORE / HOLD / INVALID leave it as it was). [param state] =
## {parcel, receipts, containers} as passed to [method decide].
static func committed(state: Dictionary, result: Dictionary) -> Dictionary:
	var out := state.duplicate(true)
	if String(result.get("action", "")) != OPEN:
		return out
	var plan: Dictionary = result["plan"]
	out["parcel"] = null
	var receipts: Array = out.get("receipts", [])
	receipts.append((plan["receipt"] as Dictionary).duplicate(true))
	out["receipts"] = receipts
	var boxes: Array = out.get("containers", [])
	boxes.append(String(plan["receipt"][CONTAINER]))
	out["containers"] = boxes
	return out


#region checks
## A whole float (saves come back through JSON) as an int; anything else as given
static func _num(v: Variant) -> Variant:
	if typeof(v) == TYPE_FLOAT and is_finite(float(v)) and float(v) == floorf(float(v)) and absf(float(v)) < 9.0e15:
		return int(v)
	return v


static func _text(v: Variant) -> Variant:
	var n: Variant = _num(v)
	return String(n) if n is StringName else n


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
	var x: Variant = _text(a)
	var y: Variant = _text(b)
	if (typeof(x) == TYPE_INT) != (typeof(y) == TYPE_INT):
		return false
	return int(x) == int(y) if typeof(x) == TYPE_INT else String(x) == String(y)


static func _is_empty(v: Variant) -> bool:
	return v == null or (v is Dictionary and (v as Dictionary).is_empty())


static func _has(ids: Array, v: Variant) -> bool:
	for x in ids:
		if _same(x, v):
			return true
	return false


static func _expedition_ok(v: Variant) -> bool:
	return v is Dictionary and _id_ok((v as Dictionary).get(RUN)) and _text_ok((v as Dictionary).get(MAP))


static func _request_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var d: Dictionary = v
	var kind: Variant = d.get(KIND)
	if not ((kind is String or kind is StringName) and KINDS.has(String(kind))):
		return false
	if String(kind) != CONFIRM and String(kind) != VIEW:
		return true     # nothing else is read for these
	return _id_ok(d.get(RUN)) and _text_ok(d.get(MAP)) and _id_ok(d.get(EVENT)) and _id_ok(d.get(NODE))


static func _here_ok(v: Variant) -> bool:
	return v is Dictionary and _id_ok((v as Dictionary).get(NODE)) and typeof((v as Dictionary).get(OPERABLE)) == TYPE_BOOL


static func _parcel_ok(v: Variant) -> bool:
	return v is Dictionary and _text_ok((v as Dictionary).get(MAP)) and _id_ok((v as Dictionary).get(EVENT)) \
		and (v as Dictionary).get(ITEMS) is Array


static func _placed_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var d: Dictionary = v
	return _id_ok(d.get(RUN)) and _text_ok(d.get(MAP)) and _id_ok(d.get(EVENT)) and _id_ok(d.get(NODE))


static func _receipt_ok(v: Variant) -> bool:
	return _placed_ok(v) and _id_ok((v as Dictionary).get(CONTAINER))


## Item keys in record order; [] when an entry is not a dictionary, a key is blank or repeated, or
## the record holds no item
static func _keys(items: Array) -> Array:
	var out: Array = []
	for e in items:
		if not (e is Dictionary) or not _text_ok((e as Dictionary).get(KEY)):
			return []
		var k := String((e as Dictionary)[KEY])
		if out.has(k):
			return []
		out.append(k)
	return out


static func _out(action: String, reason: String, plan: Dictionary = {}, container: Variant = null) -> Dictionary:
	return {"reason": reason, "action": action, "plan": plan, CONTAINER: container}
#endregion

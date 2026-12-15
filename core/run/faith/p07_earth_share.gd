## P07-1A: "share the guard" trial for the earth guard pillar. A pillar shield with the earth guard
## layer normally gives itself +1 block and one touching shield +1; when the trial is on, its own +1
## goes to that same neighbour as well (total unchanged, only moved).
##
## Read-only preview built on the real rule output: [method BuildLayers.earth_guard_grants] (zones,
## neighbour pick, dormancy) and [method EarthHeaven.roles] (only to name why nothing moves). It never
## recomputes zones or neighbours, never grants a layer, never touches the board, instances, compile,
## saves or random state.
##
## Call: P07EarthShare.preview(board, fighters, dormant, source_uid, enabled)
## Returns {reason, source_uid, target_uid, before, after}:
##   before / after: {uid: extra block from THIS source only}, keyed by instance uid ascending.
##   target_uid: the neighbour the rule already picked, else GridInventory.EMPTY_UID.
##   reason "shared" (moved once) or "disabled" (would move; trial off) carry the target; every other
##   reason keeps after == before. "unknown_source" / "invalid" carry empty tables.
class_name P07EarthShare
extends RefCounted

const REASON_SHARED := "shared"
const REASON_DISABLED := "disabled"
const REASON_UNKNOWN_SOURCE := "unknown_source"
const REASON_INVALID := "invalid"
const REASON_NO_LAYER := "no_layer"
const REASON_BENCHED := "benched"
const REASON_DORMANT := "dormant"
const REASON_GROUND := "ground"
const REASON_DOME := "dome"
const REASON_NO_NEIGHBOUR := "no_neighbour"
const REASON_NO_SELF := "no_self"


static func preview(board: GridInventory, fighters: Array[int], dormant: Dictionary, source_uid: int, enabled: bool) -> Dictionary:
	var empty := GridInventory.EMPTY_UID
	if board == null or source_uid == empty:
		return _out(REASON_UNKNOWN_SOURCE, source_uid, empty, {}, {})
	var src := board.get_item(source_uid)
	if src == null:
		return _out(REASON_UNKNOWN_SOURCE, source_uid, empty, {}, {})
	if src.uid != source_uid or not _fighters_ok(board, fighters):
		return _out(REASON_INVALID, source_uid, empty, {}, {})
	# this source's real contribution, straight from the rule
	var before := {}
	var self_amount := 0
	var target := empty
	for g in BuildLayers.earth_guard_grants(board, fighters, dormant):
		if int(g["from"]) != source_uid:
			continue
		var to := int(g["to"])
		if before.has(to):
			return _out(REASON_INVALID, source_uid, empty, {}, {})     # one grant per receiver
		before[to] = int(g["amount"])
		if to == source_uid:
			self_amount = int(g["amount"])
		elif target != empty:
			return _out(REASON_INVALID, source_uid, empty, {}, {})     # the rule names at most one neighbour
		else:
			target = to
	before = _sorted(before)
	var why := _why_not(board, fighters, dormant, src, before, target, self_amount)
	if not why.is_empty():
		return _out(why, source_uid, empty, before, before.duplicate())
	if not enabled:
		return _out(REASON_DISABLED, source_uid, target, before, before.duplicate())
	var after := before.duplicate()
	after[source_uid] = 0
	after[target] = int(after.get(target, 0)) + self_amount
	return _out(REASON_SHARED, source_uid, target, before, _sorted(after))


## Why this source's own +1 cannot move; "" when it can.
static func _why_not(board: GridInventory, fighters: Array[int], dormant: Dictionary, src: ItemInstance,
		before: Dictionary, target: int, self_amount: int) -> String:
	if StringName(String(TempLayers.of(src).get("kind", ""))) != TempLayers.EARTH_GUARD:
		return REASON_NO_LAYER
	if not fighters.has(src.uid):
		return REASON_BENCHED
	if dormant.has(src.uid):
		return REASON_DORMANT
	var role: StringName = EarthHeaven.roles(board, true).get(src.uid, &"")
	if before.is_empty():
		return REASON_DOME if role == EarthHeaven.DOME else REASON_INVALID
	if role == EarthHeaven.GROUND:
		return REASON_GROUND
	if role != EarthHeaven.PILLAR:
		return REASON_INVALID     # grants exist but the rule's own zone says otherwise
	if self_amount <= 0:
		return REASON_NO_SELF
	if target == GridInventory.EMPTY_UID:
		return REASON_NO_NEIGHBOUR
	return ""


## Every fighter is a distinct instance on this board.
static func _fighters_ok(board: GridInventory, fighters: Array[int]) -> bool:
	var seen := {}
	for uid in fighters:
		if seen.has(uid) or board.get_item(uid) == null:
			return false
		seen[uid] = true
	return true


static func _sorted(d: Dictionary) -> Dictionary:
	var keys := d.keys()
	keys.sort()
	var out := {}
	for k in keys:
		out[k] = d[k]
	return out


static func _out(reason: String, source_uid: int, target_uid: int, before: Dictionary, after: Dictionary) -> Dictionary:
	return {"reason": reason, "source_uid": source_uid, "target_uid": target_uid, "before": before, "after": after}

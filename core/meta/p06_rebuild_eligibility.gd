## P06-5A: may this lost piece be rebuilt at the smithy (C8 / C10 eligibility part only).
## Pure verdict over one snapshot the main dev line aggregates for one save, one registered
## piece and its original item (fresh snapshot for preview and again for the final confirm).
## No side effects, no global reads: never scans warehouses, reads saves, prices, charges or
## creates items. Materials, fees and the deal itself stay with the existing Smithy.
##
## Call: P06RebuildEligibility.evaluate(snapshot) -> {eligible: bool, reason: String}
##   snapshot: {def_id, item_key: non-blank String; allowed, registered, consumed,
##              scan_complete: bool; loss_state: String; occupancy: Array of String}
## Order: invalid > not_allowed > unregistered > already_rebuilt > recoverable > occupied
##        > not_final > eligible. Only "eligible" has eligible == true.
class_name P06RebuildEligibility
extends RefCounted

const REASON_ELIGIBLE := "eligible"
const REASON_INVALID := "invalid"
const REASON_NOT_ALLOWED := "not_allowed"
const REASON_UNREGISTERED := "unregistered"
const REASON_ALREADY_REBUILT := "already_rebuilt"
const REASON_RECOVERABLE := "recoverable"
const REASON_OCCUPIED := "occupied"
const REASON_NOT_FINAL := "not_final"

## loss states the main line may report
const RECOVERABLE_STATES := ["waiting", "active"]
const LOSS_STATES := ["waiting", "active", "recovered", "unconfirmed", "expired", "permanent"]
const FINAL_STATES := ["expired", "permanent"]

## where the original (or a same-unique item) may still be held
const OCCUPANCY := ["run", "warehouse", "pending", "entrusted", "sacrifice", "recovery", "loan", "other_unique"]

const FLAGS := ["allowed", "registered", "consumed", "scan_complete"]


static func evaluate(snapshot: Variant) -> Dictionary:
	if not _ok(snapshot):
		return _out(REASON_INVALID)
	var s: Dictionary = snapshot
	if not s["allowed"]:
		return _out(REASON_NOT_ALLOWED)
	if not s["registered"]:
		return _out(REASON_UNREGISTERED)
	if s["consumed"]:
		return _out(REASON_ALREADY_REBUILT)
	var state := String(s["loss_state"])
	if RECOVERABLE_STATES.has(state):
		return _out(REASON_RECOVERABLE)
	if state == "recovered" or not (s["occupancy"] as Array).is_empty():
		return _out(REASON_OCCUPIED)
	if not FINAL_STATES.has(state):
		return _out(REASON_NOT_FINAL)     # "unconfirmed"
	return _out(REASON_ELIGIBLE)


static func _key(v: Variant) -> bool:
	return (v is String or v is StringName) and not String(v).strip_edges().is_empty()


## Missing fields, blank ids, non-bool flags, unknown states or occupancy kinds and an
## unfinished scan are all rejected: unknown is never read as empty.
static func _ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var s: Dictionary = v
	if not _key(s.get("def_id")) or not _key(s.get("item_key")):
		return false
	for f in FLAGS:
		if typeof(s.get(f)) != TYPE_BOOL:
			return false
	if not s["scan_complete"]:
		return false
	var state: Variant = s.get("loss_state")
	if not (state is String or state is StringName) or not LOSS_STATES.has(String(state)):
		return false
	if not (s.get("occupancy") is Array):
		return false
	for o in s["occupancy"]:
		if not (o is String or o is StringName) or not OCCUPANCY.has(String(o)):
			return false
	return true


static func _out(reason: String) -> Dictionary:
	return {"eligible": reason == REASON_ELIGIBLE, "reason": reason}

## P06-3A: pick which lost equipment piece a defeat may later recover (C5 selection rule only).
## Pure function over a read-only projection of the settlement: never creates, moves or
## destroys items, never writes saves, never touches the inputs or any random state.
## Wiring (who builds `rows`, saving the pending pack) belongs to the main dev line.
##
## Call: P06LossSelector.select_loss(rows, eligible_ids, has_pending) -> {item_key, reason}
##   rows: Array of Dictionary {item_key: String (stable, non-empty), def_id: String/StringName,
##         value: int (base value), is_equipment: bool, unprotected_loss: bool}
##   eligible_ids: Array of def ids recoverable this time
##   has_pending: an active recovery pack already exists
## reason: "pending" > "invalid" > "selected" / "none". item_key is "" unless selected.
class_name P06LossSelector
extends RefCounted

const REASON_SELECTED := "selected"
const REASON_NONE := "none"
const REASON_PENDING := "pending"
const REASON_INVALID := "invalid"

const KEY := "item_key"
const DEF := "def_id"
const VALUE := "value"
const EQUIP := "is_equipment"
const UNPROTECTED := "unprotected_loss"


static func select_loss(rows: Array, eligible_ids: Array, has_pending: bool) -> Dictionary:
	if has_pending:
		return _out("", REASON_PENDING)
	if not _valid(rows, eligible_ids):
		return _out("", REASON_INVALID)
	var allow := {}
	for id in eligible_ids:
		allow[String(id)] = true
	var best: Dictionary = {}
	for r in rows:
		var row: Dictionary = r
		if not (row[EQUIP] and row[UNPROTECTED]):
			continue
		if not allow.has(String(row[DEF])):
			continue
		if best.is_empty() or _better(row, best):
			best = row
	if best.is_empty():
		return _out("", REASON_NONE)
	return _out(String(best[KEY]), REASON_SELECTED)


## Higher base value first; ties go to the smaller stable key (plain string order).
static func _better(a: Dictionary, b: Dictionary) -> bool:
	var va := int(a[VALUE])
	var vb := int(b[VALUE])
	if va != vb:
		return va > vb
	return String(a[KEY]) < String(b[KEY])


## Missing identity, duplicate keys or contradictory fields -> the caller keeps the old state.
static func _valid(rows: Array, eligible_ids: Array) -> bool:
	for id in eligible_ids:
		if not (id is String or id is StringName) or String(id).strip_edges().is_empty():     # QA-Selector-Blank: blank = missing
			return false
	var seen := {}
	for r in rows:
		if not (r is Dictionary):
			return false
		var row: Dictionary = r
		var key: Variant = row.get(KEY)
		if not (key is String or key is StringName) or String(key).strip_edges().is_empty():
			return false
		if seen.has(String(key)):
			return false
		seen[String(key)] = true
		var def: Variant = row.get(DEF)
		if not (def is String or def is StringName) or String(def).strip_edges().is_empty():     # QA-Selector-Blank
			return false
		if not (row.get(VALUE) is int) or int(row[VALUE]) < 0:
			return false
		if not (row.get(EQUIP) is bool) or not (row.get(UNPROTECTED) is bool):
			return false
	return true


static func _out(key: String, reason: String) -> Dictionary:
	return {KEY: key, "reason": reason}

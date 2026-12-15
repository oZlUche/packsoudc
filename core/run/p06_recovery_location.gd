## P06-4A: pick where a recovery pack is placed among reachable nodes (C6 location rule only).
## Pure function over a read-only map snapshot given by the main dev line: never infers
## reachability, never adds default nodes, never touches inputs, random state, map or items.
## Final re-check before placing, saving and restoring a placed node belong to the main line.
##
## Call: P06RecoveryLocation.select_location(loss_chapter, current_chapter, loss_danger, rows, max_delta)
##   loss_chapter / current_chapter: chapter id (String / StringName, non-blank) or int
##   loss_danger: int >= 0, MapNode.danger where the loss happened
##   rows: Array of Dictionary {node_id: int, danger: int (MapNode.danger), reachable: bool, placeable: bool}
##   max_delta: int >= 0, largest allowed |danger - loss_danger| (first trial: 1)
## Returns {reason, node_id}: "selected" + int id, else "other_chapter" / "no_location" / "invalid" + null.
class_name P06RecoveryLocation
extends RefCounted

const REASON_SELECTED := "selected"
const REASON_OTHER_CHAPTER := "other_chapter"
const REASON_NO_LOCATION := "no_location"
const REASON_INVALID := "invalid"

const NODE := "node_id"
const DANGER := "danger"
const REACHABLE := "reachable"
const PLACEABLE := "placeable"


static func select_location(loss_chapter: Variant, current_chapter: Variant, loss_danger: Variant, rows: Variant, max_delta: Variant) -> Dictionary:
	if not _chapter_ok(loss_chapter) or not _chapter_ok(current_chapter):
		return _out(null, REASON_INVALID)
	if (typeof(loss_chapter) == TYPE_INT) != (typeof(current_chapter) == TYPE_INT):
		return _out(null, REASON_INVALID)     # an int id and a string id contradict each other
	if not _non_neg_int(loss_danger) or not _non_neg_int(max_delta):
		return _out(null, REASON_INVALID)
	if not _same_chapter(loss_chapter, current_chapter):
		return _out(null, REASON_OTHER_CHAPTER)
	if not (rows is Array) or not _rows_ok(rows):
		return _out(null, REASON_INVALID)
	var best: Dictionary = {}
	var best_gap := 0
	for r in rows:
		var row: Dictionary = r
		if not (row[REACHABLE] and row[PLACEABLE]):
			continue
		var gap := absi(int(row[DANGER]) - int(loss_danger))
		if gap > int(max_delta):
			continue
		if best.is_empty() or gap < best_gap or (gap == best_gap and int(row[NODE]) < int(best[NODE])):
			best = row
			best_gap = gap
	if best.is_empty():
		return _out(null, REASON_NO_LOCATION)
	return _out(int(best[NODE]), REASON_SELECTED)


static func _chapter_ok(c: Variant) -> bool:
	if typeof(c) == TYPE_INT:
		return true
	return (c is String or c is StringName) and not String(c).strip_edges().is_empty()


static func _same_chapter(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_INT:
		return int(a) == int(b)
	return String(a) == String(b)


static func _non_neg_int(v: Variant) -> bool:
	return typeof(v) == TYPE_INT and int(v) >= 0


## Duplicate node ids, missing or mistyped fields -> invalid; nothing is guessed or defaulted.
static func _rows_ok(rows: Array) -> bool:
	var seen := {}
	for r in rows:
		if not (r is Dictionary):
			return false
		var row: Dictionary = r
		if typeof(row.get(NODE)) != TYPE_INT or not _non_neg_int(row.get(DANGER)):
			return false
		if typeof(row.get(REACHABLE)) != TYPE_BOOL or typeof(row.get(PLACEABLE)) != TYPE_BOOL:
			return false
		if seen.has(int(row[NODE])):
			return false
		seen[int(row[NODE])] = true
	return true


static func _out(node_id: Variant, reason: String) -> Dictionary:
	return {"reason": reason, NODE: node_id}

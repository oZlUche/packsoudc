extends RefCounted

const _VERSION: int = 1
const _TRACK_LIGHT: String = "light"
const _TRACK_HOME: String = "home"
const _KEY_NEXT: String = "next_move"
const _KEY_REFUNDED: String = "refunded"


static func quote(state: Dictionary, intent: MoveIntent, fresh: bool, paid: int, weight: int, capacity: int, light: bool, home: bool) -> Dictionary:
	if intent == null:
		return {}
	if intent.kind != MoveIntent.STEP:
		return {}
	if intent.from_id < 0 or intent.to_id < 0 or intent.from_id == intent.to_id:
		return {}
	var track: String = ""
	if fresh:
		if not light:
			return {}
		if capacity <= 0 or weight * 2 >= capacity:
			return {}
		track = _TRACK_LIGHT
	else:
		if not home:
			return {}
		track = _TRACK_HOME
	var p_key: String = track + "_progress"
	var q_key: String = track + "_pending"
	var p_before: int = clampi(_get_int(state, p_key, 0), 0, _limit(track) - 1)
	var q_before: int = clampi(_get_int(state, q_key, 0), 0, 2147483647)
	var paid_now: int = maxi(paid, 0)
	var result: Dictionary = _advance(p_before, q_before, paid_now, _limit(track))
	var p_after: int = int(result.get("progress", 0))
	var q_after: int = int(result.get("pending", 0))
	var refund: int = int(result.get("refund", 0))
	return {
		"version": _VERSION,
		"move": _get_int(state, _KEY_NEXT, 0),
		"track": track,
		"fresh": fresh,
		"paid": paid_now,
		"weight": weight,
		"capacity": capacity,
		"light": light,
		"home": home,
		"from": intent.from_id,
		"to": intent.to_id,
		"progress_before": p_before,
		"pending_before": q_before,
		"progress_after": p_after,
		"pending_after": q_after,
		"refund": refund,
		"refunded_before": _get_int(state, _KEY_REFUNDED, 0),
	}


static func commit(state: Dictionary, ticket: Dictionary) -> bool:
	if ticket.is_empty():
		return false
	if int(ticket.get("version", 0)) != _VERSION:
		return false
	var move_id: int = int(ticket.get("move", -1))
	if move_id < 0 or move_id != _get_int(state, _KEY_NEXT, 0):
		return false
	var track: String = String(ticket.get("track", ""))
	if track != _TRACK_LIGHT and track != _TRACK_HOME:
		return false
	var is_fresh: bool = bool(ticket.get("fresh", false))
	if is_fresh:
		if track != _TRACK_LIGHT or not bool(ticket.get("light", false)):
			return false
		var q_weight: int = int(ticket.get("weight", 0))
		var q_capacity: int = int(ticket.get("capacity", 0))
		if q_capacity <= 0 or q_weight * 2 >= q_capacity:
			return false
	else:
		if track != _TRACK_HOME or not bool(ticket.get("home", false)):
			return false
	var p_key: String = track + "_progress"
	var q_key: String = track + "_pending"
	var p_before: int = int(ticket.get("progress_before", -1))
	var q_before: int = int(ticket.get("pending_before", -1))
	var p_after: int = int(ticket.get("progress_after", -1))
	var q_after: int = int(ticket.get("pending_after", -1))
	var refund: int = int(ticket.get("refund", -1))
	if p_before < 0 or p_before >= _limit(track) or q_before < 0:
		return false
	if p_after < 0 or p_after >= _limit(track) or q_after < 0:
		return false
	if refund < 0 or refund > 1:
		return false
	if _get_int(state, p_key, 0) != p_before:
		return false
	if _get_int(state, q_key, 0) != q_before:
		return false
	var refunded_before: int = int(ticket.get("refunded_before", -1))
	if refunded_before < 0 or refunded_before != _get_int(state, _KEY_REFUNDED, 0):
		return false
	var paid_now: int = maxi(int(ticket.get("paid", 0)), 0)
	var result: Dictionary = _advance(p_before, q_before, paid_now, _limit(track))
	if int(result.get("progress", -1)) != p_after:
		return false
	if int(result.get("pending", -1)) != q_after:
		return false
	if int(result.get("refund", -1)) != refund:
		return false
	state[p_key] = p_after
	state[q_key] = q_after
	state[_KEY_REFUNDED] = refunded_before + refund
	state[_KEY_NEXT] = move_id + 1
	return true


static func hint(state: Dictionary, light: bool, home: bool) -> String:
	var parts: String = ""
	if light:
		parts += "轻装：" + _progress_text(state, _TRACK_LIGHT)
	else:
		parts += "轻装：未持有"
	parts += "；"
	if home:
		parts += "归途：" + _progress_text(state, _TRACK_HOME)
	else:
		parts += "归途：未持有"
	parts += "；累计返时：" + str(_get_int(state, _KEY_REFUNDED, 0))
	return parts


static func _limit(track: String) -> int:
	return 3 if track == _TRACK_LIGHT else 2


static func _advance(progress: int, pending: int, paid: int, limit: int) -> Dictionary:
	var next := progress + 1
	var due := pending + int(next >= limit)
	var refund := int(paid > 0 and due > 0)
	return {"progress": next % limit, "pending": due - refund, "refund": refund}


static func _progress_text(state: Dictionary, track: String) -> String:
	var p_key: String = track + "_progress"
	var q_key: String = track + "_pending"
	var p: int = clampi(_get_int(state, p_key, 0), 0, _limit(track) - 1)
	var q: int = clampi(_get_int(state, q_key, 0), 0, 2147483647)
	if q > 0:
		return "待返%d · %d/%d" % [q, p, _limit(track)]
	return "%d/%d" % [p, _limit(track)]


static func _get_int(state: Dictionary, key: String, fallback: int) -> int:
	if not state.has(key):
		return fallback
	return int(state[key])

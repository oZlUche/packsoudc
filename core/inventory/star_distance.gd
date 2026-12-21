extends RefCounted

const LANE_COUNT: int = 3
const COOLDOWNS: Dictionary = {2: 2, 3: 4, 4: 6, 5: 10, 6: 15}

var _last_ids: Array[String] = ["", "", ""]
var _remaining: Array[int] = [0, 0, 0]


func evaluate(hits: Array, commit: bool, calibration: int = 0) -> Array:
	var result: Array = []
	var rank: int = clampi(calibration, 0, 3)
	for i: int in range(hits.size()):
		if i >= LANE_COUNT:
			result.append({})
			continue
		var raw: Variant = hits[i]
		if typeof(raw) != TYPE_DICTIONARY:
			result.append({})
			continue
		var hit: Dictionary = raw
		if hit.is_empty() or typeof(hit.get("id", null)) != TYPE_STRING:
			result.append({})
			continue
		var id: String = hit["id"]
		var length: int = id.length()
		if length < 2 or length > 6:
			result.append({})
			continue
		var last: String = _last_ids[i]
		if last == "":
			if commit:
				_last_ids[i] = id
				_remaining[i] = 0
			result.append(hit.duplicate(true))
		elif id == last:
			result.append(hit.duplicate(true))
		elif _remaining[i] <= 0:
			if commit:
				_last_ids[i] = id
				_remaining[i] = _cooldown(length, rank)
			result.append(hit.duplicate(true))
		else:
			result.append({})
	return result


func remaining(lane: int) -> int:
	if lane < 0 or lane >= LANE_COUNT:
		return 0
	return _remaining[lane]


func travel(distance: int) -> void:
	if distance <= 0:
		return
	for i: int in range(LANE_COUNT):
		_remaining[i] = maxi(0, _remaining[i] - distance)


func _cooldown(length: int, rank: int) -> int:
	var base: int = COOLDOWNS[length]
	@warning_ignore("integer_division")
	var scaled: int = (base * (100 - 15 * rank) + 99) / 100
	return maxi(1, scaled)

func locked_id(lane: int) -> String:
	return _last_ids[lane] if remaining(lane) > 0 else ""

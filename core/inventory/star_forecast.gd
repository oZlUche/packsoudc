extends RefCounted

const Distance := preload("res://core/inventory/star_distance.gd")
const Trial := preload("res://core/inventory/star_trial.gd")


static func forecast(lines: Array, trial: Trial, distance: Distance, rank: int) -> Dictionary:
	var copy: Distance = Distance.new()
	copy._last_ids.assign(distance._last_ids)
	copy._remaining.assign(distance._remaining)
	var candidates: Array = trial.resolve(lines)
	var hits: Array = copy.evaluate(candidates, true, rank)
	for i: int in range(lines.size()):
		var locked: String = copy.locked_id(i)
		if hits[i].is_empty() and not locked.is_empty():
			hits[i] = trial.resolve([lines[i]], locked)[0]
	var durations: Array[int] = []
	for i: int in range(lines.size()):
		durations.append(copy.remaining(i))
	return {"hits": hits, "remaining": durations}

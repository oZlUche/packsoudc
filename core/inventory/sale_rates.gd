extends RefCounted

static func calculate(price: int, cells: int, weight: int) -> Dictionary:
	if price < 0:
		return {}
	var result := {}
	if cells > 0:
		result["cell"] = float(price) / cells
	if weight > 0:
		result["weight"] = float(price) / weight
	return result

extends RefCounted

static func preview(taken: int, given: int, offer: int, wallet: int, purse: int) -> Dictionary:
	var diff: int = taken - given - offer
	if diff > 0:
		return {"side": "mine", "due": diff, "short": maxi(0, diff - wallet)}
	if diff < 0:
		return {"side": "his", "due": -diff, "short": maxi(0, -diff - purse)}
	return {"side": "even", "due": 0, "short": 0}

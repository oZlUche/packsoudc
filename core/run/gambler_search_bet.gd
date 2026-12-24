extends RefCounted

const MAX_SAFE_INT: int = 9007199254740991
const SAFE_FLOAT_EXCLUSIVE: float = 9007199254740992.0
const MAX_ACTUAL_COUNT: int = 900719925474099
const MAX_BET: int = 132


static func make_offer(
		balance: int,
		scale: StringName,
		difficulty: int,
		baseline_tenths: int,
		base: int = 30
) -> Dictionary:
	if balance < 0:
		return {}
	if difficulty < 0 or difficulty > 12:
		return {}
	if baseline_tenths < 0 or baseline_tenths > MAX_SAFE_INT:
		return {}

	var scale_numerator: int = 0
	var scale_denominator: int = 1
	match scale:
		&"small":
			scale_numerator = 4
			scale_denominator = 5
		&"medium":
			scale_numerator = 5
			scale_denominator = 5
		&"large":
			scale_numerator = 13
			scale_denominator = 10
		&"empty":
			scale_numerator = 5
			scale_denominator = 5
		_:
			return {}

	@warning_ignore("integer_division")
	var formula_cap: int = (
		base * scale_numerator * (5 + difficulty)
	) / (scale_denominator * 5)

	var cap: int = formula_cap
	if balance < cap:
		cap = balance

	return {
		"cap": cap,
		"baseline_tenths": baseline_tenths,
	}


static func take(
		offer: Dictionary,
		direction: StringName,
		stake: int
) -> Dictionary:
	if offer.size() != 2:
		return {}
	if not offer.has("cap") or not offer.has("baseline_tenths"):
		return {}
	if direction != &"high" and direction != &"low":
		return {}
	if stake <= 0:
		return {}

	var cap_value: Variant = _decode_safe_int(offer["cap"])
	if cap_value == null:
		return {}
	var baseline_value: Variant = _decode_safe_int(offer["baseline_tenths"])
	if baseline_value == null:
		return {}

	var cap: int = cap_value
	var baseline_tenths: int = baseline_value
	if cap < 0 or cap > MAX_BET:
		return {}
	if baseline_tenths < 0:
		return {}
	if stake > cap:
		return {}

	var direction_text: String = "high"
	if direction == &"low":
		direction_text = "low"

	return {
		"stake": stake,
		"baseline_tenths": baseline_tenths,
		"direction": direction_text,
	}


static func restore(hand: Dictionary) -> Dictionary:
	if hand.size() != 3:
		return {}
	if not hand.has("stake"):
		return {}
	if not hand.has("baseline_tenths"):
		return {}
	if not hand.has("direction"):
		return {}

	var stake_value: Variant = _decode_safe_int(hand["stake"])
	if stake_value == null:
		return {}
	var baseline_value: Variant = _decode_safe_int(hand["baseline_tenths"])
	if baseline_value == null:
		return {}

	var stake: int = stake_value
	var baseline_tenths: int = baseline_value
	if stake <= 0 or stake > MAX_BET:
		return {}
	if baseline_tenths < 0:
		return {}

	var direction_value: Variant = hand["direction"]
	var direction_text: String = ""
	var direction_type: int = typeof(direction_value)
	if direction_type == TYPE_STRING or direction_type == TYPE_STRING_NAME:
		direction_text = String(direction_value)
	else:
		return {}

	if direction_text != "high" and direction_text != "low":
		return {}

	return {
		"stake": stake,
		"baseline_tenths": baseline_tenths,
		"direction": direction_text,
	}


static func resolve(
		hand: Dictionary,
		actual_count: int,
		disposition: StringName
) -> Dictionary:
	var active: Dictionary = restore(hand)
	if active.is_empty():
		return {}

	if (
		disposition != &"search"
		and disposition != &"abandon"
		and disposition != &"void"
		and disposition != &"terminal"
	):
		return {}

	var stake: int = int(active["stake"])
	var baseline_tenths: int = int(active["baseline_tenths"])
	var direction: String = String(active["direction"])

	var status: String = ""
	var payout: int = 0

	if disposition == &"void":
		status = "void"
		payout = stake
	elif disposition == &"abandon" or disposition == &"terminal":
		status = "terminal"
		payout = 0
	else:
		if actual_count < 0 or actual_count > MAX_ACTUAL_COUNT:
			return {}

		var actual_tenths: int = actual_count * 10
		if actual_tenths == baseline_tenths:
			status = "tied"
			payout = stake
		elif (
			(actual_tenths > baseline_tenths and direction == "high")
			or (actual_tenths < baseline_tenths and direction == "low")
		):
			status = "won"
			payout = stake * 2
		else:
			status = "lost"
			payout = 0

	return {
		"payout": payout,
		"status": status,
		"hand": {},
	}


static func _decode_safe_int(value: Variant) -> Variant:
	var value_type: int = typeof(value)

	if value_type == TYPE_INT:
		var integer_value: int = value
		if integer_value < -MAX_SAFE_INT or integer_value > MAX_SAFE_INT:
			return null
		return integer_value

	if value_type == TYPE_FLOAT:
		var float_value: float = value
		if not is_finite(float_value):
			return null
		if (
			float_value >= SAFE_FLOAT_EXCLUSIVE
			or float_value <= -SAFE_FLOAT_EXCLUSIVE
		):
			return null
		if float_value != floor(float_value):
			return null
		return int(float_value)

	return null

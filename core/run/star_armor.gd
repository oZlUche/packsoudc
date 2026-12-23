extends RefCounted

static func bonus(hits: Array, weight: int, capacity: int, native_armor: float) -> float:
	var aa_armor: float = 0.0
	var aba_percent: float = 0.0

	for hit: Variant in hits:
		if not (hit is Dictionary):
			continue
		var entry: Dictionary = hit as Dictionary

		var id: Variant = entry.get("id", "")
		if id != "AA" and id != "ABA":
			continue

		var extras: Variant = entry.get("extra", {})
		if not (extras is Dictionary):
			continue
		var extras_dict: Dictionary = extras as Dictionary

		var a_value: Variant = extras_dict.get("A", 0)
		var b_value: Variant = extras_dict.get("B", 0)

		if typeof(a_value) != TYPE_INT or typeof(b_value) != TYPE_INT:
			continue

		var extra_a: int = a_value as int
		var extra_b: int = b_value as int

		if extra_a < 0 or extra_b < 0:
			continue

		if id == "AA":
			aa_armor += 8.0 + 4.0 * float(extra_a)
		else: # ABA
			aba_percent += 0.30 + 0.10 * float(extra_a) + 0.05 * float(extra_b)

	var factor: int = mini(maxi(weight, 0), maxi(capacity, 0))
	var aba_armor: float = float(factor) * aba_percent
	aba_armor = maxf(aba_armor - maxf(native_armor, 0.0), 0.0)

	return aa_armor + aba_armor

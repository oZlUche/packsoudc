extends RefCounted

const GamblerSearchBet = preload("res://core/run/gambler_search_bet.gd")
const UNSAFE_INT: int = 9007199254740992
const UNSAFE_FLOAT: float = 9007199254740992.0



static func run_offer_tests(t: TestCase) -> void:
	t.begin("make_offer applies scale, difficulty and balance limits")

	var small_offer: Dictionary = GamblerSearchBet.make_offer(
		100, &"small", 0, 250
	)
	t.eq(small_offer.get("cap"), 24, 'small_offer.get("cap"), 24')
	t.eq(small_offer.get("baseline_tenths"), 250, 'small_offer.get("baseline_tenths"), 250')

	var medium_offer: Dictionary = GamblerSearchBet.make_offer(
		100, &"medium", 0, 0
	)
	t.eq(medium_offer.get("cap"), 30, 'medium_offer.get("cap"), 30')
	t.eq(medium_offer.get("baseline_tenths"), 0, 'medium_offer.get("baseline_tenths"), 0')

	var empty_offer: Dictionary = GamblerSearchBet.make_offer(
		100, &"empty", 2, 33
	)
	t.eq(empty_offer.get("cap"), 42, 'empty_offer.get("cap"), 42')
	t.eq(empty_offer.get("baseline_tenths"), 33, 'empty_offer.get("baseline_tenths"), 33')

	var large_offer: Dictionary = GamblerSearchBet.make_offer(
		1000, &"large", 12, 999
	)
	t.eq(large_offer.get("cap"), 132, 'large_offer.get("cap"), 132')
	t.eq(large_offer.get("baseline_tenths"), 999, 'large_offer.get("baseline_tenths"), 999')

	var small_max_offer: Dictionary = GamblerSearchBet.make_offer(
		1000, &"small", 12, 10
	)
	t.eq(small_max_offer.get("cap"), 81, 'small_max_offer.get("cap"), 81')
	t.eq(small_max_offer.get("baseline_tenths"), 10, 'small_max_offer.get("baseline_tenths"), 10')

	var balance_limited: Dictionary = GamblerSearchBet.make_offer(
		17, &"large", 12, 10
	)
	t.eq(balance_limited.get("cap"), 17, 'balance_limited.get("cap"), 17')
	t.eq(balance_limited.get("baseline_tenths"), 10, 'balance_limited.get("baseline_tenths"), 10')

	var zero_balance: Dictionary = GamblerSearchBet.make_offer(
		0, &"medium", 4, 10
	)
	t.check(not zero_balance.is_empty(), 'not zero_balance.is_empty()')
	t.eq(zero_balance.get("cap"), 0, 'zero_balance.get("cap"), 0')
	t.eq(zero_balance.get("baseline_tenths"), 10, 'zero_balance.get("baseline_tenths"), 10')

	t.begin("make_offer rejects unknown or invalid inputs")
	t.check(GamblerSearchBet.make_offer(-1, &"medium", 0, 10).is_empty(), 'GamblerSearchBet.make_offer(-1, &"medium", 0, 10).is_empty()')
	t.check(GamblerSearchBet.make_offer(10, &"unknown", 0, 10).is_empty(), 'GamblerSearchBet.make_offer(10, &"unknown", 0, 10).is_empty()')
	t.check(GamblerSearchBet.make_offer(10, &"medium", -1, 10).is_empty(), 'GamblerSearchBet.make_offer(10, &"medium", -1, 10).is_empty()')
	t.check(GamblerSearchBet.make_offer(10, &"medium", 13, 10).is_empty(), 'GamblerSearchBet.make_offer(10, &"medium", 13, 10).is_empty()')
	t.check(GamblerSearchBet.make_offer(10, &"medium", 0, -1).is_empty(), 'GamblerSearchBet.make_offer(10, &"medium", 0, -1).is_empty()')
	t.check(
		GamblerSearchBet.make_offer(
			10, &"medium", 0, UNSAFE_INT
		).is_empty(), '结果符合预期'
	)


static func run_take_tests(t: TestCase) -> void:
	t.begin("take creates a JSON-compatible active hand without mutating offer")

	var offer: Dictionary = GamblerSearchBet.make_offer(
		132, &"large", 12, 1234
	)
	var original_cap: Variant = offer["cap"]
	var original_baseline: Variant = offer["baseline_tenths"]

	var high_hand: Dictionary = GamblerSearchBet.take(
		offer, &"high", 20
	)
	t.eq(high_hand.get("stake"), 20, 'high_hand.get("stake"), 20')
	t.eq(high_hand.get("baseline_tenths"), 1234, 'high_hand.get("baseline_tenths"), 1234')
	t.eq(high_hand.get("direction"), "high", 'high_hand.get("direction"), "high"')
	t.eq(typeof(high_hand.get("direction")), TYPE_STRING, 'typeof(high_hand.get("direction")), TYPE_STRING')
	t.eq(offer["cap"], original_cap, 'offer["cap"], original_cap')
	t.eq(offer["baseline_tenths"], original_baseline, 'offer["baseline_tenths"], original_baseline')
	t.eq(offer.size(), 2, 'offer.size(), 2')

	var low_hand: Dictionary = GamblerSearchBet.take(
		offer, &"low", 132
	)
	t.eq(low_hand.get("stake"), 132, 'low_hand.get("stake"), 132')
	t.eq(low_hand.get("baseline_tenths"), 1234, 'low_hand.get("baseline_tenths"), 1234')
	t.eq(low_hand.get("direction"), "low", 'low_hand.get("direction"), "low"')

	var float_offer_hand: Dictionary = GamblerSearchBet.take(
		{"cap": 12.0, "baseline_tenths": 45.0},
		&"high",
		7
	)
	t.eq(float_offer_hand.get("stake"), 7, 'float_offer_hand.get("stake"), 7')
	t.eq(float_offer_hand.get("baseline_tenths"), 45, 'float_offer_hand.get("baseline_tenths"), 45')
	t.eq(float_offer_hand.get("direction"), "high", 'float_offer_hand.get("direction"), "high"')

	t.begin("take rejects malformed offers, directions and stakes")
	t.check(
		GamblerSearchBet.take(
			{"cap": 10}, &"high", 1
		).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(
			{"cap": 10, "baseline_tenths": 5, "extra": 0},
			&"high",
			1
		).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(
			{"cap": 133, "baseline_tenths": 5},
			&"high",
			1
		).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(
			{"cap": 10, "baseline_tenths": -1},
			&"high",
			1
		).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(
			{"cap": 10.5, "baseline_tenths": 5},
			&"high",
			1
		).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(offer, &"middle", 1).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(offer, &"high", 0).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(offer, &"high", -2).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.take(offer, &"high", 133).is_empty(), '结果符合预期'
	)


static func run_restore_tests(t: TestCase) -> void:
	t.begin("restore validates and normalizes active hand snapshots")

	var restored: Dictionary = GamblerSearchBet.restore({
		"stake": 12.0,
		"baseline_tenths": 345.0,
		"direction": "low",
	})
	t.eq(restored.get("stake"), 12, 'restored.get("stake"), 12')
	t.eq(typeof(restored.get("stake")), TYPE_INT, 'typeof(restored.get("stake")), TYPE_INT')
	t.eq(restored.get("baseline_tenths"), 345, 'restored.get("baseline_tenths"), 345')
	t.eq(typeof(restored.get("baseline_tenths")), TYPE_INT, 'typeof(restored.get("baseline_tenths")), TYPE_INT')
	t.eq(restored.get("direction"), "low", 'restored.get("direction"), "low"')

	var string_name_direction: Dictionary = GamblerSearchBet.restore({
		"stake": 1,
		"baseline_tenths": 0,
		"direction": &"high",
	})
	t.eq(string_name_direction.get("direction"), "high", 'string_name_direction.get("direction"), "high"')

	var max_safe_baseline: Dictionary = GamblerSearchBet.restore({
		"stake": 1,
		"baseline_tenths": float(9007199254740991),
		"direction": "high",
	})
	t.eq(max_safe_baseline.get("baseline_tenths"), 9007199254740991, 'max_safe_baseline.get("baseline_tenths"), 9007199254740991')

	t.begin("restore rejects invalid, untrusted and settled hands")
	t.check(GamblerSearchBet.restore({}).is_empty(), 'GamblerSearchBet.restore({}).is_empty()')
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": 100,
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": 100,
			"direction": "high",
			"status": "won",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 0,
			"baseline_tenths": 100,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 133,
			"baseline_tenths": 100,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": -1,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10.5,
			"baseline_tenths": 100,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": "10",
			"baseline_tenths": 100,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": UNSAFE_INT,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": UNSAFE_FLOAT,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": NAN,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": INF,
			"direction": "high",
		}).is_empty(), '结果符合预期'
	)
	t.check(
		GamblerSearchBet.restore({
			"stake": 10,
			"baseline_tenths": 100,
			"direction": "middle",
		}).is_empty(), '结果符合预期'
	)


static func run_resolve_tests(t: TestCase) -> void:
	t.begin("resolve settles high and low searches with strict comparison")

	var high_hand: Dictionary = {
		"stake": 10,
		"baseline_tenths": 100,
		"direction": "high",
	}
	var high_before_stake: Variant = high_hand["stake"]
	var high_before_baseline: Variant = high_hand["baseline_tenths"]
	var high_before_direction: Variant = high_hand["direction"]

	var high_win: Dictionary = GamblerSearchBet.resolve(
		high_hand, 11, &"search"
	)
	t.eq(high_win.get("payout"), 20, 'high_win.get("payout"), 20')
	t.eq(high_win.get("status"), "won", 'high_win.get("status"), "won"')
	t.check(high_win.has("hand"), 'high_win.has("hand")')
	t.check(high_win.get("hand").is_empty(), 'high_win.get("hand").is_empty()')

	var high_tie: Dictionary = GamblerSearchBet.resolve(
		high_hand, 10, &"search"
	)
	t.eq(high_tie.get("payout"), 10, 'high_tie.get("payout"), 10')
	t.eq(high_tie.get("status"), "tied", 'high_tie.get("status"), "tied"')

	var high_loss: Dictionary = GamblerSearchBet.resolve(
		high_hand, 9, &"search"
	)
	t.eq(high_loss.get("payout"), 0, 'high_loss.get("payout"), 0')
	t.eq(high_loss.get("status"), "lost", 'high_loss.get("status"), "lost"')

	t.eq(high_hand["stake"], high_before_stake, 'high_hand["stake"], high_before_stake')
	t.eq(high_hand["baseline_tenths"], high_before_baseline, 'high_hand["baseline_tenths"], high_before_baseline')
	t.eq(high_hand["direction"], high_before_direction, 'high_hand["direction"], high_before_direction')
	t.eq(high_hand.size(), 3, 'high_hand.size(), 3')

	var low_hand: Dictionary = {
		"stake": 10,
		"baseline_tenths": 100,
		"direction": "low",
	}
	var low_win: Dictionary = GamblerSearchBet.resolve(
		low_hand, 9, &"search"
	)
	t.eq(low_win.get("payout"), 20, 'low_win.get("payout"), 20')
	t.eq(low_win.get("status"), "won", 'low_win.get("status"), "won"')

	var low_tie: Dictionary = GamblerSearchBet.resolve(
		low_hand, 10, &"search"
	)
	t.eq(low_tie.get("payout"), 10, 'low_tie.get("payout"), 10')
	t.eq(low_tie.get("status"), "tied", 'low_tie.get("status"), "tied"')

	var low_loss: Dictionary = GamblerSearchBet.resolve(
		low_hand, 11, &"search"
	)
	t.eq(low_loss.get("payout"), 0, 'low_loss.get("payout"), 0')
	t.eq(low_loss.get("status"), "lost", 'low_loss.get("status"), "lost"')

	var fractional_high: Dictionary = {
		"stake": 10,
		"baseline_tenths": 105,
		"direction": "high",
	}
	var fractional_loss: Dictionary = GamblerSearchBet.resolve(
		fractional_high, 10, &"search"
	)
	t.eq(fractional_loss.get("payout"), 0, 'fractional_loss.get("payout"), 0')
	t.eq(fractional_loss.get("status"), "lost", 'fractional_loss.get("status"), "lost"')
	var fractional_win: Dictionary = GamblerSearchBet.resolve(
		fractional_high, 11, &"search"
	)
	t.eq(fractional_win.get("payout"), 20, 'fractional_win.get("payout"), 20')
	t.eq(fractional_win.get("status"), "won", 'fractional_win.get("status"), "won"')

	t.begin("resolve handles void, abandon and terminal dispositions")

	var void_result: Dictionary = GamblerSearchBet.resolve(
		high_hand, 11, &"void"
	)
	t.eq(void_result.get("payout"), 10, 'void_result.get("payout"), 10')
	t.eq(void_result.get("status"), "void", 'void_result.get("status"), "void"')
	t.check(void_result.get("hand").is_empty(), 'void_result.get("hand").is_empty()')

	var _abandon_result: Dictionary = GamblerSearchBet.resolve(
		high_hand, 11, &"abandon"
	)

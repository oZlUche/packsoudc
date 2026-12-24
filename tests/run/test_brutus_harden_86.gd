extends RefCounted


static func run_harden_86(t: TestCase) -> void:
	t.begin("布鲁图斯硬撑：越线回复25%已损生命与每战一次")

	# 300 血被打到 60：越线回复缺失 240 的 25% = 60，最终回到 120，且不受旧层数影响。
	for old_layers in [0, 2, 5]:
		var actor := _make_actor(300, 150)
		BrutusBattle.of(actor).grit = old_layers
		_hit(actor, 60, 1)
		t.eq(_hp(actor), 120 * StatMath.ONE, "越线后回复60点生命（旧层数%d）" % old_layers)
		t.eq(BrutusBattle.of(actor).harden_spent, true, "触发后消耗本战次数（旧层数%d）" % old_layers)

	# 落到恰好 40% 不触发也不消耗；之后真正越线仍可触发。
	var exact := _make_actor(300, 150)
	_hit(exact, 120, 1)
	t.eq(_hp(exact), 120 * StatMath.ONE, "恰好40%不回复")
	t.eq(BrutusBattle.of(exact).harden_spent, false, "恰好40%不消耗次数")
	_hit(exact, 60, 1)
	t.eq(_hp(exact), 120 * StatMath.ONE, "随后真正越线仍回复60点")
	t.eq(BrutusBattle.of(exact).harden_spent, true, "随后真正越线才消耗次数")

	# 小数阈值：最大生命 300.0001（3,000,001 定点），40% = 120.00004。
	# 落到 120.0000（1,200,000 定点）严格低于阈值，应越线并消耗。
	var fractional_below := _make_actor_units(3_000_001, 1_500_000)
	_hit_units(fractional_below, 1_200_000, 1)
	t.eq(BrutusBattle.of(fractional_below).harden_spent, true, "小数阈值下方越线会消耗次数")
	t.eq(_hp(fractional_below), 1_650_000, "小数阈值下方越线按既有舍入回复25%已损生命")

	# 落到 120.0001（1,200,001 定点）高于阈值，不触发也不消耗。
	var fractional_above := _make_actor_units(3_000_001, 1_500_000)
	_hit_units(fractional_above, 1_200_001, 1)
	t.eq(_hp(fractional_above), 1_200_001, "小数阈值上方不回复")
	t.eq(BrutusBattle.of(fractional_above).harden_spent, false, "小数阈值上方不消耗次数")

	# 受击前已经处于小数阈值下方（120.0000 < 120.00004），继续受击也不触发。
	var fractional_before_below := _make_actor_units(3_000_001, 1_200_000)
	_hit_units(fractional_before_below, 1_100_000, 1)
	t.eq(_hp(fractional_before_below), 1_100_000, "小数阈值前已低于时不回复")
	t.eq(BrutusBattle.of(fractional_before_below).harden_spent, false, "小数阈值前已低于时不消耗次数")

	# 受击前已经低于 40%：没有从 >=40% 越线，不触发。
	var already_below := _make_actor(300, 100)
	_hit(already_below, 80, 1)
	t.eq(_hp(already_below), 80 * StatMath.ONE, "已经低于40%时不回复")
	t.eq(BrutusBattle.of(already_below).harden_spent, false, "已经低于40%时不消耗次数")

	# 只有敌方来源触发；自身与无主来源均不触发。
	var sources := [
		{"side": -1, "heals": false, "label": "无主"},
		{"side": 0, "heals": false, "label": "自身"},
		{"side": 1, "heals": true, "label": "敌方"},
	]
	for item in sources:
		var actor := _make_actor(300, 150)
		_hit(actor, 60, int(item["side"]))
		if bool(item["heals"]):
			t.eq(_hp(actor), 120 * StatMath.ONE, "%s来源可触发硬撑" % String(item["label"]))
			t.eq(BrutusBattle.of(actor).harden_spent, true, "%s来源触发后消耗次数" % String(item["label"]))
		else:
			t.eq(_hp(actor), 60 * StatMath.ONE, "%s来源不触发硬撑" % String(item["label"]))
			t.eq(BrutusBattle.of(actor).harden_spent, false, "%s来源不消耗次数" % String(item["label"]))

	# 纯护甲吸收、没有落血：不触发且不消耗；之后真实落血越线仍可触发。
	var armored := _make_actor(300, 150)
	_hit(armored, 150, 1, 0, 150 * StatMath.ONE)
	t.eq(_hp(armored), 150 * StatMath.ONE, "纯护甲伤害不改变生命")
	t.eq(BrutusBattle.of(armored).harden_spent, false, "纯护甲伤害不消耗次数")
	_hit(armored, 60, 1)
	t.eq(_hp(armored), 120 * StatMath.ONE, "护甲伤害后真实越线仍可触发")

	# 致命伤落到 0：不触发。
	var fatal := _make_actor(300, 150)
	_hit(fatal, 0, 1)
	t.eq(_hp(fatal), 0, "致命伤不回复")
	t.eq(BrutusBattle.of(fatal).harden_spent, false, "致命伤不消耗次数")

	# 致命伤被燃命救回到 40%，那一下不触发硬撑。
	var burn_rescued := _make_actor(300, 150)
	BrutusBattle.of(burn_rescued).burn = true
	var ctx := BattleContext.create(burn_rescued, _make_actor(300, 300), RandomNumberGenerator.new())
	DamageResolver.deal(ctx, burn_rescued, 150 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, "test")
	t.eq(_hp(burn_rescued), 120 * StatMath.ONE, "燃命救回到 120，没再加硬撑的回复")
	t.check(BrutusBattle.of(burn_rescued).spent_life, "是燃命救的")
	t.eq(BrutusBattle.of(burn_rescued).harden_spent, false, "燃命救回不消耗硬撑次数")

	# 每战一次：第一次越线后，即便治疗回高再越线也不触发；重置本战标记后可再触发。
	var once := _make_actor(300, 150)
	_hit(once, 60, 1)
	t.eq(_hp(once), 120 * StatMath.ONE, "首次越线回复60点")
	t.eq(BrutusBattle.of(once).harden_spent, true, "首次越线后标记已使用")
	_set_hp(once, 240 * StatMath.ONE)
	_hit(once, 60, 1)
	t.eq(_hp(once), 60 * StatMath.ONE, "同场第二次越线不回复")
	t.eq(BrutusBattle.of(once).harden_spent, true, "同场第二次越线仍保持已使用")
	_set_hp(once, 150 * StatMath.ONE)
	BrutusBattle.of(once).harden_spent = false
	_hit(once, 60, 1)
	t.eq(_hp(once), 120 * StatMath.ONE, "重置本战标记后再次越线可回复")
	t.eq(BrutusBattle.of(once).harden_spent, true, "重置后触发会再次消耗次数")

	# 未取得当前硬撑资格时不触发。
	var ineligible := _make_actor(300, 150)
	BrutusBattle.of(ineligible).harden = false
	_hit(ineligible, 60, 1)
	t.eq(_hp(ineligible), 60 * StatMath.ONE, "无硬撑资格时不回复")
	t.eq(BrutusBattle.of(ineligible).harden_spent, false, "无硬撑资格时不消耗次数")


static func _make_actor(max_hp_units: int, hp_units: int) -> CombatantRuntime:
	return _make_actor_units(max_hp_units * StatMath.ONE, hp_units * StatMath.ONE)


static func _make_actor_units(max_hp: int, hp: int) -> CombatantRuntime:
	var spec := CombatantSpec.new()
	spec.max_hp = max_hp
	spec.baseline = StatSet.new()
	spec.baseline.set_base(BattleStats.MAX_ARMOR, 0)
	var actor := CombatantRuntime.from_spec(spec, 0)
	_set_hp(actor, hp)
	BrutusBattle.of(actor).harden = true
	BrutusBattle.of(actor).harden_spent = false
	return actor


static func _hp(actor: CombatantRuntime) -> int:
	return actor.resources.current(BattleStats.RES_HP)


static func _set_hp(actor: CombatantRuntime, hp: int) -> void:
	actor.resources.change(BattleStats.RES_HP, hp - _hp(actor), &"fixture")


static func _hit(
		actor: CombatantRuntime,
		hp_after_units: int,
		source_side: int = 1,
		to_hp_override: int = -1,
		absorbed: int = 0
) -> void:
	_hit_units(
		actor,
		hp_after_units * StatMath.ONE,
		source_side,
		to_hp_override,
		absorbed
	)


static func _hit_units(
		actor: CombatantRuntime,
		hp_after: int,
		source_side: int = 1,
		to_hp_override: int = -1,
		absorbed: int = 0
) -> void:
	var hp_before := _hp(actor)
	var to_hp := hp_before - hp_after
	if to_hp_override >= 0:
		to_hp = to_hp_override
	_set_hp(actor, hp_after)
	var packet := DamagePacket.create(
		DamageTypes.PHYSICAL, maxi(to_hp, 0), actor, source_side, 0, DamagePacket.Route.ATTACK
	)
	packet.absorbed = absorbed
	BrutusBattle.of(actor).hurt(null, actor, packet, hp_before, to_hp)

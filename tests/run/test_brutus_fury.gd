extends RefCounted

const Amps := preload("res://tests/run/amp_support.gd")
static func run_fury(t: TestCase) -> void:
	t.begin("布鲁图斯困兽之力：半血以下对敌直接伤害线性增强")

	# 无困兽卡，不增伤
	var spec := _make_spec(1000)
	var attacker := _make_actor(spec, 600, 0)
	var defender := _make_actor(_make_spec(1000), 0, 1)
	var ctx := BattleContext.create(attacker, defender, RandomNumberGenerator.new())
	var dmg := DamageResolver.deal(ctx, defender, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(dmg, 100 * StatMath.ONE, "无困兽卡时不增伤")

	# 有困兽卡但生命高于一半
	var spec2 := _make_spec(1000)
	spec2.amps = Amps.fury(1)
	var attacker2 := _make_actor(spec2, 400, 0)
	var defender2 := _make_actor(_make_spec(1000), 0, 1)
	var ctx2 := BattleContext.create(attacker2, defender2, RandomNumberGenerator.new())
	var dmg2 := DamageResolver.deal(ctx2, defender2, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(dmg2, 100 * StatMath.ONE, "生命高于一半不增伤")

	# 有困兽卡且生命等于一半（边界）
	var spec3 := _make_spec(1000)
	spec3.amps = Amps.fury(1)
	var attacker3 := _make_actor(spec3, 500, 0)
	var defender3 := _make_actor(_make_spec(1000), 0, 1)
	var ctx3 := BattleContext.create(attacker3, defender3, RandomNumberGenerator.new())
	var dmg3 := DamageResolver.deal(ctx3, defender3, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(dmg3, 108 * StatMath.ONE, "生命等于一半增伤8%")

	# 有困兽卡且生命低于一半
	var spec4 := _make_spec(1000)
	spec4.amps = Amps.fury(1)
	var attacker4 := _make_actor(spec4, 700, 0)
	var defender4 := _make_actor(_make_spec(1000), 0, 1)
	var ctx4 := BattleContext.create(attacker4, defender4, RandomNumberGenerator.new())
	var dmg4 := DamageResolver.deal(ctx4, defender4, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(dmg4, 108 * StatMath.ONE, "生命低于一半增伤8%")

	# 多层线性
	var spec5 := _make_spec(1000)
	spec5.amps = Amps.fury(2)
	var attacker5 := _make_actor(spec5, 700, 0)
	var defender5 := _make_actor(_make_spec(1000), 0, 1)
	var ctx5 := BattleContext.create(attacker5, defender5, RandomNumberGenerator.new())
	var dmg5 := DamageResolver.deal(ctx5, defender5, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(dmg5, 116 * StatMath.ONE, "两层增伤16%")

	# 其他角色不获得加成
	var neutral_spec := _make_spec(1000)
	var neutral_attacker := _make_actor(neutral_spec, 700, 0)
	var defender6 := _make_actor(_make_spec(1000), 0, 1)
	var ctx6 := BattleContext.create(neutral_attacker, defender6, RandomNumberGenerator.new())
	var dmg6 := DamageResolver.deal(ctx6, defender6, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(dmg6, 100 * StatMath.ONE, "非布鲁图斯角色不增伤")

	# 自伤不增伤
	var self_spec := _make_spec(1000)
	self_spec.amps = Amps.fury(1)
	var self_attacker := _make_actor(self_spec, 700, 0)
	var self_ctx := BattleContext.create(self_attacker, self_attacker, RandomNumberGenerator.new())
	var self_dmg := DamageResolver.deal(self_ctx, self_attacker, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"self")
	t.eq(self_dmg, 100 * StatMath.ONE, "自伤不增伤")

	# 无来源不增伤
	var no_source_spec := _make_spec(1000)
	no_source_spec.amps = Amps.fury(1)
	var no_source_attacker := _make_actor(no_source_spec, 700, 0)
	var defender7 := _make_actor(_make_spec(1000), 0, 1)
	var no_source_ctx := BattleContext.create(no_source_attacker, defender7, RandomNumberGenerator.new())
	var no_source_dmg := DamageResolver.deal(no_source_ctx, defender7, 100 * StatMath.ONE, DamageTypes.PHYSICAL, -1, 0, DamagePacket.Route.EFFECT, &"no_source")
	t.eq(no_source_dmg, 100 * StatMath.ONE, "无来源不增伤")

	# 真实伤害不增伤
	var pure_spec := _make_spec(1000)
	pure_spec.amps = Amps.fury(1)
	var pure_attacker := _make_actor(pure_spec, 700, 0)
	var defender8 := _make_actor(_make_spec(1000), 0, 1)
	var pure_ctx := BattleContext.create(pure_attacker, defender8, RandomNumberGenerator.new())
	var pure_packet := DamagePacket.create(DamageTypes.PHYSICAL, 100 * StatMath.ONE, defender8, 0, 0, DamagePacket.Route.ATTACK)
	pure_packet.pure = true
	var pure_dmg := DamageResolver.resolve(pure_ctx, pure_packet)
	t.eq(pure_dmg, 100 * StatMath.ONE, "真实伤害不增伤")

	# 确保防御和格挡仍正常（简要验证）
	var armored_spec := _make_spec(1000)
	armored_spec.amps = Amps.fury(1)
	var armored_attacker := _make_actor(armored_spec, 700, 0)
	var armored_defender := _make_actor(_make_spec(1000), 0, 1)
	armored_defender.resources.set_max(BattleStats.RES_ARMOR, 20 * StatMath.ONE)
	armored_defender.resources.change(BattleStats.RES_ARMOR, 20 * StatMath.ONE, &"test")
	var armored_ctx := BattleContext.create(armored_attacker, armored_defender, RandomNumberGenerator.new())
	var armored_dmg := DamageResolver.deal(armored_ctx, armored_defender, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(armored_dmg, (108 - 20) * StatMath.ONE, "护甲正常减少伤害")

static func _make_actor(spec: CombatantSpec, damage_taken: int, side: int = 0) -> CombatantRuntime:
	var actor := CombatantRuntime.from_spec(spec, side)
	actor.resources.change(BattleStats.RES_HP, -damage_taken * StatMath.ONE, &"fixture")
	return actor

static func _make_spec(max_hp: int) -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.max_hp = max_hp * StatMath.ONE
	spec.baseline = StatSet.new()
	spec.baseline.set_base(BattleStats.MAX_ARMOR, 0)
	return spec

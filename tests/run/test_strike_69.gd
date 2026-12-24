extends RefCounted

const Amps := preload("res://tests/run/amp_support.gd")
const FuryTest = preload("res://tests/run/test_brutus_fury.gd")

static func run_card(t: TestCase) -> void:
	t.begin("布鲁图斯03P4压舱与03P9破釜沉舟")

	# 压舱：只按开战时来源武器 uid → 实际重量；快照后改 spec 不影响运行时
	var spec := FuryTest._make_spec(1000)
	spec.amps = Amps.ballast({101: 4, 202: 5})
	var attacker := FuryTest._make_actor(spec, 0, 0)
	spec.amps.clear()
	var defender := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 1)
	var ctx := _ctx(attacker, defender)
	t.eq(DamageResolver.deal(ctx, defender, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 101, DamagePacket.Route.ATTACK, &"ballast"), 108 * StatMath.ONE, "压舱按开战快照重量+8%")
	t.eq(DamageResolver.deal(ctx, defender, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 202, DamagePacket.Route.ATTACK, &"ballast2"), 110 * StatMath.ONE, "第二把武器按自身重量+10%")
	t.eq(DamageResolver.deal(ctx, defender, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 999, DamagePacket.Route.ATTACK, &"no_ballast"), 100 * StatMath.ONE, "无压舱武器不增伤")
	t.eq(DamageResolver.deal(ctx, defender, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 101, DamagePacket.Route.DOT, &"dot"), 100 * StatMath.ONE, "压舱不影响持续伤害")
	t.eq(DamageResolver.deal(ctx, defender, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 101, DamagePacket.Route.EFFECT, &"reflect"), 100 * StatMath.ONE, "压舱不影响反伤等非直接伤害")
	var pure_packet := DamagePacket.create(DamageTypes.PHYSICAL, 100 * StatMath.ONE, defender, 0, 101, DamagePacket.Route.ATTACK)
	pure_packet.pure = true
	t.eq(DamageResolver.resolve(ctx, pure_packet), 100 * StatMath.ONE, "压舱不影响真实伤害")

	# 未启用破釜沉舟：即使首次降到半血也不增伤
	var plain := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 1)
	var plain_foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var plain_ctx := _ctx(plain_foe, plain)
	DamageResolver.deal(plain_ctx, plain, 500 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"plain_half")
	t.eq(DamageResolver.deal(plain_ctx, plain_foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"plain_out"), 100 * StatMath.ONE, "未启用破釜沉舟不增伤")

	# 首次越线含恰好半血；锁 1.25 后继续掉血、治疗回满都不改
	var last_spec := FuryTest._make_spec(1000)
	BrutusBattle.of(last_spec).last = true
	var last_actor := FuryTest._make_actor(last_spec, 0, 1)
	var foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var last_ctx := _ctx(foe, last_actor)
	t.eq(DamageResolver.deal(last_ctx, foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"before"), 100 * StatMath.ONE, "越线前不增伤")
	DamageResolver.deal(last_ctx, last_actor, 400 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"to_60")
	t.eq(DamageResolver.deal(last_ctx, foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"still_above"), 100 * StatMath.ONE, "未到半血不触发")
	DamageResolver.deal(last_ctx, last_actor, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"exact_half")
	t.eq(last_actor.resources.current(BattleStats.RES_HP), 500 * StatMath.ONE, "恰好降到半血")
	t.eq(DamageResolver.deal(last_ctx, foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"half_out"), 125 * StatMath.ONE, "半血越线锁1.25倍")
	DamageResolver.deal(last_ctx, last_actor, 400 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"to_10")
	t.eq(last_actor.resources.current(BattleStats.RES_HP), 100 * StatMath.ONE, "后续降到10%生命")
	t.eq(DamageResolver.deal(last_ctx, foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"locked10"), 125 * StatMath.ONE, "后续掉血不重算倍率")
	last_actor.heal(last_ctx, 900 * StatMath.ONE)
	t.eq(last_actor.resources.current(BattleStats.RES_HP), 1000 * StatMath.ONE, "治疗回到满血")
	t.eq(DamageResolver.deal(last_ctx, foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"healed"), 125 * StatMath.ONE, "治疗不撤销已锁倍率")

	# 持续伤害可以造成首次越线，但持续伤害本身不吃破釜沉舟
	var dot_spec := FuryTest._make_spec(1000)
	BrutusBattle.of(dot_spec).last = true
	var dot_last := FuryTest._make_actor(dot_spec, 0, 1)
	var dot_foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var dot_ctx := _ctx(dot_foe, dot_last)
	DamageResolver.deal(dot_ctx, dot_last, 500 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.DOT, &"dot_cross")
	t.eq(dot_last.resources.current(BattleStats.RES_HP), 500 * StatMath.ONE, "持续伤害造成半血越线")
	t.eq(DamageResolver.deal(dot_ctx, dot_foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"dot_follow"), 125 * StatMath.ONE, "持续伤害越线后直接伤害吃锁")

	# 单次重创到20%生命：锁1.4；自主直接伤害生效，持续/固定/反伤不生效
	var heavy_spec := FuryTest._make_spec(1000)
	BrutusBattle.of(heavy_spec).last = true
	var heavy := FuryTest._make_actor(heavy_spec, 0, 1)
	var target := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var heavy_ctx := _ctx(target, heavy)
	DamageResolver.deal(heavy_ctx, heavy, 800 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"heavy_hit")
	t.eq(heavy.resources.current(BattleStats.RES_HP), 200 * StatMath.ONE, "单次重创降到20%生命")
	t.eq(DamageResolver.deal(heavy_ctx, target, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"heavy_out"), 140 * StatMath.ONE, "20%首次越线锁1.4倍，自主直接伤害生效")
	t.eq(DamageResolver.deal(heavy_ctx, target, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.DOT, &"heavy_dot"), 100 * StatMath.ONE, "持续伤害不吃破釜沉舟")
	t.eq(DamageResolver.deal(heavy_ctx, target, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.EFFECT, &"heavy_reflect"), 100 * StatMath.ONE, "反伤与效果固定扣血不吃破釜沉舟")
	var fixed_packet := DamagePacket.create(DamageTypes.PHYSICAL, 100 * StatMath.ONE, target, 1, 0, DamagePacket.Route.ATTACK)
	fixed_packet.pure = true
	t.eq(DamageResolver.resolve(heavy_ctx, fixed_packet), 100 * StatMath.ONE, "真实/固定伤害不吃破釜沉舟")

	# 压舱与破釜沉舟叠加；破釜沉舟允许武器 uid 0，压舱只认对应武器 uid
	var stack_spec := FuryTest._make_spec(1000)
	stack_spec.amps = Amps.ballast({101: 4, 202: 5})
	BrutusBattle.of(stack_spec).last = true
	var stack_actor := FuryTest._make_actor(stack_spec, 0, 1)
	var stack_target := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var stack_ctx := _ctx(stack_target, stack_actor)
	DamageResolver.deal(stack_ctx, stack_actor, 500 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"stack_half")
	t.eq(DamageResolver.deal(stack_ctx, stack_target, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 101, DamagePacket.Route.ATTACK, &"stack4"), 135 * StatMath.ONE, "重量4压舱+1.25破釜=135")
	@warning_ignore("integer_division")
	t.eq(DamageResolver.deal(stack_ctx, stack_target, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 202, DamagePacket.Route.ATTACK, &"stack5"), (1375 * StatMath.ONE) / 10, "重量5压舱+1.25破釜=137.5")
	t.eq(DamageResolver.deal(stack_ctx, stack_target, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 999, DamagePacket.Route.ATTACK, &"stack_other"), 125 * StatMath.ONE, "无对应压舱武器时只乘破釜沉舟")
	t.eq(DamageResolver.deal(stack_ctx, stack_target, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"stack_auto"), 125 * StatMath.ONE, "uid0自主直接伤害仍吃破釜沉舟")

static func _ctx(a: CombatantRuntime, b: CombatantRuntime) -> BattleContext:
	return BattleContext.create(a, b, RandomNumberGenerator.new())

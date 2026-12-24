extends RefCounted

const FuryTest = preload("res://tests/run/test_brutus_fury.gd")

static func run_card(t: TestCase) -> void:
	t.begin("布鲁图斯03P1破甲回生、03P7燃命与余烬")
	_test_recover(t)
	_test_burn(t)
	_test_ember(t)
	_test_ember_existing(t)
	_test_combined(t)

static func _make_armored(spec: CombatantSpec, missing_hp: int, armor: int, side: int = 1) -> CombatantRuntime:
	var actor := FuryTest._make_actor(spec, missing_hp, side)
	actor.resources.set_max(BattleStats.RES_ARMOR, armor * StatMath.ONE)
	actor.resources.change(BattleStats.RES_ARMOR, armor * StatMath.ONE, &"fixture")
	return actor

static func _ctx(a: CombatantRuntime, b: CombatantRuntime) -> BattleContext:
	return BattleContext.create(a, b, RandomNumberGenerator.new())

static func _test_recover(t: TestCase) -> void:
	# 正：护甲被打空且仍存活，按实际损失护甲治疗
	var spec := FuryTest._make_spec(1000)
	BrutusBattle.of(spec).recover = true
	var victim := _make_armored(spec, 500, 200, 1) # hp 500
	var foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx := _ctx(foe, victim)
	DamageResolver.deal(ctx, victim, 300 * StatMath.ONE, DamageTypes.PHYSICAL, foe.side, 0, DamagePacket.Route.ATTACK, &"recover")
	t.eq(victim.resources.current(BattleStats.RES_ARMOR), 0, "破甲回生：护甲被打空")
	t.eq(victim.resources.current(BattleStats.RES_HP), 600 * StatMath.ONE, "破甲回生：治疗实际损失护甲")
	t.eq(BrutusBattle.of(victim).recovered, true, "破甲回生：每战首次已触发")

	# 正：仅回复已损生命，不溢出
	var spec2 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec2).recover = true
	var victim2 := _make_armored(spec2, 50, 200, 1) # hp 950
	var foe2 := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx2 := _ctx(foe2, victim2)
	DamageResolver.deal(ctx2, victim2, 300 * StatMath.ONE, DamageTypes.PHYSICAL, foe2.side, 0, DamagePacket.Route.ATTACK, &"recover2")
	t.eq(victim2.resources.current(BattleStats.RES_HP), 1000 * StatMath.ONE, "破甲回生：治疗不能溢出生命上限")

	# 反：非敌方伤害不触发
	var spec3 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec3).recover = true
	var victim3 := _make_armored(spec3, 500, 100, 1)
	var ctx3 := _ctx(victim3, victim3)
	DamageResolver.deal(ctx3, victim3, 200 * StatMath.ONE, DamageTypes.PHYSICAL, victim3.side, 0, DamagePacket.Route.ATTACK, &"self")
	t.eq(victim3.resources.current(BattleStats.RES_ARMOR), 0, "破甲回生：自伤也会扣护甲")
	t.eq(victim3.resources.current(BattleStats.RES_HP), 400 * StatMath.ONE, "破甲回生：自伤后落血不治疗")
	t.eq(BrutusBattle.of(victim3).recovered, false, "破甲回生：非敌方伤害不触发")

	# 反：护甲未被打空不触发
	var spec4 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec4).recover = true
	var victim4 := _make_armored(spec4, 500, 300, 1)
	var foe4 := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx4 := _ctx(foe4, victim4)
	DamageResolver.deal(ctx4, victim4, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe4.side, 0, DamagePacket.Route.ATTACK, &"recover4")
	t.eq(victim4.resources.current(BattleStats.RES_ARMOR), 100 * StatMath.ONE, "破甲回生：护甲还剩余")
	t.eq(victim4.resources.current(BattleStats.RES_HP), 500 * StatMath.ONE, "破甲回生：血量不变")
	t.eq(BrutusBattle.of(victim4).recovered, false, "破甲回生：未打空不触发")

	# 反：被打死的那一击不触发
	var spec5 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec5).recover = true
	var victim5 := _make_armored(spec5, 950, 100, 1) # hp 50
	var foe5 := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx5 := _ctx(foe5, victim5)
	DamageResolver.deal(ctx5, victim5, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe5.side, 0, DamagePacket.Route.ATTACK, &"recover5")
	t.eq(victim5.resources.current(BattleStats.RES_ARMOR), 0, "破甲回生：死亡时护甲被打空")
	t.eq(victim5.dead, true, "破甲回生：角色死亡")
	t.eq(BrutusBattle.of(victim5).recovered, false, "破甲回生：死亡不触发")

static func _test_burn(t: TestCase) -> void:
	# 正：致命伤触发，生命置为上限40%
	var spec := FuryTest._make_spec(1000)
	BrutusBattle.of(spec).burn = true
	var victim := FuryTest._make_actor(spec, 900, 1) # hp 100
	var foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx := _ctx(foe, victim)
	DamageResolver.deal(ctx, victim, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe.side, 0, DamagePacket.Route.ATTACK, &"burn")
	t.eq(victim.resources.current(BattleStats.RES_HP), 400 * StatMath.ONE, "燃命：生命置为上限40%")
	t.eq(BrutusBattle.of(victim).spent_life, true, "燃命：已支付")
	t.eq(victim.dead, false, "燃命：免除死亡")

	# 反：非致命伤不触发
	var spec2 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec2).burn = true
	var victim2 := FuryTest._make_actor(spec2, 400, 1) # hp 600
	var foe2 := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx2 := _ctx(foe2, victim2)
	DamageResolver.deal(ctx2, victim2, 500 * StatMath.ONE, DamageTypes.PHYSICAL, foe2.side, 0, DamagePacket.Route.ATTACK, &"burn2")
	t.eq(victim2.resources.current(BattleStats.RES_HP), 100 * StatMath.ONE, "燃命：非致命伤不触发")
	t.eq(BrutusBattle.of(victim2).spent_life, false, "燃命：非致命伤未支付")

	# 反：每战最多一次，第二次致命伤不再免死
	var spec3 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec3).burn = true
	var victim3 := FuryTest._make_actor(spec3, 900, 1) # hp 100
	var foe3 := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx3 := _ctx(foe3, victim3)
	DamageResolver.deal(ctx3, victim3, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe3.side, 0, DamagePacket.Route.ATTACK, &"burn3a")
	t.eq(victim3.resources.current(BattleStats.RES_HP), 400 * StatMath.ONE, "燃命：第一次救回")
	t.eq(BrutusBattle.of(victim3).spent_life, true, "燃命：第一次支付")
	victim3.resources.change(BattleStats.RES_HP, -300 * StatMath.ONE, &"fixture") # hp 100
	DamageResolver.deal(ctx3, victim3, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe3.side, 0, DamagePacket.Route.ATTACK, &"burn3b")
	t.eq(victim3.dead, true, "燃命：第二次致命伤正常死亡")
	t.eq(victim3.resources.current(BattleStats.RES_HP), 0, "燃命：第二次死亡血为0")

	# 反：原有免死优先，不触发燃命
	var spec4 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec4).burn = true
	var victim4 := FuryTest._make_actor(spec4, 900, 1) # hp 100
	victim4.undying_sec = 10
	victim4.undying_used = false
	var foe4 := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx4 := _ctx(foe4, victim4)
	DamageResolver.deal(ctx4, victim4, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe4.side, 0, DamagePacket.Route.ATTACK, &"burn4")
	t.eq(BrutusBattle.of(victim4).spent_life, false, "燃命：原有免死优先不触发燃命")
	t.eq(victim4.dead, false, "燃命：进入坚持期")
	t.eq(victim4.resources.current(BattleStats.RES_HP), 0, "燃命：坚持期血为0")

static func _test_ember(t: TestCase) -> void:
	# 正：余烬按最大生命百分比提供临时护甲
	var spec := FuryTest._make_spec(1000)
	BrutusBattle.of(spec).burn = true
	BrutusBattle.of(spec).ember = 3
	var victim := FuryTest._make_actor(spec, 900, 1) # hp 100
	var foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx := _ctx(foe, victim)
	DamageResolver.deal(ctx, victim, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe.side, 0, DamagePacket.Route.ATTACK, &"ember")
	t.eq(victim.resources.current(BattleStats.RES_HP), 400 * StatMath.ONE, "余烬：燃命后生命")
	t.eq(victim.resources.current(BattleStats.RES_ARMOR), 150 * StatMath.ONE, "余烬：3级提供15%最大生命护甲")
	t.eq(BrutusBattle.of(victim).spent_life, true, "余烬：燃命已支付")

	# 反：余烬0级不提供护甲
	var spec2 := FuryTest._make_spec(1000)
	BrutusBattle.of(spec2).burn = true
	BrutusBattle.of(spec2).ember = 0
	var victim2 := FuryTest._make_actor(spec2, 900, 1) # hp 100
	var foe2 := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx2 := _ctx(foe2, victim2)
	DamageResolver.deal(ctx2, victim2, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe2.side, 0, DamagePacket.Route.ATTACK, &"ember0")
	t.eq(victim2.resources.current(BattleStats.RES_ARMOR), 0, "余烬：0级不提供护甲")

static func _test_ember_existing(t: TestCase) -> void:
	# 低上限/已有甲回归：穿透伤不消耗已有甲，余烬仍按上限外足额给满
	var spec := FuryTest._make_spec(1000)
	BrutusBattle.of(spec).burn = true
	BrutusBattle.of(spec).ember = 3
	var victim := _make_armored(spec, 900, 50, 1) # hp 100, armor 50
	var foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx := _ctx(foe, victim)
	var p := DamagePacket.create(DamageTypes.PHYSICAL, 200 * StatMath.ONE, victim, foe.side, 0, DamagePacket.Route.ATTACK)
	p.penetration = true
	DamageResolver.resolve(ctx, p)
	t.eq(victim.resources.current(BattleStats.RES_HP), 400 * StatMath.ONE, "余烬：穿透致死仍触发燃命")
	t.eq(victim.resources.current(BattleStats.RES_ARMOR), 200 * StatMath.ONE, "余烬：保留已有甲并足额增加15%最大生命")

static func _test_combined(t: TestCase) -> void:
	# 燃命触发的那一击不触发破甲回生，但余烬仍生效
	var spec := FuryTest._make_spec(1000)
	BrutusBattle.of(spec).recover = true
	BrutusBattle.of(spec).burn = true
	BrutusBattle.of(spec).ember = 2
	var victim := _make_armored(spec, 900, 100, 1) # hp 100, armor 100
	var foe := FuryTest._make_actor(FuryTest._make_spec(1000), 0, 0)
	var ctx := _ctx(foe, victim)
	DamageResolver.deal(ctx, victim, 200 * StatMath.ONE, DamageTypes.PHYSICAL, foe.side, 0, DamagePacket.Route.ATTACK, &"combined")
	t.eq(victim.resources.current(BattleStats.RES_HP), 400 * StatMath.ONE, "组合：燃命救回，生命为40%")
	t.eq(BrutusBattle.of(victim).spent_life, true, "组合：燃命已支付")
	t.eq(victim.resources.current(BattleStats.RES_ARMOR), 100 * StatMath.ONE, "组合：余烬2级提供10%护甲")
	t.eq(BrutusBattle.of(victim).recovered, false, "组合：燃命那一击不触发破甲回生")

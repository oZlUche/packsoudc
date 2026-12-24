extends RefCounted

const Amps := preload("res://tests/run/amp_support.gd")
const Helper = preload("res://tests/battle/test_p04_call.gd")

static func _ctx() -> BattleContext:
	return Helper._ctx(GridInventory.new(Vector2i(1, 1), 0, false))

static func _set_stamina(victim: CombatantRuntime, amount: float) -> void:
	var want := StatMath.from_float(amount)
	victim.resources.change(BattleStats.RES_STAMINA, want - victim.resources.current(BattleStats.RES_STAMINA), &"test")

static func _near(value: int, expected: float) -> bool:
	return is_equal_approx(StatMath.to_float(value), expected)

static func _land_guard(ctx: BattleContext, victim: CombatantRuntime, block_value: float, aegis_value: float = 0.0) -> void:
	var p := DamagePacket.create(&"physical", 0, victim, -1, 0, DamagePacket.Route.ATTACK)
	p.block = StatMath.from_float(block_value)
	p.aegis = StatMath.from_float(aegis_value)
	DamageResolver._land(ctx, p, p.def(), victim, 0, 0, 0, 0, StatMath.ONE)

static func run_card(t: TestCase) -> void:
	t.begin("稳手与坚守")
	var raw := StatMath.from_float(100.0)
	var plus10 := StatMath.mul(raw, StatMath.ONE + StatMath.from_percent(10))

	# 稳手：首击直接伤害 +10%，同武器后续不加，层数按每层 10%
	var ctx := _ctx()
	var left := ctx.sides[0] as CombatantRuntime
	var right := ctx.sides[1] as CombatantRuntime
	left.amps = Amps.steady({101: 1, 105: 2})
	var p1 := DamagePacket.create(&"physical", raw, right, 0, 101, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, p1)
	t.check(p1.raw == plus10, "稳手首击应 +10%")
	t.check(Amps.used(left, &"marcus_steady", 101), "稳手首击后消耗")
	var p1b := DamagePacket.create(&"physical", raw, right, 0, 101, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, p1b)
	t.check(p1b.raw == raw, "同武器后续不再加")
	var p2 := DamagePacket.create(&"physical", raw, right, 0, 105, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, p2)
	var plus20 := StatMath.mul(raw, StatMath.ONE + StatMath.from_percent(20))
	t.check(p2.raw == plus20, "稳手层数按每层 10%")

	# 稳手忽略取消、非直接、纯伤
	var ctx2 := _ctx()
	var att2 := ctx2.sides[0] as CombatantRuntime
	var vic2 := ctx2.sides[1] as CombatantRuntime
	att2.amps = Amps.steady({102: 1, 103: 1, 104: 1})
	vic2.element_body = &"physical"
	var p_cancel := DamagePacket.create(&"physical", raw, vic2, 0, 102, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx2, p_cancel)
	t.check(p_cancel.cancelled, "元素之躯应取消")
	t.check(p_cancel.raw == raw, "取消不应加稳手")
	t.check(not Amps.used(att2, &"marcus_steady", 102), "取消不应消耗稳手")
	vic2.element_body = &""
	var p_after := DamagePacket.create(&"physical", raw, vic2, 0, 102, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx2, p_after)
	t.check(p_after.raw == plus10, "取消后下一包应生效")
	var p_effect := DamagePacket.create(&"physical", raw, vic2, 0, 103, DamagePacket.Route.EFFECT)
	DamageResolver.resolve(ctx2, p_effect)
	t.check(p_effect.raw == raw, "非直接不加稳手")
	t.check(not Amps.used(att2, &"marcus_steady", 103), "非直接不消耗稳手")
	var p_pure := DamagePacket.create(&"physical", raw, vic2, 0, 104, DamagePacket.Route.ATTACK)
	p_pure.pure = true
	DamageResolver.resolve(ctx2, p_pure)
	t.check(p_pure.raw == raw, "纯伤不加稳手")
	t.check(not Amps.used(att2, &"marcus_steady", 104), "纯伤不消耗稳手")

	# 稳手对方侧与坚守同场，不得跨侧恢复
	var ctx3 := _ctx()
	var side0 := ctx3.sides[0] as CombatantRuntime
	var side1 := ctx3.sides[1] as CombatantRuntime
	side1.amps = Amps.steady({201: 1})
	MarcusBattle.of(side0).hold = 1
	_set_stamina(side0, 0.0)
	_set_stamina(side1, 0.0)
	var p_side1 := DamagePacket.create(&"physical", raw, side0, 1, 201, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx3, p_side1)
	t.check(p_side1.raw == plus10, "对方稳手应生效")
	t.check(Amps.used(side1, &"marcus_steady", 201), "对方稳手消耗")
	_land_guard(ctx3, side0, 10.0)
	t.check(_near(side0.resources.current(BattleStats.RES_STAMINA), 1.0), "同场坚守按 10% 恢复")
	t.check(_near(side1.resources.current(BattleStats.RES_STAMINA), 0.0), "恢复不得跨侧")

	# 坚守：每选一次加 10 个百分点、排除庇护/无格挡/破绽、上限
	var ctx4 := _ctx()
	var guard := ctx4.sides[0] as CombatantRuntime
	MarcusBattle.of(guard).hold = 2
	_set_stamina(guard, 0.0)
	_land_guard(ctx4, guard, 10.0)
	t.check(_near(guard.resources.current(BattleStats.RES_STAMINA), 2.0), "坚守 2 层按 20% 恢复")
	MarcusBattle.of(guard).hold = 1
	_set_stamina(guard, 0.0)
	_land_guard(ctx4, guard, 0.0, 10.0)
	t.check(_near(guard.resources.current(BattleStats.RES_STAMINA), 0.0), "庇护不返")
	_land_guard(ctx4, guard, 0.0)
	t.check(_near(guard.resources.current(BattleStats.RES_STAMINA), 0.0), "无格挡不返")
	_land_guard(ctx4, guard, -2.0)
	t.check(_near(guard.resources.current(BattleStats.RES_STAMINA), 0.0), "破绽不返")
	_set_stamina(guard, 19.5)
	_land_guard(ctx4, guard, 10.0)
	t.check(_near(guard.resources.current(BattleStats.RES_STAMINA), 20.0), "恢复不得超上限")


static func run_combined(t: TestCase) -> void:
	t.begin("双方真实格挡与稳手同包")
	var ctx := _ctx()
	var victim := ctx.sides[0]
	MarcusBattle.of(victim).hold = 2
	victim.set_block_layer(&"shield_a", 20 * StatMath.ONE)
	victim.set_block_layer(&"shield_b", 18 * StatMath.ONE)
	Helper._put(ctx, BattleStats.RES_STAMINA, 0)
	ctx.sides[1].amps = Amps.steady({101: 1})
	var hit := DamagePacket.create(DamageTypes.PHYSICAL, 10 * StatMath.ONE, victim, 1, 101, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, hit)
	t.eq(hit.block, 11 * StatMath.ONE, "实际格挡不超过首击")
	t.eq(victim.resources.current(BattleStats.RES_STAMINA), StatMath.from_float(2.2), "多盾仅回一次")

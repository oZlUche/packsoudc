extends RefCounted

const ScrapFire = preload("res://core/battle/scrap_fire.gd")

static func run_card(t: TestCase) -> void:
	t.begin("拾荒者废料投射：normal/salvo/guard")

	var r_normal := _run(_spec(1000 * StatMath.ONE, {"mode":"normal","ammo":[{"uid":1,"units":[101,102],"damage":40 * StatMath.ONE}]}), _spec(70 * StatMath.ONE, {}), 20.0)
	var expected_normal: Array[int] = [101,102]
	t.eq(r_normal.winner, 0, "normal 胜")
	t.eq(r_normal.duration, 6 * StatMath.ONE, "normal 两发 6 秒")
	t.eq(r_normal.fired, expected_normal, "normal 实耗两件无重复")

	var r_empty := _run(_spec(1000 * StatMath.ONE, {"mode":"normal","ammo":[]}), _spec(1000 * StatMath.ONE, {}), 10.0)
	var expected_empty: Array[int] = []
	t.eq(r_empty.fired, expected_empty, "无弹 fired 为空")
	t.eq(r_empty.winner, -1, "无弹无人倒下")

	var atk_no_target := CombatantRuntime.from_spec(_spec(1000 * StatMath.ONE, {"mode":"normal","ammo":[{"uid":1,"units":[301],"damage":40 * StatMath.ONE}]}), 0)
	var def_no_target := CombatantRuntime.from_spec(_spec(1000 * StatMath.ONE, {}), 1)
	var ctx_no_target := BattleContext.create(atk_no_target, def_no_target, RandomNumberGenerator.new())
	def_no_target.resources.change(BattleStats.RES_HP, -def_no_target.resources.current(BattleStats.RES_HP), &"fixture")
	def_no_target.settle_death(ctx_no_target)
	ScrapFire.next_due(ctx_no_target)
	ctx_no_target.now = 3 * StatMath.ONE
	ScrapFire.resolve_due(ctx_no_target, func(victim, source_side, damage):
		DamageResolver.deal(ctx_no_target, victim, damage, DamageTypes.PHYSICAL, source_side, 0, DamagePacket.Route.ATTACK, &"scrap_test")
	)
	var expected_no_target: Array[int] = []
	t.eq(atk_no_target.fired, expected_no_target, "无目标不消耗")

	var guard_launcher := {"mode":"guard","ammo":[{"uid":1,"units":[401],"damage":30 * StatMath.ONE}]}
	var vict := CombatantRuntime.from_spec(_spec(1000 * StatMath.ONE, guard_launcher), 0)
	var atk := CombatantRuntime.from_spec(_spec(1000 * StatMath.ONE, guard_launcher), 1)
	var ctx_guard := BattleContext.create(vict, atk, RandomNumberGenerator.new())
	var dmg_guard := DamageResolver.deal(ctx_guard, vict, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.ATTACK, &"scrap_guard_test")
	var expected_guard: Array[int] = [401]
	var expected_guard_empty: Array[int] = []
	t.eq(dmg_guard, 70 * StatMath.ONE, "guard 抵挡 30")
	t.eq(vict.fired, expected_guard, "guard 消耗一件")
	t.eq(atk.fired, expected_guard_empty, "反击不消耗攻击方 guard")
	t.eq(atk.resources.current(BattleStats.RES_HP), 970 * StatMath.ONE, "反击按实抵挡量造成伤害")

	var r_salvo := _run(_spec(1000 * StatMath.ONE, {"mode":"salvo","ammo":[{"uid":1,"units":[501],"damage":40 * StatMath.ONE},{"uid":2,"units":[502],"damage":40 * StatMath.ONE},{"uid":3,"units":[503],"damage":40 * StatMath.ONE}]}), _spec(50 * StatMath.ONE, {}), 20.0)
	var expected_salvo: Array[int] = [501,502]
	t.eq(r_salvo.winner, 0, "salvo 胜")
	t.eq(r_salvo.duration, 3 * StatMath.ONE, "salvo 同刻击倒")
	t.eq(r_salvo.fired, expected_salvo, "salvo 只消耗前两件，第三件未扣")

static func _run(a: CombatantSpec, b: CombatantSpec, limit_sec: float) -> BattleResult:
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), RandomNumberGenerator.new())
	ctx.overtime = null
	return BattleSim.run_context(ctx, limit_sec)

static func _spec(max_hp: int, launcher: Dictionary = {}) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = max_hp
	s.baseline = StatSet.new()
	s.baseline.set_base(BattleStats.MAX_ARMOR, 0)
	s.launcher = launcher
	return s

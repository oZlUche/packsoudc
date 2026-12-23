extends RefCounted


static func _bare_spec(armor: int, hp: float = 100.0) -> CombatantSpec:
	var spec: CombatantSpec = CombatantSpec.new()
	var base: CombatantBaseline = CombatantBaseline.default_baseline()
	base.base_stats[String(BattleStats.MAX_HP)] = hp
	base.base_stats[String(BattleStats.MAX_ARMOR)] = float(armor)
	var stats: StatSet = StatSet.new()
	base.seed_stats(stats)
	spec.baseline = stats
	spec.max_hp = StatMath.from_float(hp)
	return spec


static func _spec(armor: int, reserved: int, due_sec: int) -> CombatantSpec:
	var spec: CombatantSpec = _bare_spec(armor)
	spec.guardian_reserve = reserved * StatMath.ONE
	spec.guardian_reserve_due = due_sec * StatMath.ONE
	return spec


static func _player_spec() -> CombatantSpec:
	return _bare_spec(0, 1000.0)


static func run(t: TestCase) -> void:
	t.begin("Q115 核心守卫预留护甲")
	t.eq(GuardianReserve.reserve_points_for(140), 35, "140 甲预留 35")
	var rules: Array[AbilityRule] = []
	var encoded := BattleInputCodec.encode(_spec(140, 35, 10), rules, {})
	var decoded := BattleInputCodec.decode(encoded, rules)
	t.eq(decoded.guardian_reserve, 35 * StatMath.ONE, "回放输入保留补甲量")
	t.eq(decoded.guardian_reserve_due, 10 * StatMath.ONE, "回放输入保留卸扣")
	t.eq(GuardianReserve.reserve_points_for(139), 34, "整点向下取整")
	t.eq(GuardianReserve.reserve_points_for(3), 0, "不足一整点不预留")
	var armor_key: StringName = BattleStats.resource_of_max(BattleStats.MAX_ARMOR)
	var rt: CombatantRuntime = CombatantRuntime.from_spec(_spec(140, 35, 6), 1)
	t.eq(rt.resources.maximum(armor_key), 140 * StatMath.ONE, "上限照旧")
	t.eq(rt.resources.current(armor_key), 105 * StatMath.ONE, "开场仅余 105")
	t.eq(rt.guardian_reserve, 35 * StatMath.ONE, "预留 35")
	rt.resources.change(armor_key, 25 * StatMath.ONE, &"test_refill")
	t.eq(rt.resources.current(armor_key), 130 * StatMath.ONE, "到点前回到 130")
	var actual: int = rt.settle_guardian_reserve()
	t.eq(actual, 10 * StatMath.ONE, "只补到上限的 10")
	t.eq(rt.resources.current(armor_key), 140 * StatMath.ONE, "补到 140")
	t.eq(rt.settle_guardian_reserve(), 0, "只结算一次")
	var capped: CombatantRuntime = CombatantRuntime.from_spec(_spec(140, 35, 6), 1)
	capped.resources.change(armor_key, 100 * StatMath.ONE, &"test_full")
	t.eq(capped.resources.current(armor_key), 140 * StatMath.ONE, "已回满")
	t.eq(capped.settle_guardian_reserve(), 0, "溢出作废")
	var delayed: CombatantRuntime = CombatantRuntime.from_spec(_spec(140, 35, 10), 1)
	t.eq(delayed.next_guardian_reserve(), 10 * StatMath.ONE, "卸扣后改第 10 秒")
	var dead_rt: CombatantRuntime = CombatantRuntime.from_spec(_spec(140, 35, 6), 1)
	dead_rt.dead = true
	t.eq(dead_rt.settle_guardian_reserve(), 0, "已死亡不补")
	t.eq(dead_rt.resources.current(armor_key), 105 * StatMath.ONE, "死亡不改当前护甲")

	var rng6: RandomNumberGenerator = RandomNumberGenerator.new()
	rng6.seed = 115
	var ctx6: BattleContext = BattleContext.create(
		CombatantRuntime.from_spec(_player_spec(), 0), CombatantRuntime.from_spec(_spec(140, 35, 6), 1), rng6)
	t.eq(BattleSim._next_instant(ctx6), 6 * StatMath.ONE, "六秒到期进入真实时间轮")
	ctx6.now = 5 * StatMath.ONE
	BattleSim._resolve_instant(ctx6)
	t.eq((ctx6.sides[1] as CombatantRuntime).resources.current(armor_key), 105 * StatMath.ONE, "五秒时仍为 105")
	ctx6.now = 6 * StatMath.ONE
	BattleSim._resolve_instant(ctx6)
	t.eq((ctx6.sides[1] as CombatantRuntime).resources.current(armor_key), 140 * StatMath.ONE, "六秒整点补回 140")

	var rng10: RandomNumberGenerator = RandomNumberGenerator.new()
	rng10.seed = 116
	var ctx10: BattleContext = BattleContext.create(
		CombatantRuntime.from_spec(_player_spec(), 0), CombatantRuntime.from_spec(_spec(140, 35, 10), 1), rng10)
	t.eq(BattleSim._next_instant(ctx10), 10 * StatMath.ONE, "卸扣后十秒进入真实时间轮")
	ctx10.now = 6 * StatMath.ONE
	BattleSim._resolve_instant(ctx10)
	t.eq((ctx10.sides[1] as CombatantRuntime).resources.current(armor_key), 105 * StatMath.ONE, "十秒对照：六秒不补")
	ctx10.now = 9 * StatMath.ONE
	BattleSim._resolve_instant(ctx10)
	t.eq((ctx10.sides[1] as CombatantRuntime).resources.current(armor_key), 105 * StatMath.ONE, "九秒仍不补")
	ctx10.now = 10 * StatMath.ONE
	BattleSim._resolve_instant(ctx10)
	t.eq((ctx10.sides[1] as CombatantRuntime).resources.current(armor_key), 140 * StatMath.ONE, "十秒整点补回")

	var tampered: Dictionary = {"enemy": "core_guardian", "guardian_reserve": {"armor": 140, "reserved": 70, "due": 10}}
	var guard: CombatantSpec = _bare_spec(140)
	GuardianReserve.configure_spec(guard, tampered)
	t.eq(guard.guardian_reserve, 35 * StatMath.ONE, "异常记录不能改预留量")
	t.eq(guard.guardian_reserve_due, 6 * StatMath.ONE, "异常记录不能伪造延迟")
	var good: Dictionary = {"enemy": "core_guardian", "guardian_reserve": {"armor": 140, "reserved": 35, "due": 10}}
	var legitimate: CombatantSpec = _bare_spec(140)
	GuardianReserve.configure_spec(legitimate, good)
	t.eq(legitimate.guardian_reserve, 35 * StatMath.ONE, "合法计划预留量")
	t.eq(legitimate.guardian_reserve_due, 10 * StatMath.ONE, "合法卸扣延迟")
	var bare := _bare_spec(0)
	GuardianReserve.configure_spec(bare, good)
	t.eq(bare.guardian_reserve, 0, "无甲不预留")
	var other := _bare_spec(140)
	var wrong := good.duplicate(true)
	wrong.enemy = "grand_magus"
	GuardianReserve.configure_spec(other, wrong)
	t.eq(other.guardian_reserve, 0, "导师不预留")

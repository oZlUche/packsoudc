extends RefCounted

const BrutusGritEffect := preload('res://core/battle/brutus_grit_effect.gd')

static func run_card(t: TestCase) -> void:
	t.begin('咬牙坚持：固定点、实际回耐、资源上限同步、叠加、零值、战斗隔离')

	var a := _make_actor(300, 8.0)
	a.resources.change(BattleStats.RES_HP, -180 * StatMath.ONE, &'test')
	BrutusGritEffect.apply(a, 10)
	t.eq(a.resources.maximum(BattleStats.RES_HP), 330 * StatMath.ONE, '300 生命 +10% 上限 = 330')
	t.eq(a.resources.current(BattleStats.RES_HP), 150 * StatMath.ONE, '新增上限等量加到当前生命（120+30）')
	t.eq(a.stat(BattleStats.REGEN_STAMINA), StatMath.from_float(8.8), '每秒回耐 8 +10% = 8.8')

	var b := _make_actor(300, 8.0)
	BrutusGritEffect.apply(b, 10)
	BrutusGritEffect.apply(b, 5)
	t.eq(b.resources.maximum(BattleStats.RES_HP), 345 * StatMath.ONE, '先10后5上限加算')
	t.eq(b.resources.current(BattleStats.RES_HP), 345 * StatMath.ONE, '当前生命随每次新增上限同步增加')
	t.eq(b.stat(BattleStats.REGEN_STAMINA), StatMath.from_float(9.2), '回耐加算不是乘算')

	var b2 := _make_actor(300, 8.0)
	BrutusGritEffect.apply(b2, 5)
	BrutusGritEffect.apply(b2, 10)
	t.eq(b2.resources.maximum(BattleStats.RES_HP), 345 * StatMath.ONE, '先5后10上限同样')
	t.eq(b2.stat(BattleStats.REGEN_STAMINA), StatMath.from_float(9.2), '顺序不影响加算结果')

	var c := _make_actor(300, 8.0)
	var c_max := c.resources.maximum(BattleStats.RES_HP)
	var c_cur := c.resources.current(BattleStats.RES_HP)
	var c_regen := c.stat(BattleStats.REGEN_STAMINA)
	BrutusGritEffect.apply(c, 0)
	t.eq(c.resources.maximum(BattleStats.RES_HP), c_max, '零值不改变上限')
	t.eq(c.resources.current(BattleStats.RES_HP), c_cur, '零值不改变当前生命')
	t.eq(c.stat(BattleStats.REGEN_STAMINA), c_regen, '零值不改变回耐')

	var d1 := _make_actor(300, 8.0)
	var d2 := _make_actor(300, 8.0)
	BrutusGritEffect.apply(d1, 10)
	t.eq(d2.resources.maximum(BattleStats.RES_HP), 300 * StatMath.ONE, '另一单位上限不受影响')
	t.eq(d2.resources.current(BattleStats.RES_HP), 300 * StatMath.ONE, '另一单位当前生命不受影响')
	t.eq(d2.stat(BattleStats.REGEN_STAMINA), StatMath.from_float(8.0), '另一单位回耐不受影响')
	t.check(d2.brutus_grit_state.is_empty(), '另一单位咬牙状态未被污染')


static func _make_spec(max_hp: int, regen_stamina: float) -> CombatantSpec:
	var spec := CombatantSpec.new()
	var baseline := StatSet.new()
	baseline.set_base(BattleStats.REGEN_STAMINA, StatMath.from_float(regen_stamina))
	spec.baseline = baseline
	spec.max_hp = max_hp * StatMath.ONE
	return spec


static func _make_actor(max_hp: int, regen_stamina: float, p_side: int = 0) -> CombatantRuntime:
	return CombatantRuntime.from_spec(_make_spec(max_hp, regen_stamina), p_side)

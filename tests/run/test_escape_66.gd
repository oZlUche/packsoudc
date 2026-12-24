extends RefCounted

const A := preload('res://tests/battle/test_p04_call.gd')
const U := StatMath.ONE


static func run_card(t: TestCase) -> void:
	_test_escape_levels(t)
	_test_escape_without_shift(t)
	_test_escape_with_preload(t)
	_test_escape_with_relay(t)
	_test_escape_charge_plan(t)


static func _ctx(shift: int, esc: int, with_preload: bool, with_relay: bool, charge_layers: int = 0) -> Dictionary:
	var hit := A._hit()
	hit.damage_stat = BattleStats.DAMAGE
	var left := A._def(A.CALLEE, [A._rule(OnSchedule.new(), 12.0, [hit])])
	var right := A._def(A.DRIVER, [A._rule(OnSchedule.new(), 1.8, [A._hit()])])
	var row := A._row([left, right])
	var inp := CompileInput.new()
	inp.baseline = A._baseline()
	var spec := BattleCompiler.compile(row.board, inp)
	var uid: int = row.uids[1]
	var left_uid: int = row.uids[0]
	spec.item_of(left_uid).stats.ensure(BattleStats.DAMAGE).base = 10 * U
	spec.item_of(left_uid).stats.ensure(BattleStats.CRIT_CHANCE).base = 0
	spec.item_of(uid).stats.ensure(BattleStats.CRIT_CHANCE).base = 0
	MechanistBattle.of(spec).periods[uid] = 1.0
	MechanistBattle.of(spec).drives[uid] = [left_uid]
	MechanistBattle.of(spec).preload_first = with_preload
	MechanistBattle.of(spec).cards = {'charge': charge_layers, 'relay': 1 if with_relay else 0, 'shift': shift, 'timing': 0, 'pressure': 0, 'resonance': 0, 'pawl': 0, 'repeat': 0, 'escape': esc}
	var foe := BattleCompiler.compile(A._row([]).board, inp)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	return {'ctx': ctx}


static func _assert_times(t: TestCase, ctx: BattleContext, want: Array, label: String) -> void:
	t.eq(ctx.calls.size(), want.size(), label + ' 调用次数')
	if ctx.calls.size() != want.size():
		return
	for i in range(want.size()):
		t.eq(ctx.calls[i].at, StatMath.from_float(float(want[i])), label + ' 第%d次时刻' % (i + 1))


static func _test_escape_levels(t: TestCase) -> void:
	t.begin('擒纵：前 1/2/3 次换挡跳拍分别缩短下一拍且不累计')
	var expected: Array = [
		[3.6, 7.2, 10.8],
		[3.06, 6.66, 10.26],
		[3.06, 6.12, 9.72],
		[3.06, 6.12, 9.18],
	]
	for esc in range(4):
		var ctx: BattleContext = _ctx(1, esc, false, false)['ctx']
		BattleSim.run_context(ctx, 11.0)
		_assert_times(t, ctx, expected[esc], 'escape=%d' % esc)


static func _test_escape_without_shift(t: TestCase) -> void:
	t.begin('擒纵：无换挡时不生效')
	var want := [1.8, 3.6, 5.4]
	for esc in [0, 3]:
		var ctx: BattleContext = _ctx(0, esc, false, false)['ctx']
		BattleSim.run_context(ctx, 5.5)
		_assert_times(t, ctx, want, '无换挡 escape=%d' % esc)


static func _test_escape_with_preload(t: TestCase) -> void:
	t.begin('擒纵 × 预紧：首拍仍减半，擒纵只作用于跳拍后的下一拍')
	var plain: BattleContext = _ctx(1, 0, true, false)['ctx']
	BattleSim.run_context(plain, 6.5)
	_assert_times(t, plain, [2.7, 6.3], '预紧无擒纵')
	var esc: BattleContext = _ctx(1, 1, true, false)['ctx']
	BattleSim.run_context(esc, 6.5)
	_assert_times(t, esc, [2.16, 5.76], '预紧擒纵1')


static func _test_escape_with_relay(t: TestCase) -> void:
	t.begin('擒纵 × 接续：接续只在完整轮后，擒纵只在跳拍后，分别消耗')
	var plain: BattleContext = _ctx(1, 0, false, true)['ctx']
	BattleSim.run_context(plain, 7.1)
	_assert_times(t, plain, [3.6, 7.02], '接续无擒纵')
	var esc: BattleContext = _ctx(1, 1, false, true)['ctx']
	BattleSim.run_context(esc, 7.1)
	_assert_times(t, esc, [3.06, 6.48], '接续擒纵1')


static func _test_escape_charge_plan(t: TestCase) -> void:
	t.begin('擒纵不改计划间隔：蓄力仍按原定两拍')
	var ctx: BattleContext = _ctx(1, 1, false, false, 1)['ctx']
	BattleSim.run_context(ctx, 6.8)
	t.eq(ctx.calls.size(), 2, '蓄力两次调用')
	if ctx.calls.size() != 2:
		return
	t.eq(ctx.calls[0].at, StatMath.from_float(3.06), '擒纵后首次调用')
	t.eq(ctx.calls[1].at, StatMath.from_float(6.66), '第二次调用')
	var base: int = 16 * U
	var one: int = roundi(float(base) * pow(2.0, (3.6 - 0.6) / 1.5))
	var expected_damage: int = 4 * U + 2 * one
	t.eq(1000 * U - ctx.sides[1].resources.current(BattleStats.RES_HP), expected_damage, '原定两拍蓄力实伤')

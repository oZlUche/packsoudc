extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")
const U := StatMath.ONE


static func run_combined(t: TestCase) -> void:
	t.begin("预紧首等与接续实排，蓄力按计划，换挡合并两拍")
	for shift in [false, true]:
		var hit := A._hit()
		hit.damage_stat = BattleStats.DAMAGE
		var left := A._def(A.CALLEE, [A._rule(OnSchedule.new(), 12.0, [hit])])
		var right := A._def(A.DRIVER, [A._rule(OnSchedule.new(), 1.8, [A._hit()])])
		var row := A._row([left, right])
		var inp := CompileInput.new()
		inp.baseline = A._baseline()
		var spec := BattleCompiler.compile(row.board, inp)
		var uid: int = row.uids[1]
		spec.item_of(row.uids[0]).stats.ensure(BattleStats.DAMAGE).base = 10 * U
		MechanistBattle.of(spec).periods[uid] = 1.0
		MechanistBattle.of(spec).drives[uid] = [row.uids[0]]
		MechanistBattle.of(spec).preload_first = true
		MechanistBattle.of(spec).cards = {"charge": 1, "relay": 1, "shift": int(shift), "timing": 0, "pressure": 0, "resonance": 0, "pawl": 0, "repeat": 0}
		var foe := BattleCompiler.compile(A._row([]).board, inp)
		# 只比较计划倍率，排除默认暴击加成。
		spec.item_of(row.uids[0]).stats.ensure(BattleStats.CRIT_CHANCE).base = 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(foe, 1), rng)
		ctx.overtime = OvertimeRules.or_default(null)
		BattleSim.run_context(ctx, 6.15 if shift else 2.55)
		t.eq(ctx.calls.size(), 2, "实际两轮调用")
		if ctx.calls.size() != 2:
			continue
		t.eq(ctx.calls[0].at, StatMath.from_float(2.7 if shift else 0.9), "首等减半")
		t.eq(ctx.calls[1].at, StatMath.from_float(6.12 if shift else 2.52), "成功后仅一拍缩短")
		var first := 3.6 if shift else 1.8
		var second := 3.42 if shift else 1.62
		var base := (16 if shift else 10) * U
		var damage := (4 if shift else 2) * U
		for period in [first, second]:
			damage += roundi(base * pow(2.0, (period - 0.6) / 1.4))
		t.eq(1000 * U - ctx.sides[1].resources.current(BattleStats.RES_HP), damage, "两次蓄力实伤含驱动自身")

extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")
const Star := preload("res://core/run/star_visits.gd")


static func run_card(t: TestCase) -> void:
	t.begin("拾光按己方首等，仅一次")
	for pct in [0, 48]:
		var inp := CompileInput.new()
		inp.baseline = A._baseline()
		var row := A._row([A._def(&"slow", [A._rule(OnSchedule.new(), 3, [A._hit(20)])]), A._def(&"fast", [A._rule(OnSchedule.new(), 2, [A._hit(10)])])])
		var spec := BattleCompiler.compile(row.board, inp)
		var enemy := CombatantRuntime.from_spec(spec, 1)
		AstrologerBattle.of(spec).glimmer = pct
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), enemy, RandomNumberGenerator.new())
		ctx.overtime = OvertimeRules.or_default(null)
		var times := ctx.initial_cooldowns(0)
		var other := ctx.initial_cooldowns(1)
		t.eq(times[row.uids[0]], other[row.uids[0]], "慢件不改")
		t.eq(times[row.uids[1]], roundi(other[row.uids[1]] * (100 - pct) / 100.0), "首等快照")
		BattleSim.run_context(ctx, 1.6)
		t.eq(enemy.resources.current(BattleStats.RES_HP), (990 if pct else 1000) * StatMath.ONE, "首件实际出手")
		t.eq(ctx.sides[0].resources.current(BattleStats.RES_HP), 1000 * StatMath.ONE, "对手未加速")


static func check_run(t: TestCase, r: RunState) -> void:
	var n := MapNode.new()
	n.id = 999999
	r.map.nodes[n.id] = n
	var step := MoveIntent.step(0, n.id, 1)
	n.type = &"rest"
	Star.arrive(r, MoveIntent.teleport(0, n.id, 1), true)
	Star.arrive(r, step, false)
	t.eq(AstrologerBattle.of(r.compile_player()).glimmer, 0, "传送与回访无效")
	for kind in [&"event", &"shop", &"search"]:
		n.type = kind
		r.travel.entering.emit(step, true, true)
	t.check(absf(AstrologerBattle.of(r.compile_player()).glimmer - 14.4) < 0.001, "三类待用")
	Star.consume(r)
	Star.arrive(r, step, true)
	t.eq(AstrologerBattle.of(r.compile_player()).glimmer, 0, "同类不重复")
	for enabled in [true, false]:
		n.content.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		var session := SearchSession.new(n, r.events.rules.search, r.items, rng)
		session.sample_owner = weakref(r)
		var plain := SearchSession.new(n, r.events.rules.search, r.items, RandomNumberGenerator.new())
		plain.rng.seed = 42
		plain.search()
		session.search()
		t.check(not plain.found.is_empty(), "基准有普通物")
		t.eq(session.found.size(), plain.found.size() + int(enabled), "当站星罗只一次")
		t.eq(session.rng.state, plain.rng.state, "不扰主随机流")
	r.map.nodes.erase(n.id)

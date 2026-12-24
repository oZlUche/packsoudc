extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")
const G := preload("res://core/run/guide_rewards.gd")
const Ledger := preload("res://tests/run/test_p02_ledger.gd")


static func run_card(t: TestCase) -> void:
	t.begin("引星奖励·正反与上限")
	var run: RunState = _run_state(&"core", 3, false, false)
	var spec: CombatantSpec = _spec([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
	G.compile(run, spec)
	t.eq(float(spec.baseline.total_of(G.KEY_CORE_DAMAGE_PCT)), 15.0, "核心三颗星伤害+15%")
	t.eq(float(spec.baseline.total_of(G.KEY_CORE_HASTE_PCT)), 15.0, "第三星首次等待缩短15%")
	run.dispose()

	run = _run_state(&"core", 7, false, false)
	spec = _spec([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
	G.compile(run, spec)
	t.eq(float(spec.baseline.total_of(G.KEY_CORE_DAMAGE_PCT)), 30.0, "核心伤害上限30%")
	t.eq(float(spec.baseline.total_of(G.KEY_CORE_HASTE_PCT)), 30.0, "首次等待缩短上限30%")
	run.dispose()

	run = _run_state(&"extract", 6, false, false)
	spec = _spec([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
	G.compile(run, spec)
	var expected_armor := StatMath.mul(spec.max_hp, StatMath.from_float(0.18))
	t.eq(float(spec.baseline.total_of(BattleStats.MAX_ARMOR)), float(expected_armor), "归航护甲上限18%")
	run.dispose()

	for bad: bool in [false, true]:
		run = _run_state(&"core", 3, false, bad)
		spec = _spec([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
		G.compile(run, spec)
		var expected_deviation: float = 0.0 if bad else 15.0
		t.eq(float(spec.baseline.total_of(G.KEY_CORE_DAMAGE_PCT)), expected_deviation, "偏航不享受路线加成" if bad else "偏差状态通过")
		run.dispose()

	for bad_faith: bool in [false, true]:
		run = _run_state(&"core", 3, false, false)
		if bad_faith:
			run.character_id = &"not_astrologer"
		spec = _spec([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
		G.compile(run, spec)
		var expected_faith: float = 0.0 if bad_faith else 15.0
		t.eq(float(spec.baseline.total_of(G.KEY_CORE_DAMAGE_PCT)), expected_faith, "角色不符无奖励" if bad_faith else "占星师可用")
		run.dispose()

	t.begin("引星奖励·首次等待与伤害")
	var inp := CompileInput.new()
	inp.baseline = A._baseline()
	var row := A._row([
		A._def(&"slow", [A._rule(OnSchedule.new(), 3.0, [A._hit(20.0)])]),
		A._def(&"fast", [A._rule(OnSchedule.new(), 2.0, [A._hit(10.0)])]),
	])
	spec = BattleCompiler.compile(row["board"], inp)
	run = _run_state(&"core", 3, false, false)
	G.compile(run, spec)
	var ctx := _ctx_for_spec(spec)
	var owner := ctx.sides[0] as CombatantRuntime
	var after := ctx.initial_cooldowns(0)
	var fast_uid := int(row["uids"][1])
	var slow_uid := int(row["uids"][0])
	var expected_reduced := StatMath.from_float(1.7)
	t.eq(int(after[fast_uid]), expected_reduced, "核心第三星首次等待缩短15%")
	t.eq(int(after[slow_uid]), StatMath.from_float(3.0), "不是最早一件不改")
	var base_damage := 1000 * StatMath.ONE
	var expected_damage := base_damage + StatMath.mul(base_damage, StatMath.from_float(0.15))
	t.eq(DamageAmp.swing(owner, base_damage), expected_damage, "非纯攻击直伤按定点加成")
	run.dispose()

	t.begin("引星奖励·核心开战额外一次与幂等")
	inp = CompileInput.new()
	inp.baseline = A._baseline()
	row = A._row([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
	spec = BattleCompiler.compile(row["board"], inp)
	run = _run_state(&"core", 3, true, false)
	G.compile(run, spec)
	ctx = _ctx_for_spec(spec)
	owner = ctx.sides[0] as CombatantRuntime
	var uid := int(row["uids"][0])
	var before_open := ctx.initial_cooldowns(0)
	G.opening(ctx, owner)
	G.opening(ctx, owner)
	var fires := A._fires(ctx)
	t.eq(A._count(fires, uid, "extra"), 1, "核心开战额外发动一次主力武器且二次不重复")
	t.eq(int(ctx.initial_cooldowns(0)[uid]), int(before_open[uid]), "额外发动不重置正常初动")
	run.dispose()

	spec = _spec([])
	run = _run_state(&"core", 3, true, false)
	G.compile(run, spec)
	ctx = _ctx_for_spec(spec)
	owner = ctx.sides[0] as CombatantRuntime
	var armor_before := owner.resources.maximum(BattleStats.RES_ARMOR)
	G.opening(ctx, owner)
	G.opening(ctx, owner)
	var armor_expected := armor_before + StatMath.mul(owner.resources.maximum(BattleStats.RES_HP), StatMath.from_float(0.10))
	t.eq(owner.resources.maximum(BattleStats.RES_ARMOR), armor_expected, "无合格武器改为10%最大生命临时护甲且二次不重复")
	run.dispose()

	t.begin("引星奖励·归航材料真实落地与读档去重")
	run = _run_state(&"extract", 3, false, false)
	var mats: Array[StringName] = _material_ids(run)
	t.check(not mats.is_empty(), "基准有材料池")
	var break_id: int = _any_node_id(run)
	t.check(break_id >= 0, "存在落地节点")
	var before_count: int = int(run.storage.item_count())
	var award_result := {"milestone": 3, "break": break_id, "gained": 1}
	G.award(run, award_result)
	t.eq(int(run.storage.item_count()), before_count + 1, "第三星材料真实落地")
	var state: Dictionary = run.map.layout_meta["star_guide"]
	t.check(state.has("sg_material_3"), "记录材料ID")
	G.award(run, award_result)
	t.eq(int(run.storage.item_count()), before_count + 1, "同一里程碑不重复落地")
	run.dispose()

	t.begin("引星奖励·重复预览不丢开场")
	run = _run_state(&"core", 3, true, false)
	var s1: CombatantSpec = _spec([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
	G.compile(run, s1)
	var pct1: float = float(s1.baseline.total_of(G.KEY_CORE_OPENING_ARMOR_PCT))
	var s2: CombatantSpec = _spec([A._def(&"w", [A._rule(OnSchedule.new(), 1.0, [A._hit(10.0)])])])
	G.compile(run, s2)
	var pct2: float = float(s2.baseline.total_of(G.KEY_CORE_OPENING_ARMOR_PCT))
	t.eq(pct1, 10.0, "首次预览有开战额外护甲")
	t.eq(pct2, 10.0, "二次预览不丢开战额外护甲")
	t.check(not (run.map.layout_meta["star_guide"] as Dictionary).has("sg_core_opening_issued"), "compile不写进度")
	run.dispose()


static func _run_state(kind: StringName, stars: int, arrived: bool, deviation: bool) -> RunState:
	var run: RunState = Ledger.Preview._run(Ledger.Base._content(), 5)
	run.character_id = &"astrologer"
	run.map.layout_meta["star_guide"] = {
		"kind": kind,
		"stars": stars,
		"deviation": deviation,
		"arrived": arrived,
		"target": -1,
	}
	return run


static func _spec(defs: Array) -> CombatantSpec:
	var inp := CompileInput.new()
	inp.baseline = A._baseline()
	var row: Dictionary = A._row(defs)
	return BattleCompiler.compile(row["board"], inp)


static func _ctx_for_spec(spec: CombatantSpec) -> BattleContext:
	var foe_inp := CompileInput.new()
	foe_inp.baseline = A._baseline()
	var foe_spec := BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), foe_inp)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(foe_spec, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	return ctx


static func _material_ids(run: RunState) -> Array[StringName]:
	var pool: Array[StringName] = SearchSession.candidates(run.events.rules.search, run.items)
	var mats: Array[StringName] = []
	for id in pool:
		var def := run.items.get_def(id)
		if def != null and SearchSession.is_material(def) and not def.is_unique():
			mats.append(id)
	return mats


static func _any_node_id(run: RunState) -> int:
	if run.travel.current_id >= 0 and run.map.get_node(run.travel.current_id) != null:
		return run.travel.current_id
	if not run.map.entry_ids.is_empty():
		return int(run.map.entry_ids[0])
	return -1

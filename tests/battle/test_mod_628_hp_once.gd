## MOD-628：战前编译出的生命上限 = 开战时的上限与生命池。基线修饰（加算、倍率）只计一次，物品照算，战中合法增减保留。
extends RefCounted

const BASE_HP := 160.0


static func _add(v: float) -> StatModifier:
	return StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.ADD, v)


static func _mult(p: float) -> StatModifier:
	return StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.MULT, p)


## 编译一份玩家规格；[param hide] = 棋盘上放几份军粮（每份生命上限 +20）
static func _spec(mods: Array, hide: int) -> CombatantSpec:
	var board: GridInventory = null
	if hide > 0:
		var db := ItemDatabase.new()
		db.load_dir()
		ItemInstance.reset_uid_counter()
		board = GridInventory.new(Vector2i(8, 6), 1, false)
		for i in hide:
			TestSupport.put(board, db.get_def(&"field_rations"))
	var inp := CompileInput.of(CombatantBaseline.with_hp(BASE_HP))
	var typed: Array[StatModifier] = []
	for m in mods:
		typed.append(m as StatModifier)
	inp.baseline_mods = typed
	return BattleCompiler.compile(board, inp)


static func _open(spec: CombatantSpec) -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = 628
	return BattleContext.create(
		CombatantRuntime.from_spec(spec, 0),
		CombatantRuntime.from_spec(_spec([], 0), 1), rng)


static func _check(t: TestCase, label: String, mods: Array, hide: int, expect: int) -> void:
	var spec := _spec(mods, hide)
	t.eq(spec.max_hp_int(), expect, "%s：编译 %d" % [label, expect])
	var ctx := _open(spec)
	var rt := ctx.sides[0] as CombatantRuntime
	t.eq(StatMath.to_int(rt.stat(BattleStats.MAX_HP)), expect, "%s：开战上限 = 编译" % label)
	t.eq(StatMath.to_int(rt.resources.maximum(BattleStats.RES_HP)), expect, "%s：生命池上限 = 编译" % label)
	t.eq(StatMath.to_int(rt.resources.current(BattleStats.RES_HP)), expect, "%s：开场满血 = 编译" % label)


static func run_once_per_source(t: TestCase) -> void:
	t.begin("MOD-628 · 基线加算、倍率、物品各计一次：编译值就是开战上限与生命池")
	_check(t, "无加成", [], 0, 160)
	_check(t, "纯物品 +20", [], 1, 180)
	_check(t, "加算 +70", [_add(70.0)], 0, 230)
	_check(t, "加算 +140", [_add(140.0)], 0, 300)
	_check(t, "减益 −30", [_add(-30.0)], 0, 130)
	_check(t, "倍率 +50%", [_mult(50.0)], 0, 240)
	_check(t, "倍率 +50% 和 +70", [_mult(50.0), _add(70.0)], 0, 310)
	_check(t, "再加物品 +20", [_mult(50.0), _add(70.0)], 1, 330)


static func run_same_spec_twice(t: TestCase) -> void:
	t.begin("MOD-628 · 同一份编译结果开两场：都等于编译，不漂、不累加")
	var spec := _spec([_mult(50.0), _add(70.0)], 1)
	for i in 2:
		var rt := _open(spec).sides[0] as CombatantRuntime
		t.eq(StatMath.to_int(rt.stat(BattleStats.MAX_HP)), 330, "第 %d 场开战上限 330" % (i + 1))
	t.eq(spec.max_hp_int(), 330, "编译结果本身没被改写")


static func run_in_battle_changes_kept(t: TestCase) -> void:
	t.begin("MOD-628 · 战中合法增减照常叠在编译值上")
	var rt := _open(_spec([_add(70.0)], 0)).sides[0] as CombatantRuntime
	rt.base.ensure(BattleStats.MAX_HP).add_flat(StatMath.from_float(20.0))
	rt.mark_dirty()
	t.eq(StatMath.to_int(rt.stat(BattleStats.MAX_HP)), 250, "230 + 战中 20 = 250")
	rt.base.ensure(BattleStats.MAX_HP).add_percent(10.0)
	rt.mark_dirty()
	t.eq(StatMath.to_int(rt.stat(BattleStats.MAX_HP)), 273, "230 × 1.1 + 20 = 273")

extends RefCounted

const GearEffect = preload('res://core/battle/gear_material_effect.gd')
const PoisonDef = preload('res://data/buffs/poison.tres')
const ScorchDef = preload('res://data/buffs/scorch.tres')
const EPS := 0.0001

static func run_card(t: TestCase) -> void:
	var data := _make_ctx(100, 100)
	var ctx: BattleContext = data[0]
	var a: CombatantRuntime = data[1]
	var b: CombatantRuntime = data[2]
	var ok: bool = GearEffect.fire(ctx, a, 1001, 'gear', 1.0)
	t.eq(ok, true, 'gear fire succeeds')
	_assert_close(t, StatMath.to_float(a.stat(BattleStats.HASTE)), 1.1, 'gear haste +10%')
	var hb := a.find_buff(StringName('gear_material_haste'))
	t.eq(hb != null, true, 'gear buff exists')
	t.eq(hb.expires_at, StatMath.from_float(1.0), 'gear duration 1s')

	ctx.now = 2000
	ok = GearEffect.fire(ctx, a, 1001, 'gear', 0.7)
	t.eq(ok, true, 'gear refresh succeeds')
	hb = a.find_buff(StringName('gear_material_haste'))
	t.eq(hb.expires_at, StatMath.from_float(1.0), 'refresh keeps longer duration')

	ctx.now = StatMath.from_float(1.0)
	a.expire_buffs(ctx.now)
	t.eq(a.find_buff(StringName('gear_material_haste')), null, 'gear expires at 1s')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	ok = GearEffect.fire(ctx, a, 1002, 'metal', 1.0)
	t.eq(ok, true, 'metal fire succeeds')
	_assert_close(t, StatMath.to_float(a.stat(BattleStats.DAMAGE)), 1.1, 'metal damage +10%')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	ok = GearEffect.fire(ctx, a, 1003, 'herb', 1.0)
	t.eq(ok, true, 'herb fire succeeds')
	_assert_close(t, StatMath.to_float(a.stat(BattleStats.REGEN_HP)), 1.0, 'herb regen 1% max hp per sec')
	var hrb := a.find_buff(StringName('gear_material_herb_regen'))
	t.eq(hrb != null, true, 'herb buff exists')
	t.eq(hrb.expires_at, StatMath.from_float(2.0), 'herb duration 2s')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	ok = GearEffect.fire(ctx, a, 1004, 'herb', 0.5)
	hrb = a.find_buff(StringName('gear_material_herb_regen'))
	t.eq(hrb.expires_at, StatMath.from_float(1.0), 'herb duration scales by power')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	b = data[2]
	ok = GearEffect.fire(ctx, a, 2001, 'poison', 0.63)
	t.eq(ok, true, 'poison fire succeeds')
	var pb := b.find_buff(PoisonDef.id)
	t.eq(pb != null, true, 'poison buff exists')
	t.eq(pb.stacks, 1, 'poison 1 whole stack after first accumulation')
	var state: Dictionary = a.gear_material_state
	_assert_close(t, float(state['poison:2001']), 0.26, 'poison remainder 0.26')

	ok = GearEffect.fire(ctx, a, 2001, 'poison', 0.63)
	t.eq(ok, true, 'poison second fire succeeds')
	pb = b.find_buff(PoisonDef.id)
	t.eq(pb.stacks, 2, 'poison 2 stacks after second accumulation')
	_assert_close(t, float(state['poison:2001']), 0.52, 'poison remainder 0.52')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	b = data[2]
	ok = GearEffect.fire(ctx, a, 2101, 'poison', 0.4)
	t.eq(ok, true, 'fractional poison fire succeeds even below one stack')
	t.eq(b.find_buff(PoisonDef.id), null, 'no whole poison stack yet')
	ok = GearEffect.fire(ctx, a, 2101, 'poison', 0.4)
	pb = b.find_buff(PoisonDef.id)
	t.eq(pb != null, true, 'poison buff appears after reaching whole stack')
	t.eq(pb.stacks, 1, 'boundary poison one stack')
	state = a.gear_material_state
	_assert_close(t, float(state['poison:2101']), 0.6, 'boundary poison remainder')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	b = data[2]
	ok = GearEffect.fire(ctx, a, 2201, 'fire', 0.63)
	t.eq(ok, true, 'fire material succeeds')
	var sb := b.find_buff(ScorchDef.id)
	t.eq(sb != null, true, 'scorch buff exists')
	t.eq(sb.stacks, 1, 'scorch one whole stack')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	b = data[2]
	b.dead = true
	ok = GearEffect.fire(ctx, a, 2301, 'poison', 1.0)
	t.eq(ok, false, 'poison does not apply to dead enemy')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	a.dead = true
	ok = GearEffect.fire(ctx, a, 1005, 'gear', 1.0)
	t.eq(ok, false, 'gear does not apply when owner dead')

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	ok = GearEffect.fire(ctx, a, 1006, 'void', 1.0)
	t.eq(ok, false, 'unknown material fails')
	ok = GearEffect.fire(ctx, a, 1007, 'gear', 0.0)
	t.eq(ok, false, 'non-positive power fails')

static func _assert_close(t: TestCase, got: float, want: float, msg: String) -> void:
	t.check(absf(got - want) <= EPS, '%s (got=%.5f want=%.5f)' % [msg, got, want])

static func _make_ctx(a_hp: int, b_hp: int) -> Array:
	var a := CombatantRuntime.from_spec(_make_spec(a_hp), 0)
	var b := CombatantRuntime.from_spec(_make_spec(b_hp), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	ctx.now = 0
	return [ctx, a, b]

static func _make_ctx_with_b_immune(a_hp: int, b_hp: int, immune_buffs: Array) -> Array:
	var a := CombatantRuntime.from_spec(_make_spec(a_hp), 0)
	var b := CombatantRuntime.from_spec(_make_spec(b_hp, immune_buffs), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	ctx.now = 0
	return [ctx, a, b]

static func _make_spec(max_hp: int, immune_buffs: Array = []) -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.max_hp = max_hp * StatMath.ONE
	spec.baseline = StatSet.new()
	spec.baseline.set_base(BattleStats.MAX_ARMOR, 0)
	spec.baseline.set_base(BattleStats.DAMAGE, StatMath.from_float(1.0))
	spec.baseline.set_base(BattleStats.HASTE, StatMath.ONE)
	spec.baseline.set_base(BattleStats.REGEN_HP, 0)
	spec.items = []
	spec.loads = {}
	spec.star_discount = {}
	spec.brutus_swing = {}
	spec.brutus_weight = {}
	spec.launcher = {}
	spec.steady_uids = {}
	spec.marcus_team = {}
	spec.gear_cards = {}
	spec.gear_drives = {}
	spec.gear_period = {}
	spec.gear_bonus = {}
	spec.gear_preload = false
	spec.gear_discount = 0
	spec.axes = {}
	spec.set_rules = []
	spec.immune_buffs.assign(immune_buffs)
	return spec


static func run_boundaries(t: TestCase) -> void:
	t.begin("材料驱动死亡与小数边界")
	var data := _make_ctx(100, 100)
	var ctx: BattleContext = data[0]
	var a: CombatantRuntime = data[1]
	var b: CombatantRuntime = data[2]
	a.dead = true
	t.check(not GearEffect.fire(ctx, a, 7, "poison", 1.0), "阵亡来源不可施毒")
	t.eq(b.stacks_of(&"poison"), 0, "阵亡来源无层数")
	a.dead = false
	for i in 10:
		GearEffect.fire(ctx, a, 8, "fire", 0.05)
	t.eq(b.stacks_of(&"scorch"), 1, "十次0.1层恰好一层")

	data = _make_ctx_with_b_immune(100, 100, [PoisonDef.id])
	ctx = data[0]
	a = data[1]
	b = data[2]
	var ok: bool = GearEffect.fire(ctx, a, 9, "poison", 0.63)
	t.eq(ok, false, "免疫下整层施毒被拦截")
	t.eq(b.stacks_of(&"poison"), 0, "免疫下不产生毒层")
	_assert_close(t, float(a.gear_material_state['poison:9']), 0.26, "免疫只保留未满小数")
	ok = GearEffect.fire(ctx, a, 9, "poison", 0.63)
	t.eq(ok, false, "免疫再次拦截整层")
	_assert_close(t, float(a.gear_material_state['poison:9']), 0.52, "免疫不积攒整层只推进小数")

	data = _make_ctx(100, 100)
	ctx = data[0]
	a = data[1]
	b = data[2]
	GearEffect.fire(ctx, a, 10, "fire", 0.4)
	GearEffect.fire(ctx, a, 10, "poison", 0.4)
	t.eq(b.stacks_of(&"scorch"), 0, "同uid火未满层不产生")
	t.eq(b.stacks_of(&"poison"), 0, "同uid毒未满层不产生")
	GearEffect.fire(ctx, a, 10, "fire", 0.1)
	t.eq(b.stacks_of(&"scorch"), 1, "同uid火满层后独立生效")
	t.eq(b.stacks_of(&"poison"), 0, "毒火独立不受影响")

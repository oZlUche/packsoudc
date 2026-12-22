extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")


static func run_mend(t: TestCase) -> void:
	t.begin("布鲁图斯养伤：半血增疗、线性叠层与实时边界")
	var plain_spec := _make_spec(1000)
	var plain_actor := _make_actor(plain_spec, 600)
	t.eq(plain_actor.heal(null, 100 * StatMath.ONE), 100 * StatMath.ONE, "没有养伤牌时不增疗")

	var edge_spec := _make_spec(1000)
	RoleRules.before_battle(_make_run(1, &"brutus"), edge_spec)
	var edge_actor := _make_actor(edge_spec, 500)
	t.eq(edge_actor.heal(null, 100 * StatMath.ONE), 100 * StatMath.ONE, "生命恰好一半时不增疗")
	edge_actor.resources.change(BattleStats.RES_HP, -101 * StatMath.ONE, &"fixture")
	t.eq(edge_actor.heal(null, 100 * StatMath.ONE), 110 * StatMath.ONE, "严格低于一半时一张牌增疗10%")
	t.eq(edge_actor.heal(null, 100 * StatMath.ONE), 100 * StatMath.ONE, "治疗后回到半血以上则实时停止增疗")

	var three_spec := _make_spec(1000)
	RoleRules.before_battle(_make_run(3, &"brutus"), three_spec)
	var three_actor := _make_actor(three_spec, 600)
	t.eq(three_actor.heal(null, 100 * StatMath.ONE), 130 * StatMath.ONE, "三张牌线性叠加为30%")

	var many_spec := _make_spec(1000)
	RoleRules.before_battle(_make_run(12, &"brutus"), many_spec)
	var many_actor := _make_actor(many_spec, 600)
	t.eq(many_actor.heal(null, 100 * StatMath.ONE), 220 * StatMath.ONE, "十二张牌120%无上限")

	var cap_spec := _make_spec(1000)
	RoleRules.before_battle(_make_run(1, &"brutus"), cap_spec)
	var cap_actor := _make_actor(cap_spec, 501)
	var cap_before := cap_actor.resources.maximum(BattleStats.RES_HP)
	t.eq(cap_actor.heal(null, 1000 * StatMath.ONE), 501 * StatMath.ONE, "增疗后仍按生命上限溢出截断")
	t.eq(cap_actor.resources.maximum(BattleStats.RES_HP), cap_before, "养伤不改变战斗生命上限")
	t.eq(cap_spec.max_hp, 1000 * StatMath.ONE, "养伤不改变设定生命")
	t.eq(cap_actor.heal(null, StatMath.ONE), 0, "回复封顶后已满血，不再产生治疗量")

	var other_spec := _make_spec(1000)
	RoleRules.before_battle(_make_run(3, &"marcus"), other_spec)
	var other_actor := _make_actor(other_spec, 600)
	t.eq(other_actor.heal(null, 100 * StatMath.ONE), 100 * StatMath.ONE, "其他角色不获得养伤增疗")


static func _make_actor(spec: CombatantSpec, damage: int) -> CombatantRuntime:
	var actor := CombatantRuntime.from_spec(spec, 0)
	actor.resources.change(BattleStats.RES_HP, -damage * StatMath.ONE, &"fixture")
	return actor


static func _make_run(card_count: int, character_id: StringName = &"brutus") -> RunState:
	var run := RunState.new()
	run.character_id = character_id
	var lv := LevelModule.new()
	lv.taken["card_brutus_mend"] = card_count
	run.modules[LevelModule.ID] = lv
	return run


static func _make_spec(max_hp: int) -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.max_hp = max_hp * StatMath.ONE
	spec.baseline = StatSet.new()
	spec.baseline.set_base(BattleStats.MAX_ARMOR, 0)
	return spec

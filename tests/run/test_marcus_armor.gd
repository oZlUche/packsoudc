extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")


static func run_armor(t: TestCase) -> void:
	t.begin("马库斯披坚：一张牌增加3%并保留原甲")
	var run := _make_run(1)
	var spec := _make_spec(1000, 50)
	RoleRules.before_battle(run, spec)
	t.eq(spec.baseline.total_of(BattleStats.MAX_ARMOR), 80, "1000 最大生命的 3% 为 30，原甲 50 应变为 80")

	t.begin("马库斯披坚：多张牌可重复累加")
	run = _make_run(3)
	spec = _make_spec(1000, 50)
	RoleRules.before_battle(run, spec)
	t.eq(spec.baseline.total_of(BattleStats.MAX_ARMOR), 140, "3 层应增加 90，原甲 50 应变为 140")

	t.begin("马库斯披坚：未选牌不改变护甲")
	run = _make_run(0)
	spec = _make_spec(1000, 50)
	RoleRules.before_battle(run, spec)
	t.eq(spec.baseline.total_of(BattleStats.MAX_ARMOR), 50, "0 层披坚应保持原甲")

	t.begin("马库斯披坚：其他角色不生效")
	run = _make_run(2, &"other")
	spec = _make_spec(1000, 50)
	RoleRules.before_battle(run, spec)
	t.eq(spec.baseline.total_of(BattleStats.MAX_ARMOR), 50, "非马库斯持牌也不应增加护甲")

	t.begin("马库斯披坚：每次战斗规格独立，不污染下一战")
	run = _make_run(2)
	var first := _make_spec(1000, 50)
	RoleRules.before_battle(run, first)
	var second := _make_spec(1000, 50)
	RoleRules.before_battle(run, second)
	t.eq(first.baseline.total_of(BattleStats.MAX_ARMOR), 110, "首战应增加 60")
	t.eq(second.baseline.total_of(BattleStats.MAX_ARMOR), 110, "下一战从新规格开始，应仍只增加 60 而不是继续累加")
	var lv := LevelModule.of(run)
	t.eq(lv.count_of(&"card_marcus_armor"), 2, "牌数定义不应被战斗改写")


static func _make_run(card_count: int, character_id: StringName = &"marcus") -> RunState:
	var run := RunState.new()
	run.character_id = character_id
	var lv := LevelModule.new()
	lv.taken["card_marcus_armor"] = card_count
	run.modules[LevelModule.ID] = lv
	return run


static func _make_spec(max_hp: int, armor: int) -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.max_hp = max_hp
	spec.baseline = StatSet.new()
	spec.baseline.set_base(BattleStats.MAX_ARMOR, armor)
	return spec

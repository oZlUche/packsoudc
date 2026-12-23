extends RefCounted

static func _make_run(card_count: int) -> RunState:
	var run := RunState.new()
	run.character_id = &"brutus"
	var lv := LevelModule.new()
	lv.taken["card_brutus_swing"] = card_count
	run.modules[LevelModule.ID] = lv
	return run

static func _make_spec(max_hp: int) -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.max_hp = max_hp * StatMath.ONE
	spec.baseline = StatSet.new()
	return spec

static func _add_weapon(run: RunState, cell_count: int) -> int:
	var row := ""
	for i in cell_count:
		row += "1"
	var shape := ItemShape.from_ascii([row])
	var def := ItemDef.new()
	def.tags.append(&"weapon")
	def.shape = shape
	var inst := ItemInstance.create(def)
	inst.uid = 100 + cell_count
	run.board.try_add(inst)
	return inst.uid

static func _setup(auto: bool, layers: int, stamina_points: int, cell_count: int, use_exert: bool = false) -> Dictionary:
	var run := _make_run(layers)
	run.board = GridInventory.new()
	var weapon_uid := _add_weapon(run, cell_count)
	var spec := _make_spec(200)
	spec.baseline.set_base(BattleStats.MAX_STAMINA, stamina_points * StatMath.ONE)
	preload("res://core/run/role_rules.gd").before_battle(run, spec)
	var rt := CombatantRuntime.from_spec(spec, 0)
	if use_exert:
		rt.stamina_from_hp = true
	var foe_rt := CombatantRuntime.from_spec(_make_spec(100), 1)
	var battle := BattleContext.create(rt, foe_rt, RandomNumberGenerator.new())
	var rule_runtime := RuleRuntime.create(AbilityRule.new(), weapon_uid)
	var ctx := RuleContext.new()
	ctx.owner = rt
	ctx.kind = &"auto" if auto else &"call"
	ctx.runtime = rule_runtime
	ctx.battle = battle
	return {"ctx": ctx, "rt": rt}

static func run_card(t: TestCase) -> void:
	# 正面用例1：3层，4格武器，自主，足够耐力，返还24%
	t.begin("brutus_swing: 3 layers, 4-cell weapon, auto, refund 24%")
	var data := _setup(true, 3, 100, 4)
	var cost := ResourceCost.new()
	cost.resource_key = BattleStats.RES_STAMINA
	cost.amount = 50.0
	cost.pay(data["ctx"])
	t.eq(data["rt"].resources.current(BattleStats.RES_STAMINA), 62 * StatMath.ONE, "100 - 50 + 12 = 62")

	# 正面用例2：5层封顶，返还40%
	t.begin("brutus_swing: 5 layers cap, refund 40%")
	data = _setup(true, 5, 100, 4)
	cost.amount = 50.0
	cost.pay(data["ctx"])
	t.eq(data["rt"].resources.current(BattleStats.RES_STAMINA), 70 * StatMath.ONE, "100 - 50 + 20 = 70")

	# 负面用例1：层数为0，不返还
	t.begin("brutus_swing: 0 layers, no refund")
	data = _setup(true, 0, 100, 4)
	cost.amount = 50.0
	cost.pay(data["ctx"])
	t.eq(data["rt"].resources.current(BattleStats.RES_STAMINA), 50 * StatMath.ONE, "只扣50")

	# 负面用例2：武器不足4格，不返还
	t.begin("brutus_swing: weapon < 4 cells, no refund")
	data = _setup(true, 3, 100, 3)
	cost.amount = 50.0
	cost.pay(data["ctx"])
	t.eq(data["rt"].resources.current(BattleStats.RES_STAMINA), 50 * StatMath.ONE, "只扣50")

	# 负面用例3：非自主发动，不返还
	t.begin("brutus_swing: not auto, no refund")
	data = _setup(false, 3, 100, 4)
	cost.amount = 50.0
	cost.pay(data["ctx"])
	t.eq(data["rt"].resources.current(BattleStats.RES_STAMINA), 50 * StatMath.ONE, "只扣50")

	# 负面用例4：耐力不足走生命补差，只返还实际耐力消耗部分
	t.begin("brutus_swing: insufficient stamina, refund only actual stamina paid")
	data = _setup(true, 3, 20, 4, true)
	cost.amount = 50.0
	cost.pay(data["ctx"])
	# 实际消耗耐力20，返还20*24%=4.8 => 48000定点
	t.eq(data["rt"].resources.current(BattleStats.RES_STAMINA), 48000, "20-20+4.8=4.8 (定点48000)")

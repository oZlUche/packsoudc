extends RefCounted


static func _make_run(card_count: int, character_id: StringName = &"marcus") -> RunState:
	var run := RunState.new()
	run.character_id = character_id
	var lv := LevelModule.new()
	lv.taken["card_marcus_march"] = card_count
	run.modules[LevelModule.ID] = lv
	return run


static func _make_item(weight: int, tag_values: Array) -> ItemInstance:
	var def := ItemDef.new()
	def.weight = weight
	var tags: Array[StringName] = []
	for tag in tag_values:
		tags.append(StringName(tag))
	def.tags = tags
	return ItemInstance.create(def)


static func _add(c: ItemStash, inst: ItemInstance) -> ItemInstance:
	c.insert(inst)
	return inst


static func run_card(t: TestCase) -> void:
	var run0 := _make_run(0)
	var rules0 := run0.buff_context().weight_pct
	var c0 := ItemStash.new()
	var weapon0 := _add(c0, _make_item(100, [&"weapon"]))
	t.begin("马库斯「行军」：未持有不改变重量")
	t.eq(ItemWeight.total_scaled(c0, rules0), 100, "总重不变")
	t.eq(ItemWeight.of_in_scaled(weapon0, c0, rules0), 100, "悬浮单件不变")

	var run2 := _make_run(2)
	var rules2 := run2.buff_context().weight_pct
	var c2 := ItemStash.new()
	var weapon2 := _add(c2, _make_item(100, [&"weapon"]))
	t.begin("马库斯「行军」：每层减 5% 与五层封顶")
	t.eq(ItemWeight.total_scaled(c2, rules2), 90, "两层 100 → 90")
	t.eq(ItemWeight.of_in_scaled(weapon2, c2, rules2), 90, "悬浮两层 100 → 90")

	var run7 := _make_run(7)
	var rules7 := run7.buff_context().weight_pct
	var c7 := ItemStash.new()
	_add(c7, _make_item(100, [&"weapon"]))
	t.eq(ItemWeight.total_scaled(c7, rules7), 75, "七层封顶为五层 100 → 75")

	var run5 := _make_run(5)
	var rules5 := run5.buff_context().weight_pct
	var c3 := ItemStash.new()
	var weapons: Array[ItemInstance] = []
	for i in 3:
		weapons.append(_add(c3, _make_item(1, [&"weapon"])))
	t.begin("马库斯「行军」：总计只在末尾取整")
	t.eq(ItemWeight.total_scaled(c3, rules5), 2, "三件 0.75 合计 2.25 → 2")
	t.eq(ItemWeight.of_in_scaled(weapons[0], c3, rules5), 1, "悬浮单件 0.75 → 1")

	var run_actual := _make_run(5)
	var rules_actual := run_actual.buff_context().weight_pct
	var c_actual := ItemStash.new()
	var actual := _make_item(80, [&"weapon"])
	actual.state[ItemInstance.WEIGHT_ADD_KEY] = 20
	_add(c_actual, actual)
	t.begin("马库斯「行军」：按实际计重")
	t.eq(ItemWeight.total_scaled(c_actual, rules_actual), 75, "(80 + 20) × 0.75 = 75")

	var run1 := _make_run(1)
	var rules1 := run1.buff_context().weight_pct
	var c_eq := ItemStash.new()
	var dual := _add(c_eq, _make_item(100, [&"weapon", &"shield"]))
	_add(c_eq, _make_item(100, [&"armor"]))
	_add(c_eq, _make_item(100, [&"shield"]))
	var food := _add(c_eq, _make_item(100, [&"food"]))
	t.begin("马库斯「行军」：仅装备且同一规则只命中一次")
	t.eq(ItemWeight.total_scaled(c_eq, rules1), 385, "三件装备 95×3，非装备保持 100")
	t.eq(ItemWeight.of_in_scaled(dual, c_eq, rules1), 95, "同时带 weapon、shield 也只减一次")
	t.eq(ItemWeight.of_in_scaled(food, c_eq, rules1), 100, "非装备不变")

	var run_other := _make_run(5, &"other")
	var rules_other := run_other.buff_context().weight_pct
	var c_other := ItemStash.new()
	_add(c_other, _make_item(100, [&"weapon"]))
	t.begin("马库斯「行军」：其他角色不变")
	t.eq(ItemWeight.total_scaled(c_other, rules_other), 100, "非马库斯不折减")

	var run_mix := _make_run(5)
	var rules_mix := run_mix.buff_context().weight_pct.duplicate(true)
	rules_mix.insert(0, {"tags": [&"weapon"], "percent": -20})
	var c_mix := ItemStash.new()
	var weapon_mix := _add(c_mix, _make_item(100, [&"weapon"]))
	t.begin("马库斯「行军」：乘在原操练之后")
	t.eq(ItemWeight.total_scaled(c_mix, rules_mix), 60, "原操练 0.8 × 行军 0.75 = 0.6，而非相加 0.55")
	t.eq(ItemWeight.of_in_scaled(weapon_mix, c_mix, rules_mix), 60, "悬浮单件同乘")

	var stash_reg := ItemStash.new()
	var item_reg := _make_item(1, [&"weapon"])
	t.begin("回归：ItemStash 支持实际插入")
	t.eq(stash_reg.insert(item_reg), true, "insert 返回成功")

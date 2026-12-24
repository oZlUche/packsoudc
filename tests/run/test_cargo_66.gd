extends RefCounted

const BR := preload("res://core/run/brutus_road.gd")
const PACK_TEST := preload("res://tests/run/test_pack_65.gd")


class FakeRun:
	extends RunState
	var weight_value: int = 0
	var capacity_value: int = 64

	func carry_weight() -> int:
		return weight_value

	func carry_capacity() -> int:
		return capacity_value


static func _new_run(weight: int = 0, capacity: int = 64, packer: int = 0, straps: int = 0) -> FakeRun:
	var run := FakeRun.new()
	run.weight_value = weight
	run.capacity_value = capacity
	run.map = MapGraph.new()
	run.character_id = &"brutus"
	run.vitality = Vitality.new(8, 8)
	run.modules[LevelModule.ID] = LevelModule.new()
	var lv := LevelModule.of(run)
	lv.taken["card_brutus_packer"] = packer
	lv.taken["card_brutus_straps"] = straps
	return run


static func _one_cell_shape() -> ItemShape:
	var shape := ItemShape.new()
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	shape.cells = cells
	return shape


static func _def(id: StringName, weight: int, category: StringName = &"material", material: String = "metal") -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.weight = weight
	def.material = material
	def.shape = _one_cell_shape()
	if category != &"":
		def.tags.append(category)
	return def


static func _inst(def: ItemDef) -> ItemInstance:
	return ItemInstance.create(def)


static func _board_with(items: Array) -> GridInventory:
	var board := GridInventory.new()
	var x := 0
	for raw in items:
		var inst := raw as ItemInstance
		board.place(inst, Vector2i(x, 0))
		x += 1
	return board


static func _run_with(items: Array, packer: int = 0, straps: int = 0, weight: int = 0, capacity: int = 64) -> FakeRun:
	var run := _new_run(weight, capacity, packer, straps)
	run.board = _board_with(items)
	return run


static func _fixed_armor(weight: int, pct: int) -> int:
	return roundi(float(weight) * float(pct) * 0.01 * float(StatMath.ONE))


static func _test_discount(t: TestCase) -> void:
	t.begin("打包巧手：真实棋盘、货物折算、锁与效果排除、规则合并、等级与零负面")
	var ore_def := _def(&"test_ore", 10, &"material", "metal")

	var run := _run_with([_inst(ore_def)], 0, 0)
	t.eq(BR.discount(run, []), 0, "0 层不扣")

	run = _run_with([_inst(ore_def)], -2, 0)
	t.eq(BR.discount(run, []), 0, "负层数按 0 计")

	run = _run_with([_inst(ore_def)], 1, 0)
	t.eq(BR.discount(run, []), 1, "10 重货物、1 层：扣 1")

	run = _run_with([_inst(ore_def)], 5, 0)
	t.eq(BR.discount(run, []), 5, "5 层扣 50%")

	run = _run_with([_inst(ore_def)], 7, 0)
	t.eq(BR.discount(run, []), 5, "超过 5 层封顶")

	var stack_def := _def(&"test_stack_ore", 5, &"material", "metal")
	var stacked := _inst(stack_def)
	stacked.set_stack(2)
	run = _run_with([stacked], 1, 0)
	t.eq(BR.discount(run, []), 1, "堆叠 2 份共 10 重、1 层：扣 1")

	var stacked2 := _inst(stack_def)
	stacked2.set_stack(2)
	run = _run_with([stacked2], 5, 0)
	t.eq(BR.discount(run, []), 5, "堆叠按整摞重量折算并封顶")

	var small_def := _def(&"test_small_ore", 3, &"material", "metal")
	run = _run_with([_inst(small_def), _inst(small_def)], 1, 0)
	t.eq(BR.discount(run, []), 1, "多件货物按各自百分比合并后总量折算")

	var stone := _inst(ore_def)
	run = _new_run(0, 64, 1, 0)
	run.board = _board_with([stone])
	stone.set_stone(true)
	t.eq(run.board.is_locked(stone.uid), true, "基石使棋盘锁生效")
	t.eq(BR.discount(run, []), 0, "棋盘锁定的货物不参与打包")

	var locked := _inst(ore_def)
	run = _run_with([locked], 1, 0)
	locked.set_locked(true)
	t.eq(BR.discount(run, []), 0, "玩家锁定的货物不参与打包")

	var pinned := _inst(ore_def)
	run = _run_with([pinned], 1, 0)
	pinned.set_pinned(true)
	t.eq(BR.discount(run, []), 0, "固定随身物不参与打包")

	var combat_def := _def(&"test_combat_ore", 10, &"material", "metal")
	combat_def.combat = CombatProfile.new()
	run = _run_with([_inst(combat_def)], 1, 0)
	t.eq(BR.discount(run, []), 0, "附有战斗定义的材料退出货物范围")

	var temp := _inst(ore_def)
	temp.state[TempLayers.MARK_KEY] = 1
	run = _run_with([temp], 1, 0)
	t.eq(BR.discount(run, []), 0, "带临时赐福层的材料退出货物范围")

	var weapon_def := _def(&"test_weapon", 10, &"weapon", "metal")
	run = _run_with([_inst(weapon_def)], 1, 0)
	t.eq(BR.discount(run, []), 0, "武器不是货物，不扣")

	var gem_def := _def(&"test_valuable", 10, &"valuable", "gem")
	run = _run_with([_inst(gem_def)], 1, 0)
	t.eq(BR.discount(run, []), 1, "贵重品属于货物，可折")

	run = _run_with([_inst(ore_def), _inst(weapon_def)], 1, 0)
	t.eq(BR.discount(run, []), 1, "货物与武器同盘只折货物")

	var metal_plus: Array = [{"tags": [&"metal"], "percent": 20}]
	var metal_neg: Array = [{"tags": [&"metal"], "percent": -20}]
	var wood_plus: Array = [{"tags": [&"wood"], "percent": 50}]
	var metal_mult: Array = [{"tags": [&"metal"], "percent": 100, "multiply": true}]
	run = _run_with([_inst(ore_def)], 1, 0)
	t.eq(BR.discount(run, metal_plus), 1, "正面增重规则与打包百分比逐件合并")
	t.eq(BR.discount(run, metal_neg), 1, "负面减重规则与打包百分比逐件合并")
	t.eq(BR.discount(run, wood_plus), 1, "未命中规则不影响货物打包")
	t.eq(BR.discount(run, metal_mult), 2, "乘算规则在合并后的百分比之后生效")

	var mutable := _inst(ore_def)
	var def_weight := ore_def.weight
	var state_size := mutable.state.size()
	run = _run_with([mutable], 1, 0)
	var first := BR.discount(run, metal_plus)
	var second := BR.discount(run, metal_plus)
	t.eq(first, second, "重复预览结果一致")
	t.eq(ore_def.weight, def_weight, "不修改共享物品定义")
	t.eq(mutable.state.size(), state_size, "不修改原实例状态")
	t.eq(mutable.stack_count(), 1, "不改变原实例堆叠数")


static func _test_load_armor(t: TestCase) -> void:
	t.begin("负重前行：转甲率、额定封顶、绑带层数、打包联动与互不干扰")
	var reused := PACK_TEST._make_run(8, 24, 64, 0, 0)
	t.eq(BR.load_armor(reused), _fixed_armor(24, 50), "复用原测试助手：24 重得 12 甲")

	t.eq(BR.load_armor(_new_run(32, 64, 0, 0)), _fixed_armor(32, 50), "32 重得 16 甲")
	t.eq(BR.load_armor(_new_run(48, 64, 0, 0)), _fixed_armor(48, 50), "48 重得 24 甲")
	t.eq(BR.load_armor(_new_run(64, 64, 0, 0)), _fixed_armor(64, 50), "64 重得 32 甲")
	t.eq(BR.load_armor(_new_run(76, 64, 0, 0)), _fixed_armor(64, 50), "76 重按额定 64 封顶")
	t.eq(BR.load_armor(_new_run(80, 64, 0, 0)), _fixed_armor(64, 50), "80 重仍按额定 64 封顶")
	t.eq(BR.load_armor(_new_run(100, 64, 0, 5)), _fixed_armor(64, 100), "超载且 5 层绑带：封顶后 100% 转甲")

	t.eq(BR.load_armor(_new_run(0, 64, 0, 0)), 0, "0 重得 0 甲")
	t.eq(BR.load_armor(_new_run(-5, 64, 0, 0)), 0, "负负重按 0 计")
	t.eq(BR.load_armor(_new_run(20, 0, 0, 0)), 0, "0 额定负重得 0 甲")
	t.eq(BR.load_armor(_new_run(20, -10, 0, 0)), 0, "负额定负重按 0 计")

	t.eq(BR.load_armor(_new_run(10, 64, 0, 1)), _fixed_armor(10, 60), "1 层绑带转甲率 60%")
	t.eq(BR.load_armor(_new_run(10, 64, 0, 5)), _fixed_armor(10, 100), "5 层绑带转甲率 100%")
	t.eq(BR.load_armor(_new_run(10, 64, 0, 7)), _fixed_armor(10, 100), "超过 5 层绑带封顶")
	t.eq(BR.load_armor(_new_run(10, 64, 0, -2)), _fixed_armor(10, 50), "负绑带层数按 0 计")

	var resized := _new_run(64, 64, 0, 0)
	t.eq(BR.load_armor(resized), _fixed_armor(64, 50), "额定 64 时按 64 计")
	resized.capacity_value = 32
	t.eq(BR.load_armor(resized), _fixed_armor(32, 50), "额定负重变化后重新计算")

	var ore_def := _def(&"test_heavy_ore", 20, &"material", "metal")
	var ore := _inst(ore_def)
	var run := _new_run(0, 64, 1, 1)
	run.board = _board_with([ore])
	var cut := BR.discount(run, [])
	t.eq(cut, 2, "20 重货物、同持时打包仍只扣 2")
	t.eq(run.weight_value, 0, "折扣函数不直接改运行负重")
	run.weight_value = 20 - cut
	t.eq(BR.load_armor(run), _fixed_armor(18, 60), "打包后的 18 重按 1 层绑带 60% 得甲")
	t.eq(BR.discount(run, []), 2, "负重变化不影响打包结果")
	t.eq(run.weight_value, 18, "打包预览不修改运行负重")

	var weapon_def := _def(&"test_heavy_weapon", 20, &"weapon", "metal")
	var no_cut := _new_run(20, 64, 1, 0)
	no_cut.board = _board_with([_inst(weapon_def)])
	t.eq(BR.discount(no_cut, []), 0, "同持环境下武器仍不是货物")
	t.eq(BR.load_armor(no_cut), _fixed_armor(20, 50), "非货物重量照常转甲")

	var def_weight := ore_def.weight
	var state_size := ore.state.size()
	var armor_a := BR.load_armor(run)
	var armor_b := BR.load_armor(run)
	t.eq(armor_a, armor_b, "重复预览护甲不漂移")
	t.eq(ore_def.weight, def_weight, "预览护甲不修改共享定义")
	t.eq(ore.state.size(), state_size, "预览护甲不修改实例状态")


static func run_card(t: TestCase) -> void:
	_test_discount(t)
	_test_load_armor(t)

extends RefCounted

const Food := preload("res://tests/run/test_food_eat_458.gd")
const Damage := preload("res://tests/battle/test_damage_pipeline.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const PREFIX := "mod651"


static func _hit(spec: CombatantSpec) -> Array:
	var ctx := H._battle(Damage._attacker(3.0), spec)
	Damage._start(ctx)
	var before := Damage._shield(ctx, 1)
	H._advance_to(ctx, 1.5)
	return [StatMath.to_int(spec.baseline.total_of(BattleStats.MAX_ARMOR)), before, Damage._shield(ctx, 1)]


static func _sample(s: RunState, missing: bool, detail: bool) -> Dictionary:
	var input := CompileInput.of(s.effective_baseline())
	FoodArmorPerk.new().compile_into(input, s.board, null if missing else s)
	var delta := 0.0
	for mod in input.baseline_mods:
		if mod.stat == BattleStats.MAX_ARMOR:
			delta += mod.amount
	var result := {"modifier": delta, "fixture": _hit(BattleCompiler.compile(GridInventory.new(Vector2i(4, 4)), input)),
		"player": _hit(s.compile_player()), "preview": _hit(s.compile_player(true))}
	if detail:
		result["rng"] = s.rng.to_dict().hash()
	return result


static func _case(t: TestCase, s: RunState, fm: FoodModule, label: String, expected: int, count: int, missing := false) -> void:
	var rng := s.rng.to_dict().duplicate(true)
	var saved := fm.to_dict()
	var result := _sample(s, missing, true)
	var plain := _sample(s, missing, false)
	result.erase("rng")
	t.eq(result, plain, label + " 重编与关闭明细")
	t.eq(s.rng.to_dict(), rng, label + " 随机状态")
	t.eq(fm.to_dict(), saved, label + " 不消费饱食")
	t.eq(fm.entries.size(), count, label + " 存量")
	t.eq(result.modifier, float(expected), label + " 来源")
	t.eq(result.fixture, [expected, expected, maxi(0, expected - 3)], label + " 首击")
	t.eq(result.player, result.preview, label + " 预览")
	t.eq(result.player, [0, 0, 0], label + " 当前配置不挂旧构件")
	print("M651 ", JSON.stringify([label, s.module_paused(&"food"), s.active_faith_id(), saved, result, rng.hash()]))


static func run_source(t: TestCase) -> void:
	t.begin("MOD-651 饱食与护甲来源")
	var c = Food.NodeScreens._content()
	var f := Food.Support.flow(c, PREFIX)
	var s := f.begin(c.chapter, Food.NodeScreens._kit(c), 4)
	f.pick_spawn(s.map.entry_ids[0])
	t.eq(s.select_faith(&"nature"), "", "选择自然")
	var fm := FoodModule.of(s)
	for it in s.board.items():
		if it.def.tags.has(&"food"):
			s.board.remove(it.uid)
	var a := Food._add(s, &"ration")
	var b := Food._add(s, &"ration")
	var meat := Food._add(s, &"salted_meat")
	t.check(s.board.has_item(a.uid) and s.board.has_item(b.uid) and s.board.has_item(meat.uid), "三件入包")
	_case(t, s, fm, "held", 0, 0)
	_case(t, s, fm, "missing", 8, 0, true)
	for item in [a, b]:
		t.check(not fm.eat(item).is_empty() and not s.board.has_item(item.uid), "口粮离包")
	_case(t, s, fm, "twins", 4, 2)
	for i in 3:
		s.stepped.emit(s.travel.current_id, &"test")
	t.check(not fm.eat(meat).is_empty() and not s.board.has_item(meat.uid), "肉离包")
	_case(t, s, fm, "mixed", 8, 3)
	for i in 4:
		s.stepped.emit(s.travel.current_id, &"test")
	var spare := Food._add(s, &"ration")
	t.check(s.board.has_item(spare.uid), "留一份未吃")
	_case(t, s, fm, "partial", 4, 1)
	var saved := fm.to_dict()
	t.check(s.set_module_enabled(&"food", false), "暂停食物")
	s.stepped.emit(s.travel.current_id, &"test")
	t.eq(fm.to_dict(), saved, "暂停不倒数")
	# 旧构件在查不到模块时回读背包。记录实际行为，不作为正式玩法预期。
	_case(t, s, fm, "paused", 2, 1)
	t.check(s.select_faith(&"") == "", "交叉关闭")
	_case(t, s, fm, "both_off_direct_probe", 2, 1)
	t.check(s.set_module_enabled(&"food", true), "恢复食物")
	_case(t, s, fm, "faith_off_direct_probe", 4, 1)
	t.check(s.select_faith(&"nature") == "", "恢复信仰")
	_case(t, s, fm, "restored", 4, 1)
	t.eq(fm.to_dict(), saved, "恢复未重复结算")
	Food.Support.cleanup(PREFIX)

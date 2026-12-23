extends RefCounted

const Loads := preload("res://tests/run/test_encumbrance.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Nodes := preload("res://tests/ui/test_node_screens.gd")


static func _regen(run: RunState) -> float:
	return StatMath.to_float(run.compile_player().baseline.total_of(BattleStats.REGEN_STAMINA))


static func frame_pickup(t: TestCase, root: Window) -> void:
	for chapter in ["free_mode", "clockwork_hourglass"]:
		t.begin("Q45 · %s 拾取和卸下" % chapter)
		var c := TestSupport.load_content(chapter, ["buffs"])
		var run := Loads._run(c, 1)
		Loads._empty_board(run)
		var light := _regen(run)
		var rules := run.encumbrance
		for pair in [[48, 0.0], [49, -0.1], [64, -0.1], [65, -0.25], [88, -0.25], [89, -0.25]]:
			var mods := rules.combat_mods(rules.level_of(pair[0], 40), run.effective_baseline())
			t.check(mods.items.is_empty(), "不扣道具急速")
			t.eq(mods.baseline.size(), 0 if pair[0] == 48 else 1, "只影响回复")
			if not mods.baseline.is_empty():
				var mod := mods.baseline[0] as StatModifier
				t.eq(mod.stat, BattleStats.REGEN_STAMINA, "只扣耐力回复")
				t.check(is_equal_approx(mod.amount, pair[1] * light), "重量 %d 的实际扣减" % pair[0])
		var armor := ItemInstance.create(c.items.get_def(&"plate_cuirass"))
		t.check(run.storage.admit(armor) and run.equip(armor.uid), "从地上装备板甲")
		t.eq(run.encumbrance_level(), 3, "最重档")
		t.check(not run.encumbrance_line().is_empty(), "显示负重")
		var strip := StatsStrip.new()
		root.add_child(strip)
		strip.refresh(run.compile_player(), run)
		t.eq(strip.texts(StatsStrip.LOAD)[1], run.encumbrance.name_of(3), "火漆签")
		t.check(strip.tip_text(StatsStrip.LOAD).contains(run.encumbrance.effect_text(3)), "悬停显示实际规则")
		strip.free()
		var heavy := _regen(run)
		t.eq(run.travel.cost_of(MoveIntent.teleport(1, 2, 2)), 4, "传送按边价翻倍")
		t.check(absf(light - heavy - 0.25 * run.effective_baseline().value_of(BattleStats.REGEN_STAMINA)) < 0.01, "回复只减一次")
		t.eq(run.travel.action_cost_mult, 2, "移动翻倍")
		t.check(InventoryService.transfer_auto(run.board, armor.uid, run.storage), "卸回地上")
		t.eq(_regen(run), light, "下战回复恢复")
		t.eq(run.travel.action_cost_mult, 1, "下步恢复")
		print("Q45 ", chapter, " seed=7 regen ", light, " -> ", heavy, " -> ", _regen(run))


static func run_extract(t: TestCase) -> void:
	t.begin("Q45 · 拾取、开战、卸货、托付和撤离")
	var c := Nodes._content()
	var f := Support.flow(c, "q45")
	var run := f.begin(c.chapter, Nodes._kit(c), 5)
	f.pick_spawn(run.map.entry_ids[0])
	run.set_character(Loads._character("andreus"))
	Loads._set_cap(run, 1)
	run.player_baseline = f.player_baseline
	var cargo := ItemInstance.create(c.items.get_def(&"oak_log"))
	t.check(run.storage.admit(cargo) and run.equip(cargo.uid), "拾取木材")
	t.eq(run.encumbrance_level(), 3, "最重档开战")
	var fight := MapNavigator.nearest_of_type(run.map, run.travel.current_id, &"battle")
	t.check(int(fight.id) >= 0 and Support.walk_to(f, int(fight.id), GameFlow.Screen.PREBATTLE), "到达战斗")
	t.check(f.screen == GameFlow.Screen.PREBATTLE and f.start_battle(), "开战")
	Support.settle(f)
	var near := MapNavigator.nearest_of_type(run.map, run.travel.current_id, &"extract")
	t.check(Support.walk_to(f, int(near.id), GameFlow.Screen.EVENT), "走到撤离点")
	# 途中可能自动拾取，抵达撤离点再卸货。
	t.check(InventoryService.transfer_auto(run.board, cargo.uid, run.storage), "卸下木材")
	var safe := SafeModule.of(run).inventory
	var saved := ItemInstance.create(c.items.get_def(&"oak_log"))
	t.check(run.storage.admit(saved) and InventoryService.transfer_auto(run.storage, saved.uid, safe), "托付")
	t.check(SafeModule.of(run).lock(), "确认托付")
	t.check(run.storage.has_item(cargo.uid), "木材留地")
	# 回营会重新分配 UID，去向表按局内编号查，实物按引用查。
	var ground_id := cargo.uid
	var sealed_id := saved.uid
	var count := run.board.item_count()
	if f.extract():
		var r := f.result
		t.check(r.is_extracted() and r.battles_won > 0, "战后撤离")
		t.eq(r.carried.size(), count, "棋盘带回")
		t.eq(r.safe_items.size(), 1, "托付只计一次")
		t.check(r.safe_items.size() == 1 and r.safe_items[0] == saved, "托付身份")
		t.eq(r.destinations.get(sealed_id, {}).get("target"), "entrusted", "托付去向")
		t.eq(r.destinations.get(ground_id, {}).get("target"), "lost", "留地去向")
		for item in r.carried:
			t.check(item != cargo and item != saved, "留地和托付不计入棋盘")
		print("Q45 seed=5 battles=", r.battles_won, " carried=", r.carried.size(), " safe=", r.safe_items.size())
	else:
		t.check(false, "撤离失败")
	Support.cleanup("q45")

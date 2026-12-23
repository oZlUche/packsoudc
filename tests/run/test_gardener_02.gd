## GARDENER-02 园丁的七张牌：移栽、留种、野炊、药食同源、林海、丰收、复种（docs/plans/2026-12-18-gardener-cards.md）
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "gardener_02"


static func run(t: TestCase) -> void:
	_pumpkin(t)
	_rules(t)
	_encounter(t)
	_cooking(t)
	_effects(t)
	_medicine(t)
	_woods(t)
	_resow(t)
	_cards(t)
	_quiet(t)
	Support.cleanup(PREFIX)


static func _begin(who := "gardener") -> GameFlow:
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "buffs"])
	var flow := Support.flow(content, PREFIX)
	flow.meta.commissions.grants["nursery"] = true
	var layout := [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}, {"id": "bag_leather", "x": 3, "y": 0, "rot": 0}]
	var rs := flow.begin(content.chapter, null, 5, [] as Array[int], load("res://data/characters/%s.tres" % who), layout)
	if rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	Support.settle(flow)
	return flow


static func _take(run: RunState, cards: Dictionary) -> void:
	for k in cards:
		LevelModule.of(run).taken["card_gardener_" + String(k)] = int(cards[k])


## 站到一个结清的空白点上（直接挪，省得走）
static func _stand(run: RunState, skip: Array = []) -> MapNode:
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"search" or id in run.map.entry_ids or id in run.map.goal_ids or id in skip or String(n.content.get("search_kind", "")) == "grove":
			continue
		run.travel.current_id = id
		run.travel.arrivals[id] = true
		n.state = MapNode.State.VISITED
		n.content["search_curve"] = [0.0]
		if GardenerField.is_blank(run):
			return n
	return null


static func _put(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	return inst if run.board.try_add(inst, true) else null


static func _clear(run: RunState) -> void:
	for it in run.board.items().duplicate():
		if not (it as ItemInstance).def.is_bag:
			run.board.remove(it.uid)


static func _ground_seeds(run: RunState) -> Array:
	return run.storage.items().filter(func(i: ItemInstance) -> bool: return GardenerSeeds.is_seed(i))


static func _no_hunters(run: RunState) -> void:
	run.hunters = null


## 卡表末尾「一颗南瓜的账」
static func _pumpkin(t: TestCase) -> void:
	t.begin("园丁 · 一颗南瓜的账")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	_take(run, {"transplant": 1, "saveseed": 1, "bounty": 4, "resow": 3})
	var mod := GardenModule.of(run)
	mod.choose_resow(0)
	var n := _stand(run)
	var pumpkin := _put(run, &"big_pumpkin")
	var clock := run.travel.clock.total
	t.check(flow.garden_do(&"plant", [pumpkin.uid] as Array[int]), "种下完整南瓜")
	t.eq(run.travel.clock.total - clock, 1, "种下只花一步")
	t.check(run.board.get_item(pumpkin.uid) == null, "南瓜扣掉了")
	t.eq(int(GardenerField.at(run, n.id)["left"]), 3, "种下那一步不算成熟")
	var seeds := _ground_seeds(run)
	t.eq(seeds.size(), 1, "留种：一份南瓜种子落地")
	var first := seeds[0] as ItemInstance
	t.eq([first.def.cell_count(), GardenerSeeds.left_of(first)], [1, 7], "种子占一格，要 7 步")
	t.check(InventoryService.transfer_auto(run.storage, first.uid, run.board), "种子装进包")
	t.check(not flow.garden_do(&"harvest"), "没熟不能收")
	for i in 3:
		run.wait_in_place(1)
	t.check(GardenerField.ripe(GardenerField.at(run, n.id)), "再过 3 步成熟")
	t.eq(GardenerSeeds.left_of(first), 4, "种子长了 3 步")
	clock = run.travel.clock.total
	t.check(flow.garden_do(&"harvest"), "收获")
	t.eq(run.travel.clock.total - clock, 1, "收获另付一步")
	t.eq(GardenerSeeds.left_of(first), 1, "收获一步、催芽两步：6／7")
	var got: Array = run.pending_loot.items()
	var crops := got.filter(func(i: ItemInstance) -> bool: return not GardenerSeeds.is_seed(i))
	var fresh := got.filter(func(i: ItemInstance) -> bool: return GardenerSeeds.is_seed(i))
	t.eq([crops.size(), fresh.size()], [2, 2], "两件收成，两份丰收种子")
	t.eq(crops[0].def.id, &"big_pumpkin", "原种一件")
	t.check(crops[1].def.id != &"big_pumpkin" and GardenerForage.is_crop(run.items, crops[1].def.id), "另一件是别的合法作物")
	t.check(fresh.all(func(i: ItemInstance) -> bool: return GardenerSeeds.left_of(i) == GardenerSeeds.steps_for(run.items.get_def(GardenerSeeds.crop_of(i)))), "新种子不吃这次催芽")
	var f := GardenerField.at(run, n.id)
	t.eq([String(f["crop"]), int(f["left"]), bool(f["harvested"])], ["big_pumpkin", 3, true], "原地下一轮 0／3，记着收过")
	t.eq(GardenerField.planted(run).size(), 1, "只有一块田")
	# 存读：田、种子、复种方向、已收记录都一样
	run.map.layout_meta[GardenerField.CARRY] = [{"crop": "turnip", "from": 1}]
	flow.save()
	var again := Support.flow(TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "buffs"]), PREFIX, 10000.0, null, true)
	t.check(again.continue_run(), "读档续玩")
	var old := again.run
	t.eq(int(GardenerField.at(old, n.id)["left"]), 3, "田的进度没变")
	t.eq(GardenerSeeds.left_of(old.board.get_item(first.uid)), 1, "种子的进度没变")
	t.eq([GardenModule.of(old).resow, GardenerField.pending(old).size(), bool(GardenerField.at(old, n.id)["harvested"])], [GardenerField.STAY, 1, true], "方向、待栽、收过的记录都在")
	run.map.layout_meta.erase(GardenerField.CARRY)
	run.pending_loot = null
	run.wait_in_place(1)
	var ripe := run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"big_pumpkin")
	t.eq(ripe.size(), 1, "种子长满 7 步，在包里长回一颗南瓜")
	t.check(run.board.get_item(first.uid) == null, "种子用掉了")


static func _rules(t: TestCase) -> void:
	t.begin("园丁 · 移栽的条件、种子的去处")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	var n := _stand(run)
	var crop := _put(run, &"red_berry_cluster")
	t.check(not GardenerField.can_plant(run), "没拿牌不能种")
	_take(run, {"transplant": 1, "saveseed": 1})
	t.check(GardenerField.can_plant(run), "拿了牌能种")
	var here := run.travel.current_id
	run.travel.current_id = run.map.entry_ids[0]
	t.check(not GardenerField.can_plant(run), "出入口不能种")
	run.travel.current_id = here
	n.state = MapNode.State.UNVISITED
	t.check(not GardenerField.can_plant(run), "没结清不能种")
	n.state = MapNode.State.VISITED
	# 种子移栽不返种
	var seed_ := GardenerSeeds.make(run, &"red_berry_cluster")
	t.eq(GardenerSeeds.left_of(seed_), 5, "红果串要 5 步")
	run.board.try_add(seed_)
	t.check(GardenerField.plant(run, seed_.uid), "种子也能种")
	t.eq(_ground_seeds(run).size(), 0, "种子移栽不给种子")
	t.check(not GardenerField.can_plant(run), "已有田的点不能再种")
	# 生吃水果留种
	FoodModule.of(run).eat(crop)
	t.eq(_ground_seeds(run).size(), 1, "生吃水果留一份种子")
	var s := _ground_seeds(run)[0] as ItemInstance
	run.wait_in_place(2)
	t.eq(GardenerSeeds.left_of(s), 5, "地上的种子不长")
	t.check(s.def.is_commission() and s.def.is_run_only(), "种子不卖、不带出")
	t.eq(Names.of_item(s, "zh"), "红果串种子", "种子叫什么")
	# 放不下就等着，腾出地方再长回
	_clear(run)
	InventoryService.transfer_auto(run.storage, s.uid, run.board)
	while run.board.try_add(ItemInstance.create(run.items.get_def(&"whetstone"))):
		pass
	run.wait_in_place(6)
	t.check(run.board.get_item(s.uid) != null and GardenerSeeds.left_of(s) == 0, "没地方就熟着等")
	for it in run.board.items().duplicate():
		if it.def.id == &"whetstone":
			run.board.remove(it.uid)
	GardenModule.of(run).tidy()
	t.check(run.board.get_item(s.uid) == null and run.board.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"red_berry_cluster"), "腾出地方就长回")
	# 改信暂停
	var left := int(GardenerField.at(run, n.id)["left"])
	t.eq(left, 0, "田早就熟了")


static func _encounter(t: TestCase) -> void:
	t.begin("园丁 · 收获遇敌没有收成，田还熟着")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	_take(run, {"transplant": 1})
	var n := _stand(run)
	GardenerField._sow(run, n.id, &"mountain_yam")
	run.wait_in_place(3)
	n.content["search_curve"] = [1.0]
	t.check(flow.garden_do(&"harvest"), "去收")
	t.check(not run.events.pending_battle.is_empty(), "遇敌，等着开打")
	var f := GardenerField.at(run, n.id)
	t.check(GardenerField.ripe(f) and not bool(f["harvested"]), "没有收成，也不标记收过")
	t.check(run.pending_loot == null, "没有战利品")
	run.events.pending_battle = {}
	n.content["search_curve"] = [0.0]
	var clock := run.travel.clock.total
	t.check(GardenerField.harvest(run) and run.pending_loot != null, "再来一次收成了")
	t.eq(run.travel.clock.total - clock, 1, "重新付一步")
	t.eq(run.pending_loot.item_count(), 2, "两件")
	t.check(GardenerField.at(run, n.id).is_empty(), "没有复种就空出来")


static func _defs(run: RunState, ids: Array) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in ids:
		out.append(run.items.get_def(StringName(id)))
	return out


static func _cooking(t: TestCase) -> void:
	t.begin("园丁 · 野炊：正式菜谱一锅、随手搭一锅")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	_take(run, {"campfire": 1, "saveseed": 1})
	_stand(run)
	var a := _put(run, &"long_scallion")
	var b := _put(run, &"long_scallion")
	var clock := run.travel.clock.total
	t.check(flow.garden_do(&"cook", [a.uid, b.uid] as Array[int]), "长葱＋长葱开锅")
	t.eq(run.travel.clock.total - clock, 2, "两件花两步")
	var soup := run.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"vegetable_soup")
	t.eq([soup.size(), _ground_seeds(run).size()], [1, 2], "一份野菜汤、两份长葱种子")
	t.check(not soup[0].def.is_commission(), "正式成品能带出")
	run.storage.clear()
	var ids := [&"big_pumpkin", &"long_scallion", &"black_bean"]
	var uids: Array[int] = []
	for id in ids:
		uids.append(_put(run, id).uid)
	t.check(flow.garden_do(&"cook", uids), "三件开锅")
	var dish := run.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == GardenerCook.DISH)
	t.eq([dish.size(), _ground_seeds(run).size()], [1, 3], "一份料理、三份种子")
	t.eq(Names.of_item(dish[0], "zh"), "田园炖锅", "特别搭配的菜名")
	t.eq([dish[0].def.cell_count(), int(dish[0].state["dish"]["steps"])], [1, 10], "一格，10 步")
	t.check(dish[0].def.is_run_only(), "只在本趟")
	t.eq(GardenerCook.category(run, dish[0].def), "", "成品不能回锅")
	# 归类和搭配
	t.eq(GardenerCook.category(run, run.items.get_def(&"dried_herbs")), "", "没有药食同源，药材不能下锅")
	t.eq(GardenerCook.category(run, run.items.get_def(&"ration")), "ration", "口粮归干粮")
	t.eq(GardenerCook.category(run, run.items.get_def(&"vegetable_soup")), "", "正式成品不能回锅")
	t.eq(GardenerCook.category(run, run.items.get_def(&"bear_liver")), "", "器官不能下锅")
	for row in [[["game_meat", "mountain_pear", "mint_bundle"], "roast"], [["black_bean", "long_scallion"], "rice"], [["mint_bundle", "wild_berry"], "drink"],
			[["mountain_yam", "big_pumpkin"], "broth"], [["black_bean", "long_scallion", "wild_berry"], "rice"], [["sour_wheat"], ""]]:
		t.eq(String(GardenerCook.plan(run, _defs(run, row[0]))["special"]), row[1], "搭配 %s" % [row[0]])
	t.eq(GardenerCook.plan(run, _defs(run, ["long_scallion", "game_meat"]))["item"], &"meat_stew", "生肉＋长葱 = 炖肉")
	t.eq(GardenerCook.plan(run, _defs(run, ["long_scallion", "long_scallion", "long_scallion"]))["item"], &"", "多一件就不算正式菜谱")
	t.check(GardenerCook.hints(run, _defs(run, ["big_pumpkin"])).size() >= 2, "放第一件就有搭配建议")
	var stay := _put(run, &"sour_wheat")
	t.check(not GardenerCook.cook(run, [stay.uid, stay.uid] as Array[int]), "同一件不能下两次")


static func _dish(run: RunState, ids: Array) -> ItemInstance:
	var inst := GardenerCook._serve(run, GardenerCook.plan(run, _defs(run, ids)))
	run.board.try_add(inst)
	return inst


static func _effects(t: TestCase) -> void:
	t.begin("园丁 · 料理进战斗")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	_take(run, {"campfire": 1})
	_stand(run)
	_clear(run)
	_put(run, &"knife")
	var mod := GardenModule.of(run)
	var base := run.compile_player()
	mod.eat_dish(_dish(run, ["sour_wheat", "sour_wheat"]))
	mod.eat_dish(_dish(run, ["long_scallion"]))
	mod.eat_dish(_dish(run, ["wild_berry", "wild_berry", "wild_berry"]))
	var fed := run.compile_player()
	var ratio := func(k: StringName) -> int: return roundi(100.0 * fed.baseline.total_of(k) / maxf(1.0, base.baseline.total_of(k)))
	t.eq(ratio.call(BattleStats.MAX_STAMINA), 123, "两份主食：最大耐力 +22.5%（四舍五入）")
	t.eq(ratio.call(BattleStats.REGEN_STAMINA), 120, "一份蔬菜：耐力回复 +20%")
	t.check(is_equal_approx(fed.meal_regen_hp_pct, 2.0), "三份水果：每秒 2%")
	mod.eat_dish(_dish(run, ["mountain_yam", "big_pumpkin"]))
	t.check(is_equal_approx(mod.bonus("staple"), 30.0), "山野浓汤 30%，同类取最高")
	run.wait_in_place(3)
	t.eq(mod.dishes.size(), 3, "一件的 3 步到了，另外三份还在")
	mod.eat_dish(_dish(run, ["black_bean", "long_scallion"]))
	t.eq(run.compile_player().first_cost_pct, 50, "葱香豆饭：首次出手减耗")
	mod.eat_dish(_dish(run, ["game_meat", "mountain_pear", "mint_bundle"]))
	var hot := run.compile_player()
	t.eq(hot.set_rules.size(), run.compile_player().set_rules.size(), "预估不累加")
	t.check(hot.set_rules.any(func(r: AbilityRule) -> bool: return r.effects.any(func(e: CombatEffect) -> bool: return e is HealMissing)), "果香烤肉的治疗")
	t.check(hot.item_of(run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"knife")[0].uid).stats.total_of(BattleStats.DAMAGE) > base.items[0].stats.total_of(BattleStats.DAMAGE), "肉加伤害")
	var d := mod.to_dict()
	var again := GardenModule.new()
	again.restore(JSON.parse_string(JSON.stringify(d)))
	t.check(is_equal_approx(again.bonus("staple"), mod.bonus("staple")) and again.dishes.size() == mod.dishes.size(), "存读一样")


static func _medicine(t: TestCase) -> void:
	t.begin("园丁 · 药食同源")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	_stand(run)
	var herb := _put(run, &"dried_herbs")
	t.check(not GardenModule.can_take(run, herb), "没拿牌不能服用")
	_take(run, {"herbalist": 1, "campfire": 1, "saveseed": 1})
	t.eq(GardenerCook.category(run, herb.def), "veg", "药材当蔬菜")
	BuffModule.of(run).grant(&"weakened")
	var mod := GardenModule.of(run)
	t.eq(mod.take(herb)["cured"], &"weakened", "清掉虚弱")
	t.check(not mod.remedy and BuffModule.entries_of(run).is_empty(), "不再另存治疗")
	t.eq(_ground_seeds(run).size(), 1, "服用药材也留种")
	mod.take(_put(run, &"dried_herbs"))
	mod.take(_put(run, &"dried_herbs"))
	t.check(mod.remedy, "没得清：存一次治疗，不叠")
	var rules := run.compile_player().set_rules.filter(func(r: AbilityRule) -> bool: return r.effects.any(func(e: CombatEffect) -> bool: return e is HealMissing))
	t.eq(rules.size(), 1, "只有一次")
	run.events.battle_finished.emit(run.current_node(), BattleResult.new(), true)
	t.check(not mod.remedy, "下一战用掉")
	mod.eat_dish(_dish(run, ["dried_herbs"]))
	t.check(mod.remedy, "含药的料理再触发一次")


static func _woods(t: TestCase) -> void:
	t.begin("园丁 · 林海的份数")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	_take(run, {"transplant": 1, "woods": 1})
	var ids: Array = run.map.node_ids().filter(func(i: int) -> bool: return run.map.get_node(i).type == &"search")
	for i in run.map.node_ids():
		run.map.get_node(i).content.erase("search_kind")
	for i in 3:
		run.map.get_node(ids[i]).content["search_kind"] = "grove"
		run.travel.arrivals.erase(ids[i])
		run.map.get_node(ids[i]).content.erase("searches")
	run.travel.arrivals[ids[2]] = true
	var a := _stand(run)
	GardenerField._sow(run, a.id, &"turnip")
	GardenerField.at(run, a.id)["left"] = 0
	var b := _stand(run, [a.id])
	GardenerField._sow(run, b.id, &"turnip")
	t.eq(int(GardenerField.shares(run)["total"]), 8, "两片未探、一片已探、一块初熟、一块幼田 = 8")
	var base := run.compile_player().baseline.total_of(BattleStats.REGEN_STAMINA)
	LevelModule.of(run).taken.erase("card_gardener_woods")
	t.eq(roundi(100.0 * base / run.compile_player().baseline.total_of(BattleStats.REGEN_STAMINA)), 116, "耐力回复 +16%")
	run.travel.current_id = a.id
	GardenerField.harvest(run)
	t.eq(int(GardenerField.shares(run)["total"]), 6, "收掉不续种 = 6")
	GardenerField._sow(run, a.id, &"turnip")
	t.eq(int(GardenerField.shares(run)["total"]), 7, "原地续种 = 7")
	GardenerField.at(run, a.id)["left"] = 0
	t.eq(int(GardenerField.shares(run)["total"]), 7, "收过的地再熟还是一份")
	run.map.get_node(ids[2]).content["searches"] = 99
	t.eq(int(GardenerField.shares(run)["total"]), 6, "搜空的林地不算")


static func _resow(t: TestCase) -> void:
	t.begin("园丁 · 随行苗圃")
	var flow := _begin()
	var run := flow.run
	_no_hunters(run)
	_take(run, {"transplant": 1, "saveseed": 1, "resow": 1})
	var mod := GardenModule.of(run)
	mod.choose_resow(1)
	mod.choose_resow(0)
	t.eq(mod.resow, GardenerField.CARRY_ON, "方向选过就不变")
	var a := _stand(run)
	GardenerField._sow(run, a.id, &"cabbage")
	GardenerField.at(run, a.id)["left"] = 0
	GardenerField.harvest(run)
	run.pending_loot = null
	t.eq(GardenerField.pending(run).size(), 1, "记一份待栽")
	t.eq(GardenerField.carry_in(run), &"", "原地不种")
	_stand(run, [a.id])
	t.eq(GardenerField.carry_in(run), &"cabbage", "到别的空白点自动种")
	t.eq([GardenerField.pending(run).size(), GardenerField.planted(run).size()], [0, 1], "待栽用掉，多一块田")
	# 改信：田不长，牌不算
	var f := GardenerField.at(run, run.travel.current_id)
	f["left"] = 3
	Support.follow(run, &"nature")
	run.wait_in_place(2)
	t.eq(int(f["left"]), 3, "改信以后不长")


static func _cards(t: TestCase) -> void:
	t.begin("园丁 · 七张牌的出现")
	var run := _begin().run
	var lv := LevelModule.of(run)
	var on := func(k: String) -> bool: return lv.eligible(StringName("card_gardener_" + k))
	t.eq(["transplant", "saveseed", "campfire", "herbalist"].map(on), [true, true, true, true], "四张基础质变都能出")
	t.eq(["woods", "bounty", "resow"].map(on), [false, false, false], "前置不够")
	_take(run, {"transplant": 1})
	t.eq(["woods", "bounty", "resow"].map(on), [true, false, false], "移栽开林海")
	_take(run, {"saveseed": 1})
	t.eq(["bounty", "resow"].map(on), [true, true], "两张都有才出次生")
	_take(run, {"bounty": 4})
	t.check(not on.call("bounty"), "满级不出")
	t.check(lv.card_text(&"card_gardener_woods").contains("%"), "林海写着现在加多少")
	var other := _begin("tamer").run
	t.check(not LevelModule.of(other).eligible(&"card_gardener_transplant"), "别的角色不出")


## 没拿牌：存档里没有园丁的东西，走路也不变
static func _quiet(t: TestCase) -> void:
	t.begin("园丁 · 没拿牌什么都不变")
	for who in ["gardener", "marcus"]:
		var run := _begin(who).run
		var before := run.board.items().size()
		run.wait_in_place(2)
		t.eq(GardenModule.of(run).to_dict(), {}, who + " 不存东西")
		t.check(not run.map.layout_meta.has(GardenerField.FIELDS) and run.board.items().size() == before, who + " 地图和包不变")

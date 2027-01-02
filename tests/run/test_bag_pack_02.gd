## BAG-PACK-02（docs/collaboration/推进/发布/2026-12-23-内容第十一批.md#bag-pack-02）：炼金背囊、无底袋、探险日志袋、救援背囊。
## 每只包走一遍完整流程：摆好 → 条件够 → 玩家选了才办 → 用过；摆错、条件不够、放不下时什么都不动；存读前后一致
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Field := preload("res://tests/run/test_bag_field_01.gd")
const PREFIX := "bag_pack_02"


static func _start(t: TestCase, tag: String, bag_id: StringName) -> Array:
	var got := Field._start(t, "_pack02" + tag, bag_id)
	if got.is_empty():
		return []
	CraftingModule.of(got[1]).recipes = RecipeDef.load_all()
	return [got[0], got[1], got[2], PackBagModule.of(got[1])]


static func _labels(m: PackBagModule, bag: ItemInstance) -> Array:
	return m.choices(bag).map(func(c: Dictionary) -> String: return c["label"])


static func run_data(t: TestCase) -> void:
	t.begin("BAG-PACK-02 数据：四种三档、尺寸、档位、包池都有，说明留空")
	var db: ItemDatabase = NodeScreens._content().items
	var size := {"alchemy_pack": Vector2i(2, 2), "bottomless_sack": Vector2i(2, 2), "journal_bag": Vector2i(2, 2), "rescue_pack": Vector2i(2, 3)}
	var pool := load("res://data/bag_pools/standard.tres")
	var in_pool: Array = pool.entries.map(func(e): return String(e.bag))
	for kind in PackBags.KINDS:
		for r in [2, 3, 4]:
			var id := "%s_%d" % [kind, r]
			var def := db.get_def(StringName(id))
			t.not_null(def, id)
			if def == null:
				continue
			t.check(def.is_bag and def.rarity == r and def.shape.size_rotated(0) == size[kind], "%s：是包、档位、尺寸" % id)
			t.check(not PackBags.tier_of(def).is_empty() and PackBags.rule_line(def) != "", "%s 有规则" % id)
			t.eq(def.description, "", "%s 说明留空" % id)
			t.check(in_pool.has(id), "%s 在包池里" % id)
			t.eq(FieldBags.kind_of(def), "", "%s 不和路上办事的四只混" % id)


static func run_alchemy(t: TestCase) -> void:
	for r in [2, 3, 4]:
		t.begin("炼金背囊 %d 档：挨着走够 → 看到成品 → 点了才扣料" % r)
		var got := _start(t, "_alch%d" % r, StringName("alchemy_pack_%d" % r))
		if got.is_empty():
			continue
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: PackBagModule = got[3]
		var need := 3 if r == 2 else 2
		var a := Field._put(run, &"bandage_roll", Vector2i(0, 0)) if run.items.get_def(&"bandage_roll").cell_count() == 1 else null
		if a == null:
			a = Field._put(run, &"salve", Vector2i(0, 0))
		t.not_null(a, "放上第一件")
		t.eq(m.why(bag), "pack.alchemy_none", "只有一件：合不成")
		run.board.remove(a.uid)
		a = Field._put(run, &"ration", Vector2i(0, 0))
		var b := Field._put(run, &"raw_salt", Vector2i(1, 1))
		t.eq(m.why(bag), "pack.alchemy_none", "斜着不算挨着")
		run.board.remove(b.uid)
		run.board.place(b, Vector2i(1, 0))
		t.eq(m.why(bag), "field.walk", "挨着了，先走")
		t.check(m.choices(bag).is_empty() and not m.tip_line(bag).contains("腌肉干"), "没走够不说能合成什么")
		t.eq(Field._walk(run, need - 1), need - 1, "走")
		t.eq(m.tip_line(bag), UiText.t("field.walk") % 1, "还差一步")
		t.eq(m.ready_uids(), [] as Array[int], "没到不亮")
		t.eq(Field._walk(run, 1), 1, "再走一步")
		t.eq(m.ready_uids(), [bag.uid], "亮记号")
		t.eq(_labels(m, bag), [UiText.t("pack.alchemy_act") % ["口粮", "粗盐块", "腌肉干"]], "写出成品")
		t.check(run.board.has_item(a.uid) and run.board.has_item(b.uid), "看了不扣料")
		var back := Field._reload(run)
		CraftingModule.of(back).recipes = RecipeDef.load_all()     # 正式局由 GameFlow 接上
		t.eq(PackBagModule.of(back).ready_uids(), [bag.uid], "读档还亮着")
		t.check(m.choices(bag)[0]["run"].call(), "合")
		t.check(not run.board.has_item(a.uid) and not run.board.has_item(b.uid), "扣了两份料")
		t.check(run.board.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"salted_meat"), "得到腌肉干")
		t.eq(m.uses_left(bag), 1 if r == 4 else 0, "用掉一次")
		t.eq(m.why(bag), "pack.alchemy_none" if r == 4 else "field.used", "合完")


static func run_alchemy_edges(t: TestCase) -> void:
	t.begin("炼金背囊边界：没有配方不吞料、换一件从头数、锁住的不合、放不下不扣")
	var got := _start(t, "_alch_e", &"alchemy_pack_3")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	var m: PackBagModule = got[3]
	var a := Field._put(run, &"ration", Vector2i(0, 0))
	var x := Field._put(run, &"flint", Vector2i(1, 0))
	Field._walk(run, 2)
	t.check(m.why(bag) == "pack.alchemy_none" and run.board.has_item(a.uid) and run.board.has_item(x.uid), "没有配方：走多久都不动料")
	run.board.remove(x.uid)
	var b := Field._put(run, &"raw_salt", Vector2i(1, 0))
	Field._walk(run, 1)
	t.eq(int(m.brews(bag)[0]["left"]), 1, "这一对走了一步")
	run.board.remove(b.uid)
	var b2 := Field._put(run, &"raw_salt", Vector2i(1, 0))
	t.eq(int(m.brews(bag)[0]["left"]), 2, "换了一份：从头数")
	Field._walk(run, 2)
	t.eq(m.why(bag), "", "走够了")
	b2.set_locked(true)
	t.eq(m.why(bag), "pack.alchemy_none", "锁住的不合")
	b2.set_locked(false)
	m.paused = true
	t.check(m.choices(bag).is_empty() and m.ready_uids().is_empty(), "暂停：不办")
	m.paused = false
	t.check(not m.brew(bag, a.uid, 999999), "没有这一对")
	t.eq(m.uses_left(bag), 1, "没扣次数")


static func run_sack(t: TestCase) -> void:
	for tier in [2, 3, 4]:
		var r := mini(4, {2: 3, 3: 5, 4: 7}[tier] as int)     # 手上只有四块，档位高的一次折完
		t.begin("无底袋 %d 档：四块矿石折 %d 件，重量、价值不变，展开原样还回" % [tier, r])
		var got := _start(t, "_sack%d" % tier, StringName("bottomless_sack_%d" % tier))
		if got.is_empty():
			continue
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: PackBagModule = got[3]
		Field._bag(run, &"cargo_rack", Vector2i(2, 0))
		var logs: Array[ItemInstance] = []
		for i in 4:
			var it := ItemInstance.create(run.items.get_def(&"iron_ore"))
			if run.board.try_add(it, true):
				run.record_source(it, "search")
				logs.append(it)
		t.eq(logs.size(), 4, "四块铁矿石")
		var uids: Array = logs.map(func(i: ItemInstance) -> int: return i.uid)
		var weigh := func(b: GridInventory) -> int:
			return ItemWeight.total(b)
		var before: int = weigh.call(run.board)
		var worth: int = run.board.items().reduce(func(n: int, i: ItemInstance) -> int: return n + ItemValue.of_instance(i), 0)
		t.eq(m.ready_uids(), [bag.uid], "能折：亮记号")
		t.eq(_labels(m, bag), [UiText.t("pack.sack_fold") % [r, "铁矿石"]], "写明折几件")
		t.check(m.choices(bag)[0]["run"].call(), "折")
		var held := m.parcel(bag)
		t.not_null(held, "折好的在袋里")
		if held == null:
			continue
		t.eq(held.cells().size(), 1, "占一格")
		t.eq(held.stack_count(), r, "几件")
		t.eq(weigh.call(run.board), before, "重量不变")
		t.eq(run.board.items().reduce(func(n: int, i: ItemInstance) -> int: return n + ItemValue.of_instance(i), 0), worth, "价值不变")
		t.check(held.is_locked_by_player() and held.is_benched() and run.board.keeps(held.uid), "不能卖、不上场、离不开棋盘")
		t.check(not CraftingModule.of(run).partner_ok(held, logs[0]) and not FoldedGoods.can_fold(held), "不能合成、不能再折进别的")
		t.check(not InventoryService.transfer_auto(run.board, held.uid, run.storage), "拿不到地上")
		var back := Field._reload(run)
		var held2 := PackBagModule.of(back).parcel(back.board.get_item(bag.uid))
		t.check(held2 != null and held2.cells().size() == 1 and held2.stack_count() == r and held2.origin == held.origin, "读档还折着")
		t.eq(weigh.call(back.board), before, "读档重量不变")
		t.eq(JSON.stringify(back.to_dict()), JSON.stringify(Field._reload(back).to_dict()), "再存一次不变")
		t.check(PackBagModule.of(back).unfold(held2), "读档后展开")
		var ids: Array = back.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore").map(func(i: ItemInstance) -> int: return i.uid)
		ids.sort()
		uids.sort()
		t.eq(ids, uids, "还是那四件，编号没换")
		for i: ItemInstance in back.board.items():
			if i.def.id == &"iron_ore":
				t.check(i.def == run.items.get_def(&"iron_ore") and i.cells().size() == 2 and i.stack_count() == 1 and not i.is_locked_by_player(), "恢复原样")
		t.eq(weigh.call(back.board), before, "展开后重量不变")
		t.check(back.item_sources.has(str(uids[1])), "来源还在")


static func run_sack_edges(t: TestCase) -> void:
	t.begin("无底袋边界：往里加、展不开不动、离开袋子散开、撤离入库是原件、神迹不碰")
	var got := _start(t, "_sack_e", &"bottomless_sack_4")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	var m: PackBagModule = got[3]
	var a := Field._put(run, &"flint", Vector2i(0, 0))
	t.eq(m.why(bag), "pack.sack_none", "只有一件")
	var b := Field._put(run, &"flint", Vector2i(1, 0))
	b.set_locked(true)
	t.eq(m.why(bag), "pack.sack_none", "锁住的不折")
	b.set_locked(false)
	Field._put(run, &"raw_salt", Vector2i(0, 1))
	Field._put(run, &"pine_resin", Vector2i(1, 1))
	t.check(m.fold(bag, m.fold_groups(bag)[0]["uids"]), "满袋也能折：落在自己让出来的格")
	var held := m.parcel(bag)
	t.eq(held.uid, a.uid, "折成一件")
	t.eq(m.why(bag), "pack.sack_full", "只收一组")
	var c := Field._put(run, &"flint", Vector2i(1, 0))
	t.eq(_labels(m, bag)[0], UiText.t("pack.sack_more") % [1, "燧石"], "同样的能再折进来")
	t.check(m.choices(bag)[0]["run"].call() and held.stack_count() == 3 and not run.board.has_item(c.uid), "三件")
	Field._put(run, &"dried_herbs", Vector2i(1, 0))
	t.eq(m.unfold_why(held), "pack.sack_no_room", "没地方")
	t.check(not m.unfold(held) and held.stack_count() == 3 and run.board.has_item(held.uid), "展不开：什么都不动")
	for _i in 6:
		preload("res://core/run/faith/miracle.gd").apply(run)
	t.check(run.board.get_item(held.uid) == held and held.stack_count() == 3, "神迹不碰折着的")
	var other := Field._bag(run, &"cargo_rack", Vector2i(2, 0))
	t.not_null(other, "再来一只包")
	t.check(m.unfold_why(held) == "", "有地方了")
	run.board.place(run.board.remove(held.uid), Vector2i(2, 0))
	m.settle()
	t.eq(run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"flint" and i.stack_count() == 1 and not FoldedGoods.held(i)).size(), 3, "离开袋子：散成三件")

	var flints: Array = m.fold_groups(bag)
	t.check(not flints.is_empty() and m.fold(bag, flints[0]["uids"]), "再折一次")
	held = m.parcel(bag)
	var units := preload("res://core/run/scavenger_bundle.gd").unpack(held)
	t.check(units.size() == 3 and units.all(func(i: ItemInstance) -> bool: return i.def == run.items.get_def(&"flint") and i.state.is_empty()), "撤离入库拆回三件原件")


static func run_journal(t: TestCase) -> void:
	for r in [2, 3, 4]:
		t.begin("探险日志袋 %d 档：做过几类事，看到第几层" % r)
		var got := _start(t, "_jour%d" % r, StringName("journal_bag_%d" % r))
		if got.is_empty():
			continue
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: PackBagModule = got[3]
		var node := run.map.get_node(run.travel.current_id)
		t.eq(m.tip_line(bag), UiText.t("pack.journal_empty"), "还没记")
		run.events.search_closed.emit(node, GridInventory.new(), &"battle_lost")
		t.eq(m.deeds.size(), 0, "没搜完不算")
		run.events.search_closed.emit(node, GridInventory.new(), &"left")
		run.events.search_closed.emit(node, GridInventory.new(), &"left")
		t.eq(m.journal_level(bag), 0, "同一类只算一次")
		t.eq(m.tip_line(bag).split("\n").size(), 1, "一类：不写出口")
		run.events.rested.emit(node, 1)
		t.eq(m.journal_level(bag), 1, "两类")
		var near: Dictionary = m.exits()[0]
		var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
		t.eq(int(near["steps"]), int(dist[int(near["id"])]), "步数对")
		t.check(m.tip_line(bag).contains("%d 步" % int(near["steps"])) and not m.tip_line(bag).contains("倒计时"), "只写最近的")
		var fight := MapNode.new()
		fight.type = &"core"
		run.events.battle_finished.emit(fight, BattleResult.new(), true)
		t.eq(m.deeds.size(), 2, "核心战不算")
		fight.type = &"battle"
		run.events.battle_finished.emit(fight, BattleResult.new(), false)
		t.eq(m.deeds.size(), 2, "输了不算")
		run.events.battle_finished.emit(fight, BattleResult.new(), true)
		t.eq(m.journal_level(bag), mini(2, r - 1), "三类")
		t.eq(m.tip_line(bag).contains("倒计时"), r >= 3, "紫、金写出倒计时")
		m._on_dealt([], [], 0, 0)
		t.eq(m.deeds.size(), 3, "只卖不算购物")
		m._on_dealt([1], [], 5, 0)
		t.eq(m.journal_level(bag), r - 1, "四类")
		t.eq(m.tip_line(bag).contains("免费"), r == 4, "金写出口费用")
		if r >= 3:
			t.eq(m.tip_line(bag).split("\n").size(), 1 + m.exits().size(), "每个出口一行")
		t.eq(PackBagModule.of(Field._reload(run)).tip_line(bag), m.tip_line(bag), "读档一样")
		t.check(m.choices(bag).is_empty() and m.ready_uids().is_empty(), "只给看，没有要点的")


static func run_journal_edges(t: TestCase) -> void:
	t.begin("探险日志袋边界：没带着不记、看不见和关了的出口不写、倒计时按实际走的算")
	var got := _start(t, "_jour_e", &"journal_bag_4")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	var m: PackBagModule = got[3]
	var node := run.map.get_node(run.travel.current_id)
	run.board.remove(bag.uid)
	run.events.rested.emit(node, 1)
	t.eq(m.deeds.size(), 0, "没带着不记")
	run.board.place(bag, Vector2i(0, 0))
	var n := m.exits().size()
	t.check(n > 0, "有出口")
	var gone: int = m.exits()[0]["id"]
	run.map.get_node(gone).content["resolved_type"] = "battle"
	t.eq(m.exits().size(), n - 1, "不是出口了就不写")
	run.map.get_node(gone).content.erase("resolved_type")
	var next: int = run.map.neighbors(run.travel.current_id)[0]
	var bill := run.travel.cost_of(MapNavigator.resolve_step(run.map, run.travel.current_id, next))
	t.check(int(m._costs()[next]) <= bill and int(m._costs()[next]) >= 0, "邻点的倒计时不超过直接走过去")


static func run_rescue(t: TestCase) -> void:
	for r in [2, 3, 4]:
		t.begin("救援背囊 %d 档：休息点分一份、当场吃一份" % r)
		var got := _start(t, "_resc%d" % r, StringName("rescue_pack_%d" % r))
		if got.is_empty():
			continue
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: PackBagModule = got[3]
		var a := Field._put(run, &"dried_fruit", Vector2i(0, 0))
		var b := Field._put(run, &"dried_fruit", Vector2i(1, 2))
		t.eq(m.why(bag), "pack.rescue_layout", "两份一样的不行")
		run.board.remove(b.uid)
		b = Field._put(run, &"ration", Vector2i(1, 2))
		var x := Field._put(run, &"flint", Vector2i(0, 1))
		t.eq(m.why(bag), "pack.rescue_where", "中排空一格就行；不在休息点")
		var y := Field._put(run, &"flint", Vector2i(1, 1))
		t.eq(m.why(bag), "pack.rescue_layout", "中排满了")
		run.board.remove(x.uid)
		run.board.remove(y.uid)
		var here := run.map.get_node(run.travel.current_id)
		here.type = &"rest"
		here.content["resolved_type"] = "rest"
		t.eq(m.ready_uids(), [bag.uid], "亮记号")
		t.eq(m.choices(bag).size(), 2 if r == 2 else 4, "选哪份、换哪样")
		t.check(not m.donate(bag, a.uid, &"field_rations"), "换不到别的")
		if r == 2:
			t.check(not m.donate(bag, a.uid, &"vegetable_soup"), "蓝档没有野菜汤")
		var count := run.board.item_count()
		var food := FoodModule.of(run)
		var meals := food.entries.size()
		t.check(m.choices(bag)[-1]["run"].call(), "分出去")
		t.check(run.board.has_item(a.uid) and not run.board.has_item(b.uid), "分的是选中的那份")
		t.eq(run.board.item_count(), count - 1, "换来的没进背包")
		t.eq(run.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id in [&"ration", &"vegetable_soup"]).size(), 0, "也没落在地上")
		t.eq(food.entries.size(), meals + 1, "当场吃了")
		t.eq(String(food.entries[-1]["id"]), "ration" if r == 2 else "vegetable_soup", "吃的是选的那样")
		Field._put(run, &"ration", Vector2i(1, 2))
		t.eq(m.why(bag), "pack.rescue_elsewhere" if r == 4 else "field.used", "同一处不再来")
		var back := PackBagModule.of(Field._reload(run))
		t.check(back.rescue_nodes == m.rescue_nodes and back.uses == m.uses, "读档记得")
		if r == 4:
			t.eq(Field._walk(run, 1), 1, "换个地方")
			var there := run.map.get_node(run.travel.current_id)
			there.type = &"rest"
			there.content["resolved_type"] = "rest"
			t.check(m.why(bag) == "" and m.choices(bag)[0]["run"].call(), "第二处")
			t.eq(m.uses_left(bag), 0, "两次用完")


static func run_turned(t: TestCase) -> void:
	t.begin("转了向：救援背囊的上下排、炼金背囊的邻接跟着转")
	var got := _start(t, "_turn", &"rescue_pack_3")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	run.board.remove(bag.uid)
	t.check(run.board.place(bag, Vector2i(0, 0), 1), "横过来放")
	Field._put(run, &"ration", Vector2i(0, 0))
	Field._put(run, &"dried_fruit", Vector2i(2, 1))
	t.eq(PackBags.meals(run.board, bag).size(), 2, "两头各一份")
	var sack := Field._bag(run, &"bottomless_sack_2", Vector2i(3, 0), 1)
	Field._put(run, &"flint", Vector2i(3, 0))
	Field._put(run, &"flint", Vector2i(4, 1))
	var m: PackBagModule = got[3]
	t.check(m.fold(sack, m.fold_groups(sack)[0]["uids"]) and m.parcel(sack) != null, "转了向的无底袋照样折")


static func frame_panel(t: TestCase, root: Window) -> void:
	t.begin("BAG-PACK-02 界面：记号、选择按钮、折着的只剩展开、日志袋没有按钮")
	var got := _start(t, "_ui", &"bottomless_sack_3")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	var m: PackBagModule = got[3]
	var journal := Field._bag(run, &"journal_bag_2", Vector2i(2, 0))
	var panel = preload("res://ui/game/inventory_panel.gd").new()
	root.add_child(panel)
	panel.setup(run, ThemeDB.fallback_font)
	var acts: Array = panel.field_actions(bag)
	t.check(acts.size() == 1 and not acts[0].enabled and acts[0].reason == UiText.t("pack.sack_none"), "没得折：一颗灰的")
	t.check(panel.field_actions(journal).is_empty(), "日志袋没有按钮")
	Field._put(run, &"flint", Vector2i(0, 0))
	Field._put(run, &"flint", Vector2i(1, 0))
	t.eq(panel.board_view._bag_mark_uids(), [bag.uid], "亮记号")
	panel.field_actions(bag)[0].run.call()
	var held := m.parcel(bag)
	t.check(held != null, "点了才折")
	t.check(panel.board_view._bag_mark_uids().is_empty(), "记号灭了")
	var all: Array = ItemActions.pinned_guard(held, panel.board_actions(held.uid))
	t.eq(all.filter(func(a) -> bool: return a.enabled).map(func(a) -> StringName: return a.id), [&"unfold"], "折着的只能展开")
	t.check(ItemTooltip.describe(held, run.board).contains("不参战") == false, "不写不参战")
	all.filter(func(a) -> bool: return a.id == &"unfold")[0].run.call()
	t.check(m.parcel(bag) == null and run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"flint").size() == 2, "展开")
	t.check(ItemTooltip.describe(bag, run.board).contains("折叠至 1 格"), "说明里有规则")
	panel.queue_free()
	Support.cleanup(PREFIX + "_ui")


static func run_lone(t: TestCase) -> void:
	t.begin("CHK-1225-108、109 · 无底袋折着两件，用掉一件：剩下的自己展开；摆不下先折着，赐福、撤离、旧存档都还得了原")
	const Bundle := preload("res://core/run/scavenger_bundle.gd")
	var got := _start(t, "_lone", &"bottomless_sack_4")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var m: PackBagModule = got[3]
	var plain := run.items.get_def(&"antler")
	var sack := run.board
	run.board = GridInventory.new(Vector2i(8, 8), 900000)     # 不接信号，由下面自己叫 settle
	var one := func() -> ItemInstance:
		var it := ItemInstance.create(plain)
		FoldedGoods.fold(it, [ItemInstance.create(plain).uid])
		return it
	var held: ItemInstance = one.call()
	run.board.place(held, Vector2i.ZERO)
	var blessed := Blessings.bless_in(run.board, run.storage, held, run.items, &"nature")
	t.check(blessed != null and blessed.def.is_blessed() and not FoldedGoods.held(blessed), "赐福的是原样的一件")
	m.settle()
	var left := run.board.get_item(held.uid)
	t.check(left != null and not FoldedGoods.held(left) and not left.is_locked_by_player() and left.def == plain, "剩下那件展开了、没锁")
	t.eq(run.board.item_count(), 2, "没多没少")
	# 摆不下：先折着
	run.board = sack
	held = one.call()
	t.check(run.board.place(held, Vector2i.ZERO), "放进袋里")
	for at in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		Field._put(run, &"flint", at)
	t.check(Bundle.take_one(run.board, held.uid) != null, "用掉一件")
	m.settle()
	t.check(FoldedGoods.held(run.board.get_item(held.uid)), "没地方：还折着")
	t.check(Blessings.bless_in(run.board, run.storage, held, run.items, &"nature") == held and held.def.is_blessed(), "再赐福")
	t.eq([held.def.cell_count(), run.board.cell_uid(Vector2i.ZERO)], [1, held.uid], "还是占一格")
	var home := Bundle.unpack(held)
	t.eq([home.size(), home[0].uid, FoldedGoods.held(home[0]), home[0].def == run.items.get_def(&"antler_nature")], [1, held.uid, false, true], "撤离还原成一件原样的赐福版")
	# 以前带回营地还锁着的
	var meta := MetaState.new()
	held = one.call()
	Bundle.set_members(held, [])
	t.check(meta.warehouse.try_add(held), "旧存档：仓库里折着一件")
	var pair: ItemInstance = one.call()
	meta.warehouse.try_add(pair)
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), run.items)
	var goods: Array = back.warehouse.items()
	t.eq(goods.size(), 3, "一件还是一件，两件拆成两件")
	t.check(goods.all(func(i: ItemInstance) -> bool: return not FoldedGoods.held(i) and not i.is_locked_by_player() and i.def == plain and i.stack_count() == 1), "都展开了，没锁")
	var ids := {}
	for i: ItemInstance in goods:
		ids[i.uid] = true
	t.eq(ids.size(), 3, "编号不重")
	Support.cleanup(PREFIX + "_lone")


## 真的走路赐福：棋盘自己报改动，等一帧就展开
static func wait_lone(t: TestCase, root: Node) -> void:
	t.begin("CHK-1225-108 · 走路赐福掉一件，另一件自己展开")
	var got := _start(t, "_lone2", &"bottomless_sack_4")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var m: PackBagModule = got[3]
	Field._bag(run, &"cargo_rack", Vector2i(2, 0))
	for i in 2:
		t.check(run.board.try_add(ItemInstance.create(run.items.get_def(&"antler")), true), "放得下")
	var bag: ItemInstance = got[2]
	t.check(m.fold(bag, m.fold_groups(bag)[0]["uids"]), "折好")
	var held := m.parcel(bag)
	t.not_null(Blessings.bless_in(run.board, run.storage, held, run.items, &"nature"), "赐福一件")
	t.hold()
	for i in 2:
		await root.get_tree().process_frame
	t.check(not run.board.items().any(FoldedGoods.held) and run.board.has_item(held.uid), "没有折着的了")
	Support.cleanup(PREFIX + "_lone2")
	t.release()


## 180：背包满着时拿起别的东西，折着的那件等放下以后再展开
static func wait_lone_hand(t: TestCase, root: Node) -> void:
	t.begin("CHK-1225-180 · 拿起再取消：回原位；放到地上：折着的才展开")
	const Bundle := preload("res://core/run/scavenger_bundle.gd")
	var got := _start(t, "_lone3", &"bottomless_sack_4")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	var m: PackBagModule = got[3]
	Field._bag(run, &"cargo_rack", Vector2i(2, 0))
	for i in 2:
		run.board.try_add(ItemInstance.create(run.items.get_def(&"antler")), true)
	t.check(m.fold(bag, m.fold_groups(bag)[0]["uids"]), "折好")
	var held := m.parcel(bag)
	var other := ItemInstance.create(run.items.get_def(&"antler"))
	other.state["note"] = 1     # 不和折着的算同一种
	t.check(run.board.try_add(other, true), "另放一件")
	while run.board.try_add(ItemInstance.create(run.items.get_def(&"flint")), true):
		pass
	Bundle.take_one(run.board, held.uid)
	var view := InventoryView.new()
	view.inventory = run.board
	var drag := DragLayer.new()
	drag.stash = run.storage
	drag.register_view(view)
	root.add_child(view)
	root.add_child(drag)
	t.hold()
	for i in 3:
		await root.get_tree().process_frame
	t.check(FoldedGoods.held(run.board.get_item(held.uid)), "没地方：还折着")
	var at := other.origin
	var cell: Vector2i = at + other.def.cells_rotated(other.rotation)[0]
	view.grab_requested.emit(view, other.uid, view.cell_origin_px(cell) + Vector2(4, 4))
	t.check(drag.is_dragging(), "拿起来了")
	for i in 3:
		await root.get_tree().process_frame
	t.check(FoldedGoods.held(run.board.get_item(held.uid)), "手上拿着东西：先不展开")
	drag.cancel()
	for i in 3:
		await root.get_tree().process_frame
	t.check(run.board.has_item(other.uid) and other.origin == at and not run.storage.has_item(other.uid), "取消：回到原位")
	view.grab_requested.emit(view, other.uid, view.cell_origin_px(cell) + Vector2(4, 4))
	for i in 3:
		await root.get_tree().process_frame
	drag.drop_outside_to_stash = true
	drag.drop_at(Vector2(5000, 5000))
	for i in 3:
		await root.get_tree().process_frame
	t.check(run.storage.has_item(other.uid), "放到地上")
	t.check(not run.board.items().any(FoldedGoods.held) and run.board.has_item(held.uid), "放下以后展开了")
	view.queue_free()
	drag.queue_free()
	Support.cleanup(PREFIX + "_lone3")
	t.release()

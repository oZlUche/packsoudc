## FACTION-04（docs/plans/2026-12-15-faction-rewards.md 第一节）：灰灯的留饭、互助餐桌，地图协会的地貌图例、沿途补绘、第二份底图。
## 到线就有；公灶一局只吃一份、没吃不扣；图例只写类别；底图只有固定的两份，预设图没有
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const GREY := {"greylamp": 100}


static func _back(meta: MetaState) -> void:
	meta.commissions.perks[LogisticsDeals.RETURNS] = int(meta.commissions.perks.get(LogisticsDeals.RETURNS, 0)) + 1


static func _pot(flow: GameFlow, id: StringName, n: int = 1) -> void:
	flow.meta.canteen.pot.clear()
	for i in n:
		flow.meta.canteen.pot.try_add(ItemInstance.create(flow.items.get_def(id)), true)


static func _rests(run: RunState) -> Array:
	return run.map.node_ids().filter(func(id: int) -> bool: return NodeEvents.effective_type(run.map.get_node(id)) == &"rest")


static func frame_shelf(t: TestCase, root: Window) -> void:
	t.begin("FACTION-04 · 公灶：75 一份、100 两份；每次回来存一次；同一种不收；存了就用掉锅里的")
	var game = F._game(root, {"greylamp": 74})
	var flow: GameFlow = game.flow
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	_pot(flow, &"black_bean", 2)
	t.eq(HearthShelf.slots(flow.meta), 0, "74：没有")
	t.check(not flow.shelf_put(), "存不了")
	flow.meta.commissions.rep["greylamp"] = 75
	t.eq(HearthShelf.slots(flow.meta), 1, "75：一份")
	t.check(flow.shelf_put(), "存下")
	t.eq(flow.meta.canteen.pot.item_count(), 0, "锅空了")
	_pot(flow, &"sour_wheat")
	t.eq(HearthShelf.why_not(flow.meta), UiText.t("shelf.full"), "满了")
	flow.meta.commissions.rep["greylamp"] = 100
	t.eq(HearthShelf.slots(flow.meta), 2, "100：两份")
	t.eq(HearthShelf.why_not(flow.meta), UiText.t("shelf.once"), "这次回来存过了")
	_back(flow.meta)
	_pot(flow, &"black_bean", 2)
	t.eq(HearthShelf.why_not(flow.meta), UiText.t("shelf.same"), "一样的不收")
	_pot(flow, &"sour_wheat")
	t.check(flow.shelf_put(), "换一种就行")
	var kept := HearthShelf.meals(flow.meta)
	t.eq(kept.size(), 2, "两份")
	var again := CommissionBook.from_dict(JSON.parse_string(JSON.stringify(flow.meta.commissions.to_dict())))
	t.eq(JSON.stringify(again.to_dict()), JSON.stringify(flow.meta.commissions.to_dict()), "存档读回来一样")
	Commissions.active = flow.meta.commissions
	F._close(game)


static func frame_shelf_run(t: TestCase, root: Window) -> void:
	for end in ["eat", "lose", "skip"]:
		t.begin("FACTION-04 · 公灶走一趟（%s）" % end)
		var game = F._game(root, GREY)
		var flow: GameFlow = game.flow
		flow.meta.commissions.grants[String(Canteen.ID)] = true
		for id in [&"black_bean", &"sour_wheat"]:
			_pot(flow, id, 2)
			t.check(flow.shelf_put(), "存 %s" % id)
			_back(flow.meta)
		var setup = F._setup(game)
		var run: RunState = F._depart(t, game, setup)
		t.check(not MealModule.of(run).has_meal(), "出发没吃饭")
		var def: EventDef = flow.event_defs[&"rest_default"]
		var node := run.map.get_node(_rests(run)[0])
		node.content["event"] = "rest_default"
		run.events.handle(node)
		var ctx := run.events._event_ctx(node)
		var opts := def.options.filter(func(o: EventOption) -> bool: return o.requires.any(func(c: EventCondition) -> bool: return c is ShelfReady and c.check(ctx)))
		t.eq(opts.size(), 2, "休息点两条")
		var label := TextTemplate.plain((opts[1] as EventOption).label, TextTemplate.context_for(run, node))
		t.check(label.contains(Names.of(flow.items.get_def(&"sour_wheat"))), "写着是哪份：%s" % label)
		if end != "skip":
			t.check(run.events.choose(def.options.find(opts[1])), "吃第二份")
			var mod := MealModule.of(run)
			t.check(mod.is_fed(), "吃饱了")
			t.eq(mod.satiety, int(HearthShelf.meals(flow.meta)[1]["meal"]["satiety"]), "饱腹从头算")
			t.check(not run.hooks.shelf_ready(node, 0) and not run.hooks.shelf_ready(node, 1), "一局一份")
			t.check(not NodeEvents.rest_part_used(node, &"rest"), "不算用掉休息")
			t.eq(HearthShelf.meals(flow.meta).size(), 2, "局外还没划")
			var back := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
			t.check(ShelfModule.of(back).eaten == ShelfModule.of(run).eaten and MealModule.of(back).satiety == mod.satiety, "读档一样")
			back.dispose()
		F._end(t, game, end == "eat")
		var left := HearthShelf.meals(flow.meta)
		t.eq(left.size(), 2 if end == "skip" else 1, "没吃不扣，吃了扣那一份（胜负都算）")
		t.eq(HearthShelf.kind_of(left[0]["meal"]), "black_bean*2", "留下的是没吃的")
		F._close(game)


static func frame_shelf_none(t: TestCase, root: Window) -> void:
	t.begin("FACTION-04 · 公灶空着、地图协会没到 75：没有这些模块；食堂页的公灶照声望出现")
	var game = F._game(root, {"greylamp": 25})
	var flow: GameFlow = game.flow
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	var run: RunState = F._depart(t, game, F._setup(game))
	t.check(ShelfModule.of(run) == null and RoadSketchModule.of(run) == null, "都没装")
	t.check(not run.to_dict().get("module_inputs", {}).has("map_seed"), "没有第二份底图")
	F._close(game)


static func frame_legend(t: TestCase, root: Window) -> void:
	t.begin("FACTION-04 · 地貌图例：50 到了，出生点的小签多一行旁边是什么；只写类别")
	var game = F._game(root, {"cartographers": 49})
	var flow: GameFlow = game.flow
	var setup = F._setup(game)
	setup.show_page(2)
	var id: int = setup._preview.entry_ids()[0]
	var before: String = setup.spawn_tip_text(id)["route"]
	flow.meta.commissions.rep["cartographers"] = 50
	var after: String = setup.spawn_tip_text(id)["route"]
	t.check(after != before and after.begins_with(before), "多一行：%s" % after)
	var g: MapGraph = setup.preview_graph(setup.chapter(), setup.scale_id)
	var near := AtlasPerks.near(g, id)
	var n := 0
	for k in near:
		n += int(near[k])
		t.check(MapNodeTypes.has(k) or k == &"resource", "%s 是一种点" % k)
	t.check(n > 0, "旁边有 %d 个点" % n)
	F._close(game)


static func frame_sketch(t: TestCase, root: Window) -> void:
	t.begin("FACTION-04 · 沿途补绘：走过两种地点才能问，一局一次；揭开的在路上，没有未知点就报步数")
	var game = F._game(root, {"cartographers": 75})
	var flow: GameFlow = game.flow
	var run: RunState = F._depart(t, game, F._setup(game))
	var mod := RoadSketchModule.of(run)
	t.check(mod != null and mod.ask() == "" and mod.why_not() == UiText.t("sketch.locked"), "还不能问")
	var by := {}
	for id in run.map.node_ids():
		by.get_or_add(NodeEvents.effective_type(run.map.get_node(id)), []).append(id)
	mod.note(run.map.get_node(by[&"battle"][0]))
	mod.note(run.map.get_node(by[&"battle"][1]))
	t.eq(mod.kinds.size(), 1, "同一种只算一次")
	mod.note(run.map.get_node(by[&"rest"][0]))
	t.eq(mod.why_not(), "", "两种了")
	var goal := mod._exit()
	var way := RoadSketchModule.unknown_between(run, run.travel.current_id, int(goal["id"]))
	var hidden: Array = run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"random" and not run.map.get_node(id).content.has("resolved_type"))
	var said: String = game.base().ask_way()
	t.check(said != "", "问到了：%s" % said)
	var opened := hidden.filter(func(id: int) -> bool: return run.map.get_node(id).content.has("resolved_type"))
	t.eq(opened, [way.id] if way != null else [], "只揭开路上那一个")
	t.eq(mod.ask(), "", "只能问一次")
	var back := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
	t.check(RoadSketchModule.of(back).asked and RoadSketchModule.of(back).kinds == mod.kinds, "读档记得问过")
	back.dispose()
	for id in by[&"extract"]:
		run.map.get_node(id).type = &"battle"     # 【构造】没有撤离点
	mod.asked = false
	t.eq(mod.why_not(), UiText.t("sketch.no_exit"), "没有撤离点就问不了")
	F._close(game)


static func frame_second_map(t: TestCase, root: Window) -> void:
	t.begin("FACTION-04 · 第二份底图：只有固定的两份；重进、取消都不换；回来一次才换；两份都走得通，首领一样")
	var game = F._game(root, {"cartographers": 100})
	var flow: GameFlow = game.flow
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	setup.show_page(2)
	var seed_: int = setup.run_seed
	setup.show_page(0)
	setup.show_page(2)
	t.eq(setup.run_seed, seed_, "翻页不换")
	setup.cancel()
	flow.new_run()
	setup = game.base()
	setup.show_page(2)
	t.eq(setup.run_seed, seed_, "取消重进不换")
	_back(flow.meta)
	setup._reroll_seed()
	t.check(setup.run_seed != seed_, "回来一次换一对")
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
			break
	t.check(setup._extras.find_child("Atlas_2", true, false) != null, "【这趟另外】里有两份底图")
	var one: MapGraph = setup.preview_graph(setup.chapter(), setup.scale_id)
	setup.choose_atlas(true)
	var two: MapGraph = setup.preview_graph(setup.chapter(), setup.scale_id)
	t.check(JSON.stringify(one.to_dict()) != JSON.stringify(two.to_dict()), "两份不一样")
	t.check(setup.atlas_note(false) != "" and setup.atlas_note(true) != "", "概要：%s ／ %s" % [setup.atlas_note(false), setup.atlas_note(true)])
	F._close(game)
	for ch in flow.chapters:
		if ch.map_source != null and ch.map_source.mode != MapSource.Mode.RANDOM:
			t.check(not AtlasPerks.can_choose(flow.meta, ch), "%s 是固定图：没有" % ch.id)


static func frame_second_map_runs(t: TestCase, root: Window) -> void:
	t.begin("FACTION-04 · 第二份底图：出发走的就是选的那份；撤离点走得到；首领和第一份一样")
	var bosses: Array = []
	var graphs: Array[String] = []
	for second in [false, true]:
		var game = F._game(root, {"cartographers": 100})
		var flow: GameFlow = game.flow
		var setup = F._setup(game)
		flow.next_run_seed = 5
		setup.show_page(2)
		setup.choose_atlas(second)
		var run: RunState = F._depart(t, game, setup)
		t.eq(run.run_seed, 5, "这一局的种子不变")
		t.check(not flow.second_map, "用过就清掉")
		graphs.append(str(run.map.node_ids().map(func(id: int) -> String: return "%d%s" % [id, run.map.get_node(id).type])))
		var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if node.type == &"core":
				bosses.append(node.content.get("enemy", node.content.get("enemies", "")))
			if node.type in [&"core", &"extract"]:
				t.check(dist.has(id), "走得到 %s" % node.type)
		F._close(game)
	t.check(graphs[0] != graphs[1], "路不一样")
	t.eq(bosses.size(), 2, "各一个首领")
	t.eq(str(bosses[0]), str(bosses[1]), "首领一样")

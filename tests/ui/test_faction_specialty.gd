## FACTION-01（docs/plans/2026-12-15-faction-rewards.md 第一节 25 声望）：从真实出征准备页选专精，三项各走完一趟。
## 随队工匠：货捆重量不变、带出原样还原、战败丢失；勘探员：没目标 / 没次数不能选、第一个搜索点少一次；随行救护：给了换路，没给照常带回；
## 试用确认出征才扣；不带时和没有专精完全一样；读档不能重选
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const PREFIX := "faction_spec"


static func _game(root: Window, reps: Dictionary):
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for ch in flow.chapters:
		if ch.grants_unlock != &"":
			flow.meta.grant_unlock(ch.grants_unlock)
	for f in reps:
		flow.meta.commissions.rep[f] = reps[f]
	return game


static func _setup(game):
	var flow: GameFlow = game.flow
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
			break
	setup.set_run_seed(5)
	return setup


## 从仓库带上一件
static func _bring(setup, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(setup.flow.items.get_def(id))
	setup.flow.meta.warehouse.admit(it)
	return it if setup.carry_in(it.uid) else null


static func _depart(t: TestCase, game, setup) -> RunState:
	var flow: GameFlow = game.flow
	flow.next_run_seed = 5
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	t.eq(setup.can_depart(), "", "能出发")
	t.check(Support.depart(setup), "出发")
	if flow.run != null:
		Support.skip_opening_pick(game.base(), flow.run)
	return flow.run


static func _end(t: TestCase, game, extracted: bool) -> RunResult:
	var flow: GameFlow = game.flow
	if extracted:
		flow.run.force_extract()
	else:
		flow.run.fail(&"time_out")
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	return flow.result


static func _count(flow: GameFlow, id: StringName) -> int:
	return flow.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


static func _close(game) -> void:
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(PREFIX)


static func _first(run: RunState, id: StringName) -> ItemInstance:
	for it: ItemInstance in run.board.items():
		if it.def.id == id:
			return it
	return null


static func frame_entry(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 入口：声望不够没有这一条；10 能试用；25 常驻；借来的箱子跟着选择走")
	var game = _game(root, {})
	var setup = _setup(game)
	t.check(not setup.bar(setup.BAR_SPECIALTY).visible, "哪一方都没到 10：没有这一条")
	_close(game)
	game = _game(root, {"legion": 10, "cartographers": 25, "greylamp": 9})
	var flow: GameFlow = game.flow
	setup = _setup(game)
	t.check(setup.bar(setup.BAR_SPECIALTY).visible, "有一方到了：出现")
	setup.open_bar(setup.BAR_SPECIALTY)
	var picker: SpecialtyPicker = setup._spec_picker
	t.check(picker.find_child("Spec_legion", true, false) != null and picker.find_child("Spec_cartographers", true, false) != null, "两张卡")
	t.check(picker.find_child("Spec_greylamp", true, false) == null, "9 声望的不列")
	t.eq(Specialties.status(flow.meta.commissions, Commissions.faction(&"legion")), Specialties.TRIAL, "10 声望 = 试用")
	t.eq(Specialties.status(flow.meta.commissions, Commissions.faction(&"cartographers")), Specialties.OPEN, "25 声望 = 常驻")
	t.check(not setup.choose_specialty(&"greylamp"), "声望不够选不上")
	t.check(setup.choose_specialty(&"legion"), "选随队工匠")
	var box: ItemInstance = setup._loan_box()
	t.check(box != null and box.def.cell_count() == 2, "棋盘上多一只占 2 格的工具箱")
	if box != null:
		t.check(not setup.carried().has(box) and not setup.carry_out(box.uid) and not setup._allow_drop(box, flow.meta.warehouse), "不算带上的，也进不了仓库")
	t.check(flow.meta.commissions.trials.is_empty(), "选上不算用掉试用")
	t.check(setup.choose_specialty(&"cartographers", &"shop"), "换成勘探员")
	t.check(setup._loan_box() == null, "工具箱收走")
	setup.choose_specialty(&"legion")
	setup.cancel()
	t.eq(_count(flow, &"legion_toolbox"), 0, "返回基地：仓库里没有箱子")
	t.check(flow.meta.commissions.trials.is_empty() and flow.meta.commissions.last_specialty.is_empty(), "没出征：试用还在")
	_close(game)


static func frame_four_bars(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 八方都到了，食物、信仰、专精、角色四条都在：展开哪一条都不出屏")
	var game = _game(root, {"legion": 10, "cartographers": 25, "greylamp": 25, "society": 10, "envoy": 25, "growers": 25, "hunters": 25, "pantheon": 25})
	C355._open(game.flow)
	game.flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	var setup = _setup(game)
	var design_h := float(ProjectSettings.get_setting("display/window/size/viewport_height", 1000))
	var top: float = setup.PAGE_MARGIN + setup._title.get_parent().get_combined_minimum_size().y + setup.PAGE_SEP
	for id in [setup.BAR_CHARACTER, setup.BAR_MEAL, setup.BAR_FAITH, setup.BAR_SPECIALTY]:
		t.check(setup.open_bar(id), "%s 在" % id)
		var h: float = (setup._bar_col as Control).get_combined_minimum_size().y
		t.check(top + h <= design_h - 36.0, "%s 展开：不出屏（%.0f ≤ %.0f）" % [id, top + h, design_h - 36.0])
	_close(game)


static func frame_none_is_same(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 不带专精：这一局和没有任何专精资格时逐字节相同")
	var texts: Array[String] = []
	for reps in [{}, {"legion": 25, "cartographers": 25, "greylamp": 25}]:
		var game = _game(root, reps)
		var setup = _setup(game)
		var run := _depart(t, game, setup)
		t.check(SpecialtyModule.of(run) == null, "没有这个模块")
		var d := run.to_dict()
		for k in ["started", "started_at"]:
			d.erase(k)
		texts.append(JSON.stringify(d).replace(String(d["run_id"]), "run"))     # 每局现编的编号，战后实收和大地之神那几处也记着
		t.check(not game.flow.meta.commissions.to_dict().has("trials") and not game.flow.meta.commissions.to_dict().has("last_specialty"), "局外存档也没有新键")
		_close(game)
	t.eq(texts[0].length(), texts[1].length(), "存档一样长")
	t.check(texts[0] == texts[1], "存档一样")


static func frame_legion(t: TestCase, root: Window) -> void:
	for extracted in [true, false]:
		t.begin("FACTION-01 · 随队工匠走一趟（%s）" % ("撤离" if extracted else "战败"))
		var game = _game(root, {"legion": 10})
		var flow: GameFlow = game.flow
		var setup = _setup(game)
		setup.choose_specialty(&"legion")
		var run := _depart(t, game, setup)
		t.check(flow.meta.commissions.trials.has("legion"), "确认出征：试用用掉")
		var ores: Array[ItemInstance] = []
		for it: ItemInstance in run.board.items():
			if not run.board.acts_as_bag(it.def) and not LoanCase.is_loan(it):
				run.board.remove(it.uid)
		for i in 4:
			var ore := ItemInstance.create(run.items.get_def(&"iron_ore"))
			if run.board.try_add(ore, true):
				run.record_source(ore, "search")
				ores.append(ore)
		t.check(ores.size() == 4, "四块铁矿石放得下")
		var spec := SpecialtyModule.of(run)
		var before := ItemWeight.total(run.board)
		var acts := spec.actions(ores[0])
		t.eq(acts.size(), 1, "材料上有「压进工具箱」")
		if acts.is_empty():
			_close(game)
			continue
		var uids := [ores[0].uid, ores[1].uid, ores[2].uid]
		ores[0].state["probe"] = "kept"
		t.check(String((acts[0]["run"] as Callable).call()) != "", "压成了")
		var box := _first(run, &"legion_toolbox")
		t.check(LoanCase.is_filled(box), "在工具箱里")
		t.eq(ItemWeight.total(run.board), before, "总重不变")
		t.eq(run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore").size(), 1, "棋盘上只剩一块")
		t.eq(spec.actions(ores[3]).size(), 0, "一局一次")
		t.check(spec.tip(box).contains("×3"), "悬浮窗写封着什么")
		var again := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
		t.check(again != null and SpecialtyModule.of(again) != null, "读档还是这一项")
		if again != null:
			t.eq(LoanCase.members(_first(again, &"legion_toolbox"), flow.items).map(func(i: ItemInstance) -> int: return i.uid), uids, "读档：封着的还是那三件")
			t.eq(ItemWeight.total(again.board), before, "读档：重量不变")
			again.dispose()
		var had := _count(flow, &"iron_ore")
		var r := _end(t, game, extracted)
		var got := r.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore")
		t.eq(got.size(), 4 if extracted else 0, "带出 4 块 / 战败全丢")
		t.eq(got.filter(func(i: ItemInstance) -> bool: return i.state.get("probe") == "kept").size(), 1 if extracted else 0, "原样还原")
		t.eq(r.lost_items.filter(func(i: ItemInstance) -> bool: return LoanCase.is_loan(i)).size(), 0, "箱子不进遗失包裹")
		flow.finish_result()
		flow.store_all()
		t.eq(_count(flow, &"iron_ore"), had + (4 if extracted else 0), "仓库里的数对得上")
		t.eq(_count(flow, &"legion_toolbox"), 0, "箱子不带回家")
		t.eq(Specialties.status(flow.meta.commissions, Commissions.faction(&"legion")), Specialties.USED, "试用过了")
		flow.meta.commissions.rep["legion"] = 25
		t.eq(Specialties.status(flow.meta.commissions, Commissions.faction(&"legion")), Specialties.OPEN, "到 25 常驻")
		_close(game)


static func frame_survey(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 勘探员走一趟：开局指一个，第一个普通搜索点少一次，读档不重选")
	var game = _game(root, {"cartographers": 25})
	var flow: GameFlow = game.flow
	var setup = _setup(game)
	t.check(setup.choose_specialty(&"cartographers", &"shop"), "挑商店")
	var run := _depart(t, game, setup)
	var spec := SpecialtyModule.of(run)
	t.eq(spec.hints.size(), 1, "指了一个")
	var h: Dictionary = spec.hints[0]
	t.eq(NodeEvents.effective_type(run.map.get_node(int(h["to"]))), &"shop", "真是商店")
	t.check(int(h["steps"]) > 0, "写了几步")
	t.check(SpecialtyBearing.text(game.base(), h) != "", "地图屏写得出方位：%s" % SpecialtyBearing.text(game.base(), h))
	var rules := run.events.rules.search
	var ids: Array = run.map.node_ids().filter(func(id: int) -> bool:
		return run.map.get_node(id).type == &"search" and not ResourceNodes.is_resource(run.map.get_node(id)) and id != run.travel.current_id)
	var seen: Array[int] = []
	for id in [ids[0], ids[1], ids[0]]:
		var s := SearchSession.new(run.map.get_node(id), rules, run.items, RandomNumberGenerator.new())
		run.events.search_opened.emit(run.map.get_node(id), s)
		seen.append(s.max_total() - s.extra_searches)
	t.eq(seen, [rules.max_searches - 1, rules.max_searches, rules.max_searches - 1] as Array[int], "第一个少一次，第二个照旧，回到第一个还是少")
	var again := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
	var back := SpecialtyModule.of(again)
	t.check(back != null and back.started and back.faction == &"cartographers" and back.pick == &"shop" and back.hints == spec.hints and back.data == spec.data, "读档原样，不重选、不重指")
	again.dispose()
	_end(t, game, true)
	flow.finish_result()
	flow.new_run()
	t.eq(game.base().spec_faction, &"cartographers", "下一局默认沿用")
	t.eq(game.base().spec_pick, &"shop", "连挑的那种")
	_close(game)

	t.begin("FACTION-01 · 勘探员：没有目标、没有能扣的次数就不能选")
	var eff := Specialties.effect_of(&"cartographers")
	var g := MapGraph.new()
	var node := MapNode.new()
	node.id = 1
	node.type = &"search"
	g.add_node(node)
	var r := NodeRules.new()
	r.search = SearchRules.new()
	r.search.max_searches = 3
	t.check(eff.why({"graph": g, "rules": r}, &"shop") != "", "没有商店")
	var shop := MapNode.new()
	shop.id = 2
	shop.type = &"shop"
	g.add_node(shop)
	t.eq(eff.why({"graph": g, "rules": r}, &"shop"), "", "有商店就行")
	r.search.max_searches = 1
	t.check(eff.why({"graph": g, "rules": r}, &"shop") != "", "只能搜一次的不能扣")
	r.search.max_searches = 3
	node.type = &"battle"
	t.check(eff.why({"graph": g, "rules": r}, &"shop") != "", "没有普通搜索点")
	var s1 := SearchSession.new(node, SearchRules.new(), null, RandomNumberGenerator.new())
	s1.rules.max_searches = 1
	s1.fewer_searches = 1
	t.eq(s1.max_total(), 1, "最少留一次")


static func frame_rescue(t: TestCase, root: Window) -> void:
	for give in [true, false]:
		t.begin("FACTION-01 · 随行救护走一趟（%s）" % ("给了" if give else "没给"))
		var game = _game(root, {"greylamp": 25})
		var flow: GameFlow = game.flow
		var setup = _setup(game)
		t.check(setup.choose_specialty(&"greylamp"), "选随行救护")
		t.eq(setup.can_depart() != "" or setup.needs_spawn(), true, "没带口粮")
		var food := _bring(setup, &"ration")
		t.check(food != null and setup.reserved() == food, "带上口粮就封它")
		var had := _count(flow, &"ration")
		var run := _depart(t, game, setup)
		t.check(food == null or not food.state.has(ItemInstance.RESERVED_KEY) or run.board.get_item(food.uid) == food, "局外的那份不留记号")
		var kept := _first(run, &"ration")
		t.check(kept != null and kept.is_reserved(), "局内封着")
		if kept == null:
			_close(game)
			continue
		t.check(not FoodModule.can_eat(run, kept), "不能吃")
		t.check(kept.is_locked_by_player(), "不能卖、不能丢")
		var rests: Array = run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"rest")
		t.check(rests.size() >= 2, "图上有两处休息点")
		var here := run.map.get_node(rests[0])
		if give:
			t.check(run.hooks.rescue_ready(here, &"extract"), "第一处休息点能给")
			SpecialtyModule.of(run).effect().on_moved(SpecialtyModule.of(run), here)
			t.check(not run.hooks.rescue_ready(run.map.get_node(rests[1]), &"extract"), "第二处就不行了")
			t.check(run.hooks.rescue_give(here, &"extract"), "给出去")
			t.check(_first(run, &"ration") == null, "口粮没了")
			t.eq(NodeEvents.effective_type(run.map.get_node(int(SpecialtyModule.of(run).hints[0]["to"]))), &"extract", "指的是撤离点")
			t.check(not run.hooks.rescue_ready(here, &"rest"), "只能换一次")
		else:
			t.eq(SpecialtyModule.of(run).rows().size(), 1, "状态里写着封存的口粮")
		_end(t, game, true)
		flow.finish_result()
		flow.store_all()
		t.eq(_count(flow, &"ration"), had + (0 if give else 1), "没给的照常带回")
		for it: ItemInstance in flow.meta.warehouse.items():
			t.check(not it.is_reserved(), "回了营地没有记号")
		_close(game)


static func frame_rest_options(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 休息点的选项：带着口粮第一次到才出现两条，不带专精没有")
	var game = _game(root, {"greylamp": 25})
	var flow: GameFlow = game.flow
	var def: EventDef = flow.event_defs[&"rest_default"]
	for with in [false, true]:
		var setup = _setup(game)
		if with:
			setup.choose_specialty(&"greylamp")
		_bring(setup, &"ration")
		var run := _depart(t, game, setup)
		var id: int = run.map.node_ids().filter(func(i: int) -> bool: return run.map.get_node(i).type == &"rest")[0]
		run.map.get_node(id).content["event"] = "rest_default"
		run.events.handle(run.map.get_node(id))
		var ctx := run.events._event_ctx(run.map.get_node(id))
		var open := def.options.filter(func(o: EventOption) -> bool: return o.requires.any(func(c: EventCondition) -> bool: return c is RescueReady and c.check(ctx)))
		t.eq(open.size(), 2 if with else 0, "带着 %s：%d 条" % [with, open.size()])
		if with:
			t.check(run.events.choose(def.options.find(open[1])), "选「问撤离点」")
			t.eq(SpecialtyModule.of(run).hints.size(), 1, "记下了")
			t.check(not NodeEvents.rest_part_used(run.map.get_node(id), &"rest"), "不算用掉休息")
		run.fail(&"time_out")
		flow.resume()
		flow.finish_result()
	_close(game)

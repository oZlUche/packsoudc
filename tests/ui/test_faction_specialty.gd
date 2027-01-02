## FACTION-01（docs/plans/2026-12-15-faction-rewards.md 第一节 25 声望）：从真实出征准备页选专精，三项各走完一趟。
## 随队工匠：打捆不限件数、重量不变、随时能拆、带出原样还原、战败丢失；勘探员：三类点都指、头一个搜索点多一次；
## 随行救护：每个休息点一次，问路又得口粮；试用确认出征才扣；不带时和没有专精完全一样；读档不能重选；旧档的空箱子收走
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
	flow.meta.funds = 200     # FACTION-HIRE：雇得起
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
	t.begin("FACTION-01 · 入口：声望不够没有这一条；10 能试用；25 常驻；都不用借箱子、不用封东西")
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
	t.check(not setup.hire(&"greylamp"), "声望不够选不上")
	t.check(setup.hire(&"legion"), "选随队工匠")
	t.check(not setup.board.items().any(func(i: ItemInstance) -> bool: return LoanCase.is_loan(i)), "不占背包")
	t.check(flow.meta.commissions.trials.is_empty(), "选上不算用掉试用")
	t.check(setup.hire(&"cartographers"), "再雇勘探员，不用另挑")
	setup.cancel()
	t.check(flow.meta.commissions.trials.is_empty() and flow.meta.commissions.last_hires.is_empty(), "没出征：试用还在")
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
		t.check(not game.flow.meta.commissions.to_dict().has("trials") and not game.flow.meta.commissions.to_dict().has("last_hires"), "局外存档也没有新键")
		_close(game)
	t.eq(texts[0].length(), texts[1].length(), "存档一样长")
	t.check(texts[0] == texts[1], "存档一样")


static func frame_legion(t: TestCase, root: Window) -> void:
	for extracted in [true, false]:
		t.begin("FACTION-01 · 随队工匠走一趟（%s）" % ("撤离" if extracted else "战败"))
		var game = _game(root, {"legion": 10})
		var flow: GameFlow = game.flow
		var setup = _setup(game)
		setup.hire(&"legion")
		var run := _depart(t, game, setup)
		t.check(flow.meta.commissions.trials.has("legion"), "确认出征：试用用掉")
		for it: ItemInstance in run.board.items():
			if not run.board.acts_as_bag(it.def):
				run.board.remove(it.uid)
		var ores: Array[ItemInstance] = []
		for i in 5:
			var ore := ItemInstance.create(run.items.get_def(&"iron_ore"))
			if i < 4 and run.board.try_add(ore, true):
				run.record_source(ore, "search")
			ores.append(ore)
		t.check(run.board.has_item(ores[3].uid), "四块铁矿石放得下")
		ores[0].state["probe"] = "kept"
		var spec := SpecialtyModule.of(run)
		var before := ItemWeight.total(run.board)
		var used := _cells(run)
		var acts := spec.actions(ores[0])
		t.eq(acts.size(), 1, "材料上有「打捆」")
		if acts.is_empty():
			_close(game)
			continue
		t.check(String((acts[0]["run"] as Callable).call()) != "", "捆成了")
		var box := _first(run, &"legion_toolbox")
		t.check(LoanCase.is_filled(box) and box.def.cell_count() == 2, "一捆占 2 格")
		t.eq(ItemWeight.total(run.board), before, "总重不变")
		t.check(_cells(run) < used and _first(run, &"iron_ore") == null, "四块都进了捆，腾出格子")
		t.check(spec.tip(box).contains("×4"), "悬浮窗写捆着什么")
		t.check(run.board.try_add(ores[4], true), "又捡到一块")
		t.check(String((spec.actions(ores[4])[0]["run"] as Callable).call()) != "" and spec.tip(box).contains("×5"), "并进同一捆")
		var again := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
		t.eq(LoanCase.members(_first(again, &"legion_toolbox"), flow.items).size(), 5, "读档：还是那五件")
		again.dispose()
		t.check(String((spec.actions(box)[0]["run"] as Callable).call()) != "" and _first(run, &"legion_toolbox") == null, "拆得开")
		t.eq(run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore").size(), 5, "五块都回来了")
		t.check(String((spec.actions(_first(run, &"iron_ore"))[0]["run"] as Callable).call()) != "", "再捆，不限次数")
		var had := _count(flow, &"iron_ore")
		var r := _end(t, game, extracted)
		var got := r.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore")
		t.eq(got.size(), 5 if extracted else 0, "带出 5 块 / 战败全丢")
		t.eq(got.filter(func(i: ItemInstance) -> bool: return i.state.get("probe") == "kept").size(), 1 if extracted else 0, "原样还原")
		t.eq(r.lost_items.filter(func(i: ItemInstance) -> bool: return LoanCase.is_loan(i)).size(), 0, "捆不进遗失包裹")
		flow.finish_result()
		flow.store_all()
		t.eq([_count(flow, &"iron_ore"), _count(flow, &"legion_toolbox")], [had + (5 if extracted else 0), 0], "仓库里的数对得上，没有空捆")
		t.eq(Specialties.status(flow.meta.commissions, Commissions.faction(&"legion")), Specialties.USED, "试用过了")
		flow.meta.commissions.rep["legion"] = 25
		t.eq(Specialties.status(flow.meta.commissions, Commissions.faction(&"legion")), Specialties.OPEN, "到 25 常驻")
		_close(game)


static func _cells(run: RunState) -> int:
	var n := 0
	for it: ItemInstance in run.board.items():
		if not run.board.acts_as_bag(it.def):
			n += it.def.cell_count()
	return n


## 旧档：专精还要借箱子、封口粮的时候存的局
static func frame_old_save(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 旧档：空箱子收走，封着的口粮能吃，装着的照原样带出")
	var game = _game(root, {"greylamp": 25})
	var flow: GameFlow = game.flow
	var setup = _setup(game)
	setup.hire(&"greylamp")
	var run := _depart(t, game, setup)
	for it: ItemInstance in run.board.items():
		if not run.board.acts_as_bag(it.def):
			run.board.remove(it.uid)
	var food := ItemInstance.create(run.items.get_def(&"ration"))
	food.state[ItemInstance.RESERVED_KEY] = true
	t.check(run.board.try_add(food, true) and run.board.try_add(LoanCase.make(run.items.get_def(&"envoy_crate")), true), "摆上")
	var bag := LoanCase.make(run.items.get_def(&"growers_seedbag"))
	LoanCase.pack(bag, [ItemInstance.create(run.items.get_def(&"cabbage"))] as Array[ItemInstance])
	t.check(run.board.try_add(bag, true), "种袋")
	var back := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
	t.eq([_first(back, &"envoy_crate"), _first(back, &"ration").is_reserved(), LoanCase.is_filled(_first(back, &"growers_seedbag"))], [null, false, true], "空的收走，口粮解封，装着的留着")
	SpecialtyModule.slot_of(back, &"greylamp").data["swap"] = "turnip"
	var got := SpecialtyModule.redeem(back, _first(back, &"growers_seedbag"))
	t.eq(got.map(func(i: ItemInstance) -> StringName: return i.def.id), [&"turnip"], "选好换的照选的给")
	back.dispose()
	_close(game)


static func frame_survey(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 勘探员走一趟：三类点都指，走到就指下一处；第一个普通搜索点多一次；读档不重指")
	var game = _game(root, {"cartographers": 25})
	var flow: GameFlow = game.flow
	var setup = _setup(game)
	t.check(setup.hire(&"cartographers"), "选上")
	var run := _depart(t, game, setup)
	var spec := SpecialtyModule.slot_of(run, &"cartographers")
	t.check(spec.hints.size() >= 2, "指了 %d 处" % spec.hints.size())
	for h in spec.hints:
		t.check(SpecialtyRoute.is_kind(run.map.get_node(int(h["to"])), StringName(String(h["kind"]))) and int(h["steps"]) > 0, "真是%s，写了几步" % h["kind"])
		t.check(SpecialtyBearing.text(game.base(), h) != "", "地图屏写得出方位")
	var first: Dictionary = spec.hints[0].duplicate()
	run.travel.current_id = int(first["to"])
	run.map.get_node(int(first["to"])).state = MapNode.State.VISITED
	spec.effect().on_moved(spec, run.map.get_node(int(first["to"])))
	t.check(not spec.hints.any(func(h: Dictionary) -> bool: return h["to"] == first["to"]), "到了就不再指它")
	t.check(spec.hints.all(func(h: Dictionary) -> bool: return h["from"] == first["to"]), "步数从脚下算")
	var rules := run.events.rules.search
	var ids: Array = run.map.node_ids().filter(func(id: int) -> bool:
		return spec.effect().is_plain_search(run.map.get_node(id)) and id != run.travel.current_id)
	var more: Array[int] = []
	for id in [ids[0], ids[1], ids[0]]:
		var s := SearchSession.new(run.map.get_node(id), rules, run.items, RandomNumberGenerator.new())
		run.events.search_opened.emit(run.map.get_node(id), s)
		more.append(s.extra_searches)
	t.eq([more[0] - more[1], more[2]], [1, more[0]], "第一个多一次，第二个照旧，回到第一个还是多")
	var again := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
	var back := SpecialtyModule.slot_of(again, &"cartographers")
	t.check(back != null and back.started and back.faction == &"cartographers" and back.hints == spec.hints and back.data == spec.data, "读档原样，不重指")
	again.dispose()
	_end(t, game, true)
	flow.finish_result()
	flow.new_run()
	t.eq([game.base().hires.size(), flow.meta.commissions.last_hires], [0, [{"faction": "cartographers", "pick": ""}]], "下一局不自动雇，记着上回的")
	game.base().hire_again()
	t.eq(game.base().hired_ids(), [&"cartographers"], "【沿用上次】")
	_close(game)


static func frame_rescue(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 随行救护走一趟：不用带口粮，每个休息点帮一次")
	var game = _game(root, {"greylamp": 25})
	var setup = _setup(game)
	t.check(setup.hire(&"greylamp"), "选随行救护")
	t.check(not setup.can_depart().contains(Names.of(game.flow.items.get_def(&"ration"))), "没带口粮也能走")
	var run := _depart(t, game, setup)
	var rests: Array = run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"rest" and id != run.travel.current_id)
	t.check(rests.size() >= 2, "图上有两处休息点")
	var m := SpecialtyModule.of(run)
	for i in 2:
		var here := run.map.get_node(rests[i])
		t.check(run.hooks.rescue_ready(here, &"extract") and run.hooks.rescue_give(here, &"extract"), "第 %d 处：帮了" % (i + 1))
		t.eq(NodeEvents.effective_type(run.map.get_node(int(m.hints[0]["to"]))), &"extract", "指的是撤离点")
		t.eq(m.hints.size(), 1, "只留最新问来的")
		t.check(not run.hooks.rescue_ready(here, &"rest"), "同一处只有一次")
	var other := run.map.get_node(run.map.node_ids().filter(func(id: int) -> bool: return NodeEvents.effective_type(run.map.get_node(id)) != &"rest")[0])
	t.check(not run.hooks.rescue_ready(other, &"extract"), "别的点没有")
	_close(game)


static func frame_rest_options(t: TestCase, root: Window) -> void:
	t.begin("FACTION-01 · 休息点的选项：带着专精第一次到就有两条，选完得 1 份口粮；不带专精没有")
	var game = _game(root, {"greylamp": 25})
	var flow: GameFlow = game.flow
	var def: EventDef = flow.event_defs[&"rest_default"]
	for with in [false, true]:
		var setup = _setup(game)
		if with:
			setup.hire(&"greylamp")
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
			t.check((run.board.items() + run.storage.items()).any(func(i: ItemInstance) -> bool: return i.def.id == &"ration"), "得了口粮")
			t.check(not NodeEvents.rest_part_used(run.map.get_node(id), &"rest"), "不算用掉休息")
		run.fail(&"time_out")
		flow.resume()
		flow.finish_result()
	_close(game)

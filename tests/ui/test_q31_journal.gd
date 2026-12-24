extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Journal := preload("res://ui/widgets/core_journal.gd")


static func frame_journal(t: TestCase, root: Window) -> void:
	for chapter in [&"clockwork_hourglass", &"free_mode"]:
		var samples := []
		for skip in [true, false]:
			var game = Setup._game(root, "core25")
			_trip(t, game, chapter, skip, samples)
			game.free()
			S.cleanup("core25")
		t.check(samples.size() == 2 and samples[0] == samples[1], "正常播放与跳过同果")


static func _trip(t: TestCase, game, chapter: StringName, skip: bool, samples: Array) -> void:
	t.begin("Q31 " + String(chapter))
	var f: GameFlow = game.flow
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == chapter:
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(12 if chapter == &"clockwork_hourglass" else 0)
	s.set_run_seed(5)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	if not S.depart(s):
		t.check(false, "出发")
		return
	var run := f.run
	S.skip_opening_pick(game.base(), run)
	run.player_baseline = CombatantBaseline.with_hp(10000)
	var core := Q._core(run)
	print("J25 ", run.chapter.id, " ", run.difficulty_id, " spawn=", run.travel.current_id, " core=", core.id, " items=", run.board.items().map(func(it):return it.def.id))
	var item := ItemInstance.create(f.items.get_def(&"chana"))
	t.check(run.storage.admit(item) and run.equip(item.uid), "刹那")
	var sword := ItemInstance.create(f.items.get_def(&"shortsword"))
	t.check(run.storage.admit(sword) and run.equip(sword.uid), "短剑")
	run.stepped.connect(func(at, _why): print("J25 step ", at, " ", run.map.get_node(at).type))
	if not _walk(f, core.id) or f.screen != GameFlow.Screen.PREBATTLE:
		print("J25 stuck ", f.screen, " ", run.travel.current_id)
		t.check(false, "到核心")
		return
	t.check(run.core_encounter.is_empty() and f.meta.core_journal.is_empty(), "未开战不登记")
	if chapter == &"clockwork_hourglass":
		run.player_baseline = CombatantBaseline.with_hp(1)
	var fights: Array[BattleResult] = []
	run.events.battle_finished.connect(func(_n, result, _w): fights.append(result))
	t.check(f.start_battle(), "开战")
	var record := run.core_encounter.duplicate()
	var report := fights[0]
	var block := 0
	for ev in report.log:
		if ev.side == 1 and ev.name == BattleEvent.DAMAGE:
			block = maxi(block, ev.get_int(&"block"))
	print("J25 winner=", report.winner, " facts=", record, " actual block=", block, " actions=", run.travel.clock.total)
	t.check(not record.is_empty() and record.get("block", 0) == block, "实战格挡")
	var snap := [ItemInstance._next_uid, run.travel.clock.total, run.intel_seen.duplicate(), run.tally.duplicate()]
	var last := run.events.last_battle.duplicate()
	last.erase("battle_id")
	t.eq(CoreEncounter.observe(chapter, core, last, report), record, "诊断编号可空")
	for bad in [{"smite":true}, {"type":"hunter"}, {"type":"elite"}, {"node":-1}, {"content":{}}, {"enemy":null}]:
		t.check(CoreEncounter.observe(chapter, core, last.merged(bad, true), report).is_empty(), "排除错误归属")
	t.eq([ItemInstance._next_uid, run.travel.clock.total, run.intel_seen, run.tally], snap, "不动编号、行动、侦察与战果")
	var screen = game.overlay()
	screen._end_intro()
	var view: BattleView = screen.view()
	if skip:
		view.skip_to_end()
	else:
		for i in 3000:
			if screen.verdict_shown():
				break
			view._process(0.1)
	t.check(screen.verdict_shown() and view.ended_by_jump == skip, "看到结局")
	if skip and chapter == &"free_mode":
		t.check(f.meta.core_journal.is_empty(), "首胜检查点不早记")
		t.check(f.save_and_quit() and f.continue_run(), "从战后存退")
		run = f.run
		t.eq(run.core_encounter, record, "续玩保留见闻")
	else:
		screen.proceed()
	S.settle(f)
	print("J25 after ", f.screen, " ", f.meta.core_journal, " ", run.boss_cleared)
	t.check(f.result != null, "局终")
	if f.result == null:
		return
	t.eq(f.meta.core_clears.has(chapter), chapter == &"free_mode", "首胜独立")
	if chapter == &"clockwork_hourglass":
		t.check(not f.result.is_extracted() and record.has("poison") and record.has("bleed"), "战败只记见闻")
	var cargo := run.board.items().map(func(it):return String(it.def.id))
	cargo.sort()
	print("J25 outcome ", chapter, " skip=", skip, " coins=", f.meta.funds, " first=", f.meta.core_clears, " cargo=", cargo, " events=", report.log.size())
	samples.append([record, report.winner, report.log.size(), f.meta.funds, f.meta.core_clears.duplicate(), cargo, run.travel.clock.total])
	f.finish_result()
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	print("J25 journal ", Journal.entries(f), " funds=", f.meta.funds, " clear=", f.meta.core_clears)
	t.check(camp._journal_page.visible and Journal.entries(f).size() == 1, "回营图鉴")
	camp.show_codex_filter("all")
	t.check(camp._item_page.visible and not camp._journal_page.visible, "返回物品")
	var saved := MetaSave.read(f.items, f.meta_path)
	t.eq(saved.core_journal, f.meta.core_journal, "读回")
	f.meta = saved
	var history := saved.core_journal.duplicate(true)
	var reopened := preload("res://tests/ui/test_base_warehouse_178.gd")._screen(f, game.get_tree().root)
	reopened.open_shelf("codex")
	reopened.show_codex_filter("cores")
	t.check(reopened._journal_page.visible and Journal.entries(f).size() == 1, "重读后图鉴可查")
	reopened.free()
	f.result = null
	f._settled = false
	run.core_encounter = {"chapter":String(chapter), "enemy":record.enemy, "block":1}
	f._settle_run()
	t.eq(saved.core_journal, history, "重复结算不覆写")
	f.new_run()
	var setup = game.base()
	setup.next_page()
	setup.next_page()
	setup.set_run_seed(5)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	t.check(S.depart(setup) and f.run.core_encounter.is_empty(), "新局无旧暂记")
	t.check(Journal.entries(f).size() == 1 and saved.core_journal == history, "新局不清历史")


static func _walk(f: GameFlow, target: int) -> bool:
	var run := f.run
	var path := {target:target}
	var queue := [target]
	while not queue.is_empty():
		var at := int(queue.pop_front())
		for n in run.map.neighbors(at):
			if not path.has(n) and run.map.get_node(n).type != &"extract":
				path[n] = at
				queue.append(n)
	while not run.is_over() and path.has(run.travel.current_id):
		var next := int(path[run.travel.current_id])
		if next == target:
			return S.walk_to(f, target, GameFlow.Screen.PREBATTLE)
		if not f.step_to(next):
			break
		S.settle(f)
	return false


static func run_history(t: TestCase) -> void:
	t.begin("Q31 旧档、重遇、未接敌撤离")
	var c := Q.Nodes._content()
	var f := S.flow(c, "q31unseen")
	var old := f.meta.to_dict()
	t.check(not old.has("core_journal") and MetaState.from_dict(old, c.items).core_journal.is_empty(), "旧档不猜身份")
	var facts := {"chapter":"free_mode", "enemy":"warden", "block":90000}
	var first := CoreEncounter.merge({}, facts)
	facts.erase("block")
	var newer := CoreEncounter.merge(first, facts)
	t.check(first.free_mode.warden.has("block") and not newer.free_mode.warden.has("block"), "不合并过时观测")
	t.check(CoreEncounter.journal({"free_mode":{"wrong":facts}}).is_empty(), "键值冲突")
	var run := f.begin(c.chapter, Q.Nodes._kit(c), 5)
	f.pick_spawn(run.map.entry_ids[0])
	var core := Q._core(run)
	NodeTooltip.text_for(run, run.chapter, core)
	t.check(not Q._read(t, run, core).is_empty() and run.core_encounter.is_empty(), "仅查看")
	var near := MapNavigator.nearest_of_type(run.map, run.travel.current_id, &"extract")
	t.check(S.walk_to(f, int(near.id), GameFlow.Screen.EVENT) and f.extract(), "未接敌撤离")
	t.check(f.meta.core_journal.is_empty(), "另一档仍空")
	S.cleanup("q31unseen")

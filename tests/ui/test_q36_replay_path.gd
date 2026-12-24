extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_path(t: TestCase, root: Window) -> void:
	t.begin("Q36 实战事实 → 战记 → 地图重开 → 撤离")
	var old: Variant = BattleDiagnostics.enabled
	var archive := BattleArchive.enabled
	BattleArchive.enabled = false
	BattleDiagnostics.enabled = false
	var samples := []
	for skip in [false, true]:
		var prefix := "q36skip" if skip else "q36play"
		ItemInstance.reset_uid_counter()
		var game = Setup._game(root, prefix)
		var f: GameFlow = game.flow
		f.slots = SaveSlots.new("user://" + prefix)
		f.slot = 1
		f.settings.battle_trace = false
		f.meta.reactions_seen = [&"fire_ice"] as Array[StringName]     # 「第一次出反应」的讲解会停住回放，这里当它看过了
		_trip(t, game, skip, samples)
		game.free()
		S.cleanup(prefix)
		RunReplays.keep_only("user://" + prefix + "/1", "")
	BattleDiagnostics.enabled = old
	BattleArchive.enabled = archive
	t.check(samples.size() == 2 and samples[0] == samples[1], "两路一致")


static func _trip(t: TestCase, game, skip: bool, samples: Array) -> void:
	var f: GameFlow = game.flow
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(5)
	s.pick_spawn(s.preview().entry_ids()[0])
	if not S.depart(s):
		t.check(false, "出征")
		return
	var r := f.run
	t.check(not BattleDiagnostics.on() and not BattleArchive.enabled, "诊断与内部存档关闭")
	print("Q36 diagnostics=", BattleDiagnostics.on(), " archive=", BattleArchive.enabled, " trace_info_empty=", r.events.trace_info.is_empty())
	S.skip_opening_pick(game.base(), r)
	r.player_baseline = CombatantBaseline.with_hp(10000)
	for id in [&"round_shield", &"shortsword"]:
		var inst := ItemInstance.create(f.items.get_def(id))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "装备" + String(id))
	var fights: Array[BattleResult] = []
	r.events.battle_finished.connect(func(_n, rep, _w): fights.append(rep))
	game.base().step(8)
	var pre = game.overlay()
	if pre == null or f.screen != GameFlow.Screen.PREBATTLE or not pre.start_battle():
		t.check(false, "开战")
		return
	var screen = game.overlay()
	screen._end_intro()
	var view: BattleView = screen.view()
	var report := fights[0]
	var events := report.log.map(func(e):return e.to_dict())
	var before: Dictionary = r.events.last_battle.before
	var after := r.events.state_brief()
	if skip:
		view.skip_to_end()
	else:
		for i in 3000:
			if screen.verdict_shown():
				break
			view._process(0.1)
	t.check(screen.verdict_shown() and view.ended_by_jump == skip, "到达结局")
	var box := view.facts_box()
	var facts := box.facts()
	print("Q36 skip=", skip, " events=", events.size(), " hash=", JSON.stringify(events).sha256_text(), " winner=", report.winner, " before=", before, " after=", after, " facts=", facts)
	var index := facts.find_custom(func(x):return x.kind == PostBattleFacts.BLOCK and x.uid > 0)
	if index < 0 or facts.size() > 2:
		t.check(false, "没有可查格挡")
		return
	var fact: Dictionary = facts[index]
	var ev: BattleEvent = report.log[fact.event]
	t.check(ev.time == fact.at and ev.get_int(DamageResolver.BLOCK_UID) == fact.uid and ev.name == BattleEvent.DAMAGE, "来源和时刻")
	box.buttons()[index].pressed.emit()
	var book: ReplayBookScreen = game.replays()
	if book == null:
		t.check(false, "点击事实未打开战记")
		return
	var path := RunReplays.path_of(f.replays_dir(), 1)
	t.eq(book.current_path(), path, "同一场")
	var doc := RunReplays.read(path)
	var disk := BattleResult.from_dict(doc.result, f.buff_defs)
	var raw: BattleEvent = disk.log[fact.event]
	var total := 0
	for hit in disk.log:
		if hit.name == BattleEvent.DAMAGE and hit.side == 0 and hit.get_int(DamageResolver.BLOCK_UID) == fact.uid:
			total += hit.get_int(&"block")
	t.eq(StatMath.to_int(total), fact.value, "格挡合计")
	t.check(raw.time == fact.at and raw.get_int(&"block") == ev.get_int(&"block") and raw.side == 0, "落盘原始一击")
	var found := false
	for k in book._shown:
		var line: Dictionary = book._lines[k]
		if line.get("at") == fact.event and line.time == ev.time and line.side == 1:
			print("Q36 line=", line, " block=", ev.get_int(&"block"), " cursor=", book.view.now())
			found = true
	t.check(found and is_equal_approx(book.view.now(), StatMath.to_float(ev.time)), "命中行")
	t.eq(book.facts_box().facts(), facts, "同一事实")
	game.escape()
	screen.proceed()
	S.settle(f)
	var state := _state(f)
	print("Q36 map ", state)
	game.base().hud_part(&"replays_button").pressed.emit()
	book = game.replays()
	if book == null or book.entries().size() != 1:
		t.check(false, "地图打开")
		return
	book._list.get_child(0).pressed.emit()
	t.eq(book.current_path(), path, "地图重选同场")
	t.eq(book.facts_box().facts(), facts, "重开事实")
	game.escape()
	t.check(game.replays() == null and state[0] == 1, "关闭后仅一场")
	t.eq(_state(f), state, "查看无副作用")
	var goal := -1
	for id in r.map.node_ids():
		var node := r.map.get_node(id)
		if NodeEvents.effective_type(node) == &"extract" and PaidExtracts.fee_of(node) == 0:
			goal = id
			break
	r.stepped.connect(func(at, _why):print("Q36 step ", at))
	var reached := goal >= 0 and S.walk_to(f, goal, GameFlow.Screen.EVENT)
	print("Q36 goal=", goal, " reached=", reached, " at=", r.travel.current_id, " screen=", f.screen)
	if not reached or not f.extract():
		t.check(false, "撤离")
		return
	var cargo := f.meta.board.items().map(func(i):return String(i.def.id)) if f.meta.board != null else []
	cargo.sort()
	print("Q36 exit ", goal, " cargo=", cargo, " funds=", f.meta.funds, " runs=", f.meta.runs)
	t.check(f.last_absorbed.funds == f.meta.funds and f.last_absorbed.items == cargo.size(), "入账匹配")
	t.check(f.result.is_extracted() and f.meta.runs == 1, "仅结算一次")
	samples.append([events, report.winner, before, after, facts, state, cargo, f.meta.funds])


static func _state(f: GameFlow) -> Array:
	var r := f.run
	return [RunReplays.count(f.replays_dir()), r.events.state_brief(), r.board.items().map(func(i):return i.def.id), r.travel.current_id, r.current_node().is_visited()]

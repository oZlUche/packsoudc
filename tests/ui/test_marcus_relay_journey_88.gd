extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_relay(t: TestCase, root: Window) -> void:
	t.begin("整队与接力正式选牌、续玩、开战与撤离")
	var prefix := "marcus_relay_88"
	S.cleanup(prefix)
	var game: Variant = Setup._game(root, prefix, false)
	_play(t, game, &"marcus")
	game.free()
	S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName) -> void:
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.funds = 300
	f.meta.grant_unlock(&"ascension_3")
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ch := f.character_of(id)
	t.check(ch != null and ch in s._characters, "可选 %s" % id)
	if ch == null or ch not in s._characters:
		return
	var index: int = s._characters.find(ch)
	s.choose_character(index)
	s.choose_preset(-1)
	s.show_page(1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.choose_difficulty(3)
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		t.check(false, "无法正式出征 %s" % id)
		return
	var r := f.run
	t.eq(r.character_id, id, "出征角色")
	var lv := LevelModule.of(r)
	const Pick := preload("res://tests/ui/test_roles_80.gd")
	const FORMATION := &"card_marcus_formation"
	const RELAY := &"card_marcus_relay"
	const ROTATION := &"card_marcus_relay_rotation"
	t.check(not lv.eligible(ROTATION), "未持接力时不可选轮番上阵")
	t.check(not lv.card_text(RELAY).contains("普通选牌已用完"), "仍有普通选择时不误报")
	var picks_before := lv.picks_done
	lv.picks_done = lv.rules().level_cap - 1
	t.check(lv.card_text(RELAY).contains("普通选牌已用完"), "末次普通选择后预告无法取得次生牌")
	lv.picks_done = picks_before
	t.check(not MarcusBattle.of(r.compile_player()).team.has("relay"), "未取得时不开接力")
	Pick._take(t, game, lv, FORMATION)
	Pick._take(t, game, lv, RELAY)
	t.check(not lv.eligible(FORMATION) and not lv.eligible(RELAY), "质变取得后退出候选")
	for rank in range(1, 6):
		for _attempt in 15:
			if lv.pending() <= 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if not lv._next_is_qual():
				break
			if not lv.offer().is_empty():
				lv.pick(0)
		var slot := S.offer_slot(lv, ROTATION)
		t.check(slot >= 0, "持有接力后普通升级必出轮番上阵")
		if slot < 0:
			return
		var panel := LevelPickPanel.new(lv)
		game.add_child(panel)
		panel.choose(slot)
		panel.free()
		t.eq(lv.count_of(ROTATION), rank, "普通选牌领取轮番上阵第%d层" % rank)
	t.check(not lv.eligible(ROTATION), "五层后不再入池")
	for i in 3:
		var knife := ItemInstance.create(r.items.get_def(&"knife"))
		t.check(r.board.try_add(knife), "装入同名但不同实例的匕首")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	lv = LevelModule.of(f.run)
	t.eq(lv.count_of(FORMATION), 1, "续玩持有整队")
	t.eq(lv.count_of(RELAY), 1, "续玩持有接力")
	t.eq(lv.count_of(ROTATION), 5, "续玩持有轮番上阵")
	var spec := f.run.compile_player()
	t.eq(MarcusBattle.of(spec).team.get("rotation_relay", 0), 5, "出战编译轮番上阵档位")
	t.check(MarcusBattle.of(spec).team.get("formation", false) and MarcusBattle.of(spec).team.get("relay", false), "出战编译同时启用两张")
	var foe := CombatantSpec.new()
	foe.max_hp = StatMath.from_float(1000.0)
	foe.baseline = StatSet.new()
	var result := BattleSim.run(spec, foe, RandomNumberGenerator.new(), 0.76)
	var control := f.run.compile_player()
	MarcusBattle.of(control).team.erase("rotation_relay")
	var without_rotation := BattleSim.run(control, foe, RandomNumberGenerator.new(), 0.76)
	var first_volley := _fired_by_kind(without_rotation, &"auto")
	var advanced := _fired_by_kind(result, &"auto")
	t.eq(first_volley.size(), 3, "未持轮番上阵时三件各自主一次")
	t.eq(advanced.size(), 5, "实战中仅两件在原冷却前再次出手")
	if advanced.size() == 5:
		t.eq(advanced.slice(3), advanced.slice(1, 3), "第二、第三件在同拍按原顺序再次出手")
	t.eq(_fired_by_kind(result, &"extra").size(), 1, "正式编译的首轮只追加一次")
	var advances := result.log.filter(func(event: BattleEvent) -> bool:
		return event.name == BattleEvent.EFFECT_RESOLVED and event.get_name(&"effect") == &"marcus_relay_rotation"
	)
	t.eq(advances.size(), 2, "回放只记录实际推进的两件武器")
	lv.paused = true
	t.check(not MarcusBattle.of(f.run.compile_player()).team.get("relay", false), "暂停停用接力")
	t.eq(MarcusBattle.of(f.run.compile_player()).team.get("rotation_relay", 0), 0, "暂停停用轮番上阵")
	lv.paused = false
	Roles._extract(t, game, f)


static func _fired_by_kind(result: BattleResult, kind: StringName) -> Array[int]:
	var fired: Array[int] = []
	for event in result.log:
		if event.side == 0 and event.name == BattleEvent.ITEM_FIRED and event.payload.get("kind") == kind:
			fired.append(int(event.payload.get("uid", 0)))
	return fired

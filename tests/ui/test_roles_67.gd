extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"astrologer", &"mechanist"]:
		t.begin("机关传动组与连星 %s" % id)
		var prefix := "roles67_%s" % id
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, id)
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

	var keys := ["train", "cogs", "shift", "amplify"] if id == &"mechanist" else ["sequence"]
	for key in keys:
		var card := StringName("card_%s_%s" % [id, key])
		if key == "train":
			t.check(not lv.eligible(&"card_mechanist_cogs"), "无传动不出齿轮组")
		if key == "cogs":
			t.check(not lv.eligible(&"card_mechanist_amplify"), "仅传动不出增幅")
		var special := lv.rules().is_qual(card)
		for i in 15:
			if lv.pending() <= 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if lv._next_is_qual() == special:
				break
			if not lv.offer().is_empty():
				lv.pick(0)
		preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		t.eq(lv.count_of(StringName("card_%s_%s" % [id, key])), 1, "续玩保留 %s" % key)
	var copy := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
	copy.character = r.character
	if id == &"mechanist":
		var spec := copy.compile_player()
		for key in keys:
			t.eq(MechanistBattle.of(spec).cards.get(key, 0), 1, "层数进入驱动 %s" % key)
	else:
		_sequence(t, copy, game)
	copy.dispose()
	Roles._extract(t, game, f)


static func _sequence(t: TestCase, r: RunState, game: Variant) -> void:
	var i := 0
	for kind in [&"rest", &"rest", &"rest", &"shop", &"event", &"shop", &"rest", &"shop", &"search"]:
		var n := MapNode.new()
		i += 1
		n.id = 999999 + i
		n.type = kind
		r.map.nodes[n.id] = n
		r.travel.entering.emit(MoveIntent.step(0, n.id, 1), true, true)
		r.map.nodes.erase(n.id)
	for k in ["orion", "libra", "traveler"]:
		t.check(AstrologerChart.sequence_ready(r, k), "成座 %s" % k)
	var loaded := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
	loaded.character = r.character
	for k in ["orion", "libra", "traveler"]:
		t.check(AstrologerChart.sequence_ready(loaded, k), "读档保留 %s" % k)
	loaded.dispose()
	var spec := r.compile_player()
	t.check(AstrologerBattle.of(spec).libra and AstrologerBattle.of(spec).orion, "两座带入战斗")
	t.check(AstrologerChart.sequence_ready(r, "libra"), "预览不扣")
	var node := MapNode.new()
	node.type = &"search"
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var session := SearchSession.new(node, r.node_rules.search, r.items, rng)
	session.sample_owner = weakref(r)
	session.search()
	t.eq(session.choices.size(), 2, "同池二选一")
	if session.choices.size() == 2:
		var chosen := session.choices[1]
		var before := session.found.size()
		t.check(not session.take_choice(&"fake"), "伪造无效")
		var view := preload("res://ui/game/container_screen.gd").new()
		view.flow = game.flow
		view.screen = GameFlow.Screen.SEARCH
		view.font = game.base().font
		game.add_child(view)
		view.open({"session": session})
		var row := view.find_child("SearchChoice", true, false)
		t.not_null(row, "正式搜索屏提供旅人座")
		if row != null:
			t.eq(row.get_child_count(), 2, "两项候选")
			row.get_child(1).pressed.emit()
			t.eq(session.found.back(), chosen, "按钮领取指定物品")
		view.free()
		t.check(not session.take_choice(chosen), "拒绝重领")
		t.eq(session.found.size(), before + 1, "只拿一件")
		t.check(not AstrologerChart.sequence_ready(r, "traveler"), "耗尽")


static func run_battle(t: TestCase) -> void:
	const A := preload("res://tests/battle/test_p04_call.gd")
	var weapon := A._def(A.DRIVER, [A._rule(OnSchedule.new(), 1.0, [A._hit()], [A._stamina(5.0), A._stamina(2.0, BattleStats.RES_MANA)])])
	var row := A._row([weapon])
	var ctx := A._ctx(row.board)
	var me := ctx.sides[0] as CombatantRuntime
	AstrologerBattle.of(me).orion = true
	AstrologerBattle.of(me).libra = true
	var hp := A._cur(ctx, BattleStats.RES_HP)
	DamageResolver.deal(ctx, me, StatMath.from_float(10.0))
	t.eq(A._cur(ctx, BattleStats.RES_HP), hp - 8, "首次存活回复已损两成")
	DamageResolver.deal(ctx, me, StatMath.from_float(10.0))
	t.eq(A._cur(ctx, BattleStats.RES_HP), hp - 18, "第二击不回复")
	A._run(ctx, 2.1)
	t.eq(A._count(A._fires(ctx), row.uids[0], "extra"), 1, "猎户只追加一次")
	t.eq(A._cur(ctx), 10, "两次自主各付五耐，追加免耐")
	t.eq(A._cur(ctx, BattleStats.RES_MANA), 14, "追加照付法力")
	var poor := A._ctx(row.board)
	AstrologerBattle.of(poor.sides[0]).orion = true
	A._put(poor, BattleStats.RES_MANA, 2.0)
	A._run(poor, 1.1)
	t.eq(A._count(A._fires(poor), row.uids[0], "extra"), 0, "法力不足不能追加")

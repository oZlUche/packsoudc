extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"astrologer", &"mechanist"]:
		t.begin("活扣和余晖 %s" % id)
		var prefix := "roles77_%s" % id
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
	S.fill_kit(t, r)
	var lv := LevelModule.of(r)
	if id == &"mechanist":
		S.skip_opening_pick(game.base(), r)
		t.check(not MechanistCase.can_evolve(lv), "未到5级")
		for i in 12:
			if lv.pending() == 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if MechanistCase.can_evolve(lv):
				break
			lv.pick(0)
		var box := MechanistCase.Roles.bag(r, &"gear_case")
		var uid := box.uid
		var before := lv.pending()
		var options := lv.offer()
		var panel := LevelPickPanel.new(lv)
		game.add_child(panel)
		for button in ["Evolve","CancelEvolution","Evolve","Active","Vertical"]:
			var btn := panel.find_child(button, true, false) as Button
			if btn == null or btn.disabled:
				t.check(false, "按钮不可用 " + button)
				panel.free()
				return
			btn.pressed.emit()
			if button == "CancelEvolution":
				t.eq(lv.offer(), options, "取消不重抽")
				t.eq(lv.pending(), before, "取消不扣")
		panel.free()
		t.eq(lv.pending(), before - 1, "只扣普通位一次")
		t.eq(box.def.rarity, 3, "升紫")
		t.eq(r.items.get_def(&"gear_case").rarity, 2, "共享模板仍蓝")
		t.check(not MechanistCase.evolve(lv, -1), "不重复取")
		if not f.save_and_quit() or not f.continue_run():
			t.check(false, "正式续玩")
			return
		r = f.run
		box = r.board.get_item(uid)
		t.eq(box.def.rarity, 3, "原匣续玩紫")
		t.eq(box.def.shape.cell_count(), 8, "主动区纵扩")
		var spec := r.compile_player()
		t.check(not MechanistBattle.of(spec).periods.is_empty(), "正式驱动")
		var fight := preload("res://tests/run/test_fight_70.gd")
		var result := fight._run(spec, fight._spec(1000 * StatMath.ONE), 6.0)
		t.check(result.duration > 0, "原匣战斗")
	else:
		t.check(not lv.eligible(&"card_astrologer_echo"), "需连星")
		var keys := ["sequence","echo"]
		for key in keys:
			var card := StringName("card_astrologer_" + key)
			for i in 15:
				if lv.pending() <= 0:
					lv.gain(lv.rules().cost_at(lv.level()), &"test")
				if lv._next_is_qual() == lv.rules().is_qual(card):
					break
				lv.pick(0)
			preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
		for i in 3:
			var n := MapNode.new()
			n.id = 999999 + i
			n.type = [&"rest", &"shop", &"search"][i]
			r.map.nodes[n.id] = n
			r.travel.entering.emit(MoveIntent.step(0, n.id, 1), true, true)
			r.map.nodes.erase(n.id)
		if not f.save_and_quit() or not f.continue_run():
			t.check(false, "成座续玩")
			return
		r = f.run
		for i in 3:
			var node := MapNode.new()
			node.type = &"search"
			node.id = 501 + i
			var rng := RandomNumberGenerator.new()
			rng.seed = 88 + i
			var session := SearchSession.new(node, r.node_rules.search, r.items, rng)
			session.sample_owner = weakref(r)
			session.search()
			t.eq(session.choices.size(), 2 if i < 2 else 0, "旅人分两次")
			if session.choices.size() == 2:
				t.check(session.take_choice(session.choices[0]), "选择奖励")
	Roles._extract(t, game, f)

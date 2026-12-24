extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"marcus", &"brutus", &"astrologer", &"scavenger"]:
		t.begin("普通专属联动 %s" % id)
		var prefix := "roles64_%s" % id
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
	if id == &"scavenger":
		var opening := LevelModule.of(r)
		t.check(not opening.eligible(&"card_scavenger_again"), "无回头捡不提供次生")
		preload("res://tests/ui/test_roles_63.gd")._take(t, game, opening, &"card_scavenger_return")
	S.skip_opening_pick(game.base(), r)
	var lv := LevelModule.of(r)
	var keys: Array = {
		&"marcus": ["fit", "combined", "rotation"],
		&"brutus": ["ration", "return_guard"],
		&"scavenger": ["again"],
		&"astrologer": ["constellation", "glimmer"],
	}[id]
	for key in keys:
		var cid := StringName("card_%s_%s" % [id, key])
		lv.gain(lv.rules().cost_at(lv.level()), &"test")
		var offers := lv.offer()
		var slot := offers.find(cid)
		t.check(slot >= 0, "正式候选 %s" % cid)
		if slot < 0:
			return
		var panel := LevelPickPanel.new(lv)
		game.add_child(panel)
		var specific := offers.filter(func(c): return lv.rules().card(c).has("character"))
		panel._select_page(1 + floori(specific.find(cid) / 4.0))
		panel.choose(slot)
		panel.free()
		t.eq(lv.count_of(cid), 1, "实际选牌 %s" % cid)
		t.check(not lv.card_text(cid).is_empty(), "牌面 %s" % cid)
	if id == &"brutus":
		for i in 4:
			r.travel.entering.emit(MoveIntent.step(i, i + 1, 1), true, true)
		t.eq(BrutusBattle.of(r.compile_player()).ration_pct, 6, "存前四步")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		var cid := StringName("card_%s_%s" % [id, key])
		t.eq(lv.count_of(cid), 1, "续玩保留 %s" % cid)
	print("roles64 ", id, " ", keys)
	if id == &"marcus":
		var spec := r.compile_player()
		for key in keys:
			t.eq(MarcusBattle.of(spec).team.get(key, 0), 1, "出战带入 %s" % key)
		var a := CombatantRuntime.from_spec(spec, 0)
		var b := CombatantRuntime.from_spec(spec, 1)
		MarcusBattle.of(a).team["rotation"] = 0
		t.eq(MarcusBattle.of(b).team.rotation, 1, "运行时互不污染")
	else:
		t.check(r.travel.entering.is_connected(r._role_arrival), "读档恢复抵达接线")
	if id == &"scavenger":
		Roles._scavenge(t, r)
	if id == &"brutus":
		t.eq(BrutusBattle.of(r.compile_player()).ration_pct, 6, "读档后仍有一份口粮")
		preload("res://core/run/brutus_road.gd").consume(r)
		preload("res://tests/run/road_64_checks.gd").check_run(t, r)
	if id == &"astrologer":
		preload("res://tests/run/test_star_64.gd").check_run(t, r)
	Roles._extract(t, game, f)

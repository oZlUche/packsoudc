extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_branches(t: TestCase, root: Window) -> void:
	for branch in ["parallel", "series"]:
		t.begin("传动进阶 %s" % branch)
		var prefix := "roles68_%s" % branch
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, &"mechanist", branch)
		game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName, branch: String) -> void:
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

	var keys := ["train", branch]
	for key in keys:
		var card := StringName("card_%s_%s" % [id, key])
		if key == "train":
			t.check(not lv.eligible(&"card_mechanist_cogs"), "无传动不出齿轮组")
			t.check(not lv.eligible(StringName("card_mechanist_" + branch)), "传动前关闭进阶")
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
		t.check(not MechanistRun.train_hint(copy).is_empty(), "正式预览有反馈")
		for key in keys:
			t.eq(MechanistBattle.of(spec).cards.get(key, 0), 1, "层数进入驱动 %s" % key)
		var other := &"card_mechanist_series" if branch == "parallel" else &"card_mechanist_parallel"
		t.check(not lv.eligible(other), "读档保留互斥")
		var saved := LevelModule.of(copy)
		saved.paused = true
		t.eq(MechanistBattle.of(copy.compile_player()).cards.get(branch, 0), 0, "暂停失效")
		saved.paused = false
		t.eq(MechanistBattle.of(copy.compile_player()).cards.get(branch, 0), 1, "恢复无需重选")
		var result := preload("res://tests/run/test_train_67.gd")._fight(4, 1, 20, true, branch)
		t.eq(result.spent, 8, "不增加费用")
		t.eq(result.hits, 3, "不增加次数")
		t.eq(result.damage, StatMath.from_float(216.0 if branch == "series" else 144.0), "单路一齿轮含增幅")
	copy.dispose()
	Roles._extract(t, game, f)

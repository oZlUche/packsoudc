extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"brutus"]:
		t.begin("信手投掷、连抛 %s" % id)
		var prefix := "roles76_%s" % id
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

	var keys := ["toss", "double_toss"]
	t.check(not lv.eligible(&"card_brutus_double_toss"), "无主牌不出连抛")
	if id == &"brutus":
		S.skip_opening_pick(game.base(), r)
	for key in keys:
		var card := StringName("card_%s_%s" % [id, key])
		var special := lv.rules().is_qual(card)
		for i in 15:
			if lv.pending() <= 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if lv._next_is_qual() == special:
				break
			if not lv.offer().is_empty():
				lv.pick(0)
		preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
	var ore := ItemInstance.create(r.items.get_def(&"iron_ore"))
	t.check(r.board.try_add(ore), "铁矿石装包")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		t.eq(lv.count_of(StringName("card_brutus_" + key)), 1, "存档牌层")
	var spec := r.compile_player()
	var fight := preload("res://tests/run/test_fight_70.gd")
	var actor := fight._spec(100 * StatMath.ONE)
	BrutusBattle.of(actor).toss = BrutusBattle.of(spec).toss
	var before := r.board.to_dict()
	var result := fight._run(actor, fight._spec(2 * ItemWeight.of(ore.def) * StatMath.ONE), 6.0)
	t.eq(result.winner, 0, "正式快照空手投掷击败目标")
	t.eq(result.duration, 4 * StatMath.ONE, "第4秒生效")
	t.eq(result.fired.size(), 0, "没有消耗实物")
	t.eq(r.board.to_dict(), before, "原盘未动")
	Roles._extract(t, game, f)
	t.eq(f.meta.warehouse.items().filter(func(it): return it.def.id == &"iron_ore").size(), 1, "撤离原物入库一次")

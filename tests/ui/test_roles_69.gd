extends RefCounted

const Amps := preload("res://tests/run/amp_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"brutus"]:
		t.begin("压舱、喘息、破釜沉舟 %s" % id)
		var prefix := "roles69_%s" % id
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

	var keys := ["breath", "weight", "last"]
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
	r.vitality.restore(r.vitality.maximum, &"test")
	t.eq(r.vitality.spend(1, &"test"), 1, "先耗一心")
	t.eq(r.vitality.restore(3, &"rest"), 1, "只算实际恢复")
	t.eq(r.vitality.restore(1, &"field_rest"), 0, "满心无额外奖励")
	t.eq(int(lv.god_state.get("brutus_breath", 0)), 1, "实得一心")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		t.eq(lv.count_of(StringName("card_%s_%s" % [id, key])), 1, "续玩保留 %s" % key)
	var copy := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
	copy.character = r.character

	t.eq(int(lv.god_state.get("brutus_breath", 0)), 1, "续玩保留喘息")
	var axes := ItemInstance.create(copy.items.get_def(&"berserker_twin_axes"))
	t.check(copy.board.try_add(axes), "放入四格双斧")
	var spec := copy.compile_player(true)
	t.check(BrutusBattle.of(spec).last, "破釜沉舟进入战斗")
	var found := false
	for item in copy.board.items():
		if item.def.id == &"berserker_twin_axes":
			found = true
			t.check(absf(float(Amps.by_item(spec, &"brutus_weight").get(item.uid, 0)) - BrutusRun.WEIGHT_PCT * ItemWeight.of_in(item, copy.board)) <= 0.5, "四格武器实际重量")
	t.check(found, "双斧进入编译")
	var saved := LevelModule.of(copy)
	saved.convert_faith(&"", &"sun")
	t.eq(int(saved.god_state.get("brutus_breath", 0)), 1, "改信保留已攒喘息")
	saved.convert_faith(&"sun", &"")
	t.eq(int(saved.god_state.get("brutus_breath", 0)), 1, "恢复无信不重发也不清空")
	saved.paused = true
	var muted := copy.compile_player(true)
	t.check(Amps.by_item(muted, &"brutus_weight").is_empty() and not BrutusBattle.of(muted).last, "暂停两项伤害增益")
	saved.paused = false
	t.eq(int(saved.god_state.get("brutus_breath", 0)), 1, "多次预览不扣")
	copy.hooks.before_battle(spec, copy.compile_player(true), &"battle")
	t.eq(int(saved.god_state.get("brutus_breath", 0)), 0, "正式开战扣一次")
	var after := copy.compile_player(true)
	t.eq(spec.baseline.ensure(BattleStats.MAX_ARMOR).base - after.baseline.ensure(BattleStats.MAX_ARMOR).base, roundi(spec.max_hp * 0.1), "只在首战增加最大生命一成的甲")
	copy.dispose()
	Roles._extract(t, game, f)

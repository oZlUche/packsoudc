extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_armor(t: TestCase, root: Window) -> void:
	t.begin("披坚正式升级、开战、读档与撤离")
	var prefix := "marcus_armor"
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
	S.skip_opening_pick(game.base(), r)
	var lv := LevelModule.of(r)
	lv.gain(lv.rules().cost_at(1) + 10, &"test")
	var slot := lv.offer().find(&"card_marcus_armor")
	print("offer ", lv.offer())
	t.check(slot >= 0, "升级出现披坚")
	if slot < 0:
		return
	var before := _armor(r)
	var panel := LevelPickPanel.new(lv)
	game.add_child(panel)
	panel._select_page(1)
	panel.choose(slot)
	panel.free()
	t.eq(lv.count_of(&"card_marcus_armor"), 1, "正式领取")
	var hp := r.compile_player().max_hp
	var expected := before + roundi(hp * 0.036)
	print("hp=", hp, " armor=", before, " -> ", _armor(r))
	t.eq(_armor(r), expected, "开战实甲")
	t.eq(_armor(r), expected, "再次编译不多算")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	print("resume hp=", f.run.compile_player().max_hp, " armor=", _armor(f.run))
	t.eq(f.run.compile_player().max_hp, hp, "读档生命一致")
	t.eq(_armor(f.run), expected, "读档仍生效")
	Roles._extract(t, game, f)


static func _armor(r: RunState) -> int:
	return CombatantRuntime.from_spec(r.compile_player(), 0).resources.current(BattleStats.RES_ARMOR)

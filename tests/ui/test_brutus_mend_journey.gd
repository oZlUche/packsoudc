extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_mend(t: TestCase, root: Window) -> void:
	t.begin("养伤正式升级、治疗、读档与撤离")
	var prefix := "brutus_mend"
	S.cleanup(prefix)
	var game: Variant = Setup._game(root, prefix, false)
	_play(t, game, &"brutus")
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
	var slot := lv.offer().find(&"card_brutus_mend")
	print("offer ", lv.offer())
	t.check(slot >= 0, "升级出现养伤")
	if slot < 0:
		return
	_check_heal(t, r, 10)
	var panel := LevelPickPanel.new(lv)
	game.add_child(panel)
	panel._select_page(1)
	panel.choose(slot)
	panel.free()
	t.eq(lv.count_of(&"card_brutus_mend"), 1, "正式领取")
	_check_heal(t, r, 11)
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	t.eq(LevelModule.of(f.run).count_of(&"card_brutus_mend"), 1, "续玩保留层数")
	_check_heal(t, f.run, 11)
	Roles._extract(t, game, f)


static func _check_heal(t: TestCase, r: RunState, points: int) -> void:
	var actor := CombatantRuntime.from_spec(r.compile_player(), 0)
	var hp := BattleStats.RES_HP
	var target := floori(actor.resources.maximum(hp) * 0.5) - StatMath.ONE
	actor.resources.change(hp, target - actor.resources.current(hp), &"fixture")
	t.eq(actor.resources.current(hp), target, "设定生命不受影响")
	var actual := actor.heal(null, 10 * StatMath.ONE)
	print("heal below half ", actual)
	t.eq(actual, points * StatMath.ONE, "低于半血的治疗")
	t.eq(actor.heal(null, 10 * StatMath.ONE), 10 * StatMath.ONE, "过半立即恢复原值")

extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_opening(t: TestCase, root: Window) -> void:
	t.begin("齐步正式选牌、读档与撤离")
	var prefix := "marcus_opening_84"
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
	const CARD := &"card_marcus_opening"
	const Pick := preload("res://tests/ui/test_roles_80.gd")
	t.eq(lv.count_of(CARD), 0, "初始未持牌")
	Pick._take(t, game, lv, CARD)
	t.eq(lv.count_of(CARD), 1, "正式领取齐步")
	var north := ItemInstance.create(r.items.get_def(&"knife"))
	var west := ItemInstance.create(r.items.get_def(&"knife"))
	t.check(r.board.place(north, Vector2i(3, 0)), "军功牌上方放匕首")
	t.check(r.board.place(west, Vector2i(2, 1)), "军功牌左侧放匕首")
	var compiled := r.compile_player().marcus_opening_directions
	t.eq(compiled.get(north.uid), 0, "正式编译识别上方武器")
	t.eq(compiled.get(west.uid), 3, "正式编译识别左侧武器")
	const Prebattle := preload("res://ui/game/prebattle_screen.gd")
	var spec := r.compile_player(true)
	t.eq(BattleContext.marcus_opening_preview(spec), [north.uid, west.uid], "战前顺序与定稿方位相同")
	var hint := Prebattle.marcus_opening_hint(r, spec)
	t.check(hint.contains("上") and hint.contains("左"), "战前提示两件方位")
	t.check(hint.find("上 ") < hint.find("左 "), "上方提示先于左方")
	t.check(r.board.remove(west.uid) != null, "移走左方武器")
	t.eq(Prebattle.marcus_opening_hint(r, r.compile_player(true)), "", "不再能齐步时即时隐藏")
	t.check(r.board.place(west, Vector2i(2, 1)), "移回军功牌左侧")
	t.eq(Prebattle.marcus_opening_hint(r, r.compile_player(true)), hint, "恢复布局后预览一致")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	t.eq(LevelModule.of(f.run).count_of(CARD), 1, "读档保留齐步")
	t.eq(f.run.compile_player().marcus_opening_directions, compiled, "读档重算方位相同")
	Roles._extract(t, game, f)

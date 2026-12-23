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
	t.check(not r.compile_player().marcus_team.has("relay"), "未取得时不开接力")
	Pick._take(t, game, lv, FORMATION)
	Pick._take(t, game, lv, RELAY)
	t.check(not lv.eligible(FORMATION) and not lv.eligible(RELAY), "质变取得后退出候选")
	for i in 3:
		var knife := ItemInstance.create(r.items.get_def(&"knife"))
		t.check(r.board.try_add(knife), "装入同名但不同实例的匕首")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	lv = LevelModule.of(f.run)
	t.eq(lv.count_of(FORMATION), 1, "续玩持有整队")
	t.eq(lv.count_of(RELAY), 1, "续玩持有接力")
	var spec := f.run.compile_player()
	t.check(spec.marcus_team.get("formation", false) and spec.marcus_team.get("relay", false), "出战编译同时启用两张")
	var foe := CombatantSpec.new()
	foe.max_hp = StatMath.from_float(1000.0)
	foe.baseline = StatSet.new()
	var result := BattleSim.run(spec, foe, RandomNumberGenerator.new(), 0.61)
	var extras := 0
	var autos := 0
	for event in result.log:
		if event.side != 0 or event.name != BattleEvent.ITEM_FIRED:
			continue
		if event.payload.get("kind") == "extra":
			extras += 1
		elif event.payload.get("kind") == "auto":
			autos += 1
	t.eq(autos, 3, "三个不同实例各自主一次")
	t.eq(extras, 1, "正式编译的首轮只追加一次")
	lv.paused = true
	t.check(not f.run.compile_player().marcus_team.get("relay", false), "暂停停用接力")
	lv.paused = false
	Roles._extract(t, game, f)

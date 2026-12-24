extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"brutus"]:
		t.begin("硬撑正式选牌、续玩、受伤与撤离 %s" % id)
		var prefix := "harden86_%s" % id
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

	const CARD := &"card_brutus_harden"
	const Pick := preload("res://tests/ui/test_roles_80.gd")
	t.check(not BrutusBattle.of(r.compile_player()).harden, "未选不生效")
	Pick._take(t, game, lv, CARD)
	t.eq(lv.count_of(CARD), 1, "正式领取硬撑")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	t.eq(LevelModule.of(r).count_of(CARD), 1, "续玩保留")
	var spec := r.compile_player()
	t.check(BrutusBattle.of(spec).harden, "正式战斗编译带入")
	var victim := CombatantRuntime.from_spec(spec, 0)
	var enemy := CombatantRuntime.from_spec(spec, 1)
	var ctx := BattleContext.create(victim, enemy, RandomNumberGenerator.new())
	var cap := victim.resources.maximum(BattleStats.RES_HP)
	var threshold := StatMath.mul(cap, StatMath.from_percent(20))
	DamageResolver.deal(ctx, victim, cap - threshold, DamageTypes.BLEED, 1, 0)
	var gain := StatMath.mul(cap - threshold, StatMath.from_percent(25))
	t.eq(victim.resources.current(BattleStats.RES_HP), threshold + gain, "伤害管线按已损回复")
	t.check(BrutusBattle.of(victim).harden_spent, "当场只触发一次")
	# 用同一出战方案构造两场，分别核重置和致死救回顺序。
	var next := CombatantRuntime.from_spec(r.compile_player(), 0)
	t.check(not BrutusBattle.of(next).harden_spent, "新战斗重新获得一次机会")
	var fresh_ctx := BattleContext.create(next, CombatantRuntime.from_spec(spec, 1), RandomNumberGenerator.new())
	DamageResolver.deal(fresh_ctx, next, cap - threshold, DamageTypes.BLEED, 1, 0)
	t.eq(next.resources.current(BattleStats.RES_HP), threshold + gain, "跨战再次触发")
	var survivor := CombatantRuntime.from_spec(spec, 0)
	BrutusBattle.of(survivor).burn = true
	var burn_ctx := BattleContext.create(survivor, CombatantRuntime.from_spec(spec, 1), RandomNumberGenerator.new())
	DamageResolver.deal(burn_ctx, survivor, cap, DamageTypes.BLEED, 1, 0)
	t.check(BrutusBattle.of(survivor).spent_life, "致死击由燃命处理")
	t.eq(survivor.resources.current(BattleStats.RES_HP), StatMath.mul(cap, StatMath.from_percent(32)), "燃命落在三成二")
	t.check(not BrutusBattle.of(survivor).harden_spent, "燃命未消费硬撑")
	Roles._extract(t, game, f)

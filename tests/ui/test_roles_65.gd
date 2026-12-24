extends RefCounted

const Amps := preload("res://tests/run/amp_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"mechanist", &"brutus", &"astrologer", &"marcus"]:
		t.begin("接续、蓄力、留有余力、卸肩、赴约、稳手、坚守 %s" % id)
		var prefix := "roles65_%s" % id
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
	var gear := id == &"mechanist"
	var keys: Array = {&"marcus": ["steady", "hold"], &"brutus": ["reserve", "unload"], &"mechanist": ["relay", "charge"], &"astrologer": ["appointment"]}[id]
	if not gear:
		S.skip_opening_pick(game.base(), r)
	for key in keys:
		var card := StringName("card_%s_%s" % [id, key])
		for i in 12:
			if lv.pending() <= 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if lv._next_is_qual() == gear:
				break
			if not lv.offer().is_empty():
				lv.pick(0)
		preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	var spec := r.compile_player()
	for key in keys:
		var card := StringName("card_%s_%s" % [id, key])
		t.eq(lv.count_of(card), 1, "续玩保留 %s" % card)
		if gear:
			t.eq(spec.gear_cards.get(key), 1, "出战带入 %s" % card)
			t.check(not lv.eligible(card), "质变不可重复")
	if id == &"marcus":
		t.eq(MarcusBattle.of(spec).hold, 1, "坚守传入")
		var sword := ItemInstance.create(r.items.get_def(&"knife"))
		t.check(r.board.place(sword, Vector2i(3, 0)), "军功牌上侧摆刀")
		t.eq(Amps.by_item(r.compile_player(), &"marcus_steady").get(sword.uid), 10, "贴牌带入首击")
		r.board.remove(sword.uid)
		t.check(r.board.place(sword, Vector2i(0, 0)), "移出军功牌")
		t.check(not Amps.by_item(r.compile_player(), &"marcus_steady").has(sword.uid), "移远取消")
		r.board.remove(sword.uid)
	if id == &"brutus":
		var rank_key := "card_brutus_reserve"
		lv.taken[rank_key] = 0
		var base_armor := r.compile_player().baseline.total_of(BattleStats.MAX_ARMOR)
		lv.taken[rank_key] = 1
		t.eq(spec.baseline.total_of(BattleStats.MAX_ARMOR) - base_armor, roundi(spec.max_hp * 0.005 * r.vitality.current), "当前心数护甲")
		t.eq(BrutusBattle.of(spec).unload_fp, StatMath.from_float(mini(r.carry_weight(), r.carry_capacity()) * 0.2), "实物负重带入")
	print("roles65 ", id, " ", keys)
	if gear:
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(r.compile_player(), 1), RandomNumberGenerator.new())
		ctx.overtime = OvertimeRules.or_default(null)
		BattleSim.run_context(ctx, 4.0)
		t.check(ctx.calls.any(func(rec): return rec.ok), "质变同持成功驱动")
	if id == &"astrologer":
		var saved := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
		_appointment(t, saved)
		saved.dispose()
	Roles._extract(t, game, f)


static func _appointment(t: TestCase, r: RunState) -> void:
	const Rules := preload("res://core/run/role_rules.gd")
	var cd := CountdownModule.of(r)
	t.check(cd != null and cd.has_countdown(), "有倒计时")
	if cd == null:
		return
	for dest in Rules.targets(r):
		if dest not in r.travel.available_moves():
			continue
		var path: Array[int] = [dest]
		var orig := ActionPreview.of(r, path)
		if orig.get(ActionPreview.COUNTDOWN, 0) <= 0 or not Rules.rechart(r, dest, 0):
			continue
		var adjusted := ActionPreview.of(r, path)
		t.eq(adjusted[ActionPreview.COUNTDOWN], 0, "赴约预览只退倒计时")
		t.eq(adjusted[ActionPreview.ACTIONS], orig[ActionPreview.ACTIONS], "普通行动照计")
		var left := cd.left()
		var start := r.travel.clock.total
		t.check(r.step_to(dest), "正式改星后首访")
		t.eq(cd.left(), left, "本步实付倒计时已退")
		t.check(r.travel.clock.total > start, "时钟仍推进")
		return
	t.check(false, "没有相邻付费改星点")

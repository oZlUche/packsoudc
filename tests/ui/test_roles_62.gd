extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"marcus", &"brutus"]:
		t.begin("行军与双手抡圆 %s" % id)
		var prefix := "roles62_%s" % id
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
	S.skip_opening_pick(game.base(), r)
	var lv := LevelModule.of(r)
	var axe := ItemInstance.create(r.items.get_def(&"berserker_twin_axes"))
	if id == &"marcus":
		axe.state[ItemInstance.WEIGHT_ADD_KEY] = 40 - ItemWeight.of(axe.def)
	if not r.board.try_add(axe):
		t.check(false, "装入四格武器")
		return
	var card := &"card_marcus_march" if id == &"marcus" else &"card_brutus_swing"
	var other := &"card_brutus_swing" if id == &"marcus" else &"card_marcus_march"
	lv.gain(lv.rules().cost_at(1) + 10, &"test")
	var slot := lv.offer().find(card)
	t.check(not lv.eligible(other), "角色隔离")
	t.check(slot >= 0, "升级出现对应牌")
	if slot < 0:
		return
	var initial := r.carry_weight()
	_check(t, r, axe.uid, initial, false)
	var panel := LevelPickPanel.new(lv)
	game.add_child(panel)
	panel._select_page(1)
	panel.choose(slot)
	panel.free()
	t.eq(lv.count_of(card), 1, "正式领取")
	_check(t, r, axe.uid, initial, true)
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	var saved := f.run
	t.eq(LevelModule.of(saved).count_of(card), 1, "读档保留")
	_check(t, saved, axe.uid, initial, true)
	var taken := LevelModule.of(saved).taken
	taken[String(card)] = 5
	t.check(not LevelModule.of(saved).eligible(card), "五层退出候选")
	taken[String(card)] = 1
	Roles._extract(t, game, f)


static func _check(t: TestCase, r: RunState, uid: int, initial: int, active: bool) -> void:
	var axe := r.board.get_item(uid)
	t.check(axe != null, "武器仍在")
	if axe == null:
		return
	if r.character_id == &"marcus":
		var w := ItemWeight.of_in_scaled(axe, r.board, r.buff_context().weight_pct)
		print("march weight ", w, " total ", r.carry_weight())
		t.eq(w, 30 if active else 32, "先操练再行军")
		t.eq(r.carry_weight(), initial - 2 if active else initial, "整包实际重量")
	else:
		var spec := r.compile_player()
		var actor := CombatantRuntime.from_spec(spec, 0)
		var rc := RuleContext.new()
		rc.owner = actor
		rc.battle = BattleContext.create(actor, CombatantRuntime.from_spec(spec, 1), RandomNumberGenerator.new())
		rc.runtime = RuleRuntime.create(AbilityRule.new(), uid)
		var cost := ResourceCost.new()
		for kind in [RuleEngine.KIND_AUTO, RuleEngine.KIND_CALL, RuleEngine.KIND_EXTRA]:
			rc.kind = kind
			var before := actor.resources.current(BattleStats.RES_STAMINA)
			var need := cost.need(rc)
			t.check(need > 0 and cost.can_pay(rc), "可付费")
			cost.pay(rc)
			var spent := before - actor.resources.current(BattleStats.RES_STAMINA)
			print("swing ", kind, " need ", need, " spent ", spent)
			t.eq(spent, need - roundi(0.08 * need) if active and kind == RuleEngine.KIND_AUTO else need, "只返自主实付")

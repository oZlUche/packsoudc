extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"brutus"]:
		t.begin("破甲回生、燃命、余烬 %s" % id)
		var prefix := "roles71_%s" % id
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, id)
		game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName, grit := false) -> void:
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

	var keys := ["burn", "ember", "recover"]
	if grit:
		keys.push_front("grit")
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
			if not lv.offer().is_empty():     # 凑次数的随手拿一张，别拿到要测的那几张
				lv.pick(maxi(0, lv.offer().find_custom(func(c: StringName) -> bool: return not keys.any(func(k: String) -> bool: return c == StringName("card_%s_%s" % [id, k])))))
		preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
	if grit:
		var cap := r.vitality.maximum
		r.vitality.set_max(cap - 1)
		r.vitality.set_max(cap)
		t.eq(BrutusBattle.of(r.compile_player(true)).grit_open, 0, "上限截断不计")
		r.vitality.spend(1, &"event")
		r.vitality.restore(1, &"heal")
		t.eq(BrutusBattle.of(r.compile_player(true)).grit_open, 4, "扣心后恢复不抵消")
		t.eq(BrutusBattle.of(r.compile_player(true)).grit_open, 4, "预览不消费")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		t.eq(lv.count_of(StringName("card_%s_%s" % [id, key])), 1, "续玩保留 %s" % key)
	var copy := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
	copy.character = r.character
	var pre := preload("res://ui/game/prebattle_screen.gd")
	var hint := pre.burn_hint(copy, &"battle", {"loss_cost": 1})
	t.check(hint.contains("32%"), "战前提示自动燃命")
	t.check(not pre.burn_hint(copy, &"battle", {"loss_cost": 0}).contains("32%"), "无风险战斗不提示扣心")
	var spec := copy.compile_player(true)
	t.check(BrutusBattle.of(spec).recover and BrutusBattle.of(spec).burn, "续玩两张质变均生效")
	if grit:
		t.eq(BrutusBattle.of(spec).grit, 1, "咬牙坚持一级")
		t.eq(BrutusBattle.of(spec).grit_open, 4, "续玩保留战外实付")
	t.eq(BrutusBattle.of(spec).ember, 1, "余烬一级")
	lv.paused = true
	var paused := r.compile_player(true)
	t.check(not BrutusBattle.of(paused).burn and not BrutusBattle.of(paused).recover and BrutusBattle.of(paused).ember == 0, "暂停三牌")
	lv.paused = false
	copy.player_baseline = CombatantBaseline.with_hp(1.0)
	var node := preload("res://tests/run/test_character_skills.gd")._battle_node(copy)
	if node != null:
		var before := copy.vitality.current
		var seen: Array[BattleResult] = []
		copy.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _w: bool): seen.append(res))
		var won := copy.events.fight_content(node, &"battle", node.content, null, 1)
		t.eq(seen.size(), 1, "正式战斗结算一次")
		if not seen.is_empty():
			t.check(BrutusBattle.of(seen[0]).spent_life and BrutusBattle.of(seen[0]).settled, "实际触发并支付")
			t.eq(copy.vitality.current, before - (1 if won else 2), "燃命与战败分别扣心")
			var lines := BattleNarrator.lines(BattleResult.from_dict(seen[0].to_dict()), ["A", "B"])
			var notices := lines.filter(func(line): return BattleNarrator.plain(line).contains("32%") and (BattleNarrator.plain(line).contains("余烬") or BattleNarrator.plain(line).contains("Embers")))
			t.eq(notices.size(), 1, "回放仅一次标明燃命和余烬")
			if grit:
				t.check(notices.size() == 1 and (BattleNarrator.plain(notices[0]).contains("咬牙坚持") or BattleNarrator.plain(notices[0]).contains("Grit")), "回放含咬牙坚持")
			var after := copy.vitality.current
			var snap := copy.events.last_battle
			BattleSim.run(snap.player, snap.enemy, RandomNumberGenerator.new())
			t.eq(copy.vitality.current, after, "模拟重演不再扣心")
			var again := preload("res://tests/run/test_p02_ledger.gd")._reload(copy)
			t.eq(again.vitality.current, after, "战后读档不再扣心")
			if grit:
				var road := preload("res://core/run/brutus_grit_road.gd")
				t.eq(BrutusBattle.of(snap.player).grit_open, 4, "战前实付随战斗快照保留")
				t.eq(road.pending(again.map.layout_meta), 0 if won else 4, "战败转下场，燃命不重复")
			again.dispose()
	else:
		t.check(false, "缺少实战节点")
	copy.dispose()
	Roles._extract(t, game, f)

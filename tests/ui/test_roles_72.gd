extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_retrofit(t: TestCase, root: Window) -> void:
	for branch in ["retrofit"]:
		t.begin("材料改装 %s" % branch)
		var prefix := "roles72_%s" % branch
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, &"mechanist", branch)
		game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName, branch: String) -> void:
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
	var keys := [branch]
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
	var hammer := r.board.remove(r.board.cell_uid(Vector2i.ZERO))
	t.check(hammer != null and hammer.def.id == &"ratchet_hammer", "取出棘轮锤")
	if hammer == null:
		return
	t.check(r.board.place(hammer, Vector2i(2, 0)), "棘轮锤移到右侧")
	var poison := ItemInstance.create(r.items.get_def(&"miasma_sac"))
	var gear := ItemInstance.create(r.items.get_def(&"brass_gear"))
	t.check(r.board.place(poison, Vector2i.ZERO), "瘴毒囊放左上")
	t.check(r.board.place(gear, Vector2i(0, 1)), "黄铜齿轮放左下")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	t.eq(lv.count_of(&"card_mechanist_retrofit"), 1, "续玩保留改装")
	var spec := r.compile_player()
	var material: Dictionary = MechanistBattle.of(spec).cards.get("materials", {})
	t.eq(material.get(poison.uid, ""), "poison", "毒料编译")
	t.eq(material.get(gear.uid, ""), "gear", "齿轮编译")
	lv.paused = true
	var disabled := r.compile_player()
	t.check(not MechanistBattle.of(disabled).cards.has("materials"), "暂停改装")
	lv.paused = false
	var actor := CombatantRuntime.from_spec(spec, 0)
	var target := CombatantRuntime.from_spec(disabled, 1)
	var ctx := BattleContext.create(actor, target, RandomNumberGenerator.new())
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 2.1)
	for uid in [poison.uid, gear.uid]:
		t.check(ctx.calls.any(func(rec): return rec.side == 0 and rec.callee == uid and rec.ok and rec.spent.is_empty()), "成功响应不额外耗耐")
		t.check(not ctx.calls.any(func(rec): return rec.side == 1 and rec.callee == uid and rec.ok), "对手关闭不响应")
		t.check(r.board.get_item(uid) != null, "战斗不消耗材料")
	t.check(target.stacks_of(&"poison") > 0, "目标实际中毒")
	Roles._extract(t, game, f)
	for key in [&"brass_gear", &"miasma_sac"]:
		t.eq(f.meta.warehouse.items().filter(func(it): return it.def.id == key).size(), 1, "材料撤离入库")


static func run_relay(t: TestCase) -> void:
	t.begin("改装黄铜齿轮既响应又中继")
	for branch in ["plain", "parallel", "series"]:
		var cards := {"train": 1, "materials": {1:"gear", 2:"gear", 3:"poison"}, "network": {}}
		cards[branch] = 1
		for uid in [1, 2, 3]:
			cards.network[uid] = {"edges": [uid + 1] if uid < 3 else [], "relay": 0.7 if uid < 3 else 0.0, "pos": Vector2i(uid, 0)}
		var hits: Array[int] = []
		var powers := {}
		preload("res://core/battle/gear_train.gd").send(cards, [1] as Array[int], 1.0, func(uid: int, power: float) -> bool:
			hits.append(uid)
			powers[uid] = power
			return true)
		t.eq(hits, [2, 3], "源件不重复，外齿轮响应并继续 " + branch)
		if branch != "series":
			t.check(is_equal_approx(float(powers.get(3, 0)), 0.49), "两件效率逐件相乘")

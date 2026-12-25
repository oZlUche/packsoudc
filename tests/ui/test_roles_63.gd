extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"mechanist", &"scavenger"]:
		t.begin("离合、空转回收、按捆卖 %s" % id)
		var prefix := "roles63_%s" % id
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
	S.fill_kit(t, r)
	var lv := LevelModule.of(r)
	var gear := id == &"mechanist"
	if gear:
		_take(t, game, lv, &"card_mechanist_clutch")
	S.skip_opening_pick(game.base(), r)
	lv.gain(lv.rules().cost_at(1) + 10, &"test")
	var card := &"card_mechanist_recycle" if gear else &"card_scavenger_bundle"
	_take(t, game, lv, card)
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	t.eq(lv.count_of(card), 1, "续玩保留专属")
	if gear:
		var spec := r.compile_player()
		t.eq(MechanistBattle.of(spec).cards.clutch, 1, "离合参与战斗")
		t.eq(MechanistBattle.of(spec).cards.recycle, 1, "回收参与战斗")
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(r.compile_player(), 1), RandomNumberGenerator.new())
		ctx.overtime = OvertimeRules.or_default(null)
		BattleSim.run_context(ctx, 2.0)
		t.check(ctx.calls.any(func(rec): return rec.ok), "同持成功驱动")
	else:
		t.eq(r.buff_context().bundle_rank, 1, "续玩报价上下文")
		var node := MapNode.new()
		node.type = &"shop"
		node.content_seed = 7
		r.events._open_shop(node, true)
		var session := r.events.current_shop
		t.eq(session.bundle_rank, 1, "实际开店读取等级")
		var bundle := preload("res://core/run/scavenger_bundle.gd")
		var item := ItemInstance.create(r.items.get_def(&"poison_vial"))
		t.check(r.board.try_add(item), "毒瓶入包")
		for i in 2:
			var extra := ItemInstance.create(item.def)
			t.check(r.storage.admit(extra), "同款入库")
			t.check(bundle.join(r, extra, r.storage, item, r.board), "实际打捆")
		t.eq(item.stack_count(), 3, "三件同摞")
		var base := ShopSession.sell_price_for(item.def, item, session.rules)
		var expected := floori(base * 1.1)
		t.check(expected > base, "加价可观测")
		var before := session.wallet.balance
		t.check(InventoryService.transfer_auto(r.board, item.uid, session.board), "同摞上桌")
		session.sync()
		t.eq(session.goods_right(), expected, "整摞报价")
		t.check(session.deal(), "实际成交")
		t.eq(session.wallet.balance - before, expected, "实际入账")
		print("bundle ", base, " -> ", session.wallet.balance - before)
		session.leave()
		Roles._scavenge(t, r)
	Roles._extract(t, game, f)


static func _take(t: TestCase, game: Variant, lv: LevelModule, card: StringName) -> void:
	t.check(lv.eligible(card), "候选资格 %s" % card)
	# 仅推进抽牌随机序号，不注入牌或持有记录。
	for i in 300:
		var slot := S.offer_slot(lv, card)
		if slot >= 0:
			var panel := LevelPickPanel.new(lv)
			game.add_child(panel)
			panel.choose(slot)
			panel.free()
			t.eq(lv.count_of(card), 1, "面板领取 %s" % card)
			return
		lv.offer_ids.clear()
	t.check(false, "未抽到 %s" % card)

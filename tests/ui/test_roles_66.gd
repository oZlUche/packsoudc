extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"mechanist", &"brutus", &"astrologer", &"scavenger"]:
		t.begin("负重组、择路、擒纵、破烂摊 %s" % id)
		var prefix := "roles66_%s" % id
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

	var keys: Array = {&"brutus": ["straps", "packer"], &"mechanist": ["shift", "escape"], &"astrologer": ["route"], &"scavenger": ["stall"]}[id]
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
			if not lv.offer().is_empty():
				lv.pick(0)
		preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		t.eq(lv.count_of(StringName("card_%s_%s" % [id, key])), 1, "续玩保留 %s" % key)
	var copy := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
	copy.character = r.character
	match id:
		&"mechanist":
			var spec := copy.compile_player()
			t.eq(MechanistBattle.of(spec).cards.escape, 1, "擒纵传入")
			t.eq(MechanistBattle.of(spec).cards.shift, 1, "前置保留")
		&"astrologer":
			_route(t, copy)
		&"brutus":
			var before := copy.carry_weight()
			var ore := ItemInstance.create(copy.items.get_def(&"iron_ore"))
			t.check(copy.board.try_add(ore), "铁矿石入袋")
			t.eq(copy.carry_weight(), before + 5, "六重矿石减一")
			ore.set_stone(true)
			t.check(copy.board.is_locked(ore.uid), "基石锁定")
			t.eq(preload("res://core/run/brutus_road.gd").discount(copy, []), 0, "锁定基石不可减重")
			ore.set_stone(false)
			copy.board.lock_all = true
			t.eq(preload("res://core/run/brutus_road.gd").discount(copy, []), 0, "棋盘锁定不减重")
			copy.board.lock_all = false
			var plated := copy.compile_player().baseline.total_of(BattleStats.MAX_ARMOR)
			LevelModule.of(copy).taken["card_brutus_straps"] = 0
			var regular := copy.compile_player().baseline.total_of(BattleStats.MAX_ARMOR)
			t.eq(plated - regular, StatMath.from_float(copy.carry_weight() * 0.1), "额外十个百分点")
		&"scavenger":
			_shop(t, copy)
	copy.dispose()
	if id == &"scavenger":
		_trade(t, game, f)
	else:
		Roles._extract(t, game, f)


static func _trade(t: TestCase, game: Variant, f: GameFlow) -> void:
	var r := f.run
	if not S.walk_to(f, 14, GameFlow.Screen.SHOP) or f.screen != GameFlow.Screen.SHOP:
		t.check(false, "到达商人")
		return
	var session := r.events.current_shop
	t.check(session.stall_offer_list().any(func(o): return not String(o.id).begins_with("scrap_")), "实际商店有零件可买")
	var view: Variant = game.overlay()
	var key: StringName = &""
	for offer in session.stall_offer_list():
		if String(offer.id).begins_with("scrap_"):
			key = offer.id
			if offer.def.cell_count() != 4:
				break
	print("商人摊位 ", session.stall_offers.keys(), " 买入 ", key)
	if key == &"":
		t.check(false, "至少一件废品")
		return
	view._select_stall(key)
	var count := session.stall_count(key)
	var coins := r.wallet.balance
	var price := session.stall_unit_price(key)
	if key != &"scrap_shield":
		view._buy_stall()
		t.eq([r.wallet.balance, session.stall_count(key)], [coins, count], "初始二乘二包不够，钱货不变")
	t.check(r.board.try_add(ItemInstance.create(r.items.get_def(&"bag_leather"))), "扩包")
	var trades := r.trades.size()
	var button: Button = view.find_child("BuyStall", true, false)
	t.not_null(button, "商店购买按钮")
	if button == null:
		return
	button.pressed.emit()
	t.eq(r.trades.size(), trades + 1, "实物成交一次")
	t.eq([r.wallet.balance, session.stall_count(key)], [coins - price, count - 1], "钱与货同时扣减")
	var bought := r.board.items().filter(func(it): return it.def.id == key)
	t.eq(bought.size(), 1, "获得一件实物")
	if bought.size() != 1:
		return
	var uid: int = bought[0].uid
	view.leave()
	t.check(r.compile_player().item_of(uid) != null, "废品进入出战编译")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "买后存退续玩")
		return
	r = f.run
	t.check(r.board.has_item(uid), "续玩保留原件")
	t.eq(r.wallet.balance, coins - price, "续玩不重复扣费")
	if not S.walk_to(f, 21, GameFlow.Screen.EVENT) or not f.extract():
		t.check(false, "买入后实走撤离")
		return
	t.check(f.result.is_extracted(), "拾荒撤离")
	t.eq(f.result.carried.filter(func(it): return it.def.id == key).size(), 1, "废品结算一次")


static func _route(t: TestCase, r: RunState) -> void:
	r.map.layout_meta["stars_used"] = 2
	t.eq(AstrologerChart.stars(r), 0, "用完常规机会")
	for i in 2:
		var n := MapNode.new()
		n.id = 999999 + i
		n.type = &"rest"
		r.map.nodes[n.id] = n
		r.travel.entering.emit(MoveIntent.step(0, n.id, 1), true, true)
		r.map.nodes.erase(n.id)
		t.eq(AstrologerChart.route_free(r), i == 1, "同类配对")
	var resumed := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
	var targets := AstrologerChart.targets(resumed)
	t.check(not targets.is_empty(), "零常规次数可改星")
	if not targets.is_empty():
		var dest := targets[0]
		t.check(not AstrologerChart.rechart(resumed, dest, -1), "非法选项不兑现")
		t.check(AstrologerChart.route_free(resumed), "免费保留")
		t.check(AstrologerChart.rechart(resumed, dest, 0), "改星成功")
		t.check(not AstrologerChart.route_free(resumed), "消耗一次")
		t.eq(resumed.map.layout_meta.stars_used, 2, "不占常规")
		t.check(resumed.map.get_node(dest).content.get("route_free", false), "免费标记")
	resumed.dispose()


static func _shop(t: TestCase, r: RunState) -> void:
	t.check(r.buff_context().scrap_stall, "破烂摊带入")
	t.check(r.board.try_add(ItemInstance.create(r.items.get_def(&"bag_leather"))), "增装皮革包")
	var expected := {&"scrap_sword": [&"metal_clasp", &"link_pin"], &"scrap_shield": [&"nail_keg"], &"scrap_armor": [&"tanned_leather", &"metal_clasp"]}
	for key in expected:
		t.check(key not in r.items.ids(), "废品不进普通池")
		var it := ItemInstance.create(r.items.get_def(key))
		t.check(r.board.try_add(it), "废品可放入")
		t.eq(ScavengerRun.products(r, it), expected[key], "拆分表 %s" % key)
		t.check(ScavengerRun.salvage(r, it.uid), "可拆分 %s" % key)
		t.check(not ScavengerRun.salvage(r, it.uid), "不能重复拆分")

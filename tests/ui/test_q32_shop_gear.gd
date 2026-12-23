extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func frame_gear32(t: TestCase, root: Window) -> void:
	t.begin("Q32 商店临时换装与原装撤离")
	var source: Variant = Fixture._game(root, "gear32_source", false)
	var owner: GameFlow = source.flow
	Support.pass_tutorials(owner)
	owner.meta.funds = 300
	t.check(owner.save_meta(), "保存起始营地")
	var snapshot := FileAccess.get_file_as_string(owner.meta_path)
	source.free()
	Support.cleanup("gear32_source")
	var results := []
	for buy in [false, true]:
		var prefix := "gear32_yes" if buy else "gear32_no"
		Support.cleanup(prefix)
		var paths := Support.paths(prefix)
		t.eq(AtomicFile.write(paths.meta, snapshot), OK, "同档起点")
		var game: Variant = load("res://ui/game/game.tscn").instantiate()
		game.save_path = paths.run
		game.meta_path = paths.meta
		game.settings_path = paths.settings
		root.add_child(game)
		var result := _play(t, game, buy)
		game.free()
		Support.cleanup(prefix)
		if result.is_empty():
			t.uncovered("未贯通两侧")
			return
		results.append(result)
	t.eq(results[0].start, results[1].start, "同档、同装备、同店同价")
	t.eq(results[0].funds - results[1].funds, results[1].price, "回营只差装备款")


static func _play(t: TestCase, game: Variant, buy: bool) -> Dictionary:
	var f: GameFlow = game.flow
	preload("res://tests/run/p04_formal.gd").hold_later(f.items)     # 固定种子的商店：后来才进随机池的道具先拿掉
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	s.choose_character(0)
	s.choose_preset(-1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not Support.depart(s):
		t.check(false, "出征")
		return {}
	var run := f.run
	Support.skip_opening_pick(game.base(), run)
	t.eq([run.run_seed, run.travel.current_id, run.wallet.balance, f.meta.funds], [2, 5, 100, 200], "正式携款")
	if not _enter(t, f):
		return {}
	var shop := run.events.current_shop
	var view: Variant = game.overlay()
	var stock := _stock(shop)
	var slot := stock.find(&"cleaver")
	if slot < 0:
		print("Q32 stock=", stock)
		t.check(false, "种子商店缺剁刀")
		return {}
	var item := shop.board.items()[slot] as ItemInstance
	var uid := item.uid
	var price := shop.tag_price(item)
	var fee := PaidExtracts.fee_of(run.map.get_node(21))
	var free := run.board.free_cell_count()
	var weight := run.carry_weight()
	var clock := run.travel.clock.total
	var start := [stock, price, fee, free, weight, clock, run.board.items().map(func(it): return it.def.id)]
	print("Q32 buy=", buy, " uid=", uid, " start=", start)
	t.check(price > 0 and price + fee <= run.wallet.balance, "价款及撤离费可付")
	t.check(shop.is_merchants(uid) and not run.board.has_item(uid), "货物归商人")
	if buy:
		if not view.take(uid) or not run.board.has_item(uid) or not view.deal():
			t.check(false, "取货入包并成交")
			return {}
		t.check(is_same(run.board.get_item(uid), item) and not shop.is_merchants(uid), "原实物成交")
		t.check(not view.take(uid), "不能再次取走")
	var count := int(buy)
	var cost := price * count
	var units := ItemWeight.of(item.def)
	var cells := item.cells().size()
	t.check(units > 0 and cells == 3, "剁刀有重量且占三格")
	view.leave()
	print("Q32 free=", run.board.free_cell_count(), " weight=", run.carry_weight(), " wallet=", run.wallet.balance, " time=", run.travel.clock.total)
	t.eq([run.board.free_cell_count(), run.carry_weight(), run.wallet.balance, run.travel.clock.total],
		[free - cells * count, weight + units * count, 100 - cost, clock], "占格计重、扣款、整理不耗时")
	t.eq(run.compile_player().item_of(uid) != null, buy, "正式战斗编译是否含剁刀")
	if not Support.walk_to(f, 21, GameFlow.Screen.EVENT) or not f.extract():
		t.check(false, "实走撤离")
		return {}
	var result := f.result
	t.check(result.is_extracted(), "撤离结算")
	t.eq(result.balance, 100 - cost - fee, "撤离余额")
	t.eq(result.carried.has(item), buy, "撤离携带原实物")
	game.base().to_step(2)
	game.base().store_all()
	var home := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	var stored := home.warehouse.items().filter(func(it): return it.def.id == &"cleaver")
	print("Q32 exit=21 fee=", fee, " home=", home.funds, " stored=", stored.map(func(it): return it.uid))
	t.eq(stored.size(), count, "入仓唯一")
	t.eq(home.funds, 300 - cost - fee, "回营读盘")
	if buy:
		t.check(is_same(f.meta.warehouse.get_item(item.uid), item) and home.warehouse.has_item(item.uid), "入仓换号后仍为原件")
	return {"start": start, "funds": home.funds, "price": price}


static func _enter(t: TestCase, f: GameFlow) -> bool:
	var ok := Support.walk_to(f, 14, GameFlow.Screen.SHOP) and f.screen == GameFlow.Screen.SHOP and f.run.events.current_shop != null
	t.check(ok, "走进商店")
	return ok


static func _stock(shop: ShopSession) -> Array:
	return shop.board.items().map(func(it): return it.def.id)

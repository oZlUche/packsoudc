extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func frame_restock(t: TestCase, root: Window) -> void:
	t.begin("Q12 机制树换货 · 研究、重访和撤离")
	var source: Variant = Fixture._game(root, "stock_source", false)
	var owner: GameFlow = source.flow
	Support.pass_tutorials(owner)
	owner.meta.funds = 300
	owner.meta.insight = 5
	owner.meta.commissions.grants["tech"] = true
	t.check(owner.upgrade_tech(&"bargain") and owner.save_meta(), "已有讨价")
	var snapshot := FileAccess.get_file_as_string(owner.meta_path)
	source.free()
	Support.cleanup("stock_source")
	var results := []
	for research in [false, true]:
		var prefix := "restock_yes" if research else "restock_no"
		Support.cleanup(prefix)
		var paths := Support.paths(prefix)
		t.eq(AtomicFile.write(paths.meta, snapshot), OK, "同档起点")
		var game: Variant = load("res://ui/game/game.tscn").instantiate()
		game.save_path = paths.run
		game.meta_path = paths.meta
		game.settings_path = paths.settings
		root.add_child(game)
		var result := _play(t, game, research)
		game.free()
		Support.cleanup(prefix)
		if result.is_empty():
			t.uncovered("未贯通两侧")
			return
		results.append(result)
	t.eq(results[0].stock, results[1].stock, "同店初始货品")
	t.eq(results[0].funds - results[1].funds, results[1].price, "回营只差换货费")


static func _play(t: TestCase, game: Variant, research: bool) -> Dictionary:
	var f: GameFlow = game.flow
	f.show_meta()
	game.base().show_tab("tech")
	var panel: Variant = game.base().tech_panel()
	if not panel.is_visible_in_tree() or not panel.show_tree(&"mechanism") or not panel.select(&"shop_refresh"):
		t.check(false, "科技入口")
		return {}
	t.eq(TechService.level(f.meta, &"shop_refresh"), 0, "起点未学")
	if research:
		panel.upgrade_button(&"shop_refresh").pressed.emit()
	var saved := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	var level := int(research)
	t.eq([saved.insight, saved.funds, TechService.level(saved, &"shop_refresh")], [4-2*level,300,level], "读盘核见识和等级")
	f.meta = saved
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
	print("Q12 research=",research," insight=",saved.insight," funds=",f.meta.funds," wallet=",run.wallet.balance," spawn=",run.travel.current_id)
	t.eq([run.run_seed,run.travel.current_id,run.wallet.balance,f.meta.funds], [2,5,100,200], "正常携款")
	if not _enter(t, f):
		return {}
	var shop := run.events.current_shop
	var view: Variant = game.overlay()
	var key: Variant = view.find_child("RefreshKey", true, false)
	var stock := _stock(shop)
	var price := shop.refresh_price()
	t.eq(shop.refreshes, level, "每店次数")
	t.check(price > 0 and not stock.is_empty(), "有价有货")
	print("Q12 shop=14 before=",stock," price=",price," key=",key != null)
	if research:
		if key == null or not key.is_visible_in_tree() or key.disabled:
			t.check(false, "研究后可按换货键")
			return {}
		t.eq(key.price, price, "价签")
		key.pressed.emit()
		t.check(key.disabled and stock != _stock(shop), "货变且机会用完")
	else:
		t.check(key == null, "未学不显示")
	var after := _stock(shop)
	var cost := price * level
	print("Q12 after=",after," refreshed=",shop.refreshed," wallet=",run.wallet.balance)
	t.eq([shop.refreshed,run.wallet.balance], [level,100-cost], "即时账目")
	t.check(not view.restock(), "拒绝无权或重复换货")
	t.eq([_stock(shop),run.wallet.balance], [after,100-cost], "拒绝不动货款")
	view.leave()
	if not Support.walk_to(f, 5) or not _enter(t, f):
		return {}
	shop = run.events.current_shop
	view = game.overlay()
	print("Q12 revisit 14 via 5 refreshed=",shop.refreshed," wallet=",run.wallet.balance)
	t.check(not view.restock(), "重访不能再刷")
	t.eq([shop.refreshed,_stock(shop),run.wallet.balance], [level,after,100-cost], "重访货架和账目")
	view.leave()
	var fee := PaidExtracts.fee_of(run.map.get_node(21))
	print("Q12 exit 21 fee=",fee)
	if not Support.walk_to(f, 21, GameFlow.Screen.EVENT) or not f.extract():
		t.check(false, "实走撤离")
		return {}
	var result := f.result
	t.check(result.is_extracted(), "撤离结算")
	t.eq([result.shop_refreshes,result.shop_refresh_coins,result.balance], [level,cost,100-cost-fee], "次数与费用")
	game.base().to_step(2)
	game.base().store_all()
	var home := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	print("Q12 result=",result.shop_refreshes," cost=",result.shop_refresh_coins," balance=",result.balance," home=",home.funds)
	t.eq([home.funds,home.insight,TechService.level(home,&"shop_refresh")], [300-cost-fee,4-2*level,level], "回营读盘")
	return {"stock":stock,"funds":home.funds,"price":price}


static func _enter(t: TestCase, f: GameFlow) -> bool:
	var ok := Support.walk_to(f, 14, GameFlow.Screen.SHOP) and f.screen == GameFlow.Screen.SHOP and f.run.events.current_shop != null
	t.check(ok, "走进商店")
	return ok


static func _stock(shop: ShopSession) -> Array:
	return shop.board.items().map(func(it): return it.def.id)

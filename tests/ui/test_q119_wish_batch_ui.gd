extends RefCounted

const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const Q := preload("res://tests/meta/test_q119_wish.gd")
const N := preload("res://tests/ui/test_node_screens.gd")
const S := preload("res://tests/run/flow_support.gd")
const ROPE := &"rope_coil"
const SHIELD := &"steel_round_shield"


static func _entry(plan: Dictionary, id: StringName) -> Dictionary:
	var rows: Array = plan.get("rows", []) as Array
	for raw: Variant in rows:
		var entry: Dictionary = raw as Dictionary
		if StringName(String(entry.get("id", ""))) == id:
			return entry
	return {}


static func frame_batch_summary(t: TestCase, root: Window) -> void:
	t.begin("Q119 正式集市 · 批量摘要、定位不代购、手动成交后重算")
	var f: GameFlow = W._flow()
	Q._open(f)
	var m: MetaState = f.meta
	var rope_def: ItemDef = f.items.get_def(ROPE)
	var shield_def: ItemDef = f.items.get_def(SHIELD)
	var rope_price: int = Market.price_of(f.market(), rope_def)
	var shield_price: int = Market.price_of(f.market(), shield_def)
	var screen = W._screen(f, root)
	screen.show_tab("market")
	var panel = screen.market_panel()
	panel.show_stall(&"goods")
	t.check(panel.set_wish(ROPE, 1), "从正式固定摊设置绳心愿")
	panel.show_stall(&"armor")
	t.check(panel.set_wish(SHIELD, 1), "从正式固定摊设置盾心愿")
	m.funds = rope_price + shield_price + 100
	m.warehouse = Warehouse.new(Vector2i(2, 2), 0, 1)
	panel._refresh_wishes()
	var summary: WishBatchSummary = panel.wish_list.batch_summary()
	t.check(summary.visible, "多心愿显示摘要")
	var batch: Dictionary = summary.shown_plan()
	t.check(int(batch.get("total_buyable", -1)) == 1, "2×2 空地只够先试算绳")
	var rows: Array = batch.get("rows", []) as Array
	var rope: Dictionary = _entry(batch, ROPE)
	var shield: Dictionary = _entry(batch, SHIELD)
	t.check(int(rope.get("buyable", 0)) == 1 and int(shield.get("buyable", -1)) == 0, "摘要按画面心愿行序试算")
	t.eq(String(shield.get("stop_reason", "")), "space", "摘要指出后项放不下")
	var locations: Array = rope.get("locations", []) as Array
	t.check(not locations.is_empty(), "可买项带摊位与货物定位")
	if not locations.is_empty():
		var loc: Dictionary = locations[0] as Dictionary
		var stall_id: StringName = StringName(String(loc.get("stall", "")))
		var slot: int = int(loc.get("slot", -1))
		var funds_before: int = m.funds
		var stock_before: Array = m.market_stock.duplicate(true)
		var uid_before: int = ItemInstance._next_uid
		panel.call("_on_wish_locate", stall_id, ROPE, slot)
		t.eq(panel.stall_id(), stall_id, "定位切到对应摊位")
		t.eq(m.funds, funds_before, "定位不扣钱")
		t.eq(m.market_stock, stock_before, "定位不改货架")
		t.eq(ItemInstance._next_uid, uid_before, "定位不分配编号")
	panel.show_stall(&"goods")
	var item_count: int = m.warehouse.item_count()
	var paid_before: int = m.funds
	t.eq(int(panel.buy_listed_n(ROPE, 1)), 1, "仍在原入口手动买一件")
	t.eq(m.warehouse.item_count(), item_count + 1, "实物入仓")
	t.eq(paid_before - m.funds, rope_price, "实扣现价")
	panel._refresh_wishes()
	var after: Dictionary = summary.shown_plan()
	var rope_after: Dictionary = _entry(after, ROPE)
	var shield_after: Dictionary = _entry(after, SHIELD)
	t.check(int(rope_after.get("remaining", -1)) == 0, "买后绳心愿已满足")
	t.eq(String(shield_after.get("stop_reason", "")), "space", "买后按当前事实重算盾的连续空间冲突")
	t.check(summary.visible and rows.size() == 2, "重算后摘要保持")
	screen.free()
	W._cleanup()


static func frame_return_batch(t: TestCase, root: Window) -> void:
	t.begin("Q119 批量心愿 · 实走出征回营后先盾实购与空间冲突重算")
	var c := N._content()
	var f: GameFlow = S.flow(c, "q119batchreturn")
	Q._open(f)
	var m: MetaState = f.meta
	var screen = W._screen(f, root)
	screen.show_tab("market")
	var panel = screen.market_panel()
	panel.show_stall(&"goods")
	t.check(panel.set_wish(ROPE, 1), "出征前设绳心愿")
	panel.show_stall(&"armor")
	t.check(panel.set_wish(SHIELD, 1), "出征前设盾心愿")
	screen.free()
	var run := f.begin(c.chapter, N._kit(c), 5)
	f.pick_spawn(run.map.entry_ids[0])
	var near := MapNavigator.nearest_of_type(run.map, run.travel.current_id, &"extract")
	t.check(S.walk_to(f, int(near.id), GameFlow.Screen.EVENT) and f.extract(), "抵达撤离点并回营")
	f.store_all()
	f.finish_result()
	screen = W._screen(f, root)
	screen.show_tab("market")
	panel = screen.market_panel()
	var rows: Array = MarketWishes.plan(m, f.market(), f.items)
	t.check(rows.size() == 2, "回营后两项心愿都在")
	t.eq(MetaSave.read(f.items, f.meta_path).market_wishes, {String(ROPE): 1, String(SHIELD): 1}, "回营落盘保留两项心愿")
	var rope_price: int = Market.price_of(f.market(), f.items.get_def(ROPE))
	var shield_price: int = Market.price_of(f.market(), f.items.get_def(SHIELD))
	m.warehouse = Warehouse.new(Vector2i(2, 2))
	m.funds = rope_price + shield_price + 10
	panel._refresh_wishes()
	t.eq(int(_entry(WishBatchPlan.build(m, f.market(), f.items), SHIELD).get("buyable", -1)), 0, "愿序先绳时盾在摘要中放不下")
	panel.show_stall(&"armor")
	var funds_before: int = m.funds
	t.eq(panel.buy_listed(SHIELD), "", "玩家仍可先手动买盾")
	t.eq(funds_before - m.funds, shield_price, "先盾按现价实扣")
	t.check(m.warehouse.items().any(func(i: ItemInstance) -> bool: return i.def != null and i.def.id == SHIELD), "盾实物入仓")
	panel._refresh_wishes()
	var after: Dictionary = WishBatchPlan.build(m, f.market(), f.items)
	var rope_after: Dictionary = _entry(after, ROPE)
	var shield_after: Dictionary = _entry(after, SHIELD)
	t.check(int(shield_after.get("remaining", -1)) == 0 and int(rope_after.get("buyable", -1)) == 0 and int(rope_after.get("remaining", -1)) == 1, "先买盾后按当前事实重算绳")
	t.eq(String(rope_after.get("stop_reason", "")), "space", "指出绳缺连续空间")
	screen.free()
	S.cleanup("q119batchreturn")


static func frame_stale_callbacks(t: TestCase, root: Window) -> void:
	t.begin("Q119 批量心愿 · 旧购买与定位回调不串到新货或新轮次")
	var f: GameFlow = W._flow()
	Q._open(f)
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.funds = 100000
	m.market_stock = [
		{"id": String(ROPE), "sold": false, "locked": false},
		{"id": String(ROPE), "sold": false, "locked": false}
	]
	var screen = W._screen(f, root)
	screen.show_tab("market")
	var panel = screen.market_panel()
	panel.show_stall(Market.LOOSE)
	var old_buy = panel.call("_buy_action", 0)
	m.market_stock[0] = {"id": String(&"dried_herbs"), "sold": false, "locked": false}
	m.market_seed += 1
	panel.rebuild()
	var funds_before: int = m.funds
	var count_before: int = m.warehouse.item_count()
	var stock_before: Array = m.market_stock.duplicate(true)
	var uid_before: int = ItemInstance._next_uid
	old_buy.run.call()
	t.eq(m.funds, funds_before, "换货后旧购买按钮不扣款")
	t.eq(m.warehouse.item_count(), count_before, "换货后旧购买按钮不入仓")
	t.eq(m.market_stock, stock_before, "换货后旧购买按钮不改新货状态")
	t.eq(ItemInstance._next_uid, uid_before, "拒绝旧购买按钮不分配编号")

	m.market_stock[0] = {"id": String(ROPE), "sold": false, "locked": false}
	m.market_seed += 1
	panel.rebuild()
	var old_same = panel.call("_buy_action", 0)
	m.market_seed += 1
	panel.rebuild()
	funds_before = m.funds
	count_before = m.warehouse.item_count()
	old_same.run.call()
	t.eq(m.funds, funds_before, "同格同品不同轮次旧按钮不扣款")
	t.eq(m.warehouse.item_count(), count_before, "同格同品不同轮次旧按钮不入仓")

	m.market_wishes = {String(ROPE): 1}
	panel._refresh_wishes()
	var old_plan: Dictionary = WishBatchPlan.build(m, f.market(), f.items)
	var old_rope: Dictionary = _entry(old_plan, ROPE)
	var old_locations: Array = old_rope.get("locations", []) as Array
	var old_loc: Dictionary = old_locations[0] as Dictionary
	var old_seed: int = int(old_loc.get("market_seed", -1))
	m.market_seed += 1
	panel.show_stall(&"goods")
	var goods: StringName = panel.stall_id()
	panel.call("_on_wish_locate", Market.LOOSE, ROPE, int(old_loc.get("slot", 0)), old_seed)
	t.eq(panel.stall_id(), goods, "旧定位按钮不转到新轮次散货")
	panel.call("_on_wish_locate", Market.LOOSE, ROPE, int(old_loc.get("slot", 0)), m.market_seed)
	t.check(panel.on_loose() and panel.located_view() == panel.views()[int(old_loc.get("slot", 0))], "当前轮次定位指向具体散货格")

	var target_stall: StringName = &""
	var target_item: StringName = &""
	var target_index: int = -1
	var per: int = 1
	for st: StallDef in Market.stalls():
		if not st.fixed:
			continue
		var cat: Array[StringName] = Market.catalogue(f.market(), f.items, st, Market.level(m))
		panel.show_stall(st.id)     # 每个摊一屏几件按自己最大的货定
		per = maxi(1, panel.stall_view().per_page())
		if cat.size() > per:
			target_stall = st.id
			target_item = cat[per]
			target_index = per
			break
	t.check(target_stall != &"" and target_index >= 0, "存在跨页固定摊货单")
	if target_stall != &"":
		uid_before = ItemInstance._next_uid
		panel.call("_on_wish_locate", target_stall, target_item, -1, m.market_seed)
		var target_page: int = int(floor(float(target_index) / float(per)))
		t.eq(panel.stall_id(), target_stall, "定位切到目标固定摊")
		t.eq(panel.stall_view().page, target_page, "定位翻到目标页")
		t.check(panel.stall_view().ids().has(target_item), "目标页包含目标货物")
		t.eq(panel.located_view(), panel.stall_view().views()[target_index - target_page * per], "定位指向目标货物")
		t.eq(ItemInstance._next_uid, uid_before, "定位固定摊目标页不分配编号")
	screen.free()
	W._cleanup()


static func frame_checkout_matrix(t: TestCase, root: Window) -> void:
	t.begin("Q119 回营后独立核对实际手买、余额、货位和读盘")
	for mode in ["funds_rope","funds_shield","space_rope","space_shield","both"]:
		var c := N._content()
		var f: GameFlow = S.flow(c,"batch47")
		Q._open(f)
		var m: MetaState = f.meta
		var screen = W._screen(f,root)
		screen.show_tab("market")
		var panel = screen.market_panel()
		panel.show_stall(&"goods")
		t.check(panel.set_wish(ROPE,1),"绳")
		panel.show_stall(&"armor")
		t.check(panel.set_wish(SHIELD,1),"盾")
		screen.free()
		var run := f.begin(c.chapter,N._kit(c),5)
		f.pick_spawn(run.map.entry_ids[0])
		var near := MapNavigator.nearest_of_type(run.map,run.travel.current_id,&"extract")
		t.check(S.walk_to(f,int(near.id),GameFlow.Screen.EVENT) and f.extract(),"实走")
		f.store_all()
		f.finish_result()
		var rp := Market.price_of(f.market(),f.items.get_def(ROPE))
		var sp := Market.price_of(f.market(),f.items.get_def(SHIELD))
		m.funds = maxi(rp,sp) if mode.begins_with("funds") else rp+sp
		m.warehouse = Warehouse.new(Vector2i(2,2) if mode.begins_with("space") else Vector2i(4,4))
		screen = W._screen(f,root)
		screen.show_tab("market")
		panel = screen.market_panel()
		var before := m.to_dict().duplicate(true)
		var serial := ItemInstance._next_uid
		for i in 3:
			panel._refresh_wishes()
			t.eq(panel.wish_list.batch_summary().shown_plan().total_buyable,2 if mode=="both" else 1,"重复试算")
		t.eq(before,m.to_dict(),"资产货架及随机状态不变")
		t.eq(serial,ItemInstance._next_uid,"编号不变")
		var ids := [ROPE,SHIELD] if mode=="both" else [SHIELD if mode.ends_with("shield") else ROPE]
		for id in ids:
			panel.show_stall(&"goods" if id==ROPE else &"armor")
			var coins := m.funds
			var uid := m._next_uid
			t.eq(panel.buy_listed(id),"","手买")
			var item := m.warehouse.get_item(uid)
			t.check(item!=null and item.def.id==id,"按真实编号核入库")
			t.eq(coins-m.funds,rp if id==ROPE else sp,"扣款")
			var saved := MetaSave.read(f.items,f.meta_path)
			t.check(saved!=null and saved.warehouse.has_item(uid) and saved.funds==m.funds,"读盘")
			if item!=null:
				print("purchase ",mode," ",id," uid=",uid," page=",m.warehouse.page_of(uid)," at=",item.origin," debit=",coins-m.funds," balance=",m.funds)
		t.eq(WishBatchPlan.build(m,f.market(),f.items).total_buyable,0,"成交后重算")
		screen.free()
		S.cleanup("batch47")

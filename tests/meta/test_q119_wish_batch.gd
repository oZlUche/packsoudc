extends RefCounted

const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/meta/test_q119_wish.gd")
const G := preload("res://tests/meta/test_growers_342b3.gd")
const ROPE := &"rope_coil"
const SHIELD := &"steel_round_shield"


static func _setup() -> GameFlow:
	var f: GameFlow = W._flow()
	Q._open(f)
	return f


static func _entry(plan: Dictionary, id: StringName) -> Dictionary:
	var rows: Array = plan.get("rows", []) as Array
	for raw: Variant in rows:
		var entry: Dictionary = raw as Dictionary
		if StringName(String(entry.get("id", ""))) == id:
			return entry
	return {}


static func _fixed_stall_for(f: GameFlow, id: StringName) -> StringName:
	var listings: Dictionary = MarketWishes.fixed_listings(f.meta, f.market(), f.items)
	var rows: Array = listings.get(id, []) as Array
	return StringName(String(rows[0])) if not rows.is_empty() else &""


static func run_shared_funds_space(t: TestCase) -> void:
	t.begin("Q119 批量心愿 · 共用余额、连续空间、部分可买与只读")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	var rope_def: ItemDef = f.items.get_def(ROPE)
	var shield_def: ItemDef = f.items.get_def(SHIELD)
	var rope_price: int = Market.price_of(f.market(), rope_def)
	var shield_price: int = Market.price_of(f.market(), shield_def)
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.market_wishes = {String(ROPE): 1, String(SHIELD): 1}
	m.funds = maxi(rope_price, shield_price)
	var before: Dictionary = m.to_dict().duplicate(true)
	var stock_before: Array = m.market_stock.duplicate(true)
	var next_uid: int = ItemInstance._next_uid
	var plan: Dictionary = WishBatchPlan.build(m, f.market(), f.items)
	var rope: Dictionary = _entry(plan, ROPE)
	var shield: Dictionary = _entry(plan, SHIELD)
	t.check(int(plan.get("total_buyable", -1)) == 1, "共用余额下只能买一项")
	t.check(int(rope.get("buyable", 0)) == 1 and int(shield.get("buyable", -1)) == 0, "沿用愿序先试第一项")
	t.eq(String(shield.get("stop_reason", "")), "funds", "后项因余额停下")
	t.check(int(shield.get("missing_funds", 0)) > 0, "指出先买后缺多少钱")
	t.eq(m.to_dict(), before, "试算不改持久状态")
	t.eq(m.market_stock, stock_before, "试算不改货架")
	t.eq(ItemInstance._next_uid, next_uid, "试算不分配真实编号")
	m.warehouse = Warehouse.new(Vector2i(2, 2))
	m.funds = rope_price + shield_price + 100
	m.market_wishes = {String(ROPE): 1, String(SHIELD): 1}
	plan = WishBatchPlan.build(m, f.market(), f.items)
	rope = _entry(plan, ROPE)
	shield = _entry(plan, SHIELD)
	t.check(int(rope.get("buyable", 0)) == 1 and int(shield.get("buyable", -1)) == 0, "只有一块 2×2 空地时先买绳则盾放不下")
	t.eq(String(shield.get("stop_reason", "")), "space", "长项因连续空间停下")
	t.check(shield.get("shape", Vector2i.ZERO) == Vector2i(2, 2), "指出缺少的盾形连续空间")
	t.check(bool(plan.get("conflicts", false)), "资金充足但空间冲突")
	m.market_wishes = {String(SHIELD): 1, String(ROPE): 1}
	plan = WishBatchPlan.build(m, f.market(), f.items)
	rope = _entry(plan, ROPE)
	shield = _entry(plan, SHIELD)
	t.check(int(shield.get("buyable", 0)) == 1 and int(rope.get("buyable", -1)) == 0, "先买盾后绳无格可放")
	t.eq(String(rope.get("stop_reason", "")), "space", "绳因余位为零停下")
	t.check(rope.get("shape", Vector2i.ZERO) == Vector2i(1, 1), "指出缺少的绳形连续空间")
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.market_wishes = {String(ROPE): 1, String(SHIELD): 1}
	var funds_before: int = m.funds
	plan = WishBatchPlan.build(m, f.market(), f.items)
	t.check(int(plan.get("total_buyable", 0)) == 2 and int(plan.get("total_cost", 0)) == rope_price + shield_price, "钱和空间都够时两件齐买")
	t.eq(int(plan.get("funds_after", -1)), funds_before - rope_price - shield_price, "余钱按共享余额扣减")
	m.market_wishes = {String(SHIELD): 2}
	m.funds = shield_price
	plan = WishBatchPlan.build(m, f.market(), f.items)
	shield = _entry(plan, SHIELD)
	t.check(int(shield.get("buyable", 0)) == 1 and int(shield.get("remaining", 0)) == 1, "只买得下一部分时列实际量")
	t.eq(String(shield.get("stop_reason", "")), "funds", "部分可买后余项缺钱")
	W._cleanup()


static func run_separate_states(t: TestCase) -> void:
	t.begin("Q119 批量心愿 · 待领、成熟收成与实收后重算")
	var f: GameFlow = W._flow()
	S.pass_tutorials(f)
	G._open(f)
	Q._open(f)
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.funds = 100000
	m.market_wishes = {String(ROPE): 2}
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "播下相关成熟收成")
	for k: int in 3:
		Nursery.advance(m, "q119batch%d" % k)
	var plan: Dictionary = WishBatchPlan.build(m, f.market(), f.items)
	var rope: Dictionary = _entry(plan, ROPE)
	t.eq(String(rope.get("state", "")), "harvest", "相关成熟收成单列")
	t.check(int(rope.get("buyable", -1)) == 0 and int(rope.get("remaining", -1)) == 2, "不把收后估算冒充本批现价")
	t.eq(int(plan.get("total_buyable", -1)), 0, "成熟待收不并入当前合算")
	var got: Dictionary = f.harvest_crop(0)
	t.eq(String(got.get("why", "")), "", "实际收取")
	plan = WishBatchPlan.build(m, f.market(), f.items)
	rope = _entry(plan, ROPE)
	t.eq(String(rope.get("state", "")), "direct", "实收后按现状转入直接合算")
	t.check(int(rope.get("need", -1)) == 1 and int(rope.get("buyable", -1)) == 1 and int(rope.get("remaining", -1)) == 0, "实收一件后只算剩余一件")
	var shield_def: ItemDef = f.items.get_def(SHIELD)
	m.market_wishes = {String(ROPE): 1, String(SHIELD): 1}
	var pending: ItemInstance = ItemInstance.create(shield_def)
	pending.uid = m.allocate_uid()
	m.reward_pending.append(pending)
	plan = WishBatchPlan.build(m, f.market(), f.items)
	var shield: Dictionary = _entry(plan, SHIELD)
	t.eq(String(shield.get("state", "")), "pending", "待领项单列")
	t.check(int(shield.get("buyable", -1)) == 0, "待领项不参与本批购买")
	W._cleanup()


static func run_locked_loose_priority(t: TestCase) -> void:
	t.begin("Q119 批量心愿 · 锁定散货与固定摊同价时固定优先，换锁重算")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.funds = 100000
	m.market_wishes = {String(ROPE): 1}
	m.market_stock = [{"id": String(ROPE), "sold": false, "locked": true}]
	var plan: Dictionary = WishBatchPlan.build(m, f.market(), f.items)
	var rope: Dictionary = _entry(plan, ROPE)
	var locations: Array = rope.get("locations", []) as Array
	t.check(not locations.is_empty() and String((locations[0] as Dictionary).get("kind", "")) == "fixed", "锁定未售散货同价时固定摊优先")
	Market.restock(m, f.market(), f.items)
	t.check(m.market_stock.size() > 0 and String(m.market_stock[0].get("id", "")) == String(ROPE) \
			and bool(m.market_stock[0].get("locked", false)) and not bool(m.market_stock[0].get("sold", false)), "restock 保留锁定货")
	plan = WishBatchPlan.build(m, f.market(), f.items)
	rope = _entry(plan, ROPE)
	locations = rope.get("locations", []) as Array
	t.eq(String((locations[0] as Dictionary).get("kind", "")), "fixed", "换货后锁货仍不抢固定摊")
	t.check(not Market.toggle_lock(m, 0), "解锁散货格")
	plan = WishBatchPlan.build(m, f.market(), f.items)
	rope = _entry(plan, ROPE)
	locations = rope.get("locations", []) as Array
	t.eq(String((locations[0] as Dictionary).get("kind", "")), "loose", "解锁后确定先到期的散货优先")
	t.eq(int((locations[0] as Dictionary).get("slot", -1)), 0, "先选该散货格")
	t.check(Market.toggle_lock(m, 0), "重新锁定")
	plan = WishBatchPlan.build(m, f.market(), f.items)
	rope = _entry(plan, ROPE)
	locations = rope.get("locations", []) as Array
	t.eq(String((locations[0] as Dictionary).get("kind", "")), "fixed", "重新锁定后恢复固定优先")
	W._cleanup()


static func run_purchase_routes(t: TestCase) -> void:
	t.begin("Q119 批量心愿 · 先盾实购与两件买齐")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	var rope_def: ItemDef = f.items.get_def(ROPE)
	var shield_def: ItemDef = f.items.get_def(SHIELD)
	var rope_price: int = Market.price_of(f.market(), rope_def)
	var shield_price: int = Market.price_of(f.market(), shield_def)
	var goods: StringName = _fixed_stall_for(f, ROPE)
	var armor: StringName = _fixed_stall_for(f, SHIELD)
	t.check(goods != &"" and armor != &"", "两项都有固定摊")
	m.warehouse = Warehouse.new(Vector2i(2, 2))
	m.funds = rope_price + shield_price + 25
	m.market_wishes = {String(ROPE): 1, String(SHIELD): 1}
	var next_uid: int = m._next_uid
	var shield_inst: ItemInstance = Market.buy_listed(m, f.market(), f.items, Market.stall(armor), SHIELD)
	t.check(shield_inst != null and shield_inst.uid == next_uid and m._next_uid == next_uid + 1, "先买盾成交并分配实物编号")
	t.eq(m.funds, rope_price + 25, "先买盾按现价实扣")
	t.check(m.warehouse.has_item(shield_inst.uid), "盾落入 2×2 仓库")
	var plan: Dictionary = WishBatchPlan.build(m, f.market(), f.items)
	var rope: Dictionary = _entry(plan, ROPE)
	var shield: Dictionary = _entry(plan, SHIELD)
	t.check(int(shield.get("remaining", -1)) == 0 and int(rope.get("buyable", -1)) == 0 and int(rope.get("remaining", -1)) == 1, "先盾后绳因余位不足不能买")
	t.eq(String(rope.get("stop_reason", "")), "space", "余下报价指出连续空间不足")
	var loaded: MetaState = MetaState.from_dict(m.to_dict(), f.items)
	t.eq(int(MarketWishes.holdings(loaded, SHIELD).get("stored", -1)), 1, "重进保留先买的盾")

	var g: GameFlow = _setup()
	var gm: MetaState = g.meta
	gm.warehouse = Warehouse.new(Vector2i(4, 4))
	gm.funds = rope_price + shield_price
	gm.market_wishes = {String(ROPE): 1, String(SHIELD): 1}
	plan = WishBatchPlan.build(gm, g.market(), g.items)
	t.check(int(plan.get("total_buyable", -1)) == 2 and int(plan.get("total_cost", -1)) == rope_price + shield_price, "钱和空间充足时两件齐买")
	var shield2: ItemInstance = Market.buy_listed(gm, g.market(), g.items, Market.stall(_fixed_stall_for(g, SHIELD)), SHIELD)
	var rope2: ItemInstance = Market.buy_listed(gm, g.market(), g.items, Market.stall(_fixed_stall_for(g, ROPE)), ROPE)
	t.check(shield2 != null and rope2 != null and shield2.uid != rope2.uid, "两件均成交且编号不同")
	t.check(gm.warehouse.has_item(shield2.uid) and gm.warehouse.has_item(rope2.uid), "两件都入仓落格")
	t.eq(gm.funds, 0, "两件买齐按合计实扣")
	plan = WishBatchPlan.build(gm, g.market(), g.items)
	t.check(int(plan.get("total_buyable", -1)) == 0 and int(plan.get("direct_remaining", -1)) == 0, "买齐后无余缺")
	var loaded2: MetaState = MetaState.from_dict(gm.to_dict(), g.items)
	t.check(int(MarketWishes.holdings(loaded2, SHIELD).get("stored", -1)) == 1 and int(MarketWishes.holdings(loaded2, ROPE).get("stored", -1)) == 1, "重进保留两件实物")
	W._cleanup()


static func run_rotated_pages(t: TestCase) -> void:
	t.begin("Q119 散货跨页旋转与售罄")
	var f := _setup()
	var m := f.meta
	m.warehouse = Warehouse.new(Vector2i(1,2),0,2)
	m.market_stock = [{"id":"copper_ingot","sold":false,"locked":false}]
	m.market_wishes = {"rope_coil":1,"copper_ingot":1}
	var plan := WishBatchPlan.build(m,f.market(),f.items)
	t.eq(plan.total_buyable,2,"铜锭须在第二页旋转")
	var goods := _fixed_stall_for(f,ROPE)
	t.check(Market.buy_listed(m,f.market(),f.items,Market.stall(goods),ROPE)!=null,"第一页放绳")
	var ingot := Market.buy(m,f.market(),f.items,0)
	t.check(ingot!=null and m.warehouse.page_of(ingot.uid)==1 and ingot.rotation%2==1,"实买落在第二页并旋转")
	t.check(MarketWishes.loose_slots(m,f.items,&"copper_ingot").is_empty(),"售罄不重计")
	W._cleanup()

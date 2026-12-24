## TECH-TREE-01：讨价「大单」、换货留一件、高级货物「订货格」、行囊「保小钱」
extends RefCounted

const Shop := preload("res://tests/run/test_shop_barter_290.gd")
const Ladder := preload("res://tests/meta/test_meta_progression_319c.gd")
const AltTree := preload("res://tests/meta/test_tech_tree_02.gd")


## 一家店，架上只放这几样
static func _with(wallet: Wallet, ids: Array, node: MapNode = null) -> ShopSession:
	var db := Shop._items()
	var n := node if node != null else Shop._node(9)
	n.content["shop_stock"] = ids
	return Shop._shop(db, wallet, n)


## 把一件的价值记成 [param v]（手算好对数）
static func _worth(s: ShopSession, i: int, v: int) -> ItemInstance:
	var inst := s.board.items()[i] as ItemInstance
	inst.state[ItemValue.FIXED_KEY] = v
	return inst


static func run_first(t: TestCase) -> void:
	t.begin("TECH-TREE-01 · 大单：100 和 50 一起买，讨价 135、大单 130；再买 100，225 对 230；用掉的记号离店也在")
	for row in [["tech_bargain_1", 135, 225], ["tech_bargain_bulk_1", 130, 230]]:
		var ctx := Ladder._ctx_of([row[0]])
		var node := Shop._node(9)
		node.content["shop_stock"] = ["knife", "shortsword", "round_shield"]
		var s := ShopSession.new(node, Shop._rules(), Shop._items(), Wallet.new(1000), 0.3, ctx.shop_price_mult)
		s.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
		s.home_ground = ItemStash.new(4, 0)
		s.first_mult = ctx.shop_first_mult
		var a := _worth(s, 0, 100)
		var b := _worth(s, 1, 50)
		var c := _worth(s, 2, 100)
		Shop._take(s, b)
		Shop._take(s, a)
		t.eq(s.goods_left(), row[1], "%s：两件" % row[0])
		if s.first_mult < 1.0:
			t.eq(s.first_uid, a.uid, "贵的那件算头一件，和先拿哪件无关")
			t.eq([s.taken[a.uid], s.taken[b.uid]], [80, 50], "一件打折，一件原价")
			t.eq(s.price_if_taken(c), 100, "同价的再拿就是原价")
		t.check(s.deal(), "成交")
		t.eq(s.wallet.balance, 1000 - row[1], "扣的就是写的")
		Shop._take(s, c)
		t.eq(s.goods_left() + row[1], row[2], "%s：再买一件" % row[0])
		s.cancel_table()
		t.eq(bool(node.content["shop"].get("first_used", false)), s.first_mult < 1.0, "记号跟着店走")
		if s.first_mult < 1.0:
			var again := ShopSession.new(node, Shop._rules(), Shop._items(), s.wallet, 0.3)
			again.first_mult = ctx.shop_first_mult
			t.check(again.first_used, "离店再来：用掉了")
			t.eq(again.first_price(again.board.get_item(c.uid)), 100, "还是原价")


static func run_first_not(t: TestCase) -> void:
	t.begin("TECH-TREE-01 · 大单：买回自己卖掉的不算头一件，金银和贵重品不打折；没有这一条时店里存的一个字不多")
	var wallet := Wallet.new(1000)
	var s := _with(wallet, ["knife", "shortsword", "silver_ingot"])
	s.first_mult = 0.8
	var mine := ItemInstance.create(Shop._items().get_def(&"round_shield"))
	Ladder._sell_in(s, mine)
	t.check(not s.first_used, "卖东西不用掉")
	Shop._take(s, mine)
	t.eq([s.first_uid, s.goods_left()], [-1, s.resale[mine.uid]], "买回原价")
	s.deal()
	t.check(not s.first_used, "买回也不用掉")
	for inst: ItemInstance in s.board.items():
		if inst.def.is_bullion() or inst.def.is_valuable():
			t.eq(s.first_price(inst), s.tag_price(inst), "%s 不打折" % inst.def.id)
	var plain := _with(Wallet.new(1000), ["knife"])
	Shop._take(plain, plain.board.items()[0])
	plain.deal()
	t.check(not plain.node.content["shop"].has("first_used"), "没有这一条：不写键")


static func run_hold(t: TestCase) -> void:
	t.begin("TECH-TREE-01 · 换货留一件：原样留在原位，其余换掉，不再进同一种；同次同价；空格、只剩一件、卖进来的锁不了")
	var db := Shop._items()
	var plain := Shop._shop(db, Wallet.new(500), Shop._node(9))
	plain.refreshes = 1
	var s := Shop._shop(db, Wallet.new(500), Shop._node(9))
	s.refreshes = 1
	t.eq(Ladder._ids_at(plain.board), Ladder._ids_at(s.board), "同一家店")
	var keep := s.board.items()[2] as ItemInstance
	var other := s.board.items()[0] as ItemInstance
	t.check(not s.toggle_hold(12345), "空着的锁不了")
	t.check(s.toggle_hold(other.uid) and s.toggle_hold(keep.uid), "锁新的")
	t.eq(s.held_uid, keep.uid, "旧的松开，只留一件")
	var at := [keep.origin, keep.rotation, s.tag_price(keep)]
	var before := s.board.items().map(func(i: ItemInstance) -> int: return i.uid)
	t.check(s.refresh() and plain.refresh(), "都换了")
	t.eq(s.wallet.balance, plain.wallet.balance, "价钱一样")
	t.eq([s.board.get_item(keep.uid) == keep, keep.origin, keep.rotation, s.tag_price(keep)], [true] + at, "原样留着")
	t.eq(s.board.items().filter(func(i: ItemInstance) -> bool: return before.has(i.uid)).size(), 1, "只留了它")
	t.eq(s.board.items().filter(func(i: ItemInstance) -> bool: return i.def == keep.def).size(), 1, "不多出一件同样的")
	t.check(s.board.item_count() <= Shop._rules().shop_stock, "总数不多")
	t.check(not s.can_hold(keep.uid), "换过了，不用再锁")
	var one := _with(Wallet.new(500), ["knife"])
	one.refreshes = 1
	t.check(not one.can_hold(one.board.items()[0].uid), "只剩一件：只能全换")
	var mine := ItemInstance.create(db.get_def(&"knife"))
	var sold := Shop._shop(db, Wallet.new(500), Shop._node(9))
	sold.refreshes = 1
	Ladder._sell_in(sold, mine)
	t.check(not sold.can_hold(mine.uid), "卖进来的本来就不换")


static func run_small(t: TestCase) -> void:
	t.begin("TECH-TREE-01 · 保小钱：100 / 400 / 800 金，三级保 80 / 200 / 280，二级保 80 / 110 / 150；和按比例的取多的")
	for row in [["tech_pack_3", [50, 200, 400]], ["tech_pack_small_3", [80, 200, 280]], ["tech_pack_2", [30, 120, 240]], ["tech_pack_small_2", [80, 110, 150]]]:
		var ctx := Ladder._ctx_of([row[0]])
		t.eq([100, 400, 800].map(func(n: int) -> int: return ctx.death_refund(n)), row[1], row[0])
		t.eq(ctx.death_refund(0), 0, "没钱不给")
	t.eq(Ladder._ctx_of(["tech_pack_small_3"]).death_refund(201), 160, "合起来再向下取整")
	t.eq(RunContext.new().death_refund(500), 0, "没有这一项不保")
	var rules := MetaRules.new()
	for row in [[0, 0], [160, 160], [9999, 400]]:
		var m := MetaState.new(rules)
		var r := RunResult.new()
		r.balance = 400
		var had := m.funds
		m.absorb(r, 0, true, row[0])
		t.eq(m.funds - had, row[1], "入账 %d" % row[1])


static func _market(kind: StringName, seed_: int = 0) -> MetaState:
	var m := MetaState.new(MetaRules.new())
	m.facility_levels[Market.ID] = 3
	m.market_seed = seed_
	m.market_order = kind
	return m


static func _on(m: MetaState) -> MetaState:
	m.tech_alts_on["market"] = "order"
	return m


static func run_order(t: TestCase) -> void:
	t.begin("TECH-TREE-01 · 订货格：六格照旧加一格订的那一类，最高蓝色；没选另一种时逐种子不变；锁着的都在")
	var db := Shop._items()
	var rules := Market.load_rules()
	var pool := BagPool.standard()
	for seed_ in 12:
		var a := _market(&"", seed_)
		var b := _market(&"component", seed_)
		Market.restock(a, rules, db, pool)
		Market.restock(b, rules, db, pool)
		t.eq(b.market_stock, a.market_stock, "%d：没选，八格一样" % seed_)
		var c := _on(_market(&"", seed_))
		Market.restock(c, rules, db, pool)
		t.eq(c.market_stock, a.market_stock, "%d：选了没订，也是八格" % seed_)
		var o := _on(_market(&"component", seed_))
		Market.restock(o, rules, db, pool)
		t.eq(o.market_stock.size(), 7, "%d：六格加一格" % seed_)
		var d := Market.def_at(o, db, 6)
		t.check(Market.is_order(o.market_stock[6]) and d.has_tag(&"component") and d.rarity <= Market.ORDER_RARITY, "%d：%s" % [seed_, d.id])
		var ids := o.market_stock.map(func(e: Dictionary) -> String: return e["id"])
		t.check(ids.all(func(id: String) -> bool: return ids.count(id) == 1), "%d：不重" % seed_)


static func run_order_lock(t: TestCase) -> void:
	t.begin("TECH-TREE-01 · 订货格：锁着的不丢；没货的类定不了、不扣钱；存读一样，没订不写键")
	var db := Shop._items()
	var rules := Market.load_rules()
	var m := _on(_market(&""))
	Market.restock(m, rules, db, BagPool.standard())
	var last: String = m.market_stock[7]["id"]
	Market.toggle_lock(m, 7)
	t.check(Market.set_order(m, rules, db, &"weapon"), "订武器")
	Market.restock(m, rules, db, BagPool.standard())
	t.eq(m.market_stock[0]["id"], last, "锁在最后一格的挪到前面")
	Market.toggle_lock(m, 6)
	var got: String = m.market_stock[6]["id"]
	Market.set_order(m, rules, db, &"remedy")
	Market.restock(m, rules, db, BagPool.standard())
	t.eq([m.market_stock[6]["id"], Market.is_order(m.market_stock[6])], [got, true], "订来的锁着：留着")
	m.market_stock.clear()
	for id in Market.loose_candidates(rules, db).slice(0, 7):
		m.market_stock.append({"id": String(id), "sold": false, "locked": true})
	Market.restock(m, rules, db, BagPool.standard())
	t.eq(m.market_stock.size(), 8, "锁了七件放不进六格：照旧八格")
	t.eq(m.market_stock.filter(func(e: Dictionary) -> bool: return e["locked"]).size(), 7, "一件不丢")
	t.check(not Market.set_order(m, rules, db, &"nothing"), "没有的类定不了")
	m.market_stock.clear()
	for id in Market.order_candidates(m, rules, db, &"remedy"):
		m.market_stock.append({"id": String(id), "sold": false, "locked": true})
	t.check(not Market.set_order(m, rules, db, &"remedy"), "这一类都锁在摊上：定不了")
	m.funds = 1000
	t.eq(Market.can_refresh(m, rules, db), UiText.t("market.order_none"), "先前订着的：换货键说没货")
	t.check(not Market.refresh(m, rules, db) and m.funds == 1000, "不扣钱")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), db, MetaRules.new())
	t.eq(back.market_order, m.market_order, "存读一样")
	t.check(not _market(&"").to_dict().has("market_order"), "没订不写键")


static func run_choose(t: TestCase) -> void:
	t.begin("TECH-TREE-01 · 在科技页换：默认标准；大单 1 级、订货格和保小钱 2 级起；按级给对的局外 buff；换回来和没换过一样")
	var f := AltTree._flow({"bargain": 1, "market": 1, "pack": 1})
	var m := f.meta
	var plain := m.tech_buffs.duplicate()
	t.check(plain.has(&"tech_bargain_1") and plain.has(&"tech_pack_1"), "默认都是标准的")
	t.check(not f.choose_tech(&"market", &"order") and not f.choose_tech(&"pack", &"small"), "1 级还选不了")
	t.check(f.choose_tech(&"bargain", &"bulk"), "讨价 1 级就能换")
	t.check(m.tech_buffs.has(&"tech_bargain_bulk_1") and not m.tech_buffs.has(&"tech_bargain_1"), "两种不叠加")
	for lv in [2, 3]:
		f.dev_set_tech_level(&"pack", lv)
		if lv == 2:
			t.check(f.choose_tech(&"pack", &"small"), "行囊 2 级能换")
		var mine := m.tech_buffs.filter(func(id: StringName) -> bool: return String(id).begins_with("tech_pack"))
		t.eq(mine, [StringName("tech_pack_small_%d" % lv)], "%d 级只有保小钱那一条" % lv)
	f.dev_set_tech_level(&"pack", 1)
	t.check(m.tech_buffs.has(&"tech_pack_1") and not m.tech_buffs.has(&"tech_pack_small_2"), "退回 1 级：照标准的")
	f.dev_set_tech_level(&"market", 2)
	t.check(not Market.order_on(m), "高级货物 2 级：默认没有订货格")
	var size: int = m.facility_levels[&"market"]
	t.check(f.choose_tech(&"market", &"order") and Market.order_on(m), "换上")
	t.eq(m.facility_levels[&"market"], size, "摊子等级没变")
	for id in [&"bargain", &"market", &"pack"]:
		f.choose_tech(id, &"")
	t.check(not Market.order_on(m), "换回标准")
	t.eq([m.tech_buffs.size(), plain.all(func(id: StringName) -> bool: return m.tech_buffs.has(id))], [plain.size(), true], "局外 buff 和没换过一样")

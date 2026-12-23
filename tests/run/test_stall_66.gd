## 07M06 破烂摊·正式商店废品两格 + 零件存量（含无卡、有货夹具、空池、单件钱包回归）
extends RefCounted

static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db

static func _rules(p_stock: int = 4) -> EconomyRules:
	var r := EconomyRules.new()
	r.id = &'t_shop_stall'
	r.shop_stock = p_stock
	r.shop_purse_base = 50
	r.shop_purse_depth = 0
	r.shop_sell_ratio = 0.3
	r.shop_bag_slot_chance = 0.0
	r.bullion_slot_chance = 0.0
	return r

static func _node(p_seed: int = 3) -> MapNode:
	var n := MapNode.new()
	n.id = 1
	n.type = &'shop'
	n.content_seed = p_seed
	return n

static func _shop(items: ItemDatabase, wallet: Wallet, node: MapNode = null, r: EconomyRules = null, p_stall: bool = false) -> ShopSession:
	var s := ShopSession.new(node if node != null else _node(), r if r != null else _rules(), items, wallet, 0.3, 1.0, null, p_stall)
	s.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
	s.home_ground = ItemStash.new(4, 0)
	return s

static func _inv(w: int = 12, h: int = 8) -> GridInventory:
	return GridInventory.new(Vector2i(w, h), 1, false)

## 从实际库中只保留白/绿/蓝纯零件，构造有货夹具。
static func _part_db(source: ItemDatabase, r: EconomyRules) -> ItemDatabase:
	var db := ItemDatabase.new()
	for id in source.ids():
		var def := source.get_def(id)
		if def == null or def.is_bag or def.is_bullion():
			continue
		if not def.has_tag(&'component') or def.has_tag(&'material') or def.has_effect():
			continue
		if def.rarity < 0 or def.rarity > 2:
			continue
		if def.has_any_tag(r.shop_exclude_tags):
			continue
		db.register(def)
	return db

static func run_card(t: TestCase) -> void:
	t.begin('07M06 破烂摊：无卡无摊；有货夹具与空池；单件定价；交易记录；失败不污染')
	var items := _items()
	var r := _rules()

	# 无卡无摊
	var no_stall := _shop(items, Wallet.new(100000), _node(1), r, false)
	t.eq(no_stall.stall_offer_list().size(), 0, '未学牌：没有独立货摊')
	t.check(not no_stall.buy_stall_item(&'scrap_sword', 1, _inv()), '未学牌：货摊买入失败')

	# 实际库回归 seed3 零件生成
	var node := _node(3)
	var wallet := Wallet.new(100000)
	var s := _shop(items, wallet, node, r, true)
	var offers := s.stall_offer_list()
	t.check(offers.any(func(o): return o.def.has_tag(&"component") and not o.def.has_effect()), "至少一摞纯零件")
	t.check(offers.size() >= 1, '学牌后可开出废品或零件')

	# 有货夹具：只保留纯零件
	var fixture := _part_db(items, r)
	t.check(fixture.size() > 0, '实际项目库存在可售纯零件夹具')
	if fixture.size() > 0:
		for id in fixture.ids():
			var fdef := fixture.get_def(id)
			t.check(fdef.rarity >= 0 and fdef.rarity <= 2, '零件仅白/绿/蓝')
			t.check(not fdef.has_effect(), '纯零件无战斗/使用效果')

		var fnode := _node(10)
		var fwallet := Wallet.new(100000)
		var fs := _shop(fixture, fwallet, fnode, r, true)
		var foffers := fs.stall_offer_list()
		t.check(foffers.size() == 1, '有货夹具只生成一摞纯零件')
		if not foffers.is_empty():
			var offer: Dictionary = foffers[0]
			var id: StringName = StringName(String(offer['id']))
			var unit: int = int(offer['price_each'])
			var initial_count: int = int(offer['count'])
			t.check(initial_count > 0, '零件库存 > 0')

			# 成功买入一件：扣款、库存、实物网格、dealt、钱袋、保存
			var calls: Array = []
			fs.dealt.connect(func(got: Array, gave: Array, paid: int, change: int): calls.append([got.size(), gave.size(), paid, change]))
			var purse_before := fs.purse
			var into := _inv()
			var bal_before := fwallet.balance
			t.check(fs.buy_stall_item(id, 1, into), '买入一件成功')
			t.eq(fs.stall_count(id), initial_count - 1, '库存 -1')
			t.eq(fwallet.balance, bal_before - unit, '按单价扣款')
			t.eq(into.items().size(), 1, '实物进入指定 GridInventory')
			t.check(into.items()[0].def.id == id, '物品 id 正确')
			t.eq(into.items()[0].stack_count(), 1, '商店不授予堆叠资格')
			t.eq(calls.size(), 1, 'dealt 信号一次')
			if not calls.is_empty():
				t.eq(calls[0][0], 1, 'dealt.got 一件')
				t.eq(calls[0][2], unit, 'dealt.paid 单价')
			t.eq(fs.purse, purse_before + unit, '钱袋收到单价')
			t.check(fs.table_empty(), '独立货摊不占以物易物天平')

			# 拒绝把货放进商人自己棋盘
			var board_before := fs.board.items().size()
			var stock_before := fs.stall_count(id)
			var bal_before2 := fwallet.balance
			t.check(not fs.buy_stall_item(id, 1, fs.board), '拒绝放入商人自己棋盘')
			t.eq(fs.board.items().size(), board_before, '商人棋盘未变')
			t.eq(fs.stall_count(id), stock_before, '拒绝时库存未变')
			t.eq(fwallet.balance, bal_before2, '拒绝时扣款未发生')

			# 负数、零、超买
			var bal_b4 := fwallet.balance
			var stock_b4 := fs.stall_count(id)
			t.check(not fs.buy_stall_item(id, -1, _inv()), '负数失败')
			t.check(not fs.buy_stall_item(id, 0, _inv()), '零数量失败')
			t.check(not fs.buy_stall_item(id, stock_b4 + 1, _inv()), '超买失败')
			t.eq(fwallet.balance, bal_b4, '失败未扣款')
			t.eq(fs.stall_count(id), stock_b4, '失败未减库存')

			# 钱包仅够 1 件不应被整摞总价拒绝
			var single_wallet := Wallet.new(unit)
			var snode := _node(10)
			var ss := _shop(fixture, single_wallet, snode, r, true)
			var sid: StringName = StringName(String(ss.stall_offer_list()[0]['id']))
			t.eq(ss.stall_unit_price(sid), unit, "同种子同单价")
			ss.stall_offers[sid]['count'] = 5
			t.check(single_wallet.can_afford(unit), '前置：钱包够一件')
			t.check(not single_wallet.can_afford(unit * 5), '前置：钱包不够整摞')
			t.check(ss.buy_stall_item(sid, 1, _inv()), '钱包仅够一件时买 1 件成功')
			t.eq(ss.stall_count(sid), 4, '只减一件')
			t.eq(single_wallet.balance, 0, '扣一件的钱')

			# 空间不足失败且不污染、不触发成交
			var tiny := _inv(0, 0)
			var fail_wallet := Wallet.new(100000)
			var fnode2 := _node(13)
			var ff := _shop(fixture, fail_wallet, fnode2, r, true)
			var fid: StringName = StringName(String(ff.stall_offer_list()[0]['id']))
			var fcount := ff.stall_count(fid)
			var fbal := fail_wallet.balance
			var flog: Array = []
			ff.dealt.connect(func(_got: Array, _gave: Array, _paid: int, _change: int): flog.append(1))
			t.check(not ff.buy_stall_item(fid, 1, tiny), '空间不足失败')
			t.eq(ff.stall_count(fid), fcount, '库存未变')
			t.eq(fail_wallet.balance, fbal, '钱包未变')
			t.eq(flog.size(), 0, '无 dealt 信号')
			t.eq(tiny.items().size(), 0, '容器干净')

			# 交易未清拒绝（把正常货放上桌）
			var ware: ItemInstance = null
			for v in ff.board.items():
				ware = v
				break
			if ware != null:
				ff.board.remove(ware.uid)
				ff.home_board.try_add(ware, true)
				ff.sync()
				var fbal2 := fail_wallet.balance
				var fcount2 := ff.stall_count(fid)
				t.check(not ff.buy_stall_item(fid, 1, _inv()), '交易未清拒绝货摊买入')
				t.eq(ff.stall_count(fid), fcount2, '未清台库存未变')
				t.eq(fail_wallet.balance, fbal2, '未清台未扣款')
				ff.cancel_table()

			# 售罄
			if ff.stall_count(fid) > 0:
				t.check(ff.buy_stall_item(fid, ff.stall_count(fid), _inv(30, 30)), '买空零件')
				t.eq(ff.stall_count(fid), 0, '售罄库存为 0')
				t.check(not ff.buy_stall_item(fid, 1, _inv()), '售罄再买失败')

			# 未解锁
			var locked_wallet := Wallet.new(100000)
			var lnode := _node(14)
			var lf := _shop(fixture, locked_wallet, lnode, r, true)
			var lid: StringName = StringName(String(lf.stall_offer_list()[0]['id']))
			fixture.set_locked([String(lid)])
			var lbal := locked_wallet.balance
			var lcount := lf.stall_count(lid)
			t.check(not lf.buy_stall_item(lid, 1, _inv()), '未解锁失败')
			t.eq(lf.stall_count(lid), lcount, '未解锁库存未变')
			t.eq(locked_wallet.balance, lbal, '未解锁未扣款')
			fixture.set_locked([])

			# 存读不补货
			var snode2 := _node(20)
			var swallet := Wallet.new(100000)
			var sf := _shop(fixture, swallet, snode2, r, true)
			var sid2: StringName = StringName(String(sf.stall_offer_list()[0]['id']))
			var before_save_count := sf.stall_count(sid2)
			if before_save_count > 0:
				t.check(sf.buy_stall_item(sid2, 1, _inv()), '存档前买一件')
			var back := _shop(fixture, Wallet.new(100000), snode2, r, true)
			var after_save_count := back.stall_count(sid2)
			if before_save_count > 0:
				t.eq(after_save_count, before_save_count - 1, '读档后保持已买库存')
			else:
				t.eq(after_save_count, 0, '读档后售罄保持')
			t.check(after_save_count <= before_save_count, '读档不补货')

	# 空池：无纯零件时不生成零件，也不崩溃
	var empty_items := ItemDatabase.new()
	var empty_node := _node(30)
	var empty_shop := _shop(empty_items, Wallet.new(100000), empty_node, r, true)
	t.eq(empty_shop.stall_offer_list().size(), 0, '空池且无废品定义：货摊无条目')

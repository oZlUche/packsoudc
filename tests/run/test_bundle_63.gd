extends RefCounted


const BUNDLE_KEY := "bundle_members"


static func _rules() -> EconomyRules:
	var r := EconomyRules.new()
	r.id = &"t_scavenger_bundle_07A06"
	r.shop_stock = 0
	r.shop_purse_base = 100000
	r.shop_purse_depth = 0
	r.shop_sell_ratio = 0.5
	r.shop_bag_slot_chance = 0.0
	r.bullion_slot_chance = 0.0
	return r


static func _node() -> MapNode:
	var n := MapNode.new()
	n.id = 1
	n.type = &"shop"
	n.content_seed = 7
	return n


static func _unit_sell(def: ItemDef, rules: EconomyRules) -> int:
	return maxi(0, floori(float(ShopSession.price_for(def, rules)) * rules.shop_sell_ratio))


static func _stack_base(def: ItemDef, count: int, rules: EconomyRules) -> int:
	return count * _unit_sell(def, rules)


static func _bonus_price(base: int, rank: int) -> int:
	# 独立按规格核算：整摞 +10%×rank，整数除法即向下取整
	@warning_ignore("integer_division")
	return (base * (10 + rank)) / 10


static func _member_count(inst: ItemInstance) -> int:
	return (inst.state.get(BUNDLE_KEY, []) as Array).size()


static func _shop(items: ItemDatabase, wallet: Wallet, rank: int) -> ShopSession:
	var s := ShopSession.new(_node(), _rules(), items, wallet, 0.0)
	s.bundle_rank = rank
	s.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
	s.home_ground = ItemStash.new(4, 0)
	return s


static func _def_for_sale(items: ItemDatabase) -> ItemDef:
	var r := _rules()
	var first_bundle: ItemDef = null
	var first_frac_bundle: ItemDef = null
	var first_any: ItemDef = null
	var first_frac_any: ItemDef = null
	for id in ShopSession.candidates(r, items):
		var d := items.get_def(id)
		if d == null or d.is_unique() or d.is_ticket() or d.is_commission():
			continue
		if d.stackable:
			continue
		var base := 2 * _unit_sell(d, r)
		if base < 10:
			continue
		var bundle_ok: bool = (d.has_tag(&"material") or d.has_tag(&"component")) and d.rarity <= 1
		var frac := base % 5 != 0
		if bundle_ok:
			if first_bundle == null:
				first_bundle = d
			if frac and first_frac_bundle == null:
				first_frac_bundle = d
		else:
			if first_any == null:
				first_any = d
			if frac and first_frac_any == null:
				first_frac_any = d
	if first_frac_bundle != null:
		return first_frac_bundle
	if first_bundle != null:
		return first_bundle
	if first_frac_any != null:
		return first_frac_any
	return first_any


static func _bundle(def: ItemDef, count: int) -> ItemInstance:
	var inst := ItemInstance.create(def)
	inst.set_stack(1)
	inst.state.erase(BUNDLE_KEY)
	var members: Array = []
	for i in maxi(0, count - 1):
		var member := ItemInstance.create(def)
		members.append(member.uid)
	if not members.is_empty():
		inst.state[BUNDLE_KEY] = members
		inst.set_stack(count)
	return inst


static func _give(s: ShopSession, inst: ItemInstance) -> bool:
	var ok := s.board.try_add(inst, true)
	s.sync()
	return ok


static func run_card(t: TestCase) -> void:
	t.begin("07A06 · 拾荒者按捆卖：整摞加成、取消/单件/不同摞/非拾荒者不加价")
	var items := ItemDatabase.new()
	items.load_dir()
	var def := _def_for_sale(items)
	t.check(def != null, "有真实可卖且加价非零的摞道具")
	if def == null:
		return
	t.eq(RunContext.new().bundle_rank, 0, "RunContext.bundle_rank 默认 0")
	var s0 := _shop(items, Wallet.new(100000), 0)
	var two0 := _bundle(def, 2)
	t.eq(two0.stack_count(), 2, "非拾荒者两件摞 stack_count=2")
	t.eq(_member_count(two0), 1, "非拾荒者两件摞成员数=1")
	t.check(_give(s0, two0), "非拾荒者两件摞放上桌")
	t.eq(int(s0.given.get(two0.uid, -1)), _stack_base(def, 2, s0.rules), "非拾荒者两件摞不加价")
	for rank in [1, 2, 3]:
		var sr := _shop(items, Wallet.new(100000), rank)
		var two := _bundle(def, 2)
		t.eq(two.stack_count(), 2, "rank %d 真两件摞 stack_count=2" % rank)
		t.eq(_member_count(two), 1, "rank %d 真两件摞成员数=1" % rank)
		t.check(_give(sr, two), "rank %d 两件摞放上桌" % rank)
		var base := _stack_base(def, 2, sr.rules)
		var want := _bonus_price(base, rank)
		t.check(want > base, "rank %d 两件摞加价非零" % rank)
		t.eq(int(sr.given.get(two.uid, -1)), want, "rank %d 两件摞 +%d%%" % [rank, rank * 10])
	var s3 := _shop(items, Wallet.new(100000), 3)
	var one := _bundle(def, 1)
	t.eq(one.stack_count(), 1, "单件 stack_count=1")
	t.check(not one.state.has(BUNDLE_KEY), "单件没有成员键")
	t.check(_give(s3, one), "单件摞放上桌")
	t.eq(int(s3.given.get(one.uid, -1)), _unit_sell(def, s3.rules), "单件不加价")
	var sd := _shop(items, Wallet.new(100000), 3)
	var a := _bundle(def, 1)
	var b := _bundle(def, 1)
	t.check(_give(sd, a), "不同摞 A 放上桌")
	t.check(_give(sd, b), "不同摞 B 放上桌")
	var unit_d := _unit_sell(def, sd.rules)
	t.eq(int(sd.given.get(a.uid, -1)), unit_d, "不同摞 A 不加价")
	t.eq(int(sd.given.get(b.uid, -1)), unit_d, "不同摞 B 不加价")
	t.eq(sd.goods_right(), unit_d + unit_d, "不同摞不合并加成")
	var sc := _shop(items, Wallet.new(100000), 2)
	var c2 := _bundle(def, 2)
	var c1 := _bundle(def, 1)
	t.check(_give(sc, c2), "组合两件摞放上桌")
	t.check(_give(sc, c1), "组合单件摞放上桌")
	var base2 := _stack_base(def, 2, sc.rules)
	var exp2 := _bonus_price(base2, 2)
	var exp1 := _unit_sell(def, sc.rules)
	t.check(exp2 > base2, "组合两件摞加价非零")
	t.eq(int(sc.given.get(c2.uid, -1)), exp2, "组合两件摞 +20%")
	t.eq(int(sc.given.get(c1.uid, -1)), exp1, "组合单件不加价")
	var w0 := sc.wallet.balance
	t.check(sc.can_deal(), "组合可成交")
	t.check(sc.deal(), "组合成交")
	t.eq(sc.wallet.balance, w0 + exp2 + exp1, "组合结算 = 加价后的两件摞 + 单件原价")
	var sx := _shop(items, Wallet.new(1000), 3)
	var x := _bundle(def, 2)
	t.check(_give(sx, x), "取消前两件摞放上桌")
	var wx := sx.wallet.balance
	sx.cancel_table()
	t.eq(sx.wallet.balance, wx, "取消不结算不加价")
	t.check(sx.given.is_empty(), "取消后桌上清空")
	t.eq(s3.price_of(def), s0.price_of(def), "买价不受按捆卖影响")

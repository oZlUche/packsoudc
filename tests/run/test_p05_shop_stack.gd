## P05-3 白绿返修（Codex 74fd078e8）：局内商人收整摞按件数算 —— 一件的定价（实例记了价值就用它：提炼过的结晶、宝石化）× 件数 × 出售比例，整批向下取整；
## 破损只打一次折；离店再来，他按整摞要价（不能用一件的钱买回整摞）。真成交核双方账，三套局内规则都跑；期望值按配置在这里独立手算，不写死
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")
const RULES: Array[StringName] = [&"standard", &"prologue", &"slice_ruins"]


static func _rules(id: StringName) -> EconomyRules:
	return load(ContentPaths.asset_file("economy_rules", id))


## 一件的局内定价（手算）：贵重品 / 金银 = ceil(单价 × 手续费)，其余 round(单价 × 店价倍率)，至少 1
static func _unit_price(def: ItemDef, unit_v: int, r: EconomyRules, mult: float = 1.0) -> int:
	if def.is_valuable() or def.is_bullion():
		return maxi(1, ceili(float(unit_v) * r.bullion_premium - 0.000001))
	return maxi(1, roundi(float(unit_v) * r.shop_price_mult * mult))


## 一件的价值（手算，1dedd42dc 三部分）：（实例记的固定价 "value"，否则定义的）+ 提炼加值 "value_add"，再 × 宝石化倍率 "value_mult"
static func _unit_v(inst: ItemInstance) -> int:
	var v := int(inst.state["value"]) if inst.state.has("value") else ItemValue.of(inst.def)
	v += int(inst.state.get("value_add", 0))
	if inst.state.has("value_mult"):
		v = roundi(float(v) * float(inst.state["value_mult"]))
	return v


## 卖给商人到手多少（手算）
static func _want_sell(inst: ItemInstance, r: EconomyRules) -> int:
	var p := float(_unit_price(inst.def, _unit_v(inst), r))
	if inst.is_broken() and not inst.state.has("value"):
		p = maxf(1.0, roundf(p * inst.def.wear.broken_value_ratio))
	return floori(p * float(inst.stack_count()) * r.shop_sell_ratio)


## 开一家店：桌子能放下 [param probe] 的那家（商人棋盘满了换个种子；给了 [param node] 就用它）；玩家 500，商人 [param purse]
static func _shop(items: ItemDatabase, r: EconomyRules, probe: ItemInstance, purse: int = 160, node: MapNode = null, more: Array = []) -> ShopSession:
	for k in 40:
		var n := node
		if n == null:
			n = MapNode.new()
			n.id = 1
			n.type = &"shop"
			n.content_seed = 11 + k
		var s := ShopSession.new(n, r, items, Wallet.new(500), 0.3, 1.0)
		s.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
		s.home_ground = ItemStash.new(4, 0)
		s.purse = purse
		if node != null:
			return s
		var dummies := ([probe] + more).map(func(it: ItemInstance) -> ItemInstance: return ItemInstance.from_dict(it.to_dict(), items))
		var placed := dummies.filter(func(it: ItemInstance) -> bool: return s.board.try_add(it))
		for it: ItemInstance in placed:
			s.board.remove(it.uid)
		if placed.size() == dummies.size():
			return s
	return null


## 自己的东西放上商人的桌（从己方棋盘移到他的棋盘），返回放没放上
static func _offer(s: ShopSession, inst: ItemInstance) -> bool:
	if s.home_board.has_item(inst.uid):
		s.home_board.remove(inst.uid)
	if not s.board.try_add(inst):
		s.home_board.try_add(inst, true)
		return false
	s.sync()
	return true


## 把商人的这件拿回己方（买回）
static func _take(s: ShopSession, inst: ItemInstance) -> void:
	s.board.remove(inst.uid)
	s.home_board.try_add(inst, true)
	s.sync()


static func _crystal(items: ItemDatabase, n: int, refined: int = 0) -> ItemInstance:
	var c := ItemInstance.create(items.get_def(&"earth_crystal"))
	c.set_stack(n)
	if refined > 0:
		c.state["value_add"] = refined
		c.state[ItemInstance.WEIGHT_ADD_KEY] = refined
	return c


static func run_real_crystals(t: TestCase) -> void:
	t.begin("P05-3 局内整摞 · 真压缩、真提炼的大地结晶：报价 = 手算、成交双方账差 = 手算、件数守恒；同会话原单回购双方复原 —— 三套局内规则")
	var run: RunState = G._start(71, &"earth")
	var lv := LevelModule.of(run) if run != null else null
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	lv.taken["god_earth_compress"] = 1
	var src: ItemInstance = NatureGifts.give(run, run.items.get_def(&"dense_basalt"))
	if src == null:
		t.check(false, "发到一块致密玄武岩")
		run.dispose()
		return
	var cnt := EarthHeavenPerk.crystals_for(src)
	if run.board.has_item(src.uid):
		run.board.remove(src.uid)
	else:
		run.storage.remove(src.uid)
	var plain := EarthHeavenPerk.compress(run, [src])
	t.check(plain != null and plain.def.id == &"earth_crystal" and plain.stack_count() == cnt and cnt > 1, "压出一摞 %d 枚大地结晶" % cnt)
	var src2 := ItemInstance.create(src.def)
	var refined := EarthHeavenPerk.compress(run, [src2])
	var plain_copy := ItemInstance.from_dict(plain.to_dict(), run.items)     # 提炼前的那一摞（提炼会把背包里的结晶都重记）
	lv.taken["god_earth_refine"] = 1
	EarthHeavenPerk.on_pick(lv, &"god_earth_refine")
	t.check(refined != null and int(refined.state.get("value_add", 0)) == 1 and not refined.state.has("value"), "提炼后实例记了加值 %s、没记死单价" % str(refined.state.get("value_add", "-") if refined != null else "-"))
	t.eq(_unit_v(plain), _unit_v(refined), "两摞都按现在的提炼次数记（restamp）")
	t.check(not plain_copy.state.has("value_add") and not plain_copy.state.has("value"), "提炼前那一摞没记加值")
	var samples := {"单枚": _crystal(run.items, 1), "压缩 %d 枚" % cnt: plain_copy, "提炼 %d 枚" % cnt: refined, "11 枚": _crystal(run.items, 11)}
	for rid in RULES:
		var r := _rules(rid)
		for k in samples:
			var proto: ItemInstance = samples[k]
			var inst := ItemInstance.from_dict(proto.to_dict(), run.items)
			var want := _want_sell(inst, r)
			var s := _shop(run.items, r, inst, 1000)
			s.home_board.try_add(inst, true)
			var me := s.wallet.balance
			var him := s.purse
			t.check(_offer(s, inst), "%s · %s：放上桌" % [rid, k])
			t.eq(s.goods_right(), want, "%s · %s：报价 %d（一件 %d × %d 件 × %.1f）" % [rid, k, want, _unit_price(inst.def, _unit_v(inst), r), inst.stack_count(), r.shop_sell_ratio])
			t.check(s.deal(), "%s · %s：成交" % [rid, k])
			t.eq([s.wallet.balance - me, him - s.purse], [want, want], "%s · %s：玩家 +%d、商人 −%d" % [rid, k, want, want])
			var held := s.board.get_item(inst.uid)
			t.eq(held.stack_count() if held != null else -1, inst.stack_count(), "%s · %s：商人收下整摞，件数不变" % [rid, k])
			t.eq(s.tag_price(held), want, "%s · %s：同会话原单回购价 = 卖价" % [rid, k])
			_take(s, held)
			t.check(s.deal(), "%s · %s：买回" % [rid, k])
			t.eq([s.wallet.balance, s.purse], [me, him], "%s · %s：双方复原" % [rid, k])
			t.check(s.home_board.has_item(inst.uid) and inst.stack_count() == proto.stack_count(), "%s · %s：原 uid、件数回到己方" % [rid, k])
	run.dispose()


static func run_leave_and_return(t: TestCase) -> void:
	t.begin("P05-3 局内整摞 · 离店再来：卖掉的那摞还在他棋盘上，他按一件定价 × 件数要价（≥ 卖价，买回不赚）；存读后件数、提炼单价不丢")
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	for rid in RULES:
		var r := _rules(rid)
		for refined in [0, 1]:
			var c := _crystal(items, 11, refined)
			var node := MapNode.new()
			node.id = 3
			node.type = &"shop"
			node.content_seed = 21
			var s := _shop(items, r, c, 1000, node)
			s.home_board.try_add(c, true)
			if not _offer(s, c):
				t.check(false, "%s：桌上放得下 11 枚" % rid)
				continue
			var sold := s.goods_right()
			t.check(s.deal(), "%s：卖掉" % rid)
			s.leave()
			# 同一个节点重开（读档就是这条路：node.content["shop"]）
			var again := ShopSession.new(node, r, items, Wallet.new(500), 0.3, 1.0)
			again.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
			again.home_ground = ItemStash.new(4, 0)
			var back := again.board.get_item(c.uid)
			t.check(back != null, "%s · 提炼 %d：再来时那摞还在他棋盘上" % [rid, refined])
			if back == null:
				continue
			t.eq([back.stack_count(), _unit_v(back)], [11, _unit_v(c)], "%s · 提炼 %d：读回来件数 11、单价 %d" % [rid, refined, _unit_v(c)])
			var ask := _unit_price(back.def, _unit_v(back), r) * 11
			t.eq(again.tag_price(back), ask, "%s · 提炼 %d：他要价 %d（一件 × 11）" % [rid, refined, ask])
			t.check(ask > sold, "%s · 提炼 %d：买回 %d > 卖得 %d，绕一圈不赚" % [rid, refined, ask, sold])
			var me := again.wallet.balance
			_take(again, back)
			t.check(again.deal(), "%s：买回" % rid)
			t.eq(me - again.wallet.balance, ask, "%s · 提炼 %d：实扣 = 要价" % [rid, refined])


static func run_merchant_short(t: TestCase) -> void:
	t.begin("P05-3 局内整摞 · 商人钱不够：不能成交、差额牌写他只付得起多少，一分不动、东西不过手（不静默少付）")
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	var r := _rules(&"standard")
	var c := _crystal(items, 11)
	var want := _want_sell(c, r)
	var s := _shop(items, r, c, want - 1)
	s.home_board.try_add(c, true)
	t.check(_offer(s, c), "放上桌")
	var me := s.wallet.balance
	t.eq(s.short_side(), &"his", "缺钱的是商人")
	t.eq(s.status(), {"kind": "cant_pay", "n": want - 1}, "差额牌：他只付得起 %d" % (want - 1))
	t.check(not s.can_deal() and not s.deal(), "成交不了")
	t.eq([s.wallet.balance, s.purse], [me, want - 1], "双方钱都没动")
	t.check(s.board.has_item(c.uid) and not s.is_merchants(c.uid), "东西还是你的（在桌上，没归他）")
	s.cancel_table()
	t.check(s.home_board.has_item(c.uid), "收回")


static func run_mixed_and_split(t: TestCase) -> void:
	t.begin("P05-3 局内整摞 · 多件混放按 uid 各算再相加；拆开卖不比整摞多（floor 只会让拆开更亏），整摞不超过 件数 × 定价 × 比例；破损只打一次折")
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	Formal.hold_later(items)     # 固定种子的货架用旧的随机池，留得出放三件的地方
	var r := _rules(&"standard")
	var a := _crystal(items, 5)
	var b := _crystal(items, 7, 1)
	var gem := ItemInstance.create(items.get_def(&"fire_crystal"))
	var s := _shop(items, r, a, 5000, null, [b, gem])
	var want := 0
	for inst in [a, b, gem]:
		s.home_board.try_add(inst, true)
	for inst in [a, b, gem]:
		t.check(_offer(s, inst), "%s 放上桌" % inst.def.id)
		want += _want_sell(inst, r)
	t.eq(s.goods_right(), want, "三件混放：%d（各算再加）" % want)
	var me := s.wallet.balance
	t.check(s.deal(), "成交")
	t.eq(s.wallet.balance - me, want, "到手 = 各件之和")
	# 拆 / 合：任意 n = a + b，整摞 ≥ 两摞之和；整摞 ≤ n × 定价 × 比例
	var bad := 0
	var over := 0
	var unit := _unit_price(a.def, ItemValue.of(a.def), r)
	for n in range(2, 41):
		var whole := ShopSession.sell_price_for(a.def, _crystal(items, n), r)
		if float(whole) > float(unit * n) * r.shop_sell_ratio + 0.000001:
			over += 1
		for k in range(1, n):
			if ShopSession.sell_price_for(a.def, _crystal(items, k), r) + ShopSession.sell_price_for(a.def, _crystal(items, n - k), r) > whole:
				bad += 1
	t.eq([bad, over], [0, 0], "2～40 枚的所有拆法：拆开不比整摞多，整摞不超上界")
	# 低价取整：单价 5 的贵重品一枚 6 × 0.3 = 1.8 → 1；整摞才把零头收回来
	t.eq(ShopSession.sell_price_for(a.def, _crystal(items, 1), r), floori(float(unit) * r.shop_sell_ratio), "单枚 floor(%d × %.1f)" % [unit, r.shop_sell_ratio])
	# 破损（不可叠）：定价先打折一次，再 × 比例
	var broke := ItemInstance.create(items.get_def(&"fire_crystal"))
	broke.state[WearProfile.CHARGES_KEY] = 0
	t.check(broke.is_broken(), "火焰魔晶石碎了")
	t.eq(ShopSession.sell_price_for(broke.def, broke, r), _want_sell(broke, r), "破损：floor(max(1, round(定价 × %.2f)) × %.1f) = %d" % [broke.def.wear.broken_value_ratio, r.shop_sell_ratio, _want_sell(broke, r)])
	t.check(ShopSession.sell_price_for(broke.def, broke, r) < ShopSession.sell_price_for(gem.def, gem, r), "碎的比好的便宜")


static func run_mercy_and_display(t: TestCase) -> void:
	t.begin("P05-3 局内整摞 · 求饶天平、说明面板与商店收购共用一个估价：整摞按件数")
	var run: RunState = G._start(71, &"earth")
	if run == null:
		t.check(false, "开局")
		return
	var c := _crystal(run.items, 11, 1)
	var econ := run.events.economy
	t.eq(run.events.ransom_value_of(c), ShopSession.sell_price_for(c.def, c, econ), "求饶：天平上这摞的重量 = 局内收购价")
	t.eq(run.events.ransom_value_of(c), _want_sell(c, econ), "= 手算 %d" % _want_sell(c, econ))
	t.check(run.events.ransom_value_of(c) > run.events.ransom_value_of(_crystal(run.items, 1, 1)), "11 枚比 1 枚重")
	run.dispose()


static func run_gem_stack(t: TestCase) -> void:
	t.begin("P05-3 局内整摞 · 宝石化落在一摞上：单价翻倍（不是件数的平方）—— 记的是单价，一摞再按件数乘")
	var run: RunState = G._start(71, &"earth")
	var lv := LevelModule.of(run) if run != null else null
	if lv == null:
		t.check(false, "开局")
		return
	for v in run.board.items():
		if not run.board.acts_as_bag((v as ItemInstance).def):
			run.board.remove((v as ItemInstance).uid)     # 包留着（格子在包里），其余拿走，宝石化只能挑到这一摞或包
	var c := _crystal(run.items, 5)
	if not run.board.try_add(c):
		t.check(false, "棋盘上放得下")
		run.dispose()
		return
	var before := ItemValue.of_instance(c)
	EarthHeavenPerk._gem(lv, run)
	t.eq(ItemValue.of_instance(c), before * 2, "5 枚一摞宝石化：%d → %d（翻倍）" % [before, before * 2])
	t.eq([c.state.has("value"), float(c.state.get("value_mult", 0.0))], [false, 2.0], "记的是倍率 ×2，不是记死的单价")
	run.dispose()

## TRADE-01 行商跑别的图、各店有行情：四张图三档的保底单够付首领那笔钱；倒货的算法和表里一致；同店不算、来回倒不赚第二次；
## 当场反悔还名额；别的角色店价不变；看见过的店记得住、读档还在
extends RefCounted

const R := preload("res://core/run/roles/merchant_route.gd")
const M := preload("res://core/run/roles/merchant_market.gd")
const SEEDS := 50
## 表里「零本金保底」：几单、必要通行费上限
const SURE := {&"free_mode": [2, 10], &"clockwork_hourglass": [3, 15], &"sunken_mine": [4, 20], &"frozen_ford": [4, 20]}


static func _merchant() -> CharacterDef:
	return load("res://data/characters/merchant.tres") as CharacterDef


static func _start(c: TestSupport.Content, chapter: StringName, seed_: int, who: CharacterDef, funds: int = 0) -> RunState:
	var ch := load(ContentPaths.asset_file("chapters", String(chapter))) as ChapterDef
	var rs := RunState.start(ch, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {}, [] as Array[StringName], who,
		[], null, {}, &"", {}, funds)
	if rs != null and rs.phase == RunState.Phase.PICK_SPAWN:
		rs.pick_spawn(rs.map.entry_ids[0])
	return rs


static func run_sure_route(t: TestCase) -> void:
	t.begin("TRADE-01 · 四张图各 50 个种子：零本金跑完保底单，扣掉通行费，够谈判过关")
	var c := TestSupport.load_content("free_mode")
	for chapter: StringName in SURE:
		var want: Array = SURE[chapter]
		var poor: Array[int] = []
		var late: Array[int] = []
		var worst := 0.0
		for seed_ in range(1, SEEDS + 1):
			var rs := _start(c, chapter, seed_, _merchant())
			var core := -1
			for id in rs.map.node_ids():
				if rs.map.get_node(id).type == &"core":
					core = id
			var spent := 0
			var at := rs.travel.current_id
			for _n in int(want[0]):
				var o := R.current_order(rs)
				if o.is_empty():
					break
				var inst := rs.storage.get_item(int(o["uid"]))
				rs.storage.remove(inst.uid)
				rs.board.try_add(inst, true)
				spent += int(R.times(rs, at).get(int(o["to"]), 999))
				at = int(o["to"])
				R.on_moved(rs, at)
			spent += int(R.times(rs, at).get(core, 999))
			rs.wallet.spend(int(want[1]), &"merchant_bribe")
			if R.done_count(rs) != int(want[0]) or R.profit(rs) < R.pass_profit(rs) or not rs.wallet.can_afford(R.pass_price(rs)):
				poor.append(seed_)
			var share := spent / float(CountdownModule.of(rs).left())
			worst = maxf(worst, share)
			if share > 0.8:
				late.append(seed_)
			rs.dispose()
		t.check(poor.is_empty(), "%s：保底 %d 单跑得完、付得起（不够的种子 %s）" % [chapter, want[0], poor])
		t.check(late.is_empty(), "%s：最费时的一局用掉 %d%%，不超过八成（超的种子 %s）" % [chapter, roundi(worst * 100), late])


static func run_tiers(t: TestCase) -> void:
	t.begin("TRADE-01 · 三档门槛、价钱、报酬照表；雷鸣山径不开；八张牌里跑单的几张在新图也有用")
	var c := TestSupport.load_content("free_mode")
	for row in [[&"free_mode", 40, 50, 35], [&"clockwork_hourglass", 70, 80, 35], [&"sunken_mine", 100, 120, 40], [&"frozen_ford", 100, 120, 40]]:
		var rs := _start(c, row[0], 3, _merchant())
		t.eq([R.pass_profit(rs), R.pass_price(rs), R.pay_of(R.current_order(rs))], [row[1], row[2], row[3]], "%s 的一档" % row[0])
		t.check(MerchantCards.useful(rs, &"card_merchant_ramp"), "%s：【走单】有用" % row[0])
		t.check(R.reason_text(R.X_PROFIT, rs).contains(str(row[1])), "拒绝的话写这一档的数")
		rs.dispose()
	var ridge := _start(c, &"thunder_ridge", 3, _merchant())
	t.check(R.state(ridge).is_empty() and M.labels(ridge).is_empty(), "雷鸣山径没有运输单、没有行情")
	ridge.dispose()


## 行商在废墟带 [param funds] 金，图上两个点改成店（货架写死），行情写死：A 收护甲、食物，B 收武器、饰物
static func _two_shops(c: TestSupport.Content, stock: Array, funds: int = 1000, who: CharacterDef = null) -> Dictionary:
	var rs := _start(c, &"free_mode", 5, who if who != null else _merchant(), funds)
	rs.wallet.earn(maxi(0, funds - rs.wallet.balance), &"test")
	if not R.state(rs).is_empty():
		R.state(rs)["start_funds"] = funds
	var ids: Array = rs.map.node_ids().filter(func(id: int) -> bool: return id != rs.travel.current_id).slice(0, 2)
	for id in ids:
		var n := rs.map.get_node(id)
		n.type = &"shop"
		n.content = {"shop_stock": stock}
	if M.applies(rs):
		M.shop_of(rs, ids[0])["wants"] = ["armor", "food"]
		M.shop_of(rs, ids[1])["wants"] = ["weapon", "trinket"]
	return {"run": rs, "a": ids[0], "b": ids[1]}


static func _enter(rs: RunState, id: int) -> ShopSession:
	if rs.events.current_shop != null:
		rs.events.current_shop.leave()
	rs.events._open_shop(rs.map.get_node(id))
	var s := rs.events.current_shop
	s.purse = 5000     # 【构造】钱袋够深，只看价
	return s


static func _hand(s: ShopSession, inst: ItemInstance, from: ItemContainer) -> bool:
	from.remove(inst.uid)
	return s.board.try_add(inst)


static func _buy(t: TestCase, rs: RunState, s: ShopSession, id: StringName) -> ItemInstance:
	for v in s.board.items():
		var inst := v as ItemInstance
		if inst.def.id == id:
			s.board.remove(inst.uid)
			rs.storage.insert(inst, -1)
			t.check(s.deal(), "买下 %s" % id)
			return inst
	t.check(false, "货架上有 %s" % id)
	return null


static func _sell(t: TestCase, rs: RunState, s: ShopSession, inst: ItemInstance) -> int:
	var before := rs.wallet.balance
	var shown := s.offer_price_of(inst)
	t.check(_hand(s, inst, rs.storage), "放上桌")
	t.check(s.deal(), "卖掉")
	t.eq(rs.wallet.balance - before, shown, "按钮上写的价 = 到手的钱")
	return rs.wallet.balance - before


static func run_haul(t: TestCase) -> void:
	t.begin("TRADE-01 · 倒货：甲店买、乙店卖，头一件 140%，第二件 120%，第三件照平常价；来回倒不赚第二次")
	var c := TestSupport.load_content("free_mode")
	var w := _two_shops(c, ["shortsword", "knife", "crude_bow"])
	var rs: RunState = w["run"]
	var s := _enter(rs, w["a"])
	t.not_null(s.market, "行商的店有行情")
	var goods: Array[ItemInstance] = []
	for id: StringName in [&"shortsword", &"knife", &"crude_bow"]:
		var before := rs.wallet.balance
		goods.append(_buy(t, rs, s, id))
		t.eq(before - rs.wallet.balance, s.price_of(goods[-1].def), "%s 照标价买" % id)
	t.eq(s.market.wanted(goods[0]), false, "甲店不要武器")
	s = _enter(rs, w["b"])
	for i in 3:
		var list := s.price_of(goods[i].def)
		var got := _sell(t, rs, s, goods[i])
		var want: int = [roundi(list * 1.4), roundi(list * 1.2), s.sell_price_of(goods[i].def, null)][i]
		t.eq(got, want, "第 %d 件 %s：标价 %d 收 %d" % [i + 1, goods[i].def.id, list, want])
	t.eq(M.line(rs, w["b"]), M.tx("filled"), "收够了")
	t.eq(int(M.shop_of(rs, w["a"])["used"]), 0, "甲店的名额没动")
	# 离店再来，把短剑买回来，拿去也收武器的第三家：不再算
	s = _enter(rs, w["b"])
	var back := _buy(t, rs, s, &"shortsword")
	var third: int = rs.map.node_ids().filter(func(id: int) -> bool: return not id in [w["a"], w["b"], rs.travel.current_id])[0]
	rs.map.get_node(third).type = &"shop"
	rs.map.get_node(third).content = {"shop_stock": ["bread"]}
	M.shop_of(rs, third)["wants"] = ["weapon", "food"]
	s = _enter(rs, third)
	t.eq(_sell(t, rs, s, back), s.sell_price_of(back.def, null), "卖过又买回来的：第三家也照平常价")
	s.leave()
	rs.dispose()


static func run_hundred(t: TestCase) -> void:
	t.begin("TRADE-01 · 自带 100 金的例子：买 100 卖 140，付通行 10，再跑一单 35，利润 65，付 50 后余 115")
	var c := TestSupport.load_content("free_mode")
	var w := _two_shops(c, ["shortsword"], 100)
	var rs: RunState = w["run"]
	var hundred := c.items.get_def(&"shortsword").duplicate() as ItemDef     # 【构造】一件标价正好 100 的武器
	hundred.value = 100
	var inst := ItemInstance.create(hundred)
	t.eq(ItemValue.of(hundred), 100, "标价 100")
	t.check(rs.wallet.spend(100, &"shop"), "甲店花 100 买下")
	rs.storage.insert(inst, -1)
	var s := _enter(rs, w["b"])
	t.eq(_sell(t, rs, s, inst), 140, "乙店收 140")
	s.leave()
	t.check(rs.wallet.spend(R.HUNTER_FEE, &"merchant_bribe"), "付通行 10")
	t.eq([rs.wallet.balance, R.profit(rs)], [130, 30], "钱包 130，利润 30：还不能谈")
	t.check(R.profit(rs) < R.pass_profit(rs), "门槛 40")
	var o := R.current_order(rs)
	var cargo := rs.storage.get_item(int(o["uid"]))
	rs.storage.remove(cargo.uid)
	rs.board.try_add(cargo, true)
	R.on_moved(rs, int(o["to"]))
	t.eq([rs.wallet.balance, R.profit(rs)], [165, 65], "再交一单")
	t.check(R.profit(rs) >= R.pass_profit(rs) and rs.wallet.balance - R.pass_price(rs) == 115, "付 50 后余 115")
	rs.dispose()


static func run_same_shop(t: TestCase) -> void:
	t.begin("TRADE-01 · 同店买卖不赚；当场反悔还名额；承运货、包不能算；一摞按件数占名额；两件一起卖贵的先占")
	var c := TestSupport.load_content("free_mode")
	var w := _two_shops(c, ["shortsword", "knife"])
	var rs: RunState = w["run"]
	var s := _enter(rs, w["b"])
	var sword := _buy(t, rs, s, &"shortsword")
	t.check(not s.market.wanted(sword), "在乙店买的，乙店不算")
	t.eq(_sell(t, rs, s, sword), s.sell_price_of(sword.def, null), "照平常价收")
	var bow := ItemInstance.create(c.items.get_def(&"crude_bow"))
	rs.storage.insert(bow, -1)
	var funds := rs.wallet.balance
	var first := _sell(t, rs, s, bow)
	t.eq(first, roundi(s.price_of(bow.def) * 1.4), "捡来的弓：头一件 140%")
	s.board.remove(bow.uid)
	rs.storage.insert(bow, -1)
	t.check(s.deal(), "当场买回来")
	t.eq([rs.wallet.balance, M.left(rs, w["b"])], [funds, 2], "钱和名额都还原")
	t.eq(_sell(t, rs, s, bow), first, "再卖还是 140%，不多不少")
	var cargo := ItemInstance.create(c.items.get_def(R.CARGO))
	t.check(s.refuse_reason(cargo) != "", "承运货上不了桌")
	t.check(not s.market.wanted(ItemInstance.create(c.items.get_def(&"bag_leather"))), "包不算")
	s = _enter(rs, w["a"])
	var cheap := ItemInstance.create(c.items.get_def(&"leather_armor"))
	var dear := ItemInstance.create(c.items.get_def(&"chain_mail"))
	var q := s.market.quote([cheap, dear])
	var lc := s.price_of(cheap.def)
	var ld := s.price_of(dear.def)
	t.check(lc < ld, "【构造】锁子甲比皮甲贵")
	t.eq([q[dear.uid], q[cheap.uid]], [roundi(ld * 1.4), roundi(lc * 1.2)], "贵的占 140%")
	s.leave()
	rs.dispose()


static func run_others(t: TestCase) -> void:
	t.begin("TRADE-01 · 别的角色：店里没有行情、地图上没有标记、存档不多东西；同一家店的货架和行商的一样")
	var c := TestSupport.load_content("free_mode", ["characters"])
	for seed_ in range(1, 6):
		var shops := []
		for who: CharacterDef in [_merchant(), c.characters.filter(func(x: CharacterDef) -> bool: return x.id == &"marcus")[0]]:
			var rs := _start(c, &"free_mode", seed_, who, 0)
			var id: int = rs.map.node_ids().filter(func(i: int) -> bool: return i != rs.travel.current_id)[0]
			rs.map.get_node(id).type = &"shop"
			rs.map.get_node(id).content = {}
			var s := _enter(rs, id)
			var sword := ItemInstance.create(c.items.get_def(&"shortsword"))
			shops.append(s.board.items().map(func(i: ItemInstance) -> Array: return [i.def.id, s.tag_price(i), i.origin]))
			if who.id != R.CHARACTER:
				t.check(s.market == null and M.labels(rs).is_empty(), "没有行情")
				t.eq(s.offer_price_of(sword), s.sell_price_of(sword.def, sword), "收购价照旧")
				t.check(not rs.map.layout_meta.has(R.KEY), "不记账")
			s.leave()
			rs.dispose()
		t.eq(shops[0], shops[1], "种子 %d 的货架和标价一样" % seed_)


static func run_seen_and_saved(t: TestCase) -> void:
	t.begin("TRADE-01 · 走到相邻的点才看得见、看过就记着；读档行情、名额都在；老存档没有这一段也接得上")
	var c := TestSupport.load_content("free_mode")
	var w := _two_shops(c, ["shortsword"])
	var rs: RunState = w["run"]
	var id: int = w["b"]
	M.shop_of(rs, id)["seen"] = false
	t.check(not M.labels(rs).has(id), "没走近：看不见")
	M.look(rs, rs.map.neighbors(id)[0])
	t.check(String(M.labels(rs).get(id, "")).contains(TagRegistry.name_of(&"weapon")), "走到旁边：写着想要武器")
	M.shop_of(rs, id)["used"] = 1
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), rs.chapter, c.items, c.enemies, c.sets)
	t.check(back != null and M.labels(back) == M.labels(rs) and M.left(back, id) == 1, "读回：标记和名额都在")
	R.state(back).erase(M.KEY)
	M.look(back, back.map.neighbors(id)[0])
	t.check(M.labels(back).has(id) and M.left(back, id) == 2, "老存档：补一份新的")
	t.eq(M.shop_of(back, id)["wants"], M.roll_wants(back.run_seed, id), "照种子定，重开不变")
	back.dispose()
	rs.dispose()

## P05-3b 全局买卖价差校验（docs/collaboration/P05.md，用户 2026-12-14 确认纳入 P05-3b 与 B10）：
## 当前数据全通过；注入临时道具 / 规则做边界（买 100 卖 90 过、卖 91 超标、限量卖 100 等价、卖 101 倒挂）、低价取整、跨店折扣、拆批 / 整批、
## 原价撤销与回购不生利；黄金号角调价前后用真集市、真回收成交对照；探索得来的同状态同价
extends RefCounted


static func _items() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["faiths"]).items


static func _def(id: String, value: int, tags: Array[StringName], stackable: bool = false, rarity: int = 1) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.new()
	d.value = value
	d.rarity = rarity
	d.tags = tags
	d.stackable = stackable
	return d


## 一个只有注入道具的世界：一家固定摊（卖材料）、散货摊（只上珍宝）、没有局内商店；集市一级
static func _world(defs: Array) -> SpreadCheck.Inputs:
	var db := ItemDatabase.new()
	for d in defs:
		db.register(d)
	var mr := MarketRules.new()
	mr.slots_per_level = [4]
	mr.rarity_cap_per_level = [5]
	mr.battle_tags = []
	mr.loose_extra_tags = [&"treasure"]
	mr.loose_bypass_tags = [&"treasure"]
	mr.loose_rarity_min = 0
	mr.loose_rarity_weights = [1.0, 1.0, 1.0, 1.0, 1.0]
	var st := StallDef.new()
	st.id = &"t_stall"
	st.fixed = true
	st.tags = [&"material"]
	var inp := SpreadCheck.Inputs.new()
	inp.items = db
	inp.market = mr
	inp.stalls = [st]
	inp.sell_ratio = 0.5
	inp.rho = 0.9
	return inp


## 局内商店规则（注入）：不排除标签、不抽金银
static func _economy(sell_ratio: float = 0.5) -> EconomyRules:
	var r := EconomyRules.new()
	r.id = &"t_spread"
	r.shop_price_mult = 1.0
	r.shop_sell_ratio = sell_ratio
	r.shop_exclude_tags = []
	r.bullion_shallow = {}
	r.bullion_deep = {}
	r.bullion_premium = 1.1
	return r


## 结果里 id × 买渠道前缀 × 卖渠道前缀 × 数量 的那一行
static func _row(got: Dictionary, id: String, buy: String, sell: String, n: int = 1) -> Dictionary:
	for r in got["rows"]:
		if r["id"] == id and String(r["buy"]).begins_with(buy) and String(r["sell"]).begins_with(sell) and int(r["n"]) == n:
			return r
	return {}


static func run_grade(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 判级按整数：买 100 卖 90 通过、91 超标、100 等价、101 倒挂；买价 ≤ 0 非正")
	t.eq(SpreadCheck.grade(100, 90, 0.9), SpreadCheck.PASS, "100 → 90 通过（刚好 90%）")
	t.eq(SpreadCheck.grade(100, 91, 0.9), SpreadCheck.OVER, "100 → 91 超标")
	t.eq(SpreadCheck.grade(100, 100, 0.9), SpreadCheck.EVEN, "100 → 100 等价")
	t.eq(SpreadCheck.grade(100, 101, 0.9), SpreadCheck.INVERT, "100 → 101 倒挂")
	t.eq(SpreadCheck.grade(0, 0, 0.9), SpreadCheck.NON_POSITIVE, "买价 0 = 非正")
	t.eq(SpreadCheck.grade(-5, 0, 0.9), SpreadCheck.NON_POSITIVE, "买价负数 = 非正")
	t.eq(SpreadCheck.grade(1000, 900, 0.9), SpreadCheck.PASS, "整数比：900/1000 不受浮点误差影响")
	t.eq(SpreadCheck.grade(10, 9, 0.9), SpreadCheck.PASS, "10 → 9 通过（10×S ≤ 9×B 取等）")
	for g in [SpreadCheck.EVEN, SpreadCheck.INVERT, SpreadCheck.NON_POSITIVE]:
		t.check(SpreadCheck.ERRORS.has(g), "%s 是错（导入不产出）" % g)
	t.check(not SpreadCheck.ERRORS.has(SpreadCheck.OVER), "超标是警告，不是导入错")


static func run_current(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 当前数据：所有能买又能卖的都没有等价 / 倒挂 / 非正；可无限重复的不超 90%；固定摊、散货摊、局内商店三类渠道都覆盖到")
	var items := _items()
	var inp := SpreadCheck.from_disk(items)
	var got := SpreadCheck.run(inp)
	var errs: Array = got["errors"]
	t.check(bool(got["ok"]), "没有错：%s" % ("" if errs.is_empty() else SpreadCheck.describe(errs[0])))
	var over: Array = got["over"]
	t.eq(over.size(), 0, "可重复转卖没有超标%s" % ("" if over.is_empty() else "：" + SpreadCheck.describe(over[0])))
	var ch: Dictionary = got["channels"]
	var kinds := {}
	for c in ch:
		kinds[String(c).split("·")[0]] = true
	for k in [SpreadCheck.BUY_FIXED, SpreadCheck.BUY_LOOSE, SpreadCheck.BUY_RUN]:
		t.check(kinds.has(k), "覆盖渠道：%s" % k)
	t.check((got["rows"] as Array).size() > 100, "比了 %d 行" % (got["rows"] as Array).size())
	t.check(inp.shop_mult < 1.0, "局内买价按能叠到的最大折扣算（×%.3f）" % inp.shop_mult)
	t.eq(inp.rho, EconomyCheck.target_of(StandardCraft.rules()), "上限读 craft_rules 的 economy.max_recovery")
	# 有限供给超过上限的逐行写了供给（库存、换货代价），判「超标」而不是通过
	for r in got["limited"]:
		if String(r["supply"]).is_empty() or r["grade"] != SpreadCheck.OVER:
			t.check(false, "有限供给行没写供给：%s" % SpreadCheck.describe(r))
			return
	var lim: Array = got["limited"]
	t.check(lim.all(func(r: Dictionary) -> bool: return String(r["supply"]).contains("换货")), "有限供给 %d 行，说明都带库存与换货代价" % lim.size())
	t.check((got["uncovered"] as Array).size() >= 1, "没覆盖的写明：%s" % "；".join(got["uncovered"]))


static func run_injected_fixed(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 注入：固定摊（无限）买 100，基地卖 90 通过 / 91 超标（可重复，B10 不过）/ 100 等价 / 101 倒挂")
	var m := _def("t_mat_100", 100, [&"material"])
	for case in [[0.9, 90, SpreadCheck.PASS], [0.91, 91, SpreadCheck.OVER], [1.0, 100, SpreadCheck.EVEN], [1.01, 101, SpreadCheck.INVERT]]:
		var inp := _world([m])
		inp.sell_ratio = float(case[0])
		var got := SpreadCheck.run(inp)
		var r := _row(got, "t_mat_100", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE)
		t.eq(int(r.get("B", -1)), 100, "买价 = 集市真价 100")
		t.eq(int(r.get("S", -1)), int(case[1]), "卖价 = 基地真回收 %d" % int(case[1]))
		t.eq(r.get("grade", ""), case[2], "卖比 %.2f → %s" % [float(case[0]), case[2]])
		t.check(bool(r.get("repeatable", false)), "固定摊买、基地卖 = 可无限重复")
		var errors := SpreadCheck.ERRORS.has(String(case[2]))
		t.eq(bool(got["ok"]), not errors, "导入 ok = %s" % str(not errors))
		t.eq((got["over"] as Array).size(), 1 if case[2] == SpreadCheck.OVER else 0, "可重复超标行数")


static func run_injected_limited(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 注入：散货摊（限量）的贵重品面值全收 —— 买价 ×1.00 等价、×0.99 倒挂（限量也是错）、×1.12 通过")
	var v := _def("t_gem_100", 100, [&"valuable", &"treasure"], false, 3)
	for case in [[1.0, 100, SpreadCheck.EVEN], [0.99, 99, SpreadCheck.INVERT], [1.12, 112, SpreadCheck.PASS]]:
		var inp := _world([v])
		inp.market.valuable_price_mult = float(case[0])
		var got := SpreadCheck.run(inp)
		var r := _row(got, "t_gem_100", SpreadCheck.BUY_LOOSE, SpreadCheck.SELL_BASE)
		t.eq(int(r.get("B", -1)), int(case[1]), "散货摊真买价 %d" % int(case[1]))
		t.eq(int(r.get("S", -1)), 100, "基地面值全收 100")
		t.eq(r.get("grade", ""), case[2], "×%.2f → %s" % [float(case[0]), case[2]])
		t.check(not bool(r.get("repeatable", true)), "散货摊 = 有限供给")
		t.eq(bool(got["ok"]), case[2] == SpreadCheck.PASS, "等价 / 倒挂即使限量也不放行")
	t.check(_row(SpreadCheck.run(_world([v])), "t_gem_100", SpreadCheck.BUY_FIXED, "").is_empty(), "贵重品不上固定摊")


static func run_rounding(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 低价取整：贵重品买价向上取整（面值 1 → 2，四舍五入会是 1 = 等价）；普通货低价不倒挂")
	var gem1 := _def("t_gem_1", 1, [&"valuable", &"treasure"], false, 3)
	var gem5 := _def("t_gem_5", 5, [&"valuable", &"treasure"], false, 3)
	var mat1 := _def("t_mat_1", 1, [&"material"])
	var mat3 := _def("t_mat_3", 3, [&"material"])
	var inp := _world([gem1, gem5, mat1, mat3])
	inp.market.valuable_price_mult = 1.12
	var got := SpreadCheck.run(inp)
	t.eq(Market.price_of(inp.market, gem1), 2, "面值 1 × 1.12 向上取整 = 2")
	t.eq(roundi(1.0 * 1.12), 1, "（对照）四舍五入 = 1")
	t.eq(SpreadCheck.grade(roundi(1.0 * 1.12), 1, 0.9), SpreadCheck.EVEN, "（对照）若四舍五入：买 1 卖 1 等价")
	t.eq(_row(got, "t_gem_1", SpreadCheck.BUY_LOOSE, SpreadCheck.SELL_BASE).get("grade", ""), SpreadCheck.PASS, "面值 1：买 2 卖 1 通过")
	t.eq(Market.price_of(inp.market, gem5), 6, "面值 5 × 1.12 = 5.6 → 6")
	t.eq(Market.price_of(inp.market, mat1), 1, "普通货买价至少 1")
	t.eq(_row(got, "t_mat_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE).get("S", -1), 0, "价值 1 回收向下取整 = 0")
	t.eq(_row(got, "t_mat_3", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE).get("grade", ""), SpreadCheck.PASS, "价值 3：买 3 卖 1 通过")
	t.check(bool(got["ok"]), "整批没错")
	var exact := _def("t_gem_25", 25, [&"valuable", &"treasure"], false, 3)
	inp = _world([exact])
	inp.market.valuable_price_mult = 1.12
	t.eq(Market.price_of(inp.market, exact), 28, "25 × 1.12 = 28 整（浮点 28.000000004 不多收 1）")


static func run_batch(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 拆批 / 整批：可堆叠的按 1、2、3、10 件各比一次 —— 卖比 0.95、价值 10：单件取整 9（90%）过，10 件 95（95%）超标")
	var m := _def("t_stack_10", 10, [&"material"], true)
	var inp := _world([m])
	inp.sell_ratio = 0.95
	var got := SpreadCheck.run(inp)
	var one := _row(got, "t_stack_10", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, 1)
	var ten := _row(got, "t_stack_10", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, 10)
	t.eq([one.get("B", -1), one.get("S", -1), one.get("grade", "")], [10, 9, SpreadCheck.PASS], "单件 10 → 9 通过")
	t.eq([ten.get("B", -1), ten.get("S", -1), ten.get("grade", "")], [100, 95, SpreadCheck.OVER], "整批 100 → 95 超标")
	t.eq((got["over"] as Array).size() >= 1, true, "只比单件会漏掉，整批比出来了")
	var solo := _def("t_solo_10", 10, [&"material"], false)
	inp = _world([solo])
	inp.sell_ratio = 0.95
	got = SpreadCheck.run(inp)
	t.eq(_row(got, "t_solo_10", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, 10), {}, "不能堆叠的只比单件（每件各自取整）")
	t.eq((got["over"] as Array).size(), 0, "不能堆叠的单件 90% 通过")


static func run_run_shop(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 局内商店：普通货按最大折扣买（100 × 0.9 = 90）；贵重品按面值加手续费、不吃折扣（110），基地卖 100 = 0.909 有限供给超上限待验；旧算法（吃折扣 90）倒挂")
	var mat := _def("t_mat_100", 100, [&"material"])
	var gem := _def("t_gem_100", 100, [&"valuable"], false, 3)
	var inp := _world([mat, gem])
	inp.economies = [_economy(0.5)]
	inp.shop_mult = 0.9
	inp.market.valuable_price_mult = 1.12
	var got := SpreadCheck.run(inp)
	var rm := _row(got, "t_mat_100", SpreadCheck.BUY_RUN, SpreadCheck.SELL_BASE)
	t.eq([rm.get("B", -1), rm.get("S", -1), rm.get("grade", "")], [90, 50, SpreadCheck.PASS], "普通货 90 → 基地 50")
	var rr := _row(got, "t_mat_100", SpreadCheck.BUY_RUN, SpreadCheck.SELL_RUN)
	t.eq([rr.get("B", -1), rr.get("S", -1)], [90, 50], "卖回局内商人按不打折定价 × 卖比（100 × 0.5）")
	var rg := _row(got, "t_gem_100", SpreadCheck.BUY_RUN, SpreadCheck.SELL_BASE)
	t.eq([rg.get("B", -1), rg.get("S", -1), rg.get("grade", "")], [110, 100, SpreadCheck.OVER], "贵重品 110 → 基地 100（0.909）")
	t.check(not bool(rg.get("repeatable", true)), "局内商店 = 有限供给，记待验不算可重复超标")
	t.check((got["limited"] as Array).any(func(r: Dictionary) -> bool: return r["id"] == "t_gem_100"), "列进有限供给超上限")
	t.check(bool(got["ok"]), "没有错")
	t.eq(ShopSession.price_for(gem, inp.economies[0], 0.9), ShopSession.price_for(gem, inp.economies[0], 1.0), "讨价 buff 对贵重品不生效")
	var old_b := roundi(100.0 * 1.0 * 0.9)
	t.eq(SpreadCheck.grade(old_b, 100, 0.9), SpreadCheck.INVERT, "（对照）旧算法 90 买进、基地 100 卖出 = 倒挂")


static func run_cross_shop(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 跨店折扣：在一家店打折买进、到同一套局内规则的另一家卖出 —— 卖比 0.95 时 90 → 95 倒挂报错；不同规则的店不互卖")
	var mat := _def("t_mat_100", 100, [&"material"])
	var inp := _world([mat])
	inp.economies = [_economy(0.95)]
	inp.shop_mult = 0.9
	var got := SpreadCheck.run(inp)
	var r := _row(got, "t_mat_100", SpreadCheck.BUY_RUN, SpreadCheck.SELL_RUN)
	t.eq([r.get("B", -1), r.get("S", -1), r.get("grade", "")], [90, 95, SpreadCheck.INVERT], "90 → 95 倒挂")
	t.check(not bool(got["ok"]), "导入报错（限量也不放行）")
	var other := _economy(0.95)
	other.id = &"t_spread_b"
	inp.economies = [_economy(0.5), other]
	got = SpreadCheck.run(inp)
	var cross := (got["rows"] as Array).filter(func(x: Dictionary) -> bool:
		return x["id"] == "t_mat_100" and String(x["buy"]).ends_with("t_spread") and String(x["sell"]).ends_with("t_spread_b"))
	t.eq(cross.size(), 0, "A 规则店买的不卖给 B 规则的商人（一局一套规则）")
	t.check((got["rows"] as Array).any(func(x: Dictionary) -> bool:
		return x["id"] == "t_mat_100" and String(x["buy"]).begins_with(SpreadCheck.BUY_FIXED) and String(x["sell"]).ends_with("t_spread_b")), "基地买的可以带进任何一局卖")
	t.check(not bool(got["ok"]), "固定摊 100 → B 规则店 95 也是错（带进局里卖）")


static func run_shop_buyback(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 真局内商店：这次卖给他的按你拿到的价原价买回（撤销，豁免）；卖—买回—再卖钱袋不涨；离开再来按正常价（高于卖价），回购不生利")
	var db := ItemDatabase.new()
	db.load_dir()
	var r := _economy(0.3)
	r.shop_stock = 6
	r.shop_purse_base = 100000
	r.shop_purse_depth = 0
	r.shop_bag_slot_chance = 0.0
	r.bullion_slot_chance = 0.0
	var n := MapNode.new()
	n.id = 1
	n.type = &"shop"
	n.content_seed = 11
	var wallet := Wallet.new(100000)
	var s := ShopSession.new(n, r, db, wallet, 0.3, 0.9)
	s.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
	s.home_ground = ItemStash.new(4, 0)
	var mine := ItemInstance.create(db.get_def(&"longsword"))
	s.home_board.try_add(mine, true)
	var sell := s.sell_price_of(mine.def, mine)
	var start := wallet.balance
	for round_i in 3:
		s.home_board.remove(mine.uid)
		s.board.try_add(mine, true)
		s.sync()
		t.check(s.deal(), "第 %d 轮：卖给他" % (round_i + 1))
		t.eq(wallet.balance, start + sell, "到手 %d" % sell)
		t.eq(s.tag_price(s.board.get_item(mine.uid)), sell, "挂你拿到的价")
		s.board.remove(mine.uid)
		s.home_board.try_add(mine, true)
		s.sync()
		t.check(s.deal(), "原价买回")
		t.eq(wallet.balance, start, "第 %d 轮：卖了又买回，钱不多不少" % (round_i + 1))
	t.check(s.price_of(mine.def) > sell, "正常价 %d 高于卖价 %d：离开再来买回要亏" % [s.price_of(mine.def), sell])
	t.eq(SpreadCheck.grade(sell, sell, 0.9), SpreadCheck.EVEN, "原价撤销本身是等价 —— 所以 SpreadCheck 不把它算进交易（豁免），这里单测")
	t.eq(SpreadCheck.grade(sell - 1, sell, 0.9), SpreadCheck.INVERT, "反例：若回购挂价比卖价低 1，卖—买回循环就会倒挂生钱")


static func run_golden_horn(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 黄金号角真成交对照：散货摊买、基地卖 —— 调价前 1000 → 1000 等价，调价后 1120 → 1000；探索得来的同状态一样 1000")
	var items := _items()
	var rules := Market.load_rules()
	t.eq(rules.valuable_price_mult, 1.12, "集市规则：贵重品买价 ×1.12")
	var before := rules.duplicate() as MarketRules
	before.valuable_price_mult = 1.0
	var horn := items.get_def(&"golden_horn")
	t.not_null(horn, "有黄金号角")
	if horn == null:
		return
	t.check(Market.loose_candidates(rules, items).has(&"golden_horn"), "黄金号角在散货摊货池里")
	var paid := {}
	var got := {}
	for k in ["before", "after"]:
		var mr: MarketRules = before if k == "before" else rules
		var m := MetaState.new(GameFlow.load_meta_rules())
		m.facility_levels[Market.ID] = mr.slots_per_level.size()
		m.funds = 5000
		m.market_stock = [{"id": "golden_horn"}]
		var inst := Market.buy(m, mr, items, 0)
		t.not_null(inst, "%s：买到" % k)
		if inst == null:
			return
		paid[k] = 5000 - m.funds
		var f0 := m.funds
		var sold := m.sell_item(inst.uid, GameFlow.load_meta_rules().sell_ratio)
		got[k] = sold
		t.eq(m.funds - f0, sold, "%s：卖出到手记进资金" % k)
	t.eq([paid["before"], got["before"]], [1000, 1000], "调价前：实付 1000、回收 1000（等价）")
	t.eq(SpreadCheck.grade(int(paid["before"]), int(got["before"]), 0.9), SpreadCheck.EVEN, "调价前判等价")
	t.eq([paid["after"], got["after"]], [1120, 1000], "调价后：实付 1120、回收 1000")
	t.eq(SpreadCheck.grade(int(paid["after"]), int(got["after"]), 0.9), SpreadCheck.PASS, "调价后 0.893 通过")
	var explored := ItemInstance.create(horn)
	t.eq(MetaState.sell_price_of(explored, GameFlow.load_meta_rules().sell_ratio), int(got["after"]), "探索得来的同状态黄金号角回收一样（同物同价）")
	t.eq(rules.price_mult, before.price_mult, "其他摊位倍率不变")


static func run_others_unchanged(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 调价只动贵重品：非贵重品集市价仍按 round(价值 × price_mult)；局内非贵重品价仍吃讨价；金银照旧")
	var items := _items()
	var rules := Market.load_rules()
	var econ: EconomyRules = load(ContentPaths.asset_file("economy_rules", "standard"))
	var changed := 0
	var checked := 0
	for id in items.ids():
		var d := items.get_def(id)
		if d == null:
			continue
		checked += 1
		if not d.is_valuable() and Market.price_of(rules, d) != maxi(1, roundi(float(ItemValue.of(d)) * rules.price_mult)) * PackRules.copies(d):     # BAG-PACK-01：裂隙双袋一次两只
			changed += 1
		if not d.is_valuable() and not d.is_bullion() and ShopSession.price_for(d, econ, 0.9) != maxi(1, roundi(float(ItemValue.of(d)) * econ.shop_price_mult * 0.9)):
			changed += 1
		if d.is_bullion() and ShopSession.price_for(d, econ, 0.9) != maxi(1, ceili(float(ItemValue.of(d)) * econ.bullion_premium - 0.000001)):
			changed += 1
	t.check(checked > 100, "查了 %d 件" % checked)
	t.eq(changed, 0, "非贵重品、金银的价钱公式不变")


static func run_import_gate(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 导入反例：倒挂 / 等价报错（导入不产出）；可重复超标、有限供给超上限只警告；局内规则和讨价 buff 从本批产物里读")
	var cases := [
		["固定摊卖 101", [_def("t_mat_100", 100, [&"material"])], 1.01, 1.12, false, 1, 0],
		["固定摊卖 100", [_def("t_mat_100", 100, [&"material"])], 1.0, 1.12, false, 1, 0],
		["固定摊卖 91", [_def("t_mat_100", 100, [&"material"])], 0.91, 1.12, true, 0, 1],
		["散货摊贵重品 ×1.0", [_def("t_gem_100", 100, [&"valuable", &"treasure"], false, 3)], 0.5, 1.0, false, 1, 0],
		["全部正常", [_def("t_mat_100", 100, [&"material"]), _def("t_gem_100", 100, [&"valuable", &"treasure"], false, 3)], 0.5, 1.12, true, 0, 0],
	]
	for c in cases:
		var w := _world(c[1])
		var eco := EconomyCheck.Inputs.new()
		eco.items = w.items
		eco.market = w.market
		eco.market.valuable_price_mult = float(c[3])
		eco.stalls = w.stalls
		eco.sell_ratio = float(c[2])
		eco.rho = 0.9
		var econ := _economy(0.3)
		econ.shop_exclude_tags = [&"material", &"valuable"]     # 局内商店不卖这两件，只看基地两种摊
		econ.shop_price_mult = 2.0     # 离店买回也贵（导入一直比买回；这里只看基地两种摊）
		econ.bullion_premium = 1.2
		var report := ImportReport.new()
		ContentImporter._validate_spread(eco, {"res://t/econ.tres": econ}, report)
		var errs := report.errors.filter(func(e: Dictionary) -> bool: return String(e.get("path", "")) == "spread")
		var warns := report.warnings.filter(func(e: Dictionary) -> bool: return String(e.get("path", "")) == "spread")
		t.eq(report.ok(), bool(c[4]), "%s：导入 %s" % [c[0], "通过" if bool(c[4]) else "报错不产出"])
		t.eq(errs.size(), int(c[5]), "%s：错误 %d 条" % [c[0], int(c[5])])
		t.eq(warns.size(), int(c[6]), "%s：警告 %d 条" % [c[0], int(c[6])])
	# 本批产物里的局内规则 + 讨价 buff：局内贵重品按面值加手续费，打不了折
	var gem := _def("t_gem_100", 100, [&"valuable"], false, 3)
	var w2 := _world([gem])
	var eco2 := EconomyCheck.Inputs.new()
	eco2.items = w2.items
	eco2.market = w2.market
	eco2.market.valuable_price_mult = 1.12
	eco2.stalls = w2.stalls
	eco2.sell_ratio = 0.5
	eco2.rho = 0.9
	var buff := RunBuffDef.new()
	var cut := ShopPriceMult.new()
	cut.factor = 0.5
	buff.effects = [cut]
	var rep2 := ImportReport.new()
	ContentImporter._validate_spread(eco2, {"res://t/econ.tres": _economy(0.3), "res://t/buff.tres": buff}, rep2)
	t.check(rep2.ok(), "讨价 ×0.5 也不让局内贵重品倒挂（买价不吃折扣）")
	t.eq(rep2.warnings.filter(func(e: Dictionary) -> bool: return String(e.get("message", "")).contains("有限供给")).size(), 1, "局内贵重品 110 → 100 记一条有限供给待验")


static func _bag_pool(bag: ItemDef) -> BagPool:
	var pool := BagPool.new()
	var e := BagPoolEntry.new()
	e.bag = bag.id
	e.weight = 1.0
	pool.entries = [e]
	return pool


static func run_slot_counterexamples(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 第二轮（Codex 168a7dc8f）：只在独立货位才出现的等价 / 倒挂 —— 基地散货摊包位、局内包位、地图写死的货架；不比这些货位时漏掉，比了拦下")
	# 基地散货摊包位：包只从包位上架（普通候选排除包），回收比 1.0 → 等价
	var bag := _def("t_bag_100", 100, [&"bag"])
	bag.is_bag = true
	var w := _world([bag])
	w.market.slots_per_level = [4, 6, 8]
	w.market.rarity_cap_per_level = [5, 5, 5]
	w.market.bag_slot_from_level = 3
	w.sell_ratio = 1.0
	var miss := SpreadCheck.run(w)
	t.check(bool(miss["ok"]) and _row(miss, "t_bag_100", SpreadCheck.BUY_LOOSE, SpreadCheck.SELL_BASE).is_empty(), "（对照）不比包位：这只包根本没进表，判不出")
	w.buy_back = false     # 下面两处对照只看包位、货架本身（离店买回另有一条，见 run_buy_back）
	w.bag_pool = _bag_pool(bag)
	var hit := SpreadCheck.run(w)
	var r := _row(hit, "t_bag_100", SpreadCheck.BUY_LOOSE + "·" + SpreadCheck.BUY_BAG, SpreadCheck.SELL_BASE)
	t.eq([r.get("B", -1), r.get("S", -1), r.get("grade", "")], [100, 100, SpreadCheck.EVEN], "比了包位：散货摊包位 100 → 基地 100 等价")
	t.check(not bool(hit["ok"]), "导入报错")
	w.market.bag_slot_from_level = 4
	t.check(bool(SpreadCheck.run(w)["ok"]), "集市级数到不了包位那一级：不上架、不报")
	# 局内包位：店价倍率 0.4 买包、基地 0.5 收 → 倒挂；包不在普通候选里
	var w2 := _world([bag])
	w2.buy_back = false
	var econ := _economy(0.3)
	econ.shop_price_mult = 0.4
	econ.shop_bag_slot_chance = 1.0
	w2.economies = [econ]
	t.check(bool(SpreadCheck.run(w2)["ok"]), "（对照）不比包位：判不出")
	w2.bag_pool = _bag_pool(bag)
	var hit2 := SpreadCheck.run(w2)
	var r2 := _row(hit2, "t_bag_100", SpreadCheck.BUY_RUN + "·" + SpreadCheck.BUY_BAG, SpreadCheck.SELL_BASE)
	t.eq([r2.get("B", -1), r2.get("S", -1), r2.get("grade", "")], [40, 50, SpreadCheck.INVERT], "比了包位：局内包位 40 → 基地 50 倒挂")
	t.check(not bool(hit2["ok"]), "导入报错")
	econ.shop_bag_slot_chance = 0.0
	t.check(_row(SpreadCheck.run(w2), "t_bag_100", SpreadCheck.BUY_RUN + "·" + SpreadCheck.BUY_BAG, SpreadCheck.SELL_BASE).is_empty(), "这套规则不开包位：不比")
	# 地图写死的货架：珍宝在局内候选里被排除，只有货架上有；手续费 1.0 → 面值买、面值收 = 等价
	var gem := _def("t_gem_shelf", 100, [&"valuable", &"treasure"], false, 3)
	var w3 := _world([gem])
	w3.buy_back = false
	w3.market.loose_bypass_tags = []
	w3.market.loose_extra_tags = []
	var e3 := _economy(0.3)
	e3.shop_exclude_tags = [&"treasure"]
	e3.bullion_premium = 1.0
	w3.economies = [e3]
	t.check(bool(SpreadCheck.run(w3)["ok"]), "（对照）不比货架：判不出")
	w3.shelves = [{"where": "t_map#7", "ids": ["t_gem_shelf"]}]
	var hit3 := SpreadCheck.run(w3)
	var r3 := _row(hit3, "t_gem_shelf", SpreadCheck.BUY_RUN + "·" + SpreadCheck.BUY_SHELF, SpreadCheck.SELL_BASE)
	t.eq([r3.get("B", -1), r3.get("S", -1), r3.get("grade", "")], [100, 100, SpreadCheck.EVEN], "比了货架：t_map#7 的货架 100 → 基地 100 等价")
	t.check(not bool(hit3["ok"]), "导入报错")
	t.check(String(r3.get("supply", "")).contains("t_map#7"), "供给写明是哪张地图哪个节点")
	e3.bullion_premium = 1.12
	t.check(bool(SpreadCheck.run(w3)["ok"]), "手续费 1.12：112 → 100 通过")
	# 导入层：本批产物里的包池会被拿来比（没有就用标准包池）；等价报错、不产出
	var w4 := _world([bag])
	w4.market.slots_per_level = [4, 6, 8]
	w4.market.rarity_cap_per_level = [5, 5, 5]
	w4.market.bag_slot_from_level = 3
	var eco := EconomyCheck.Inputs.new()
	eco.items = w4.items
	eco.market = w4.market
	eco.stalls = w4.stalls
	eco.sell_ratio = 1.0
	eco.rho = 0.9
	var econ4 := _economy(0.3)
	econ4.shop_exclude_tags = [&"bag"]
	econ4.shop_price_mult = 2.0     # 局内包位、离店买回都贵，导入这里只看散货摊包位
	var rep0 := ImportReport.new()
	ContentImporter._validate_spread(eco, {"res://t/econ.tres": econ4}, rep0)
	t.check(rep0.ok(), "（对照）本批没有这只包的包池：标准包池里没它，导入不报")
	var pool := _bag_pool(bag)
	pool.id = w4.market.bag_pool
	var rep := ImportReport.new()
	ContentImporter._validate_spread(eco, {"res://t/econ.tres": econ4, "res://t/pool.tres": pool}, rep)
	var errs := rep.errors.filter(func(e: Dictionary) -> bool: return String(e.get("path", "")) == "spread" and String(e.get("message", "")).contains("t_bag_100"))
	t.check(not rep.ok(), "本批包池里有它：导入报错不产出")
	var msgs := errs.map(func(e: Dictionary) -> String: return String(e["message"]))
	t.eq(msgs.filter(func(m: String) -> bool: return m.begins_with("等价") and m.contains("散货摊·包位")).size(), 1, "报了这只包在散货摊包位等价")
	t.eq(msgs.size(), 1, "只报这一条（局内包位、离店买回 ×2.0 都不倒挂）")


static func run_quantity_bound(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 批量（Codex 49a9235cb）：只在某个数量才超标的 —— 单价 1、卖比 0.95：10 件 9/10 通过，11 件 10/11 超标；上界行按未取整的 V·r/p 精确判，超标再给一个实算见证；百万件样本会漏的 0.9000005 也判出；等价 / 倒挂在 1 件就判出")
	var m := _def("t_stack_1", 1, [&"material"], true)
	var w := _world([m])
	w.sell_ratio = 0.95
	var got := SpreadCheck.run(w)
	var ten := _row(got, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, 10)
	var eleven := _row(got, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, 11)
	var bound := _row(got, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, SpreadCheck.STACK_BOUND)
	t.eq([ten.get("S", -1), ten.get("grade", "")], [9, SpreadCheck.PASS], "10 件：到手 9，90% 通过")
	t.eq([eleven.get("S", -1), eleven.get("grade", "")], [10, SpreadCheck.OVER], "11 件：到手 10，90.9% 超标")
	t.eq([bound.get("B", -1), bound.get("S", -1), bound.get("grade", "")], [100, 95, SpreadCheck.OVER], "上界：1×0.95 / 1 = 95/100，精确比超标")
	t.check((got["over"] as Array).size() >= 2, "可重复超标报出（11 件与上界）")
	t.eq((got["inexact"] as Array).size(), 0, "0.95 两位小数，判得了")
	# 只在大数量才超标、百万件样本恰好落在 90% 上的（Codex 的数学反例）：V = p = 1、卖比 0.9000005
	w.sell_ratio = 0.9000005
	t.eq(floori(1000000 * 0.9000005), 900000, "（对照）旧做法的百万件样本：到手 900000，正好 90%，判通过 —— 漏")
	var odd := SpreadCheck.run(w)
	for n in [1, 2, 3, 10, 11]:
		t.eq(_row(odd, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, n).get("grade", ""), SpreadCheck.PASS, "%d 件：通过（样本行都不超）" % n)
	var ob := _row(odd, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, SpreadCheck.STACK_BOUND)
	t.eq([ob.get("B", -1), ob.get("S", -1), ob.get("grade", "")], [10000000, 9000005, SpreadCheck.OVER], "上界：9000005 / 10^7 精确比超 90%")
	var wit: Array = (odd["rows"] as Array).filter(func(r: Dictionary) -> bool: return bool(r.get("witness", false)) and r["id"] == "t_stack_1" and r["sell"] == SpreadCheck.SELL_BASE)
	t.eq(wit.size(), 1, "超标给一行见证")
	if wit.size() == 1:
		var wn := int(wit[0]["n"])
		t.eq(wn, 2000001, "见证数量 floor(1000·10^7 / 5000) + 1 = 2000001")
		t.eq([wit[0]["B"], wit[0]["S"], wit[0]["grade"]], [2000001, 1800001, SpreadCheck.OVER], "见证那一摞用游戏函数实算：付 2000001 回 1800001，超标")
	# Codex 举的 200001 件同样超：说明见证不一定是最小的，只要求可证
	var inst := ItemInstance.create(m)
	inst.set_stack(200001)
	t.eq(MetaState.sell_price_of(inst, 0.9000005), 180001, "200001 件：回 180001 > 0.9 × 200001（Codex 手算）")
	t.check(not (odd["over"] as Array).is_empty(), "可重复超标报出")
	# 任何数量都不超标的：卖比 0.9 —— 上界正好 0.9，整数比取等通过
	w.sell_ratio = 0.9
	var ok := SpreadCheck.run(w)
	t.eq((ok["over"] as Array).size(), 0, "卖比 0.9：所有数量（含上界）都不超")
	t.eq(_row(ok, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, SpreadCheck.STACK_BOUND).get("grade", ""), SpreadCheck.PASS, "上界 9/10 取等通过")
	# 判不了的精度：超过 9 位小数的回收比 → 导入报错，不放行
	w.sell_ratio = 0.1234567891234
	var bad := SpreadCheck.run(w)
	t.check(not bool(bad["ok"]) and (bad["inexact"] as Array).size() == 1, "卖比 13 位小数：上界判不了，记一条，不放行")
	# 局内商人收整摞 = floor(一件定价 × 件数 × 出售比例)（Codex 74fd078e8 返修）：样本行按件数涨，也有上界行
	var w2 := _world([m])
	var e2 := _economy(0.3)
	w2.economies = [e2]
	var got2 := SpreadCheck.run(w2)
	var p1 := ShopSession.price_for(m, e2)
	for n in [1, 2, 3, 10, 11]:
		var r := _row(got2, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_RUN, n)
		t.eq(r.get("S", -1), floori(float(p1 * n) * 0.3), "局内商人收 %d 件：floor(%d × %d × 0.3)" % [n, p1, n])
	var rb := _row(got2, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_RUN, SpreadCheck.STACK_BOUND)
	t.eq([rb.get("B", -1), rb.get("S", -1)], [10, 3 * p1], "局内上界行：一件定价 × 0.3 = %d×3/10，精确比" % p1)
	var eleven_run := ItemInstance.create(m)
	eleven_run.set_stack(11)
	t.eq(ShopSession.sell_price_for(m, eleven_run, e2), floori(float(p1 * 11) * 0.3), "局内商人收 11 件一摞按 11 件算（不再等于 1 件）")
	# 局内上界的超标见证：出售比例 0.95、一件定价 1 → 0.95 > 0.9，见证那一摞实算超标
	var e3 := _economy(0.95)
	w2.economies = [e3]
	var got3 := SpreadCheck.run(w2)
	var wit3: Array = (got3["rows"] as Array).filter(func(r: Dictionary) -> bool: return bool(r.get("witness", false)) and String(r["sell"]).begins_with(SpreadCheck.SELL_RUN) and String(r["buy"]).begins_with(SpreadCheck.BUY_FIXED))
	t.eq(wit3.size(), 1, "局内出售比例 0.95：上界超标，给一行见证")
	if wit3.size() == 1:
		t.eq(wit3[0]["grade"], SpreadCheck.OVER, "见证 ×%d 实算超标" % int(wit3[0]["n"]))
	# 等价 / 倒挂不会只藏在某个数量：V·r ≥ p 时 1 件就判
	for ratio in [1.0, 1.3]:
		w.sell_ratio = ratio
		var e := SpreadCheck.run(w)
		var first := _row(e, "t_stack_1", SpreadCheck.BUY_FIXED, SpreadCheck.SELL_BASE, 1)
		t.check(SpreadCheck.ERRORS.has(String(first.get("grade", ""))), "卖比 %.1f：1 件那一行就是 %s" % [ratio, first.get("grade", "")])


static func run_bullion_real_shop(t: TestCase) -> void:
	t.begin("P05-3b 价差 · 第二轮：金银手续费 1.12 —— 真局内商店的标价 = 实扣 = ceil(面值 × 1.12)，讨价不打折；局内回收 = floor(标价 × 卖比)；基地面值收；回收率 ≤ 90%")
	var db := ItemDatabase.new()
	db.load_dir()
	var base: EconomyRules = load(ContentPaths.asset_file("economy_rules", "standard"))
	t.eq(base.bullion_premium, 1.12, "正式规则：bullion_premium 1.12")
	var seen := 0
	for s_ in 40:
		var r := base.duplicate() as EconomyRules
		r.bullion_slot_chance = 1.0
		r.shop_bag_slot_chance = 0.0
		r.shop_purse_base = 100000
		var n := MapNode.new()
		n.id = 1
		n.type = &"shop"
		n.content_seed = 100 + s_
		var wallet := Wallet.new(100000)
		var s := ShopSession.new(n, r, db, wallet, 0.5 * (s_ % 3), 0.9)
		s.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
		s.home_ground = ItemStash.new(4, 0)
		var gold: ItemInstance = null
		for v in s.board.items():
			if (v as ItemInstance).def.is_bullion():
				gold = v
		if gold == null:
			continue
		seen += 1
		var face := ItemValue.of(gold.def)
		var want := ceili(face * 1.12 - 0.000001)
		t.eq(s.tag_price(gold), want, "%s 面值 %d：标价 %d（讨价 0.9 不打折）" % [gold.def.id, face, want])
		var before := wallet.balance
		s.board.remove(gold.uid)
		s.home_board.try_add(gold, true)
		s.sync()
		t.check(s.deal(), "%s：买下" % gold.def.id)
		t.eq(before - wallet.balance, want, "%s：实扣 = 标价" % gold.def.id)
		t.eq(s.sell_price_of(gold.def, gold), floori(want * r.shop_sell_ratio), "%s：局内回收 floor(%d × %.1f)" % [gold.def.id, want, r.shop_sell_ratio])
		t.eq(MetaState.sell_price_of(gold), face, "%s：基地面值回收 %d" % [gold.def.id, face])
		t.eq(SpreadCheck.grade(want, face, 0.9), SpreadCheck.PASS, "%s：%d → %d 通过" % [gold.def.id, want, face])
		if seen >= 6:
			break
	t.check(seen >= 3, "抽到 %d 家带金银的店" % seen)


static func run_buy_back(t: TestCase) -> void:
	t.begin("P05-3 局内整摞（Codex 74fd078e8）· 离店再来买回：卖给商人的东西留在他棋盘上，离店再来按一件定价 × 件数买回 —— 局内不卖的东西也能这样买到，逐件比；只在这条渠道出现的等价拦下")
	var m := _def("t_mat_back", 100, [&"material"], true)
	var w := _world([m])
	w.stalls = []     # 基地不卖，只能先卖给商人再买回
	var e := _economy(0.3)
	e.shop_exclude_tags = [&"material"]     # 局内商店也不卖
	e.shop_price_mult = 0.5
	w.economies = [e]
	w.buy_back = false
	t.check(bool(SpreadCheck.run(w)["ok"]), "（对照）不比买回：判不出")
	w.buy_back = true
	var got := SpreadCheck.run(w)
	var r := _row(got, "t_mat_back", SpreadCheck.BUY_RUN + "·" + SpreadCheck.BUY_BACK, SpreadCheck.SELL_BASE)
	t.eq([r.get("B", -1), r.get("S", -1), r.get("grade", "")], [50, 50, SpreadCheck.EVEN], "买回 round(100 × 0.5) = 50 → 基地 50：等价")
	t.check(not bool(got["ok"]), "导入报错")
	t.eq(String(r.get("supply", "")).contains("30%"), true, "供给写明要先按 30% 卖给这家店")
	var ten := _row(got, "t_mat_back", SpreadCheck.BUY_RUN + "·" + SpreadCheck.BUY_BACK, SpreadCheck.SELL_BASE, 10)
	t.eq([ten.get("B", -1), ten.get("S", -1)], [500, 500], "一摞 10 件：买回 50 × 10、基地 500，整摞同样比")
	e.shop_price_mult = 1.2
	t.check(bool(SpreadCheck.run(w)["ok"]), "店价 ×1.2：买回 120 → 50 通过")

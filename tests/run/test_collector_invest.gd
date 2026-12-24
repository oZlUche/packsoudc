## COLLECTOR-06 收藏家的投资、分红、定向进货与五张巡展收入牌：货色按表抽、空档归一、只有 Ⅴ 级出红货、拍卖会不受影响；
## 分红余量不丢，重复叫店和读档不能多领；和消费账本对得上；来回走刷收入的上限
extends RefCounted

const I := preload("res://core/run/roles/collector_invest.gd")
const X := preload("res://core/run/roles/collector_exhibit.gd")
const W := preload("res://core/run/roles/collector_wealth.gd")
const Services := preload("res://core/run/roles/private_services.gd")
const Cat := preload("res://tests/run/test_collector_catalog.gd")
const Support := preload("res://tests/run/flow_support.gd")
const ONE_STOP: Array[int] = [0]
const SHOWS: Array[StringName] = [&"card_collector_crowd", &"card_collector_plain", &"card_collector_craft", &"card_collector_wild", &"card_collector_dazzle"]


static func _take(rs: RunState, cards: Dictionary) -> void:
	for id: StringName in cards:
		LevelModule.of(rs).taken[String(id)] = int(cards[id])


static func _rng(n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	return rng


## 单抽 [param n] 次，各档几件
static func _tiers(rs: RunState, pool: Array[StringName], n: int) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0, 0, 0]
	var rng := _rng(7)
	for _i in n:
		for def in I.pick(rs, pool, rng, 1):
			out[int(def.rarity)] += 1
	return out


static func run_levels(t: TestCase) -> void:
	t.begin("COLLECTOR-06 · 入股：逐级付整级的钱、满级后追加 5000×n；进消费账本；没钱、没牌、奉神都不扣；读档不丢")
	var got := Cat._begin(t, [])
	var rs := got[2] as RunState
	if rs == null:
		return
	var content := got[1] as TestSupport.Content
	rs.wallet.balance = 100000
	rs.exhibit.erase(W.LEDGER)
	t.check(I.invest(rs) != "", "没拿入股：投不了")
	t.eq([rs.wallet.balance, I.paid(rs)], [100000, 0], "没扣钱")
	t.eq(I.active_weights(rs), [40, 30, 20, 8, 2, 0] as Array[int], "没入股按 Ⅰ 级")
	_take(rs, {I.INVEST: 1})
	var paid: Array[int] = []
	for _i in 7:
		t.eq(I.invest(rs), "", "投成")
		paid.append(I.paid(rs))
	t.eq(paid, [500, 2000, 6000, 15000, 20000, 30000, 45000] as Array[int], "累计实投照表")
	t.eq(rs.wallet.balance, 55000, "扣的就是实投")
	t.eq(W.spent(rs), 45000, "都进了消费账本")
	t.eq(I.active_weights(rs), [5, 10, 30, 34, 20, 4] as Array[int], "追加三次：红档 1+3")
	var d: Variant = JSON.parse_string(JSON.stringify(rs.to_dict()))
	var back := RunState.from_dict(d, rs.chapter, content.items, content.enemies)
	t.not_null(back, "读得回来")
	if back != null:
		t.eq([I.level(back), I.extra(back), I.paid(back), back.wallet.balance], [4, 3, 45000, 55000], "读档：等级、追加、实投、余额都在")
	rs.selected_faith = &"brute"
	t.eq(I.active_weights(rs), [40, 30, 20, 8, 2, 0] as Array[int], "奉神：新货按 Ⅰ 级")
	t.check(I.invest(rs) != "" and rs.wallet.balance == 55000, "奉神：投不了，不扣钱")
	rs.selected_faith = &""
	t.eq(I.active_weights(rs)[I.RED], 4, "恢复：接着用付过的等级")
	rs.wallet.balance = 100
	t.check(I.invest(rs) != "", "钱不够")
	t.eq([rs.wallet.balance, I.paid(rs)], [100, 45000], "钱不够什么都不动")
	Support.cleanup(Cat.PREFIX)


static func run_draw(t: TestCase) -> void:
	t.begin("COLLECTOR-06 · 抽货：各档比例照表、空档归一、档内按价值反向；只有 Ⅴ 级出红货；不放回；定向进货只在档内加权")
	var rs := Cat._begin(t, [])[2] as RunState
	if rs == null:
		return
	_take(rs, {I.INVEST: 1})
	var pool := ShopSession.candidates(rs.events.economy, rs.items)
	const N := 3000
	for lv in 5:
		rs.exhibit[I.KEY] = {"level": lv}
		var n := _tiers(rs, pool, N)
		var table := I.weights(lv)
		var total := 0
		for w in table:
			total += w
		for r in 6:
			var want := float(table[r]) / total
			t.check(absf(float(n[r]) / N - want) <= 0.035, "%s 第 %d 档：抽到 %.3f，表上 %.3f" % [I.LEVEL_NAMES[lv]["zh"], r, float(n[r]) / N, want])
		t.check((n[I.RED] > 0) == (lv == 4), "%s：红货 %d 件" % [I.LEVEL_NAMES[lv]["zh"], n[I.RED]])
	rs.exhibit[I.KEY] = {"level": 0}
	var whites: Array[StringName] = []
	whites.assign(pool.filter(func(id: StringName) -> bool: return int(rs.items.get_def(id).rarity) in [0, 2]))
	var two := _tiers(rs, whites, N)
	t.check(absf(float(two[0]) / N - 40.0 / 60.0) <= 0.035 and two[0] + two[2] == N, "只剩白、蓝两档：按 40:20 归一（白 %d / %d）" % [two[0], N])
	t.eq(I.pick(rs, [] as Array[StringName], _rng(1), 5), [] as Array[ItemDef], "什么候选都没有：空着，不报错")
	rs.exhibit[I.KEY] = {"level": 4}
	var many := I.pick(rs, pool, _rng(3), 60)
	var ids := {}
	for def in many:
		ids[def.id] = true
	t.eq([many.size(), ids.size()], [60, 60], "不放回")
	for id in I.red_goods(rs.items):
		var def := rs.items.get_def(id)
		t.check(def.is_lesser() and not def.is_unique(), "红货 %s 不是独一的那件" % id)
	# 反向加权与定向进货
	var a := rs.items.get_def(&"knife")
	var b := rs.items.get_def(&"longsword") if rs.items.has_exact(&"longsword") else rs.items.get_def(&"shortsword")
	t.check(is_equal_approx(I.goods_weight(a, "", 1) * ItemValue.of(a), I.goods_weight(b, "", 1) * ItemValue.of(b)), "权重 × 价值 = 常数")
	t.check(is_equal_approx(I.goods_weight(a, "weapon", 5), I.goods_weight(a, "", 1) * 5), "定向武器：武器 ×5")
	t.check(is_equal_approx(I.goods_weight(a, "material", 5), I.goods_weight(a, "", 1)), "定向材料：武器不变")
	rs.exhibit[I.KEY] = {"level": 0, "kind": "weapon"}
	var before := _weapons(rs, pool)
	_take(rs, {I.ORDER: 3})
	var after := _weapons(rs, pool)
	t.check(after[0] > before[0] * 1.3, "拿了定向进货Ⅲ：武器 %d → %d" % [before[0], after[0]])
	t.check(absi(after[1] - before[1]) < 90, "稀有度比例不变：白 %d → %d" % [before[1], after[1]])
	rs.selected_faith = &"brute"
	t.check(I.order_open(rs), "定向进货是基础专属：奉神照样能用")
	Support.cleanup(Cat.PREFIX)


static func _weapons(rs: RunState, pool: Array[StringName]) -> Array[int]:
	var out: Array[int] = [0, 0]
	var rng := _rng(11)
	for _i in 1500:
		for def in I.pick(rs, pool, rng, 1):
			out[0] += int(def.has_tag(&"weapon"))
			out[1] += int(int(def.rarity) == 0)
	return out


static func run_shop(t: TestCase) -> void:
	t.begin("COLLECTOR-06 · 店里：投资不动架上的货，刷新才换新货色；秤上有东西不能投；重复叫店货不变；拍卖会不出红")
	var got := Cat._begin(t, [])
	var flow := got[0] as GameFlow
	var rs := got[2] as RunState
	if rs == null:
		return
	rs.wallet.balance = 60000
	_take(rs, {I.INVEST: 1})
	t.eq(flow.open_private_shop(), "", "叫店")
	var s := rs.events.current_shop
	if s == null:
		return
	var goods := func() -> Array: return rs.events.current_shop.board.items().map(func(i: ItemInstance) -> int: return i.uid)
	var shelf: Array = goods.call()
	t.check(not shelf.is_empty(), "有货")
	for _i in 4:
		I.invest(rs, s)
	t.eq([I.level(rs), goods.call()], [4, shelf], "投到 Ⅴ 级：架上旧货一件不动")
	s.leave()
	flow.open_private_shop()
	t.eq(goods.call(), shelf, "收起再叫：还是那批货")
	s = rs.events.current_shop
	var bal := rs.wallet.balance
	t.check(s.refresh(), "付费刷新")
	t.check(goods.call() != shelf and rs.wallet.balance < bal, "换了一批，收了刷新费")
	var inst := s.board.items()[0] as ItemInstance
	s.board.remove(inst.uid)
	if rs.board.try_add(inst):
		s.sync()
		t.check(I.invest(rs, s) != "", "秤上有东西：先清秤")
		s.cancel_table()
	for n in range(1, 40):
		for id in Services._lots(rs, s, n):
			if int(rs.items.get_def(id).rarity) > 4:
				t.check(false, "拍卖会出了红货 %s" % id)
	s.leave()
	Support.cleanup(Cat.PREFIX)


static func run_dividend(t: TestCase) -> void:
	t.begin("COLLECTOR-06 · 分红：头一次到一处按实投千分比给钱，回头不给，余量结转；叫店、读档不多领；不进账本；奉神暂停")
	var got := Cat._begin(t, [])
	var rs := got[2] as RunState
	if rs == null:
		return
	var content := got[1] as TestSupport.Content
	_take(rs, {I.INVEST: 1, I.DIVIDEND: 2})
	rs.exhibit[I.KEY] = {"level": 2, "paid": 2000}
	rs.wallet.balance = 0
	rs.exhibit.erase(W.LEDGER)
	t.eq(I.pay_dividend(rs, ONE_STOP), 18, "实投 2000、分红Ⅱ：一处 18 金")
	t.eq(I.pay_dividend(rs, [1, 2] as Array[int]), 0, "到过的地方不给")
	rs.exhibit[I.KEY] = {"level": 1, "paid": 250}
	_take(rs, {I.DIVIDEND: 1})
	var paid: Array[int] = []
	for _i in 4:
		paid.append(I.pay_dividend(rs, ONE_STOP))
	t.eq(paid, [1, 2, 1, 2] as Array[int], "实投 250、分红Ⅰ：每处 1.5，两处凑 3")
	I.pay_dividend(rs, ONE_STOP)
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), rs.chapter, content.items, content.enemies)
	if back != null:
		t.eq(back.wallet.balance, rs.wallet.balance, "读档不多给")
		t.eq(I.pay_dividend(back, ONE_STOP), 2, "半金余量跟着存档，下一处凑满")
	t.eq(I.pay_dividend(rs, [0, 0, 0] as Array[int]), 5, "一次经过三处：0.5 + 4.5 = 5")
	t.eq([W.spent(rs), I.paid(rs)], [0, 250], "分红不冲消费，也不增加本金")
	rs.selected_faith = &"brute"
	t.eq(I.pay_dividend(rs, [0, 0, 0, 0, 0] as Array[int]), 0, "奉神：停发")
	Support.cleanup(Cat.PREFIX)


static func run_shows(t: TestCase) -> void:
	t.begin("COLLECTOR-06 · 巡展收入牌：逐件按名下的牌加成、不同牌相加；只加金币；设计稿的例子")
	var got := Cat._begin(t, [&"copper_ore", &"brass_gear"])
	var rs := got[2] as RunState
	if rs == null:
		return
	var lv := LevelModule.of(rs)
	t.eq(SHOWS.filter(lv.eligible), SHOWS, "五张都没有前置")
	rs.selected_faith = &"brute"
	t.eq(SHOWS.filter(lv.eligible), SHOWS, "奉神也能拿")
	rs.selected_faith = &""
	var plain := X.appraise(rs.board)
	_take(rs, {SHOWS[0]: 2})
	var crowd := X.appraise(rs.board, X.show_bonus(rs))
	t.eq(int(crowd["gold_extra"]), int(plain["value"]) * 20, "门庭若市Ⅱ：全柜 +20%")
	var s0 := X.step(plain, 0, 0)
	var s1 := X.step(crowd, 0, 0)
	t.eq([s0["xp"], s0["xp_rem"]], [s1["xp"], s1["xp_rem"]], "经验不变")
	# 设计稿：白色自然品 100、紫色工艺武器 400；门庭若市Ⅰ、平民风味Ⅱ、工匠精神Ⅰ、原野奇珍Ⅰ
	var white := ItemDef.new()
	white.rarity = 0
	white.tags = [&"nature", &"material"]
	var purple := ItemDef.new()
	purple.rarity = 3
	purple.tags = [&"crafted", &"weapon"]
	var bonus := {"crowd": 10, "plain": 60, "craft": 25, "wild": 20}
	var extra := 0
	for pair in [[white, 100], [purple, 400]]:
		for key: String in bonus:
			extra += int(pair[1]) * int(bonus[key]) if X.shows(key, pair[0]) else 0
	var s := X.step({"value": 500, "gold_extra": extra}, 0, 0)
	t.eq(int(s["gold"]) * X.GOLD_DENOM + int(s["gold_rem"]), 292000, "7.6 + 21.6 = 29.2 金")
	t.eq(int(s["xp"]), 2, "经验还是 2")
	var blue := ItemDef.new()
	blue.rarity = 2
	blue.tags = [&"component"]
	t.eq([X.shows("dazzle", blue), X.shows("dazzle", white), X.shows("craft", blue), X.shows("plain", blue)], [true, false, false, false], "琳琅满目：蓝及以上的零件算，白色材料不算")
	_take(rs, {SHOWS[0]: 3, SHOWS[1]: 3, SHOWS[2]: 3, SHOWS[3]: 3, SHOWS[4]: 3})
	t.eq(SHOWS.filter(lv.eligible), [] as Array[StringName], "满级退池")
	t.eq(X.show_bonus(rs), {"crowd": 30, "plain": 90, "craft": 75, "wild": 60, "dazzle": 60}, "满级总值")
	Support.cleanup(Cat.PREFIX)


static func run_walk(t: TestCase) -> void:
	t.begin("COLLECTOR-06 · 真走一步：巡展加分红一起到账，数目和预览一致")
	var got := Cat._begin(t, [&"copper_ore", &"golden_horn"])
	var rs := got[2] as RunState
	if rs == null:
		return
	_take(rs, {I.INVEST: 1, I.DIVIDEND: 3, SHOWS[0]: 3})
	rs.exhibit[I.KEY] = {"level": 4, "paid": 15000}
	var v := int(X.appraise(rs.board)["value"])
	var bal := rs.wallet.balance
	var gains := {}
	rs.wallet.changed.connect(func(_b: int, d: int, why: StringName) -> void: gains[why] = int(gains.get(why, 0)) + d)
	var to: int = rs.travel.available_moves()[0]
	t.check(rs.travel.step_to(to), "走一步")
	@warning_ignore("integer_division")
	t.eq(int(gains.get(&"exhibit", 0)), v * 4 * 130 / 10000, "展柜 %d：门庭若市Ⅲ" % v)
	t.eq(int(gains.get(I.DIVIDEND_REASON, 0)), 180, "满级分红一处 180")
	t.check(rs.wallet.balance >= bal + 180, "到账")
	Support.cleanup(Cat.PREFIX)


static func run_revisit(t: TestCase) -> void:
	t.begin("COLLECTOR-06 · 同一个点每多到一次减半，分红只给头一次：来回走 400 处最多约四处的收入；预览和真走一致；次数跟着存档")
	var got := Cat._begin(t, [&"golden_horn"])
	var rs := got[2] as RunState
	if rs == null:
		return
	var content := got[1] as TestSupport.Content
	_take(rs, {I.INVEST: 1, I.DIVIDEND: 3})
	rs.exhibit[I.KEY] = {"level": 4, "paid": 15000}
	var a := X.appraise(rs.board, X.show_bonus(rs))
	t.eq(int(a["value"]), 1000, "柜里 1000")
	var one := X.forecast(rs, [7] as Array[int], a)
	t.eq([one["gold"], one["xp"], one["dividend"]], [40, 4, 180], "第一次：40 金、4 经验、分红 180")
	var back_forth: Array[int] = []
	for i in 400:
		back_forth.append(7 + i % 2)
	var many := X.forecast(rs, back_forth, a)
	t.check(int(many["gold"]) >= 158 and int(many["gold"]) <= 160 and int(many["dividend"]) == 360 and int(many["xp"]) <= 16, "来回 400 处：巡展 %d、分红 %d、经验 %d" % [many["gold"], many["dividend"], many["xp"]])
	t.eq(rs.exhibit.get(X.VISITS, {}), {}, "只算不记")
	# 真走：去、回、再去
	var home := rs.travel.current_id
	var to: int = rs.travel.available_moves()[0]
	var preview := ActionPreview.of(rs, [to] as Array[int])
	t.eq([preview[ActionPreview.SHOW_GOLD], preview[ActionPreview.SHOW_XP]], [220, 4], "地图上写这一处的最终数")
	t.check(ActionPreview.lines(preview).contains("巡展：+220 金"), "浮窗写出来")
	var sum := [0]
	rs.wallet.changed.connect(func(_b: int, d: int, why: StringName) -> void: sum[0] += d if why in [&"exhibit", I.DIVIDEND_REASON] else 0)
	t.check(rs.travel.step_to(to), "去")
	t.eq(sum[0], 220, "到手和预览一样")
	var visits: Dictionary = rs.exhibit[X.VISITS]["n"]
	t.eq(int(visits.get(str(to), 0)), 1, "记了一次")
	var saved := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), rs.chapter, content.items, content.enemies)
	if saved != null:
		var again := X.forecast(saved, [to] as Array[int], a)
		t.eq([again["gold"], again["dividend"]], [20, 0], "读档后再来：巡展减半，分红不再给")
	t.eq(X.forecast(rs, [home] as Array[int], a)["gold"], 40, "出生点第一次回来是全额")
	rs.exhibit[X.VISITS]["map"] = "别的图"
	t.eq(X.forecast(rs, [to] as Array[int], a)["gold"], 40, "换了图：清零")
	Support.cleanup(Cat.PREFIX)

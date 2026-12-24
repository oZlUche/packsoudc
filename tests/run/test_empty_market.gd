extends RefCounted
## AREA-01 没有人的集市：击败冰封渡口核心后开，隔 3 趟主图再开；九摊都走得到；放够才能拿；直接拿遇敌；钟走完人和东西回营；读档不重抽。

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "empty_market"
const HERE := &"empty_market"
const FORD := &"frozen_ford"
## 一趟走完九摊的路（入口是 0，八号摊挨着入口）
const ROUTE := [8, 7, 4, 1, 2, 3, 6, 5, 6, 9]


static func _flow(c: TestSupport.Content, open: bool = true) -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	if open:
		f.meta.grant_unlock(&"main:frozen_ford")
		f.meta.core_clears.append(FORD)
	return f


static func _begin(f: GameFlow, s: int = 7) -> RunState:
	return f.begin(f.chapter_of(HERE), null, s)


static func _ids(f: GameFlow) -> Array:
	return f.available_chapters().map(func(ch: ChapterDef) -> StringName: return ch.id)


## 走到 [param id]：路上的遇敌一律打赢，收掉战利品
static func _go(r: RunState, id: int) -> void:
	if r.events.current_shop != null:
		r.events.current_shop.leave()
	r.step_to(id)
	if not r.events.pending_battle.is_empty():
		r.events.smite_pending_battle()
	r.discard_loot()


static func _stall(r: RunState) -> LanternStall:
	return r.events.current_shop as LanternStall


## 把那件货拿到自己这边
static func _pull(r: RunState, inst: ItemInstance) -> void:
	r.events.current_shop.board.remove(inst.uid)
	r.storage.admit(inst)
	r.events.current_shop.sync()


static func run_open(t: TestCase) -> void:
	t.begin("AREA-01 入口：冰封渡口核心赢过才有；去过一次隔 3 趟主图；不给难度")
	var c := Base._content()
	var f := _flow(c, false)
	t.check(not _ids(f).has(HERE), "没赢过：没有")
	t.is_null(_begin(f), "也开不了局")
	f.meta.grant_unlock(&"main:frozen_ford")
	t.check(not _ids(f).has(HERE), "只是开了图也没有")
	f.meta.core_clears.append(FORD)
	t.check(_ids(f).has(HERE), "赢过：有了")
	var r := f.begin(f.chapter_of(HERE), null, 7, [], null, [], c.difficulties[0])
	t.not_null(r, "开得了局")
	t.is_null(r.difficulty, "没有难度")
	t.check(LanternModule.of(r) != null and r.weather == &"" and r.phase == RunState.Phase.ON_MAP, "直接站在入口")
	_go(r, 8)
	_go(r, 0)
	t.check(not r.try_extract() and SidePick.pending(r), "随时能从入口离开，先挑一件")
	S.parting_run(r)
	f._settle_run()
	t.eq(f.result.outcome, &"extracted", "算成功撤离")
	t.eq(f.meta.runs, 1, "算一次出征")
	t.eq([f.meta.core_clears.size(), f.meta.unlocks.has(&"main:tangled_wood")], [1, false], "不推进主图")
	t.eq(f.result.feats, {"did": {"quiet_market": 1}}, "不算主图上的成就，只记没直接拿过东西（ACH-02）")
	var main := f.chapter_of(&"free_mode")
	var seen := []
	for i in 3:
		seen.append(_ids(f).has(HERE))
		SideAreas.after_run(f.meta, main, 0)     # 一步没走的不算
		SideAreas.after_run(f.meta, f.chapter_of(&"prologue"), 9)
		SideAreas.after_run(f.meta, main, 9)
		f.meta = MetaState.from_dict(f.meta.to_dict(), c.items, f.meta_rules)
	seen.append(_ids(f).has(HERE))
	t.eq(seen, [false, false, false, true], "隔 3 趟主图才再开，存读不丢")
	t.check(not f.meta.to_dict().has("side_waits"), "数完了不留键")
	S.cleanup(SLOT)


static func run_reach(t: TestCase) -> void:
	t.begin("AREA-01 九个摊子一趟都走得到；最后一步那摊看完才回营；没走完的钟不回")
	var c := Base._content()
	var f := _flow(c)
	var r := _begin(f)
	var seen := {}
	for i in ROUTE.size():
		_go(r, ROUTE[i])
		if _stall(r) != null:
			seen[ROUTE[i]] = true
		t.eq(r.is_over(), false, "第 %d 步还在" % (i + 1))
	t.eq(seen.size(), 9, "九摊都开过")
	t.eq(CountdownModule.of(r).left(), 0, "钟走完")
	var knife := ItemInstance.create(c.items.get_def(&"knife"))
	r.storage.admit(knife)
	_stall(r).leave()
	S.parting_run(r)
	t.eq([r.phase, r.end_reason], [RunState.Phase.EXTRACTED, SideAreaDef.HOME], "看完最后一摊、挑一件，就回营")
	var res := RunResult.settle(r)
	t.check(res.is_extracted() and res.carried.has(knife), "放在地上的也带回来")
	S.cleanup(SLOT)


static func run_stock(t: TestCase) -> void:
	t.begin("AREA-01 货：200 个种子每摊 3 件、台面摆得下、档位对；中间一定有传说；每趟有一件别处难得的；读档不重抽")
	var c := Base._content()
	var f := _flow(c)
	var rule := f.chapter_of(HERE).lantern_rule
	var give := f.lantern_input()
	var rare: Array[StringName] = []
	rare.assign(give["rare"])
	t.check(not rare.is_empty() and (give["pools"] as Array).has("frozen_ford"), "开放了的主图才算进来")
	var eco := load("res://data/economy_rules/standard.tres") as EconomyRules
	var bad := []
	for s in 200:
		var g := f.chapter_of(HERE).map_source.resolve(s)
		LanternRow.lay(g, rule, c.items, eco.shop_exclude_tags, s, rare)
		var special := 0
		for id in range(1, 10):
			var node := g.get_node(id)
			var defs := ShopSession.fixed_stock(node.content, c.items)
			var kind := int(node.content[LanternRow.KEY]["kind"])
			var stall := LanternStall.new(node, eco, c.items, Wallet.new(0), rule.table)
			if stall.board.items().size() != 3 or defs.size() != 3:
				bad.append([s, id, "%d 件" % stall.board.items().size()])
			for d in defs:
				if rare.has(d.id):
					special += 1
				elif id != 5 and (d.rarity < 1 or d.rarity > 3):
					bad.append([s, id, d.id])
				if kind != LanternRow.ANY and GridTidy.kind_of(d) != kind:
					bad.append([s, id, "类别 %s" % d.id])
			if id == 5 and not defs.any(func(d: ItemDef) -> bool: return d.rarity == 4):
				bad.append([s, "中间没有传说"])
		if special != 1:
			bad.append([s, "难得的 %d 件" % special])
	t.eq(bad.slice(0, 5), [], "都对")
	var r := _begin(f)
	_go(r, 8)
	var was: Dictionary = _stall(r).board.to_dict()
	_stall(r).leave()
	var back := RunSave.from_text(RunSave.to_text(r), c.items, c.enemies, c.sets)
	t.eq(JSON.stringify(back.map.to_dict()), JSON.stringify(r.map.to_dict()), "存读后九摊一样")
	back.events.reopen_shop(back.current_node())
	t.eq(JSON.stringify(_stall(back).board.to_dict()), JSON.stringify(was), "再打开还是那几件")
	back.dispose()
	S.cleanup(SLOT)


static func run_trade(t: TestCase) -> void:
	t.begin("AREA-01 换：收购价合计够卖价才成，差 1 不行，摆不下不行，不找零；留下的能照卖价换回；钱不动")
	var c := Base._content()
	var f := _flow(c)
	var r := _begin(f)
	_go(r, 8)
	var st := _stall(r)
	t.eq([st.board.size, st.purse, st.belt_offers.size()], [Vector2i(4, 3), 0, 0], "4×3 台面，没有钱袋和随身格")
	var goods: ItemInstance = st.board.items()[0]
	var price := st.goods_price(goods)
	var mine := ItemInstance.create(c.items.get_def(&"knife"))
	_pull(r, goods)
	t.check(not st.can_deal() and st.short_side() == &"mine", "什么都不放：不行")
	st.board.try_add(mine, true)
	st.sync()
	st.taken[goods.uid] = st.goods_right() + 1
	t.check(not st.can_deal(), "差 1：不行")
	st.taken[goods.uid] = st.goods_right()
	t.check(st.can_deal(), "刚好：行")
	st.cancel_table()
	t.check(st.board.has_item(goods.uid) and not st.board.has_item(mine.uid), "不成交各回各处")
	# 用够贵的东西换
	var rich := ItemInstance.create(c.items.get_def(&"knife"))
	rich.set_basis(0)
	var pay: ItemInstance = null
	for id in c.items.ids():
		var d := c.items.get_def(id)
		if d.cell_count() <= 2 and not d.is_bag and st.sell_price_of(d) >= price and st.refuse_reason(ItemInstance.create(d)) == "":
			pay = ItemInstance.create(d)
			break
	t.not_null(pay, "找得到够价的")
	r.wallet.earn(500, &"test")
	r.storage.admit(pay)
	_pull(r, goods)
	r.storage.remove(pay.uid)
	t.check(st.board.try_add(pay, true), "放得下")
	t.check(st.deal(), "成交")
	t.eq(r.wallet.balance, 500, "不找零、不收钱")
	t.check(st.is_merchants(pay.uid) and not st.is_merchants(goods.uid), "留下的成了这一摊的货")
	t.eq(LanternModule.of(r).take_line(), UiText.t("lantern.left"), "第一次留下东西说一句")
	_pull(r, pay)
	t.eq(int(st.taken[pay.uid]), st.goods_price(pay), "换回来照卖价")
	st.cancel_table()
	# 摆不下
	var big: ItemInstance = null
	for id in c.items.ids():
		var d := c.items.get_def(id)
		if d.cell_count() >= 6:
			big = ItemInstance.create(d)
			break
	var full := true
	for i in 6:
		full = st.board.try_add(ItemInstance.create(big.def), true) and full
	t.check(not full, "台面 12 格，摆不下就放不上去")
	S.cleanup(SLOT)


static func run_economy(t: TestCase) -> void:
	t.begin("AREA-01 经济：每一件的收购价都不高于自己的卖价，换来换去总值不增加；全局经济检查照旧通过")
	var c := Base._content()
	var eco := load("res://data/economy_rules/standard.tres") as EconomyRules
	var node := MapNode.new()
	node.content = {LanternRow.KEY: {"kind": 0}, ShopSession.FIXED_KEY: []}
	var st := LanternStall.new(node, eco, c.items, Wallet.new(0), Vector2i(4, 3))
	var worst := 0.0
	for id in c.items.all_ids():
		var inst := ItemInstance.create(c.items.get_def(id))
		worst = maxf(worst, float(st.sell_price_of(inst.def, inst)) / float(maxi(1, st.goods_price(inst))))
	t.check(worst <= 0.5, "最高只抵卖价的 %.2f" % worst)
	t.check(bool(EconomyCheck.run(EconomyCheck.from_disk(c.items))["ok"]), "没有只增不减的圈")


static func run_grab(t: TestCase) -> void:
	t.begin("AREA-01 直接拿：灯灭、不能再开；每件 +30%、最多 90%；打赢清零；读档不重掷")
	var c := Base._content()
	var f := _flow(c)
	var r := _begin(f)
	var mod := LanternModule.of(r)
	_go(r, 8)
	var st := _stall(r)
	t.check(not st.grab(), "没拿东西：不行")
	var two: Array = st.board.items().duplicate()
	_pull(r, two[0])
	_pull(r, two[1])
	t.check(not st.grab(), "一次只能一件")
	st.cancel_table()
	_pull(r, st.board.items()[0])
	t.check(st.grab(), "拿走")
	st.leave()
	t.check(r.storage.item_count() == 1 and not r._merchant_owns(r.storage.items()[0].uid), "归自己了")
	t.eq([mod.chance(), mod.take_line()], [30, UiText.t("lantern.taken")], "下一步 30%")
	r.events.reopen_shop(r.current_node())
	t.is_null(r.events.current_shop, "灯灭了，不再开")
	t.check(not mod.marks().has(8) and mod.marks().size() == 8, "地图上也不写它卖什么了")
	mod.taken = 3
	t.eq(mod.chance(), 90, "三件 90%")
	mod.taken = 9
	t.eq(mod.chance(), 90, "封顶")
	# 九成：头几步必有一场
	r.events.pause_before_battle = true
	var back := RunSave.from_text(RunSave.to_text(r), c.items, c.enemies, c.sets)
	back.events.pause_before_battle = true
	r.step_to(7)
	back.step_to(7)
	t.eq(r.events.pending_battle.get("content"), back.events.pending_battle.get("content"), "读档重走是同一场（或同样没有）")
	back.dispose()
	var at := 7
	while r.events.pending_battle.is_empty():
		_stall(r).leave()
		at = 4 if at == 7 else 7
		r.step_to(at)
	var foe: Dictionary = r.events.pending_battle["content"]
	t.eq([r.events.pending_battle["type"], foe[EnemyKit.HP_MULT]], ["elite", 1.3], "精英，生命 +30%")
	t.is_null(r.events.current_shop, "先打再看摊子")
	t.check(r.events.retreat_reason() != "", "退不回去")
	r.events.smite_pending_battle()
	t.eq(mod.chance(), 0, "打赢清零")
	t.not_null(_stall(r), "打完接着看这一摊")
	S.cleanup(SLOT)


static func run_odds(t: TestCase) -> void:
	t.begin("AREA-01 遇敌概率：30 / 60 / 90% 各抽 2000 次，差在 3 个百分点以内")
	for want in [30, 60, 90]:
		var n := 0
		for s in 2000:
			if LanternModule.hit(LanternModule.step_rng(s * 131 + 7, 1 + s % 10), want):
				n += 1
		var got := n / 20.0
		t.check(absf(got - want) <= 3.0, "%d%% → %.1f%%" % [want, got])


static func run_clock_out(t: TestCase) -> void:
	t.begin("AREA-01 灯灭：拿走最后一摊、最后一步打一场，都是人和东西一起回营；开着的摊子上没成交的各回各处")
	var c := Base._content()
	for how in ["grab", "fight"]:
		var f := _flow(c)
		var r := _begin(f, 11)
		r.events.pause_before_battle = true
		for i in 9:
			_go(r, [8, 7][i % 2])
		_stall(r).leave()
		var mod := LanternModule.of(r)
		if how == "fight":
			r.map.get_node(7).content[LanternRow.KEY]["dark"] = true
			mod.taken = 9
			mod.rule = mod.rule.duplicate()
			mod.rule.chance_max = 100
			r.step_to(7)
			t.check(not r.events.pending_battle.is_empty() and not r.is_over(), "钟到了，人先拦住")
			r.events.smite_pending_battle()
			r.discard_loot()
			S.parting_run(r)
		else:
			r.step_to(7)
			var goods: ItemInstance = _stall(r).board.items()[0]
			_pull(r, goods)
			_stall(r).grab()
			_stall(r).leave()
			S.parting_run(r)
			t.check(RunResult.settle(r).carried.has(goods), "拿走的也回营")
		t.eq([r.phase, r.end_reason], [RunState.Phase.EXTRACTED, SideAreaDef.HOME], how)
	S.cleanup(SLOT)

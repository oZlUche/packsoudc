extends RefCounted
## ACH-02 第二批成就里功能已经在的十二项：达成、差一步、同一条只记一次、教学局不计、存读不丢、旧存档能补的补上。

const S := preload("res://tests/run/flow_support.gd")
const A1 := preload("res://tests/run/test_achievements_ach01.gd")
const Link := preload("res://tests/run/test_link_01.gd")
const Street := preload("res://tests/run/test_empty_market.gd")
const PREFIX := "ach02"
const NINE: Array[StringName] = [&"second_map", &"quiet_market", &"both_sides", &"all_weathers", &"local_table", &"last_cart", &"smoke_seen", &"pawn_back", &"six_letters",
	&"third_donkey", &"three_boxes", &"mended_all"]


static func run(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode", ["events", "loadouts"])
	_data(t)
	_weathers(t, c)
	_dishes(t, c)
	_ways(t, c)
	_pawn(t, c)
	_letters(t, c)
	_donkey(t, c)
	_boxes(t, c)
	_mended(t, c)
	_quiet(t, c)
	_sides(t, c)
	_second(t)
	_backfill(t, c)
	S.cleanup(PREFIX)


static func _flow(c: TestSupport.Content, meta: MetaState) -> GameFlow:
	var f := S.flow(c, PREFIX)
	f.chapters = GameFlow.load_chapters()
	f.achievement_defs = GameFlow.load_achievements()
	f.meta = meta
	return f


## 结束这一局并记账，返回新达成的（只列这一批的）
static func _end(f: GameFlow, extracted: bool = true, reason: StringName = &"extract") -> Array:
	var before := f.meta.achievements.keys()
	f.run._set_phase(RunState.Phase.EXTRACTED if extracted else RunState.Phase.DEFEATED, reason if extracted else &"boss_lost")
	f._settle_run()
	return _fresh(f, before)


static func _fresh(f: GameFlow, before: Array) -> Array:
	return NINE.filter(func(id: StringName) -> bool: return f.meta.has_achievement(id) and not before.has(String(id)))


static func _begin(c: TestSupport.Content, meta: MetaState, chapter: StringName = &"free_mode") -> GameFlow:
	var f := _flow(c, meta)
	A1._begin(f, chapter)
	return f


## 局内档走一遍：记的事跟着存档走
static func _resaved(t: TestCase, f: GameFlow) -> void:
	var text := RunSave.to_text(f.run)
	t.check(text.contains(Feats.MARK_TALLY) or text.contains(String(Feats.PAWN_BACK)) or text.contains(String(Feats.THIRD_DONKEY)), "局内档里记着")


static func _data(t: TestCase) -> void:
	t.begin("ACH-02 · 十二份数据：都在、都不给东西、有英文、新存档一项都不算")
	var by := {}
	for d in GameFlow.load_achievements():
		by[d.id] = d
	for id in NINE:
		var d := by.get(id) as AchievementDef
		t.not_null(d, "有 %s" % id)
		if d != null:
			t.check(d.grants.is_empty(), "%s 不给奖励" % id)
			t.check(d.display_names.get("en", "") != "" and d.descriptions.get("en", "") != "", "%s 有英文" % id)
			t.check(not d.is_met(MetaState.new()), "%s 新存档没达成" % id)
	t.eq((by[&"mended_all"] as AchievementDef).amount, MendedPlaces.PLACES.size(), "要修的处数 = 表里的处数")
	t.eq((by[&"six_letters"] as AchievementDef).amount, WatchLetters.LETTERS.size(), "要看的封数 = 信的封数")
	t.eq((by[&"both_sides"] as AchievementDef).amount, Sides.ABOUT.size(), "要遇到的则数 = 争执的则数")
	t.eq((by[&"three_boxes"] as AchievementDef).amount, ChestTemper.ALL.size(), "要开的种数 = 特别箱子的种数")


static func _weathers(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 什么天都走：六种天候各撤离一次；晴天、倒下、同一种再来一次都不算")
	var meta := MetaState.new()
	var f: GameFlow
	for i in 5:
		f = _begin(c, meta)
		f.run.weather = Weather.ALL[i]
		t.eq(_end(f), [], "第 %d 种：还差" % (i + 1))
	for row in [[&"", true], [Weather.ALL[0], true], [Weather.ALL[5], false]]:
		f = _begin(c, meta)
		f.run.weather = row[0]
		t.eq(_end(f, row[1]), [], "%s 撤离=%s：不算新的" % row)
	t.eq((meta.feat_marks[String(Feats.WEATHERS)] as Array).size(), 5, "差一种")
	var back := MetaState.from_dict(meta.to_dict(), c.items)
	t.eq(back.feat_marks, meta.feat_marks, "局外档存读不丢")
	f = _begin(c, meta)
	f.run.weather = Weather.ALL[5]
	t.eq(_end(f), [&"all_weathers"], "第六种：达成")
	f = _begin(c, meta)
	f.run.weather = Weather.ALL[6]
	t.eq(_end(f), [], "再多一种不再提示")


static func _dishes(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 走哪吃哪：六道不同的地方菜；同一道吃两次、普通吃食不算；倒下的那局吃的也算")
	var dishes: Array[ItemDef] = []
	var plain: ItemDef = null
	for id: StringName in c.items.all_ids():
		var d := c.items.get_def(id)
		if DishRoad.is_dish(d):
			dishes.append(d)
		elif plain == null and FoodModule.is_edible(d):
			plain = d
	t.check(dishes.size() >= 6, "地方菜够六道")
	var meta := MetaState.new()
	var f := _begin(c, meta)
	for d in [plain, dishes[0], dishes[0], dishes[1], dishes[2]]:
		t.check(not FoodModule.of(f.run).serve(d).is_empty(), "吃了 %s" % d.id)
	_resaved(t, f)
	t.eq(_end(f, false), [], "三道，倒下了")
	t.eq((meta.feat_marks[String(Feats.DISHES)] as Array).size(), 3, "记了三道")
	f = _begin(c, meta)
	FoodModule.of(f.run).serve(dishes[3])
	FoodModule.of(f.run).serve(dishes[4])
	t.eq(_end(f), [], "五道，差一道")
	f = _begin(c, meta)
	A1._strip(f.run)
	var inst := ItemInstance.create(dishes[5])
	t.check(f.run.board.try_add(inst), "带着第六道")
	t.check(not FoodModule.of(f.run).eat(inst).is_empty(), "从背包里吃")
	t.eq(_end(f), [&"local_table"], "六道：达成")


static func _ways(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 搭了一程、有人看见了：只认那两种走法")
	for row in [[WagonModule.REASON, &"last_cart"], [SignalSmoke.REASON, &"smoke_seen"]]:
		var meta := MetaState.new()
		t.eq(_end(_begin(c, meta)), [], "从撤离点走：不算")
		t.eq(_end(_begin(c, meta), true, row[0]), [row[1]], "%s：达成" % row[1])
		t.eq(_end(_begin(c, meta), true, row[0]), [], "再来一次不再提示")


static func _pawn(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 赎回来了：押了没赎不算，赎了才算")
	for redeem in [false, true]:
		var f := _begin(c, MetaState.new())
		A1._strip(f.run)
		var shop := A1._node(f.run, &"shop")
		f.run.travel.current_id = shop.id
		f.run.events._open_shop(shop)
		var s := f.run.events.current_shop
		t.not_null(s, "店开着")
		if s == null:
			continue
		s.purse = 500
		f.run.wallet.earn(500, &"test")
		var inst := ItemInstance.create(c.items.get_def(&"bonefang_dagger"))
		t.check(f.run.board.try_add(inst), "带着匕首")
		t.eq(PawnBoard.of(f.run).pawn(f.run, s, inst.uid), "", "押上了")
		if redeem:
			t.eq(PawnBoard.of(f.run).redeem(f.run, s, inst.uid), "", "赎回来了")
			_resaved(t, f)
		t.eq(_end(f), [&"pawn_back"] if redeem else [], "赎了=%s" % redeem)


static func _letters(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 看完了信：第六封回了才算，在营地当场达成；旧存档早就看完的读档补上")
	var meta := MetaState.new()
	var f := _flow(c, meta)
	meta.letters = {"came": 5, "said": [0, 1, 0, 1]}
	t.check(not f.reply_letter(0).is_empty(), "回第五封")
	t.eq(_fresh(f, []), [], "五封：还差一封")
	meta.letters = {"came": 6, "said": meta.letters["said"]}
	f.check_achievements()
	t.eq(_fresh(f, []), [], "第六封来了还没回：不算")
	t.check(not f.reply_letter(1).is_empty(), "回第六封")
	t.eq(_fresh(f, []), [&"six_letters"], "达成")


static func _donkey(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 它认得路：走到第三段选了才算，前两段不算")
	for row in [[&"event_donkey_rope", false], [&"event_donkey_found", false], [&"event_donkey_home", true], [&"event_donkey_home_fed", true]]:
		var f := _begin(c, MetaState.new())
		var def := f.run.events.def_by_id(row[0])
		var node := A1._node(f.run, &"event")
		node.content["event"] = String(row[0])
		f.run.events.set_pending(node, def, &"event")
		var done := false
		for i in def.options.size():
			done = done or f.run.events.choose(i)
		t.check(done, "%s 选了一项" % row[0])
		t.eq(_end(f), [&"third_donkey"] if row[1] else [], "%s" % row[0])


static func _boxes(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 听、摸、称：三种箱子各开一次，可以分几局；普通箱子、同一种再开不算")
	var meta := MetaState.new()
	for row in [["", false], [ChestTemper.BELL, false], [ChestTemper.BELL, false], [ChestTemper.TWIN, false], [ChestTemper.SCALE, true]]:
		var f := _begin(c, meta)
		var node := A1._node(f.run, &"chest")
		f.run.travel.current_id = node.id
		f.run.events._arrive_chest(node)
		ChestTemper.put(node, ChestTemper.KEY, String(row[0]))
		ChestTemper.put(node, "rung", true)
		if row[0] == ChestTemper.SCALE:
			t.check(not f.run.events.open_chest(node), "没放够，开不了")
			ChestTemper.put(node, "paid", true)
		t.check(f.run.events.open_chest(node), "开了「%s」" % row[0])
		t.eq(_end(f, false), [&"three_boxes"] if row[1] else [], "「%s」" % row[0])


static func _mended(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 都修好了：六处差一处不算；以前就修齐的读档补上")
	var meta := MetaState.new()
	var f := _flow(c, meta)
	var i := 0
	for at: StringName in MendedPlaces.PLACES:
		f.check_achievements()
		t.eq(_fresh(f, []), [], "修好 %d 处：还差" % i)
		meta.mended[String(at)] = {"day": "2026-12-24"}
		i += 1
	f.check_achievements()
	t.eq(_fresh(f, []), [&"mended_all"], "六处：达成")


static func _quiet(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 没有人喊我：走过、一件没直接拿、成功离开才算；换来的不碍事；直接拿过、一步没走、倒下、别的图都不算")
	for row: Array in [["leave", true, []], ["grab", true, []], ["walk", false, []], ["walk", true, [&"quiet_market"]], ["swap", true, [&"quiet_market"]]]:
		var f := Street._flow(c)
		f.achievement_defs = GameFlow.load_achievements()
		var r := Street._begin(f)
		if row[0] != "leave":
			Street._go(r, 8)
			var stall := Street._stall(r)
			if row[0] != "walk":
				var goods: ItemInstance = stall.board.items().filter(func(i: ItemInstance) -> bool: return stall.is_merchants(i.uid))[0]
				Street._pull(r, goods)
				if row[0] == "swap":
					for id in c.items.ids():
						var d := c.items.get_def(id)
						if not stall.can_deal() and d.cell_count() <= 2 and not d.is_bag and stall.sell_price_of(d) >= stall.goods_left() \
								and stall.refuse_reason(ItemInstance.create(d)) == "":
							stall.board.try_add(ItemInstance.create(d), true)
							stall.sync()
					t.check(stall.deal(), "放够了东西换走一件")
				else:
					t.check(stall.grab(), "直接拿走一件")
					r.discard_loot()
		t.eq(_end(f, row[1]), row[2], "%s 离开=%s" % [row[0], row[1]])
	S.cleanup(Street.SLOT)
	t.eq(_end(_begin(c, MetaState.new())), [], "别的图撤离：不算")


static func _sides(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 两头不得罪：四则都遇到、至少两则没帮哪边；以前就够的读档补上")
	var all: Array = Sides.ABOUT.keys()
	for row: Array in [[3, 0, 3, []], [4, 3, 3, []], [4, 2, 4, [&"both_sides"]], [4, 0, 4, [&"both_sides"]]]:
		var meta := MetaState.new()
		for i in int(row[0]):
			Sides.meet(meta, all[i])
			if i < int(row[1]):
				var both: Array = Sides.ABOUT[all[i]]["sides"]
				Sides.take(meta, both[0], both[1], 1, 1, c.items)
		meta = MetaState.from_dict(meta.to_dict(), c.items)
		t.eq(Sides.even(meta), row[2], "遇到 %d 则、帮过 %d 则：进度" % [row[0], row[1]])
		var f := _flow(c, meta)
		f.check_achievements()
		t.eq(_fresh(f, []), row[3], "遇到 %d 则、帮过 %d 则" % [row[0], row[1]])


static func _second(t: TestCase) -> void:
	t.begin("ACH-02 · 还没走够：接着走，两张图的首领都打赢；只打赢一张、谈判过关、第一张图打赢就回营都不算")
	var c := Link._content()
	for row: Array in [["win", [&"second_map"]], ["lose", []], ["talk", []]]:
		var f: GameFlow = Link._linked(t, c)
		t.check(LinkedTrip.second(f.run), "走到第二张图")
		f.achievement_defs = GameFlow.load_achievements()
		f.run.boss_cleared = row[0] != "lose"
		f.run.core_negotiated = row[0] == "talk"
		t.eq(_end(f, row[0] != "lose", &"boss"), row[1], row[0])
	var one := Link._flow(t, c)
	one.achievement_defs = GameFlow.load_achievements()
	one.run.boss_cleared = true
	t.eq(_end(one, true, &"boss"), [], "只走一张图")
	Link.Support.cleanup(Link.PREFIX)


static func _backfill(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-02 · 旧存档：对局记录里写着搭车、信号烟的补上；教学图、倒下的不补；读到坏形状不出错")
	var meta := MetaState.new()
	meta.history = [{"chapter": "free_mode", "outcome": "defeated", "reason": "wagon"},
		{"chapter": String((_flow(c, meta).tutorial_chapters()[0] as ChapterDef).id), "outcome": "extracted", "reason": "smoke"}]
	var f := _flow(c, meta)
	f.check_achievements()
	t.eq(_fresh(f, []), [], "都不算")
	meta.history.append({"chapter": "free_mode", "outcome": "extracted", "reason": "wagon"})
	meta.history.append({"chapter": "free_mode", "outcome": "extracted", "reason": "smoke"})
	f.check_achievements()
	t.eq(_fresh(f, []), [&"last_cart", &"smoke_seen"], "两样都补上")
	var d := meta.to_dict()
	d["feat_marks"] = {"weathers": "fog", "dishes": ["a", "a", ""], "chests": 3}
	t.eq(MetaState.from_dict(d, c.items).feat_marks, {"dishes": ["a"]}, "只收认得的形状")

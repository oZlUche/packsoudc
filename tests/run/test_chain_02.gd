## CHAIN-02 没送到的信：三段每个选项各走一遍，拆过信的第三段多一句；身上带着信后两段才来，标在地图上；信丢了第一段再来；
## 每段一辈子一次、战败也算；没轮到的局一个字不动；读档不重抽；图鉴一页；添过油的灯只管林海头一个休息点
extends RefCounted

const PREFIX := "user://chain_02"
const M4 := preload("res://tests/run/test_map04_events.gd")
const U := preload("res://core/run/undelivered_letter.gd")
const IDS: Array[StringName] = [&"event_letter_found", &"event_letter_ferry", &"event_letter_home", &"event_letter_home_read", &"event_letter_gift", &"event_letter_gift_wait"]


static func _at(f: GameFlow, eid: StringName, items: String, chapter: StringName) -> RunState:
	NodeTrial.enter(f, {"id": String(eid), "chapter": String(chapter), "items": "bag_leather," + items, "coins": 100})
	return f.run


static func _fresh(f: GameFlow) -> void:
	NodeTrial.leave(f)
	f.meta.flags.clear()
	f.meta.board = null
	for i in f.meta.warehouse.items().duplicate():
		f.meta.warehouse.remove(i.uid)


static func _here(run: RunState) -> Array:
	return run.storage.items().map(func(i: ItemInstance) -> StringName: return i.def.id)


static func _holds(run: RunState, id: StringName) -> bool:
	return EventChain.carries(run, [id]) or _here(run).has(id)


static func _flags(f: GameFlow) -> Array:
	return [U.FOUND, U.FERRY, U.HOME, U.CLOSED, U.READ, U.LIT].filter(func(k: StringName) -> bool: return f.meta.flag(k) > 0)


static func run_content(t: TestCase) -> void:
	t.begin("CHAIN-02 · 六则都导进来了，中英文齐，没有剩下的占位符")
	var f := NodeTrial.new_flow(PREFIX)
	for eid in IDS:
		var run := _at(f, eid, "wet_letter,oil_lamp", U.WOOD)
		var def := run.events.pending_event()
		t.eq([def.id, def.options.size(), def.titles.has("en"), def.texts.has("en")], [eid, 3, true, true], "%s" % eid)
		for i in 3:
			for lang in ["", "en"]:
				var text := M4._label(run, i, lang)
				t.check(text != "" and not text.contains("{"), "选项：%s" % text)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_found(t: TestCase) -> void:
	t.begin("CHAIN-02 · 第一段：替他送、拆开看、放回去")
	var f := NodeTrial.new_flow(PREFIX)
	for i in 3:
		_fresh(f)
		var run := _at(f, U.FOUND_EVENT, "shortsword", U.MINE)
		run.vitality.spend(1, &"test")
		var hp := run.vitality.current
		t.check(f.choose_event(i), "第 %d 项选得了" % i)
		t.eq(_holds(run, U.LETTER), i < 2, "拿没拿到信")
		t.eq(_flags(f), [[U.FOUND], [U.FOUND, U.READ], [U.FOUND, U.CLOSED]][i], "记账")
		t.eq(run.vitality.current - hp, int(i == 2), "体力")
		if i == 1:
			t.check(str(f.last_payload.get("detail", {})).contains("灯还亮着吗"), "信上那一行")
	for id in [U.LETTER, U.ENVELOPE]:
		var inst := ItemInstance.create(f.items.get_def(id))
		inst.uid = f.meta.allocate_uid()
		t.check(f.meta.warehouse.try_add(inst), "带得回仓库")
		t.check(ShopSession.new(MapNode.new(), null, f.items, Wallet.new(0), 0.5).refuse_reason(inst) != "", "局内不能卖")
		t.eq(f.meta.sell_item(inst.uid), -1, "营地不能卖")
		t.check(int(Alchemy.dissolve(f.meta, [inst.uid], null, f.items)["count"]) == 0 and f.meta.warehouse.has_item(inst.uid), "不能拆")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_ferry(t: TestCase) -> void:
	t.begin("CHAIN-02 · 第二段：敲冰换来信封、问人花 20 金信还在、不送了得 3 份材料；锁着的信也投得进去")
	var f := NodeTrial.new_flow(PREFIX)
	for i in 3:
		_fresh(f)
		var run := _at(f, U.FERRY_EVENT, "shortsword,wet_letter", U.FORD)
		for it: ItemInstance in run.board.items():
			if it.def.id == U.LETTER:
				it.state[ItemInstance.LOCKED_KEY] = true
		var gold := run.wallet.balance
		var clock := run.travel.clock.total
		t.check(f.choose_event(i), "第 %d 项选得了：%s" % [i, run.events.option_state(i).get("why", "") if run.events.pending_event() != null else ""])
		t.eq([_holds(run, U.LETTER), _holds(run, U.ENVELOPE)], [[false, true], [true, false], [false, false]][i], "信和信封")
		t.eq([gold - run.wallet.balance, run.travel.clock.total - clock], [[0, 2], [20, 0], [0, 0]][i], "花了什么")
		t.eq(_flags(f), [[U.FERRY], [U.FERRY], [U.FERRY, U.CLOSED]][i], "记账")
		if i == 2:
			t.eq(run.storage.items().reduce(func(a: int, x: ItemInstance) -> int: return a + maxi(1, x.stack_count()), 0), 3, "三份材料")
	_fresh(f)
	var poor := _at(f, U.FERRY_EVENT, "shortsword,wet_letter", U.FORD)
	poor.wallet.balance = 19
	t.check(not f.choose_event(1), "钱不够问不了")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_home(t: TestCase) -> void:
	t.begin("CHAIN-02 · 第三段：放信、添油、等一会儿；三件史诗互不重样、读档不变、只拿一件；拆过信的多一句")
	var f := NodeTrial.new_flow(PREFIX)
	for carried in [U.LETTER, U.ENVELOPE]:
		for i in 3:
			_fresh(f)
			var run := _at(f, U.HOME_EVENT, "shortsword,oil_lamp,%s" % carried, U.WOOD)
			var clock := run.travel.clock.total
			t.check(f.choose_event(i), "第 %d 项选得了" % i)
			t.check(not _holds(run, carried), "信交出去了")
			t.eq(run.travel.clock.total - clock, 3 if i == 2 else 0, "倒计时")
			t.eq([f.meta.flag(U.HOME), f.meta.flag(U.LIT), f.meta.flag(&"letter_kept")], [1, int(i > 0), int(i != 1)], "记账")
			if i == 1:
				t.check(_holds(run, &"oil_lamp"), "灯还是你的")
				continue
			t.eq(run.events.pending_event().id, [&"event_letter_gift", &"", &"event_letter_gift_wait"][i], "接着挑")
			var node := run.events.pending_node()
			var three := range(3).map(func(k: int) -> StringName: return EventRewards.frozen(node, StringName("letter:%d" % k))[0])
			t.check(three.all(func(id: StringName) -> bool: return f.items.get_def(id).rarity == 3), "都是史诗：%s" % [three])
			t.check(three[0] != three[1] and three[1] != three[2] and three[0] != three[2], "不重样")
			f.save()
			f.continue_run()
			run = f.run
			t.eq(range(3).map(func(k: int) -> StringName: return EventRewards.frozen(run.events.pending_node(), StringName("letter:%d" % k))[0]), three, "读档还是这三件")
			t.check(M4._label(run, 1).contains(Names.of(f.items.get_def(three[1]))), "选项写着是哪件：%s" % M4._label(run, 1))
			t.check(f.choose_event(1), "挑第二件")
			t.eq(_here(run), [three[1]], "只拿到这一件")
	_fresh(f)
	var dark := _at(f, U.HOME_EVENT, "shortsword,wet_letter", U.WOOD)
	t.check(not f.choose_event(1), "没有灯油添不了")
	t.eq(dark.events.option_state(1).get("why", ""), "需要铜油灯、银油灯、矿灯、鎏金宫灯、借命灯、火油罐 ×1", "写明原因")
	var plain: String = f.event_defs[U.HOME_EVENT].text
	t.eq(f.event_defs[U.HOME_READ_EVENT].text, "灯还亮着。你知道该怎么回他了。" + plain, "拆过信的开头多一句")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _begin(f: GameFlow, chapter: StringName, items: Array, p_seed: int) -> RunState:
	NodeTrial.leave(f)
	f.meta.grant_unlock(StringName("main:%s" % chapter))
	var kit := LoadoutDef.new()
	kit.id = &"letter"
	kit.items.append(&"bag_leather")
	for id: StringName in items:
		kit.items.append(id)
	var run := f.begin(f.chapter_of(chapter), kit, p_seed)
	if run.phase == RunState.Phase.PICK_SPAWN:
		run.pick_spawn(run.map.entry_ids[0])
	return run


static func _found_in(run: RunState) -> bool:
	return EventPlacer.used_counts(run.map).get(String(U.FOUND_EVENT), 0) == 1


static func run_due(t: TestCase) -> void:
	t.begin("CHAIN-02 · 轮到哪一段：带着信后两段一定标在走得到的点上；每段一次；信丢了第一段再来；断了、送到了就不来")
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	var hits := range(1, 25).filter(func(s: int) -> bool: return _found_in(_begin(f, U.MINE, [], s)))
	t.check(hits.size() >= 2 and hits.size() <= 12, "矿井 24 局里 %d 局有第一段" % hits.size())
	t.eq(U.due(_begin(f, U.FORD, [U.LETTER], 1), f.meta), &"", "没遇到第一段，渡口没有第二段")
	f.meta.set_flag(U.FOUND)
	t.eq(U.due(_begin(f, U.MINE, [U.LETTER], 1), f.meta), &"", "信在身上：第一段不再来")
	t.eq(U.due(_begin(f, U.MINE, [], 1), f.meta), U.FOUND_EVENT, "信哪儿都没有：再来一次")
	t.eq(_begin(f, U.FORD, [], 1).event_chain, {}, "没带信，渡口不标")
	for s in [1, 2, 3]:
		var run := _begin(f, U.FORD, [U.LETTER], s)
		t.eq(EventChain.marks(run).values(), ["邮筒"], "种子 %d：渡口标出邮筒" % s)
		var at := int(run.event_chain.get("node", -1))
		f.save()
		f.continue_run()
		t.eq(EventChain.marks(f.run), {at: "邮筒"}, "读档还在同一个点")
	var lost := _begin(f, U.FORD, [U.LETTER], 1)
	for it: ItemInstance in lost.board.items().duplicate():
		if it.def.id == U.LETTER:
			lost.board.remove(it.uid)
	t.eq(EventChain.marks(lost), {}, "信没了，标记也没了")
	t.eq(U.due(_begin(f, U.WOOD, [U.LETTER], 1), f.meta), &"", "没去过渡口，林海没有第三段")
	f.meta.set_flag(U.FERRY)
	t.eq(_begin(f, U.FORD, [U.LETTER], 1).event_chain, {}, "第二段一辈子一次")
	for id in [U.LETTER, U.ENVELOPE]:
		var run := _begin(f, U.WOOD, [id], 1)
		t.eq([EventChain.marks(run).values(), run.event_chain.get("event", "")], [["亮着的窗口"], String(U.HOME_EVENT)], "林海标出窗口")
	f.meta.set_flag(U.READ)
	var home := _begin(f, U.WOOD, [U.LETTER], 1)
	t.eq(home.event_chain.get("event", ""), String(U.HOME_READ_EVENT), "拆过信的是另一则")
	var to := int(home.event_chain["node"])
	EventChain.on_arrived(home, to, true)
	t.eq([String(home.map.get_node(to).content["event"]), home.event_chain], [String(U.HOME_READ_EVENT), {}], "走上去就是第三段")
	for k in [U.HOME, U.CLOSED]:
		f.meta.set_flag(k)
		for ch in [U.MINE, U.FORD, U.WOOD]:
			t.eq(U.due(_begin(f, ch, [U.LETTER], 1), f.meta), &"", "%s 以后 %s 不再来" % [k, ch])
		f.meta.set_flag(k, 0)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_untouched(t: TestCase) -> void:
	t.begin("CHAIN-02 · 没轮到的局，各图一个字不动")
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	for ch in EventChain.CHAPTERS:
		for s in [1, 2]:
			f.meta.set_flag(U.CLOSED)
			var a := JSON.stringify(_begin(f, ch, [], s).map.to_dict())
			f.meta.set_flag(U.CLOSED, 0)
			var run := _begin(f, ch, [], s)
			t.check(JSON.stringify(run.map.to_dict()) == a or _found_in(run), "%s %d" % [ch, s])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_after(t: TestCase) -> void:
	t.begin("CHAIN-02 · 战败也留着；送到了图鉴多一页；添过油的灯：林海头一个休息点多回 1 点，第二个、别的图没有")
	var f := NodeTrial.new_flow(PREFIX)
	var pages := func() -> bool: return f.visible_help_pages().any(func(h: HelpPageDef) -> bool: return h.id == &"undelivered_letter")
	f.help_pages = GameFlow.load_help_pages()
	t.check(f.help_pages.any(func(h: HelpPageDef) -> bool: return h.id == &"undelivered_letter"), "那一页导进来了")
	t.check(not pages.call(), "没送到：不列")
	_at(f, U.FOUND_EVENT, "shortsword", U.MINE)
	f.choose_event(0)
	f.run.vitality.spend(99, &"test")
	t.eq(MetaSave.read(f.items, f.meta_path, f.meta_rules).flag(U.FOUND), 1, "选完就落盘")
	t.check(not f.encyclopedia().render("undelivered_letter").contains("送到了"), "百科里也没有")
	f.meta.set_flag(&"letter_kept")
	t.check(pages.call() and f.encyclopedia().render("undelivered_letter").contains("送到了。"), "送到了：多一页")
	for ch in [U.WOOD, U.MINE]:
		f.meta.set_flag(U.LIT, 0)
		var run := _at_rest(f, ch)
		var base := run.buff_context().rest_bonus
		f.meta.set_flag(U.LIT)
		t.eq(run.buff_context().rest_bonus - base, int(ch == U.WOOD), "%s 多回" % ch)
		run.map.get_node(NodeTrial.TARGET).content["used_rest"] = true
		t.eq(run.buff_context().rest_bonus, base, "歇过一次就没有了")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _at_rest(f: GameFlow, chapter: StringName) -> RunState:
	NodeTrial.enter(f, {"kind": "rest", "chapter": String(chapter), "items": "shortsword"})
	return f.run

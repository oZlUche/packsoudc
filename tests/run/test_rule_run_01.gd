## RULE-RUN-01 守规矩的出征：五条各自做不到的事被拦住；守着规矩在固定地图上走得到撤离；中途放弃马上解除；
## 刻痕写对角色、地图和步数；没立规矩时一个键都不多
extends RefCounted

const Link := preload("res://tests/run/test_link_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const PREFIX := "rule_01"


## 守着 [param rule] 的一局，站在出生点上；[param map_name] = 固定地图
static func _run(c: TestSupport.Content, rule: StringName, map_name := "two_shops_beasts", cash := 0) -> RunState:
	var r := RunState.start(TestSupport.on_map(c.chapter, map_name), 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [], null, [], null, {}, &"",
		{RuleRunModule.ID: {"rule": String(rule)}} if rule != &"" else {}, cash)
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func _make(c: TestSupport.Content, id: StringName, state := {}) -> ItemInstance:
	var it := ItemInstance.create(c.items.get_def(id))
	it.state.merge(state)
	return it


## 棋盘本身：规矩怎么拦
static func _board(rule: StringName, c: TestSupport.Content) -> GridInventory:
	var b := GridInventory.new(Vector2i(10, 6), 1, true)
	var bag := _make(c, &"bag_leather")
	b.place(bag, Vector2i.ZERO)
	if rule == BoardVow.ONE_BAG:
		BoardVow.mark_sole(bag)
	b.vow = BoardVow.new(rule)
	return b


static func run_one_bag(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 一只包：捡到的包只能当货摆进来，展不开；存读以后还认得哪只是包；空手出门的头一只算")
	var c := Link._content()
	var b := _board(BoardVow.ONE_BAG, c)
	var sole: ItemInstance = b.bags()[0]
	var pouch := _make(c, &"bag_small")
	var far := Vector2i(6, 0)
	t.check(not b.can_place_item(pouch, far, 0), "空处展不开")
	t.check(b.try_add(pouch), "包里有地方就当货收着")
	t.eq([b.bags(), b.bag_of(pouch.uid)], [[sole], sole.uid], "还是只有一只包")
	var again := GridInventory.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c.items)
	t.eq([again.bags().map(func(x: ItemInstance) -> int: return x.uid), again.item_count()], [[sole.uid], 2], "存读以后一样")
	t.eq(BoardVow.start_why(BoardVow.ONE_BAG, [sole, _make(c, &"bag_small")]), UiText.t("rule.start_one_bag"), "带两只出不了门")
	var bare := GridInventory.new(Vector2i(6, 6), 1, true)
	bare.vow = BoardVow.new(BoardVow.ONE_BAG)
	bare.vow.open = true
	t.check(bare.place(_make(c, &"bag_leather"), Vector2i.ZERO), "一只都没有的：头一只能展开")
	t.eq([bare.bags().size(), bare.try_add(_make(c, &"bag_small")), bare.bags().size()], [1, true, 1], "后来的只能当货")


static func run_no_drop(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 拿了就是拿了：丢不掉、换不走、顶不出来；包里随便挪；拿去当场用掉可以；合成可以")
	var c := Link._content()
	var b := _board(BoardVow.NO_DROP, c)
	var sword := _make(c, &"shortsword")
	t.check(b.try_add(sword), "拿进来")
	var ground := ItemStash.new(9, 0)
	t.check(not InventoryService.transfer_auto(b, sword.uid, ground), "丢不到地上")
	var box := GridInventory.new(Vector2i(4, 4), 5, false)
	t.check(not InventoryService.move(b, sword.uid, box, Vector2i.ZERO), "放不进箱子")
	t.eq(b.place_displacing(_make(c, &"round_shield"), sword.origin), null, "顶不出来")
	t.check(DragLayer.refused_notice(b, sword.uid).contains("短剑"), "说得出原因")
	t.check(Fusion.spendable(b, sword), "合成、制作照样能用掉")
	t.check(InventoryService.move(b, sword.uid, b, sword.origin, 1) or InventoryService.move(b, sword.uid, b, Vector2i(2, 0), 0), "包里能挪")
	box.transit = true
	t.check(InventoryService.transfer_auto(b, sword.uid, box), "放上铸炉、祭品台可以")
	t.check(InventoryService.transfer_auto(box, sword.uid, b), "拿回来也可以")
	var potion := _make(c, &"ration")
	ground.admit(potion)
	t.check(ground.has_item(potion.uid) and not BoardVow.is_kept(potion), "没拿过的留在地上没关系")


static func run_each_once(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 一样一件：第二把短剑进不来，弹药和材料随便；拿走头一把就能换一把")
	var c := Link._content()
	var b := _board(BoardVow.EACH_ONCE, c)
	var one := _make(c, &"knife")
	var two := _make(c, &"knife")
	t.check(b.try_add(one) and not b.try_add(two), "只进得来一把")
	t.check(not b.can_admit(two.def) and b.vow.refusal(b, two).contains("匕首") or b.vow.refusal(b, two) != "", "说得出原因")
	t.check(b.try_add(_make(c, &"iron_ore")) and b.try_add(_make(c, &"iron_ore")), "材料不算")
	t.check(InventoryService.move(b, one.uid, b, one.origin, 0), "自己挪自己不算第二把")
	b.remove(one.uid)
	t.check(b.try_add(two), "头一把走了，第二把进得来")
	t.check(BoardVow.start_why(BoardVow.EACH_ONCE, [one, two]) != "", "带着两把出不了门")


static func run_still_hands(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 定了不动：摆下就挪不了，拿出去只能放回原处；休息点和商店能整理；存读不变")
	var c := Link._content()
	var b := _board(BoardVow.STILL, c)
	var sword := _make(c, &"knife")
	t.check(b.place(sword, Vector2i(0, 0)), "头一次随便放")
	t.check(not InventoryService.move(b, sword.uid, b, Vector2i(1, 0)), "挪不动")
	t.eq(sword.origin, Vector2i.ZERO, "还在原处")
	var ground := ItemStash.new(9, 0)
	t.check(InventoryService.transfer_auto(b, sword.uid, ground), "丢掉可以")
	t.check(not b.place(sword, Vector2i(1, 0)), "捡回来也不能换地方")
	t.check(InventoryService.transfer_auto(ground, sword.uid, b) and sword.origin == Vector2i.ZERO, "只回原处")
	var again := GridInventory.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c.items)
	t.eq([again.item_count(), again.can_place_item(again.get_item(sword.uid), Vector2i(1, 0), 0)], [2, false], "存读以后一样")
	b.vow.calm = func() -> bool: return true
	t.check(InventoryService.move(b, sword.uid, b, Vector2i(1, 0)), "休息点能挪")
	b.vow.calm = Callable()
	t.check(not InventoryService.move(b, sword.uid, b, Vector2i.ZERO) and sword.origin == Vector2i(1, 0), "走开以后，新位置也定了")


static func run_no_money(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 身上没钱：得来的钱变成落在地上的散货，零头攒着，存读不丢；放弃以后零头还回来")
	var c := Link._content()
	var r := _run(c, BoardVow.NO_MONEY)
	var goods := func() -> int: return r.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == RuleRunModule.GOODS).size()
	t.eq(r.wallet.earn(50, &"battle"), 50, "报多少还是多少")
	t.eq([r.wallet.balance, goods.call(), RuleRunModule.of(r).purse], [0, 2, 10], "两件散货，零头 10")
	t.eq(ItemValue.of(c.items.get_def(RuleRunModule.GOODS)), 20, "一件 20")
	r.wallet.earn(10, &"battle")
	t.eq([goods.call(), RuleRunModule.of(r).purse], [3, 0], "零头凑够一件")
	r.wallet.earn(15, &"battle")
	var again := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, c.items, c.enemies, c.sets)
	t.eq([RuleRunModule.rule_of(again), RuleRunModule.of(again).purse], [BoardVow.NO_MONEY, 15], "读回来还守着，零头在")
	again.wallet.earn(5, &"battle")
	t.eq(again.wallet.balance, 0, "读回来也不进钱包")
	t.check(RuleRunModule.of(r).give_up(), "放弃")
	r.wallet.earn(5, &"battle")
	t.eq(r.wallet.balance, 20, "零头 15 还回来，后面的照常进钱包")


static func run_fee(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 身上没钱也走得了付费的撤离点：拿等价的散货抵，地上的先交；不够就走不了、一件不少")
	var c := Link._content()
	var r := _run(c, BoardVow.NO_MONEY, "rest_two_exits")
	r.board.place(_make(c, &"bag_leather"), Vector2i.ZERO)
	r.wallet.earn(60, &"battle")
	t.check(InventoryService.transfer_auto(r.storage, r.storage.items()[0].uid, r.board), "一件放进包里")
	t.eq([r.events.hooks.fee_in_goods(61), r.events.hooks.fee_in_goods(61, true), r.storage.item_count()], [0, 0, 2], "三件抵不了 61")
	t.eq([r.events.hooks.fee_in_goods(45), r.events.hooks.fee_in_goods(30, true)], [3, 2], "45 要三件，30 交两件")
	t.eq([r.storage.item_count(), r.board.item_count()], [0, 2], "地上的先交")
	var plain := _run(c, &"")
	t.eq(plain.events.hooks.fee_in_goods(10), 0, "没立规矩：没有这回事")


static func run_give_up(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 放弃马上解除：每条做不到的事都能做了，当货摆着的包先挪到地上，记号一个不剩")
	var c := Link._content()
	for rule in BoardVow.ALL:
		var r := _run(c, rule)
		var bag := _make(c, &"bag_leather")
		if r.board.bags().is_empty():
			t.check(r.board.place(bag, Vector2i.ZERO), "%s：头一只包展得开" % rule)
		r.board.try_add(_make(c, &"knife"))
		r.board.try_add(_make(c, &"bag_small"))
		t.eq(r.board.vow.rule, rule, "守着")
		t.check(RuleRunModule.of(r).give_up() and not RuleRunModule.of(r).give_up(), "%s：放弃一次就够" % rule)
		t.eq([r.board.vow, RuleRunModule.rule_of(r)], [null, &""], "解除了")
		for it: ItemInstance in r.board.items() + r.storage.items():
			t.check(BoardVow.KEYS.all(func(k: String) -> bool: return not it.state.has(k)) and not BoardVow.is_sole(it.def), "%s：%s 没留记号" % [rule, it.def.id])
		for b: ItemInstance in r.board.bags():
			t.check(r.board.bag_of(b.uid) == GridInventory.EMPTY_UID, "没有包压着包")
		t.eq(r.board.items().filter(func(i: ItemInstance) -> bool: return i.def.is_bag).size(), r.board.bags().size(), "盘上的包都是展开的")


## 走到最近的撤离点：路上把能拿的都拿上，打架当打赢
static func run_walk(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 五条各在固定地图上走一趟：路上照拿照放，走得到撤离，不卡死")
	var c := Link._content()
	for rule in BoardVow.ALL:
		var r := _run(c, rule)
		if r.board.bags().is_empty():
			r.board.place(_make(c, &"bag_leather"), Vector2i.ZERO)
		var path := _path_to_exit(r)
		t.check(path.size() > 0, "%s：有路" % rule)
		for id: int in path:
			r.storage.admit(_make(c, &"knife"))
			r.storage.admit(_make(c, &"bag_small"))
			r.wallet.earn(30, &"battle")
			InventoryService.transfer_all(r.storage, r.board)
			r.travel.current_id = id
		t.check(r.board.item_count() > 1, "%s：路上拿得到东西" % rule)
		r.phase = RunState.Phase.ON_MAP
		var node := r.current_node()
		node.content.erase("fee")
		node.content["fee"] = 0
		t.check(r.try_extract(), "%s：走得掉" % rule)


static func _path_to_exit(r: RunState) -> Array:
	var from: int = r.travel.current_id
	var back := {from: -1}
	var queue: Array = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != from and NodeEvents.effective_type(r.map.get_node(at)) == &"extract":
			var out: Array = []
			while at != from:
				out.push_front(at)
				at = back[at]
			return out
		for n: int in r.map.neighbors(at):
			if not back.has(n):
				back[n] = at
				queue.append(n)
	return []


## 正式出征：选了规矩、守到底划一道
static func _flow(t: TestCase, c: TestSupport.Content, rule: StringName, beaten := true, hard: DifficultyDef = null, sky: StringName = &"") -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.chapters = GameFlow.load_chapters()
	Support.pass_tutorials(f)
	if beaten:
		f.meta.core_clears.append(&"free_mode")
	if hard != null:
		f.meta.grant_unlock(hard.requires_unlock)
	f.next_weather = sky
	f.vow = rule
	var r := f.begin(f.chapter_of(&"free_mode"), null, 5, [] as Array[int], CS._character(c, &"marcus"), [], hard if hard != null else c.difficulties[0], &"small", 0, -1, 40)
	t.not_null(r, "开局")
	f.pick_spawn(r.map.entry_ids[0])
	Support.settle(f)
	return f


static func run_together(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 和进阶难度、天候一起选：地图、难度、天候和没立规矩时一样，撤离各算各的")
	var c := Link._content()
	var hard: DifficultyDef = c.difficulties.filter(func(d: DifficultyDef) -> bool: return d.id == &"ascension_3")[0]
	var seen := []
	for rule: StringName in [&"", BoardVow.EACH_ONCE]:
		var f := _flow(t, c, rule, true, hard, Weather.MILD)
		var maps := JSON.stringify(f.run.map.to_dict())
		f.run._set_phase(RunState.Phase.EXTRACTED, &"extract")
		f._flush()
		seen.append([maps, f.run.weather, f.run.difficulty_id, f.meta.pact_best])
		t.eq(RuleMarks.rows(f.meta, BoardVow.EACH_ONCE).size(), 0 if rule == &"" else 1, "刻痕只看规矩")
	t.eq(seen[1], seen[0], "别的一样不差")
	t.eq([seen[0][1], seen[0][2], seen[0][3]], [Weather.MILD, &"ascension_3", Pact.points(Pact.legacy(3))], "天候、难度都在，难度照样推进（466：记下最高点数）")
	Support.cleanup(PREFIX)


static func run_mark(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 刻痕：守到底撤离划一道，写着谁、哪张图、几步；放弃了、死了不划；再结算一次不多划；局外存读不变")
	var c := Link._content()
	for how: String in ["kept", "gave_up", "died", "none"]:
		var f := _flow(t, c, BoardVow.NO_DROP if how != "none" else &"")
		if how == "gave_up":
			RuleRunModule.of(f.run).give_up()
		f.run.travel.clock.total = 23
		f.run._set_phase(RunState.Phase.DEFEATED if how == "died" else RunState.Phase.EXTRACTED, &"extract")
		f._flush()
		var rows := RuleMarks.rows(f.meta, BoardVow.NO_DROP)
		t.eq(rows.map(func(x: Dictionary) -> Array: return [x["who"], x["map"], x["steps"]]), [["marcus", "free_mode", 23]] if how == "kept" else [], how)
		t.eq(f.last_mark, BoardVow.NO_DROP if how == "kept" else &"", "%s：结算页知道" % how)
		if how == "kept":
			t.eq(RuleMarks.settle(f.meta, f.run, f.result), &"", "同一局只划一次")
			var again := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), c.items)
			t.eq(again.rule_marks, f.meta.rule_marks, "局外存读不变")
		elif how != "gave_up":
			t.check(not f.meta.to_dict().has("rule_marks"), "%s：没有刻痕不写键" % how)
	var meta := MetaState.new()
	meta.rule_marks[String(BoardVow.STILL)] = [{"who": "marcus", "map": "a", "steps": 1, "run": "1"}]
	var two := [CS._character(c, &"marcus"), CS._character(c, &"andreus")]
	t.eq([RuleMarks.is_full(meta, BoardVow.STILL, two), RuleMarks.is_full(meta, BoardVow.STILL, [two[0]])], [false, true], "每个角色都划过才算满")
	Support.cleanup(PREFIX)


static func run_gate(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 打赢过核心才能立；教学、固定地图没有；没立时存档一个键都不多、地图照旧；身上没钱时钱留在家里")
	var c := Link._content()
	var f := _flow(t, c, BoardVow.STILL, false)
	t.check(f.run.board.vow == null and RuleRunModule.of(f.run) == null, "没打赢过核心：立不了")
	var plain := f.run.to_dict()
	t.check(not plain["board"].has("vow") and not plain["modules"].has("rule_run"), "一个键都不多")
	var map := JSON.stringify(plain["map"])
	f = _flow(t, c, BoardVow.STILL)
	t.eq([f.run.board.vow.rule, JSON.stringify(f.run.to_dict()["map"])], [BoardVow.STILL, map], "立了：地图还是那张")
	t.check(not f.rule_open(TestSupport.on_map(c.chapter, "two_shops_beasts")), "固定地图没有")
	t.check(f.tutorial_chapters().all(func(x: ChapterDef) -> bool: return not f.rule_open(x)), "教学没有")
	for rule: StringName in [&"", BoardVow.NO_MONEY]:
		var g := Support.flow(c, PREFIX)
		g.meta.funds = 100
		g.chapters = GameFlow.load_chapters()
		Support.pass_tutorials(g)
		g.meta.core_clears.append(&"free_mode")
		g.vow = rule
		var had := g.meta.funds
		g.begin(g.chapter_of(&"free_mode"), null, 5, [] as Array[int], CS._character(c, &"marcus"), [], c.difficulties[0], &"small", 0, -1, 40)
		t.eq([g.run.wallet.balance, had - g.meta.funds], [0, 0] if rule != &"" else [40, 40], "%s：带多少钱" % rule)
	Support.cleanup(PREFIX)

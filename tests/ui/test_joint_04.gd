## JOINT-04（docs/plans/2026-12-15-joint-rewards.md 第一节）：生态分布图、兽径护田、种苗集市、回程配货，三档各走一遍。
## 固定地图 two_shops_beasts：出生点 1 挨着商店 2、岩羊 4、随机点 8 和 12；4 通焰狼 6，6 通撤离点 9；8 通雪猞猁 7，7 和 12 都通雪猞猁 10；
## 商店 2 经 5（不是野兽）到商店 3，再到 9
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const J2 := preload("res://tests/ui/test_joint_02.gd")
const E := preload("res://tests/meta/test_envoy_01.gd")
const J := preload("res://core/meta/joint_services.gd")
const FOUR: Array[StringName] = [J.ECOLOGY, J.TRAIL, J.SEEDS, J.ORDER]


static func _reps(n: int) -> Dictionary:
	return {"legion": n, "cartographers": n, "growers": n, "hunters": n, "envoy": n}


static func _game(root: Window, rep: int):
	var game = F._game(root, _reps(rep))
	var flow: GameFlow = game.flow
	flow.meta.commissions.grants["canteen"] = true
	for i in flow.chapters.size():
		if flow.chapters[i].id == &"free_mode":
			flow.chapters[i] = TestSupport.on_map(flow.chapters[i], "two_shops_beasts")
	return game


static func _go(t: TestCase, root: Window, rep: int, service: StringName) -> Array:
	var game = _game(root, rep)
	t.check(game.flow.meta.canteen_open(), "食堂开着")
	var setup = F._setup(game)
	t.check(setup.choose_joint(service), "选上 %s：%s" % [service, setup.joint_why(service)])
	var run: RunState = F._depart(t, game, setup)
	if run.travel.current_id < 0:
		run.pick_spawn(1)
	return [game, run, JointModule.of(run)]


## 存一遍读回来：预定、标过的、次数都在
static func _same_after_load(t: TestCase, game, run: RunState) -> void:
	var back := RunSave.from_text(RunSave.to_text(run), game.flow.items, game.flow.enemies, game.flow.sets)
	t.eq(JSON.stringify(JointModule.of(back).to_dict()), JSON.stringify(JointModule.of(run).to_dict()), "读档一样")
	t.eq(JointModule.of(back).tags(), JointModule.of(run).tags(), "图上的字也一样")
	back.dispose()


static func _tag(game, id: int) -> String:
	return String(game.base().map_view().store_labels.get(id, ""))


static func _press(panel: Node, id: String) -> bool:
	var b := panel.find_child(id, true, false) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


static func frame_listed(t: TestCase, root: Window) -> void:
	t.begin("JOINT-04 · 出征页：没登场不列；双方到 50 才列；图上没有野兽、没有两家店时不列")
	var game = F._game(root, {"legion": 100, "cartographers": 100, "growers": 100})
	var setup = F._setup(game)
	for s in FOUR:
		t.eq(J.tier(game.flow.meta.commissions, s), 0, "猎盟、使团没来：没有 %s" % s)
		t.check(not setup.choose_joint(s), "也选不上")
	F._close(game)
	game = _game(root, 50)
	setup = F._setup(game)
	setup.open_bar(setup.BAR_SPECIALTY)
	setup.show_joint_page(true)
	for s in FOUR:
		t.check(setup._joint_picker.find_child("Joint_%s" % s, true, false) != null, "列着 %s" % s)
	var scroll: ScrollContainer = setup._joint_picker.find_child("JointScroll", true, false)
	t.check(scroll.custom_minimum_size.y > 0.0 and scroll.custom_minimum_size.y <= JointPicker.MAX_H, "再多也不顶出屏")
	var g: MapGraph = setup.preview_graph(setup.chapter(), setup.scale_id)
	var ctx: Dictionary = setup._spec_ctx(setup.chapter()).duplicate()
	var bare := MapGraph.from_dict(g.to_dict())
	ctx["graph"] = bare
	for id in bare.node_ids():
		if bare.get_node(id).type in [&"battle", &"shop"]:
			bare.get_node(id).type = &"search"
	for s in FOUR:
		t.check(J.hidden(s, bare, ctx), "没有野兽、没有店：不列 %s" % s)
	bare.get_node(2).type = &"shop"
	t.check(J.hidden(J.ORDER, bare, ctx) and not J.hidden(J.SEEDS, bare, ctx), "只有一家店：能换种苗，不能配货")
	F._close(game)


static func frame_ecology(t: TestCase, root: Window) -> void:
	for tier in [1, 2, 3]:
		t.begin("JOINT-04 · 生态分布图走一趟（%d 档）" % tier)
		var got := _go(t, root, [50, 75, 100][tier - 1], J.ECOLOGY)
		var game = got[0]
		var run: RunState = got[1]
		var mod: JointModule = got[2]
		game.base().use_joint()
		var panel: JointPanel = game.base().joint_panel()
		t.eq(panel.find_child("Beast_snow_lynx", true, false) != null, tier >= 2, "二档才能挑野兽")
		t.eq(mod.survey(&"snow_lynx") != "" if tier == 1 else false, false, "一档不能指定")
		t.check(_press(panel, "Mark"), "标上")
		t.eq(mod.areas.map(func(a: Dictionary) -> String: return a["beast"]), ["crag_ram", "snow_lynx"], "最近两片，各写最多的那种")
		t.eq(mod.areas.map(func(a: Dictionary) -> Array: return a["nodes"]), [[1, 4, 6], [7, 8, 10]], "两片不重叠")
		for a in mod.areas:
			t.check((a["nodes"] as Array).any(func(id: int) -> bool: return JointTrail.beast_at(run, id) == StringName(String(a["beast"]))), "%s 真的在这一片" % a["beast"])
		t.check(_tag(game, 8).contains(mod.beast_name(&"snow_lynx")), "没有野兽的点也写，不说在哪一个上")
		t.eq(mod.detour, {"path": [2, 5, 3, 9] as Array[int], "extra": 1} if tier == 3 else {}, "三档绕开两片：四步，比直走多一步")
		t.eq(_tag(game, 5).contains(UiText.t("joint.detour_tag") % 2), tier == 3, "绕行的步数写在图上")
		t.check(mod.used and not game.base()._joint_key.visible and mod.survey() == "", "一局一次")
		_same_after_load(t, game, run)
		F._close(game)


static func frame_ecology_pick(t: TestCase, root: Window) -> void:
	t.begin("JOINT-04 · 生态分布图：挑一种；绕得开不多走、绕不开照实说；隐藏的随机点不算进绕行")
	var got := _go(t, root, 100, J.ECOLOGY)
	var run: RunState = got[1]
	var mod: JointModule = got[2]
	t.eq(JointTrail.kinds(run), [&"crag_ram", &"flame_wolf", &"snow_lynx"] as Array[StringName], "图上三种")
	t.eq(mod.survey(&"snow_lynx"), UiText.t("joint.detour_same"), "雪猞猁那片不挡路")
	t.eq(mod.areas[0]["nodes"], [7, 8, 10], "最近的一片")
	t.eq(JointTrail.detour(run, JointTrail.areas(run, &"flame_wolf")[0]["nodes"]), {}, "焰狼那片盖住撤离点：绕不开")
	t.eq(JointTrail.detour(run, [2, 4]), {}, "只剩随机点那条：不当成看得清的路")
	F._close(got[0])


static func frame_trail(t: TestCase, root: Window) -> void:
	for tier in [1, 2, 3]:
		t.begin("JOINT-04 · 兽径护田走一趟（%d 档）" % tier)
		var got := _go(t, root, [50, 75, 100][tier - 1], J.TRAIL)
		var game = got[0]
		var run: RunState = got[1]
		var mod: JointModule = got[2]
		t.eq(mod.why_not(), UiText.t("joint.need_crop"), "没有作物")
		J2._give(game.flow, run, &"sour_wheat")
		t.eq(mod.why_not(), UiText.t("joint.need_crop"), "采来的不是能种的那件")
		var crop := J2._give(game.flow, run, &"turnip")
		game.base()._sync_station()
		t.eq(JointTrail.ways(run), [8, 12] as Array[int], "只列看不清的两个方向")
		game.base().use_joint()
		var panel: JointPanel = game.base().joint_panel()
		t.eq(_tag(game, 8), "1", "图上有编号")
		t.check(_press(panel, "Offer_turnip") and _press(panel, "Way_8") and _press(panel, "Way_12"), "挑作物和方向")
		t.eq(panel.chosen.size(), 1 if tier == 1 else 2, "一档一个方向")
		t.check(_press(panel, "Give"), "交出")
		t.check(run.board.get_item(crop) == null and mod.used, "收走一件，一局一次")
		var want := {1: [12], 2: [8, 12], 3: [8, 12, 7, 10]}[tier] as Array
		var seen := mod.seen.keys()
		want.sort()
		seen.sort()
		t.eq(seen, want, "看了这几个")
		for id: int in mod.seen:
			t.check(not JointServices.is_unknown(run.map.get_node(id)), "%d 看清了" % id)
			t.eq(mod.seen[id] == JointTrail.BEAST, JointTrail.beast_at(run, id) != &"", "%d 说的和真的一样" % id)
			if mod.seen[id] == JointTrail.NEAR:
				t.check(run.map.neighbors(id).any(func(n: int) -> bool: return JointTrail.beast_at(run, n) != &""), "旁边真有")
			t.check(_tag(game, id).contains(UiText.t("joint.saw_%s" % mod.seen[id])), "写在图上")
		t.check(mod.seen[12] != JointTrail.NONE, "12 挨着雪猞猁")
		_same_after_load(t, game, run)
		F._close(game)
	t.begin("JOINT-04 · 兽径护田：旁边都看得清时用不了；没有野兽就说没看到")
	var got2 := _go(t, root, 50, J.TRAIL)
	var run2: RunState = got2[1]
	var mod2: JointModule = got2[2]
	J2._give(got2[0].flow, run2, &"turnip")
	run2.map.get_node(10).content["enemy"] = "storm_harvester"
	run2.map.get_node(12).content["resolved_type"] = "search"
	t.eq(JointTrail.look(run2, 12), JointTrail.NONE, "没看到野兽")
	run2.map.get_node(8).content["resolved_type"] = "search"
	t.eq(mod2.why_not(), UiText.t("joint.no_way"), "不收作物卖已经知道的事")
	F._close(got2[0])


static func _shop(game, id: int):
	var run: RunState = game.flow.run
	if run.events.current_shop != null:
		run.events.current_shop.leave()
		game.flow._flush()
	E._open(run, id)
	game.flow._flush()
	return game.overlay()


## 先离店再收：店里排着队的刷新要用这一局的钱包
static func _done(game) -> void:
	if game.flow.run.events.current_shop != null:
		game.flow.run.events.current_shop.leave()
		game.flow._flush()
	F._close(game)


static func frame_seeds(t: TestCase, root: Window) -> void:
	for tier in [1, 2, 3]:
		t.begin("JOINT-04 · 种苗集市走一趟（%d 档）" % tier)
		var got := _go(t, root, [50, 75, 100][tier - 1], J.SEEDS)
		var game = got[0]
		var run: RunState = got[1]
		var mod: JointModule = got[2]
		t.eq(mod.why_not(), UiText.t("joint.at_shop"), "不在店里用不了")
		var a := J2._give(game.flow, run, &"cabbage")
		var shop = _shop(game, 2)
		t.eq(game.flow.screen, GameFlow.Screen.SHOP, "进店")
		t.check(shop._joint_key != null and shop._joint_key.disabled, "一件不够")
		var b := J2._give(game.flow, run, &"turnip")
		t.eq(mod.why_not() == "", tier == 3, "两件不同的：三档才收")
		var c := J2._give(game.flow, run, &"cabbage")
		t.check(mod.why_not() == "" and not shop._joint_key.disabled, "两件相同的都收")
		shop.use_joint()
		var panel: JointPanel = shop.joint_panel()
		t.check(_press(panel, "Crop_cabbage"), "挑")
		if tier == 3:
			_press(panel, "Crop_turnip")
		t.eq(panel.chosen.size(), 2, "凑满两件")
		var given: Array[ItemInstance] = []
		given.assign(JointMarket.crops(run).filter(func(i: ItemInstance) -> bool: return panel.chosen.has(i.uid)))
		var choices := JointMarket.swaps(run, tier, given)
		t.eq(choices.size(), tier, "%d 种候选" % tier)
		var worth := ItemValue.of_instance(given[0]) + ItemValue.of_instance(given[1])
		for id in choices:
			var def := run.items.get_def(id)
			t.check(def.rarity == 0 and def.has_tag(Nursery.PLANTABLE) and id != &"cabbage" and ItemValue.of(def) <= worth, "%s：同档、能种、不是交出去的、不更值钱" % id)
		t.check(choices == JointMarket.swaps(run, tier, given), "再翻一次还是这几种")
		_press(panel, "Seed_%s" % choices[-1])
		t.check(_press(panel, "Swap"), "换")
		t.check(run.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == choices[-1]), "落在地上")
		t.check(shop._joint_gift != null and shop.joint_panel() == null, "弹窗说得了什么")
		t.eq([a, b, c].filter(func(u: int) -> bool: return run.board.get_item(u) != null).size(), 1, "只收两件")
		t.check(mod.used and not shop._joint_key.visible and mod.swap_crops([a, c] as Array[int], choices[0]) == null, "一局一次，换不回来")
		_same_after_load(t, game, run)
		_done(game)


static func frame_order(t: TestCase, root: Window) -> void:
	for tier in [1, 2, 3]:
		t.begin("JOINT-04 · 回程配货走一趟（%d 档）" % tier)
		var got := _go(t, root, [50, 75, 100][tier - 1], J.ORDER)
		var game = got[0]
		var run: RunState = got[1]
		var mod: JointModule = got[2]
		run.wallet.earn(500, &"test")
		var shop = _shop(game, 2)
		var listed := JointMarket.listed(run, 3)
		var yes := listed.filter(func(id: StringName) -> bool: return JointMarket.in_stock(run, 3, id))
		var no := listed.filter(func(id: StringName) -> bool: return not JointMarket.in_stock(run, 3, id))
		t.eq([listed.size(), yes.size()], [JointMarket.LISTED, JointMarket.STOCKED], "单子四种，三种有货")
		shop.use_joint()
		var panel: JointPanel = shop.joint_panel()
		t.check(_press(panel, "Goods_%s" % no[0]) and _press(panel, "Goods_%s" % yes[0]), "挑")
		t.eq(panel.goods.size(), 1 if tier < 3 else 2, "三档能问两种")
		t.check(_press(panel, "Ask"), "问")
		t.eq((mod.order["asked"] as Array).map(func(r: Dictionary) -> bool: return r["has"]), [true] if tier < 3 else [false, true], "有没有照实说")
		t.check(not mod.ask([yes[1]] as Array[StringName]), "一局问一次")
		t.eq(mod.can_lock(), tier >= 2, "二档才能付定金")
		var price := int((mod.order["asked"] as Array)[-1]["price"])
		var before := run.wallet.balance
		var due := price
		if tier >= 2:
			t.check(panel.find_child("Lock", true, false).disabled, "没挑哪件不能付")
			t.check(_press(panel, "Goods_%s" % yes[0]) and _press(panel, "Lock"), "付定金")
			t.eq(before - run.wallet.balance, ceili(price * 0.1), "一成，向上取整")
			t.check(not mod.lock(yes[0]) and run.wallet.balance == before - ceili(price * 0.1), "不会重复扣")
			due = price - ceili(price * 0.1)
		_same_after_load(t, game, run)
		t.check(mod.tags().get(3, "").contains(mod.item_name(yes[0])), "地图上写着那家店有什么")
		shop = _shop(game, 3)
		var s := run.events.current_shop
		var mine := s.board.items().filter(func(i: ItemInstance) -> bool: return i.state.has(JointMarket.ORDER_KEY))
		t.eq(mine.size(), 1, "真的在货架上")
		var it: ItemInstance = mine[0]
		t.eq([it.def.id, s.tag_price(it)], [yes[0], due], "就是问的那件，补的是余额")
		var goods := s.board.items().size()
		s.leave()
		shop = _shop(game, 3)
		s = run.events.current_shop
		it = s.board.get_item(it.uid)
		t.check(it != null and s.tag_price(it) == due and s.board.items().size() == goods, "再进店：还在，价没变，没有多送一件")
		s.refreshes = 1
		t.check(s.refresh() and s.board.get_item(it.uid) != null, "换一批货不换掉它")
		before = run.wallet.balance
		t.check(shop.take(it.uid), "拿")
		t.check(shop.deal(), "成交")
		t.eq(before - run.wallet.balance, due, "付的是余额")
		t.check(run.holder_of(it.uid) != null and not it.state.has(JointMarket.ORDER_KEY), "归你，记号摘掉")
		_done(game)


static func frame_order_lost(t: TestCase, root: Window) -> void:
	t.begin("JOINT-04 · 回程配货：没去那家店，定金不退；离开头一家就不能再锁")
	var got := _go(t, root, 100, J.ORDER)
	var game = got[0]
	var run: RunState = got[1]
	var mod: JointModule = got[2]
	run.wallet.earn(100, &"test")
	_shop(game, 2)
	var yes := JointMarket.listed(run, 3).filter(func(id: StringName) -> bool: return JointMarket.in_stock(run, 3, id))
	t.check(mod.ask([yes[0], yes[1]] as Array[StringName]) and mod.lock(yes[0]), "问两种，锁一件")
	t.check(not mod.lock(yes[1]), "只能锁一件")
	var left := run.wallet.balance
	run.events.current_shop.leave()
	game.flow.resume()
	t.check(not mod.can_lock() and not mod.alive(), "离店")
	t.eq(run.wallet.balance, left, "定金不退")
	run.travel.current_id = 3
	t.eq(JointMarket.order_why(run), UiText.t("joint.at_shop"), "只在店里用")
	_done(game)


static func frame_same_seed(t: TestCase, root: Window) -> void:
	t.begin("JOINT-04 · 选了四种里的哪一种，同一个种子的地图都一样；没选没有模块")
	var texts: Array[String] = []
	for s: StringName in [&"", J.ECOLOGY, J.TRAIL, J.SEEDS, J.ORDER]:
		var game = _game(root, 100)
		var setup = F._setup(game)
		setup.choose_joint(s)
		var run: RunState = F._depart(t, game, setup)
		t.eq(JointModule.of(run) != null, s != &"", "模块在不在")
		texts.append(JSON.stringify(run.map.to_dict()) + str(ItemInstance.create(run.items.get_def(&"turnip")).def.id))
		F._close(game)
	t.check(texts.all(func(x: String) -> bool: return x == texts[0]), "逐点一样")

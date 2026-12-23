extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const N := preload("res://tests/ui/test_node_screens.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")
const Screen := preload("res://ui/game/map_screen.gd")


static func _stop(run: RunState) -> MapNode:
	for n: MapNode in run.map.nodes.values():
		if n.content.has("caravan_until"):
			return n
	return null


static func frame_caravan(t: TestCase, root: Window) -> void:
	t.begin("Q39 · 赶商队或绕行")
	for name in ["free_mode", "clockwork_hourglass"]:
		var c := TestSupport.load_content(name, ["loadouts", "events"])
		for visit in [false, true]:
			_trip(t, root, c, 6 if name == "free_mode" else 1, visit)
			S.cleanup("q39")


static func _exit(f: GameFlow, avoid: int) -> bool:
	var r := f.run
	var queue: Array[int] = [r.travel.current_id]
	var paths := {}
	paths[queue[0]] = []
	for id in queue:
		var n := r.map.get_node(id)
		if n.type == &"extract":
			if PaidExtracts.fee_of(n) != 0:
				continue
			for step in paths[id]:
				if not f.step_to(step):
					return false
				if step != id:
					S.settle(f)
			return f.extract()
		for j in MapNavigator.available_moves(r.map, id):
			if j != avoid and not paths.has(j):
				paths[j] = paths[id] + [j]
				queue.append(j)
	return false


static func _trip(t: TestCase, root: Window, c: TestSupport.Content, seed_value: int, visit: bool) -> void:
	var f := S.flow(c, "q39")
	f.meta.grant_unlock(&"main:clockwork_hourglass")
	var r := f.begin(c.chapter, N._kit(c), seed_value)
	f.pick_spawn(r.map.entry_ids[0])
	var n := _stop(r)
	if n == null:
		t.check(false, "缺站")
		return
	print("Q39 ", c.chapter.id, " seed=", seed_value, " spawn=", r.travel.current_id, " stop=", n.id, " deadline=", n.content.caravan_until, " visit=", visit)
	t.check(not r.events.trade_caravan(n), "未到")
	if not visit:
		var bypassed := _exit(f, n.id)
		print("Q39 bypass ", r.travel.history, " actions=", r.travel.clock.total, " extracted=", bypassed)
		t.check(bypassed and not n.content.has("shop") and not r.travel.history.has(n.id), "绕行撤离")
		return
	r.wallet.balance = 500
	var reached := S.walk_to(f, n.id, GameFlow.Screen.EVENT)
	if r.events.pending_event() != null:
		t.check(not r.events.trade_caravan(n), "原点先结清")
		f.choose_event(r.events.pending_event().options.size() - 1)
	S.settle(f)
	print("Q39 arrival ", r.travel.history, " actions=", r.travel.clock.total, " screen=", f.screen, " pending=", r.events.pending.keys())
	t.check(reached and r.events.current_shop == null, "经过不自动交易")
	var map := Screen.new()
	map.flow = f
	root.add_child(map)
	map.open({})
	map.finish_reveal()
	map.close_rules()
	S.skip_opening_pick(map, r)
	map._process(0)
	t.check(map._view.caravan_label(n) != "" and map._trade_button.visible, "标记与入口")
	var before := n.content.duplicate(true)
	map._trade_button.pressed.emit()
	t.check(not map.trade_caravan(), "双击")
	map.free()
	if f.screen != GameFlow.Screen.SHOP:
		t.check(false, "商店")
		return
	var s := r.events.current_shop
	var item := Shop._cheapest(s)
	var price := s.tag_price(item)
	var money := r.wallet.balance
	t.check(Shop._take(s, item), "上秤")
	s.leave()
	t.check(s.board.has_item(item.uid) and r.wallet.balance == money, "撤单归还")
	t.check(r.events.trade_caravan(n), "再访")
	f.resume()
	s = r.events.current_shop
	item = s.board.get_item(item.uid)
	r.wallet.balance = 0
	t.check(Shop._take(s, item) and not s.deal(), "不足")
	r.wallet.balance = money
	s.sync()
	t.check(s.deal() and not s.deal(), "仅成交一次")
	print("Q39 buy ", item.def.id, " uid=", item.uid, " price=", price, " wallet=", money, " -> ", r.wallet.balance, " source=", r.item_sources.get(str(item.uid)))
	t.check(r.wallet.balance == money - price and r.item_sources.get(str(item.uid), {}).get("source") == "shop", "记账")
	var purse := s.purse
	var count := r.board.items().filter(func(v): return v.def.id == item.def.id).size()
	var until := int(n.content.caravan_until)
	s.leave()
	var other := n.content.duplicate(true)
	other.erase("shop")
	t.eq(other, before, "休息与神坛状态")
	t.check(f.save(), "存档")
	var g := S.flow(c, "q39", 10000, null, true)
	g.meta.grant_unlock(&"main:clockwork_hourglass")
	if not g.continue_run():
		t.check(false, "读档")
		return
	r = g.run
	n = _stop(r)
	t.eq(int(n.content.caravan_until), until, "读档不续时")
	t.check(r.events.trade_caravan(n), "读回重开")
	g.resume()
	s = r.events.current_shop
	if s == null:
		return
	t.check(not s.board.has_item(item.uid) and s.purse == purse and r.board.has_item(item.uid) and r.wallet.balance == money - price, "库存和余额")
	s.leave()
	var left := CaravanStop.remaining(n, r.travel)
	r.travel.clock.spend(left - 1)
	t.check(CaravanStop.remaining(n, r.travel) == 1 and CaravanStop.can_trade(r.events, n), "余一")
	r.travel.held["q39"] = true
	t.check(not CaravanStop.can_trade(r.events, n), "拦截")
	r.travel.held.clear()
	r.travel.clock.spend(1)
	t.check(not r.events.trade_caravan(n), "离站")
	var view := MapView.new()
	view.caravan_clock = r.travel.clock
	t.eq(view.caravan_label(n), "", "离站不标注")
	view.free()
	var done := _exit(g, -1)
	print("Q39 exit ", r.travel.history, " actions=", r.travel.clock.total, " extracted=", done)
	t.check(done and g.result.is_extracted(), "交易后撤离")
	if done:
		g.store_all()
		g.finish_result()
		print("Q39 returned ", g.meta.warehouse.items().map(func(v): return v.def.id))
		t.eq(g.meta.warehouse.items().filter(func(v): return v.def.id == item.def.id).size(), count, "同款入库恰好一次")


static func run_boundaries(t: TestCase) -> void:
	t.begin("Q39 · 教程、旧局与行动钟")
	var c := N._content()
	var r := RunState.start(c.chapter, 6, c.items, c.enemies, c.sets)
	var old := RunState.from_dict(r.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	old.pick_spawn(old.map.entry_ids[0])
	t.check(_stop(old) == null, "旧选点存档不补抽")
	r.pick_spawn(r.map.entry_ids[0])
	var n := _stop(r)
	var left := CaravanStop.remaining(n, r.travel)
	r.travel.free_step_every = 1
	r.travel.paid_steps = 1
	t.check(r.travel.step_to(r.travel.available_moves()[0]) and r.travel.last_cost == 0, "免费步")
	t.eq(CaravanStop.remaining(n, r.travel), left, "免费步不扣")
	r.travel.wait(2)
	t.eq(CaravanStop.remaining(n, r.travel), left - 2, "额外耗时")
	t.check(CaravanStop.choose(r.travel, [], [1], 2).is_empty(), "无候选不补")
	var tutorial := TestSupport.load_content("prologue", ["loadouts", "events"])
	var intro := RunState.start(tutorial.chapter, 6, tutorial.items, tutorial.enemies, tutorial.sets)
	if intro.phase == RunState.Phase.PICK_SPAWN:
		intro.pick_spawn(intro.map.entry_ids[0])
	t.check(_stop(intro) == null, "教程无商队")
	var f := S.flow(c, "q39late")
	r = f.begin(preload("res://tests/run/p04_formal.gd").route_chapter(c.chapter), N._kit(c), 6)     # 恰好错过靠固定路线的耗时：后加的事件先不算
	f.pick_spawn(r.map.entry_ids[0])
	n = _stop(r)
	t.check(S.walk_to(f, n.id) and r.travel.clock.total == int(n.content.caravan_until) and not r.events.trade_caravan(n), "照常休息，恰好错过")
	S.cleanup("q39late")

## GAMBLER-03 押道具、【加注】【大赌局】：哪些能押、押上的不能动、赢输和局作废撤离、存读不多不少、上限跟着牌走
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Old := preload("res://tests/run/test_gambler_table.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const Items := preload("res://core/run/roles/gambler_items.gd")
const HANDS := 1000


static func _end(rs: RunState) -> void:
	rs.dispose()
	S.cleanup(Old.PREFIX)


static func _start(funds: int = 0) -> GameFlow:
	return Old._start(Old._content(), funds)


## 往背包里放 [param n] 件 [param rarity] 档的一格道具（不够放就换一块大包）
static func _give(rs: RunState, rarity: int, n: int = 1) -> Array[int]:
	var out: Array[int] = []
	var ids: Array = Items.pool(rs, rarity)[0]
	ids = ids.filter(func(id: StringName) -> bool: return rs.items.get_def(id).cell_count() <= 2 and rs.items.get_def(id).growth == null)
	for i in ids.size() * 2:
		if out.size() == n:
			break
		var inst := ItemInstance.create(rs.items.get_def(ids[i % ids.size()]))
		if rs.board.try_add(inst):
			out.append(inst.uid)
	return out


static func _count(rs: RunState) -> int:
	return rs.board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag).size() + rs.storage.items().size()


static func _settle(flow: GameFlow) -> void:
	flow.resume()
	S.settle(flow)


static func run_who(t: TestCase) -> void:
	t.begin("押道具 · 哪些能押，不能押的说得出原因")
	var flow := _start()
	var rs := flow.run
	var st := T.state(rs)
	t.eq(Items.open_items(rs, st), [] as Array[int], "只有包：没有能押的")
	var white := _give(rs, 0, 2)
	var green := _give(rs, 1)[0]
	var blue := _give(rs, 2)[0]
	t.eq(white.size(), 2, "两件白的")
	var open := Items.open_items(rs, st)
	t.check(white[0] in open and white[1] in open and green in open, "白、绿能押")
	t.eq(Items.refuse(rs, st, rs.board.get_item(blue)), "tier", "没有加注：蓝的不收")
	var one := rs.board.get_item(white[0])
	one.set_locked(true)
	t.eq(Items.refuse(rs, st, one), "kept", "玩家锁上的不收")
	one.set_locked(false)
	one.state["role_loan"] = true
	t.eq(Items.refuse(rs, st, one), "kept", "借来的不收")
	one.state.erase("role_loan")
	one.state[ItemInstance.ISSUED_KEY] = "x"
	t.eq(Items.refuse(rs, st, one), "kept", "配发的不收")
	one.state.erase(ItemInstance.ISSUED_KEY)
	for id in rs.items.all_ids():
		var d := rs.items.get_def(id)
		if d.is_unique() or d.is_commission():
			t.eq(Items.refuse(rs, st, ItemInstance.create(d)), "kept", "%s 不收" % id)
	t.eq(Items.refuse(rs, st, one, {0: false}), "no_prize", "没有同档奖品的不收")
	t.eq(Items.check(rs, st, [white[0], white[1], green]), "count", "开局每手最多 2 件")
	t.eq(Items.check(rs, st, [white[0], white[0]]), "kept", "同一件不能押两次")
	t.eq(Items.check(rs, st, white), "", "两件白的可以")
	for r in [0, 1, 2, 3]:
		var got := Items.pool(rs, r)
		t.check(not got[0].is_empty() and got[0].all(func(id: StringName) -> bool: return rs.items.get_def(id).rarity == r and not rs.items.get_def(id).is_no_random_source() and not rs.items.get_def(id).is_unique()), "第 %d 档的奖品都是这一档的普通掉落" % r)
	_end(rs)


static func run_locked(t: TestCase) -> void:
	t.begin("押道具 · 押上的留在原处，占格计重照旧，不能用、不能动、不参战")
	var flow := _start()
	var rs := flow.run
	var uids := _give(rs, 0, 2)
	var inst := rs.board.get_item(uids[0])
	var at := inst.origin
	var weight := rs.carry_weight()
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 1, T.ITEM, []), "bad_stake", "没选道具不收")
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 0), "bad_stake", "有道具可押，不能空押")
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 2, T.ITEM, uids), "", "押两件")
	t.eq([inst.origin, inst.is_staked(), inst.is_benched(), inst.is_locked_by_player()], [at, true, true, true], "还在原处，标成押上")
	t.eq(rs.carry_weight(), weight, "重量不变")
	t.check(not InventoryService.transfer_auto(rs.board, inst.uid, rs.storage), "丢不到地上")
	var bag := rs.board.bag_of(inst.uid)
	t.check(rs.board.is_locked(bag) and not InventoryService.transfer_auto(rs.board, bag, rs.storage), "装着它的包也拿不走")
	t.check(not EventContext.takeable(inst), "事件拿不走")
	t.check(ItemActions.pinned_guard(inst, [ItemActions.lock(inst, rs.board)]).all(func(a: ItemActions.Action) -> bool: return not a.enabled), "操作键全灰")
	inst.set_locked(false)
	inst.set_benched(false)
	t.check(inst.is_locked_by_player() and inst.is_benched(), "解锁、参战都解不开")
	t.eq(Items.refuse(rs, T.state(rs), inst), "kept", "不能再押一次")
	_end(rs)


static func run_results(t: TestCase) -> void:
	t.begin("押道具 · 赢、输、和局各结一次，件数对得上")
	var flow := _start()
	var rs := flow.run
	rs.board.changed.emit()
	for row in [["赢", 0, 2, T.WON], ["和局", -1, 0, T.TIED], ["输", 1, -2, T.LOST]]:
		var uids := _give(rs, 0, 2)
		t.eq(uids.size(), 2, "%s：备两件" % row[0])
		var before := _count(rs)
		t.eq(flow.place_bet(T.FIGHT, T.WIN, 2, T.ITEM, uids), "", "%s：押上" % row[0])
		Old._fight(rs, row[1], 0)
		_settle(flow)
		var got := T.result(rs)
		t.eq(String(got["status"]), row[3], "%s：结果" % row[0])
		t.eq(_count(rs) - before, row[2], "%s：件数" % row[0])
		for uid in uids:
			var inst := rs.board.get_item(uid)
			t.eq(inst == null, row[3] == T.LOST, "%s：原件" % row[0])
			t.check(inst == null or not inst.is_staked(), "%s：解锁" % row[0])
		for prize: Dictionary in got.get("prizes", []):
			var p := rs.storage.get_item(int(prize["uid"]))
			t.check(p != null and p.rarity() == 0 and p.uid not in uids, "%s：奖品是地上的一件新白色道具" % row[0])
		t.check(T.pay(rs).is_empty(), "%s：不会再结" % row[0])
		for uid in uids:
			rs.board.remove(uid)
	_end(rs)


static func run_void(t: TestCase) -> void:
	t.begin("押道具 · 押上的被剧情拿走：这一手作废，剩下的退回")
	var flow := _start()
	var rs := flow.run
	var uids := _give(rs, 0, 2)
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 2, T.ITEM, uids), "", "押两件")
	var before := _count(rs)
	rs.board.remove(uids[0])
	_settle(flow)
	t.eq([String(T.result(rs)["status"]), _count(rs)], [T.VOID, before - 1], "作废，只少被拿走的那件")
	t.check(not rs.board.get_item(uids[1]).is_staked() and T.due(rs), "剩下的解锁，接着选下一手")
	t.eq(T.state(rs).get("done", {}), {}, "作废不算结过一手")
	_end(rs)


static func run_save(t: TestCase) -> void:
	t.begin("押道具 · 押着时存退、赢了之后存退，都不多不少")
	var c := Old._content()
	var flow := Old._start(c, 0)
	var uids := _give(flow.run, 0, 2)
	var before := _count(flow.run)
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 2, T.ITEM, uids), "", "押两件")
	t.check(flow.save_and_quit(), "存档退出")
	flow = S.flow(c, Old.PREFIX, 10000.0, null, true)
	t.check(flow.continue_run(), "续玩")
	var rs := flow.run
	t.eq(_count(rs), before, "续玩后件数不变")
	t.check(uids.all(func(uid: int) -> bool: return rs.board.has_item(uid) and rs.board.get_item(uid).is_staked()), "还押着")
	Old._fight(rs, 0, 0)
	_settle(flow)
	t.eq(_count(rs), before + 2, "赢两件")
	var prizes: Array = T.result(rs)["prizes"].duplicate(true)
	t.check(flow.save_and_quit(), "再存档退出")
	flow = S.flow(c, Old.PREFIX, 10000.0, null, true)
	t.check(flow.continue_run(), "再续玩")
	_settle(flow)
	rs = flow.run
	t.eq(_count(rs), before + 2, "没有再发一次")
	t.check(prizes.all(func(p: Dictionary) -> bool: return rs.storage.has_item(int(p["uid"]))), "奖品还在地上")
	_end(rs)


static func run_leave(t: TestCase) -> void:
	t.begin("押道具 · 主动离图没结的全输掉；已经猜中的带得走")
	for won in [false, true]:
		var flow := _start()
		var rs := flow.run
		var uids := _give(rs, 0, 2)
		var before := _count(rs)
		t.eq(flow.place_bet(T.FIGHT, T.WIN, 2, T.ITEM, uids), "", "押两件")
		if won:
			Old._fight(rs, 0, 0)
		rs.current_node().type = &"extract"
		t.check(flow.extract(), "撤离")
		S.settle(flow)
		t.check(flow.result != null and flow.result.is_extracted(), "正式撤离结算")
		t.eq([String(T.result(rs)["status"]), _count(rs)], [T.WON, before + 2] if won else [T.FORFEIT, before - 2], "猜中了" if won else "没结")
		t.check(rs.board.items().all(func(i: ItemInstance) -> bool: return not i.is_staked()), "没有还标着押上的")
		_end(rs)


static func run_closed(t: TestCase) -> void:
	t.begin("押道具 · 近处的赶路、胜算高的猜大小不收")
	var flow := _start()
	var rs := flow.run
	var uids := _give(rs, 0, 2)
	t.eq([T.takes_items(rs, T.SEARCH, T.HIGH), T.takes_items(rs, T.SEARCH, T.LOW)], [false, true], "最低难度第一搜：押大九成中，不收；押小收")
	t.eq(flow.place_bet(T.SEARCH, T.HIGH, 2, T.ITEM, uids), "bad_stake", "押大不收道具")
	T.road(rs)
	var kept: Dictionary = T.state(rs)["road"]
	for steps in [2, 3, 4, 6]:
		kept["steps"] = steps
		t.eq(T.takes_items(rs, T.ROAD, T.GO), steps > 3, "最短 %d 步" % steps)
	t.eq(flow.place_bet(T.SEARCH, T.LOW, 2, T.ITEM, uids), "", "押小收道具")
	var before := _count(rs)
	var node := Old._go(t, flow, &"search", GameFlow.Screen.EVENT, Old._curve([1.0]))
	if node != null:
		var guard := 0
		while not T.hand(rs).has("status") and guard < 6:
			guard += 1
			S.settle_one(flow)
		t.eq(String(T.hand(rs)["status"]), T.TIED, "走到了押小必中的点：退还，不多给")
		t.check(before > 0, "手里有东西")
	_end(rs)


static func run_thousand(t: TestCase) -> void:
	t.begin("押道具 · 最低难度每手押两件白的猜大小，%d 局下来总件数不增加" % HANDS)
	var flow := _start()
	var rs := flow.run
	var node := rs.map.get_node(Old._nearest(rs, &"search"))
	var open: Array = []
	for k in 3:
		for side in [T.HIGH, T.LOW]:
			if not T.too_easy(T.quote(rs, node, k, side, 2)):
				open.append([k, side])
	t.check(not open.is_empty(), "有收道具的方向")
	var staked := 0
	var net := 0
	var played := 0
	for s in HANDS:
		var bet: Array = open[s % open.size()]
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var probe := MapNode.new()
		probe.id = node.id
		probe.type = &"search"
		probe.content["searches"] = bet[0]
		var ses := SearchSession.new(probe, rs.node_rules.search, rs.items, rng)
		ses.search_floor = SearchSession.floor_for(probe, rs.node_rules.search, rs.difficulty)
		ses.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
		var got: int = (ses.search()["found"] as Array).size()
		staked += 2
		played += 1
		match T._search_status(got, bet[1], T.line10(rs)):
			T.WON:
				net += 2
			T.LOST:
				net -= 2
	t.check(played == HANDS and net <= 0, "%d 手，押了 %d 件，净 %d 件" % [played, staked, net])
	_end(rs)


static func run_cards(t: TestCase) -> void:
	t.begin("【加注】【大赌局】· 按条件出现，拒绝了还在，选了下一手就生效")
	var flow := _start(500)
	var rs := flow.run
	var lv := LevelModule.of(rs)
	var st := T.state(rs)
	t.check(not lv.eligible(Items.RAISE) and not lv.eligible(Items.HIGH), "开局两张都不出")
	t.eq([T.cap(rs), T.heart_cap(rs)], [24, 2], "开局上限")
	st["done"] = {T.FIGHT: 3}
	t.check(not lv.eligible(Items.RAISE), "三手都是一种玩法：不出")
	st["done"] = {T.FIGHT: 2, T.SEARCH: 1}
	t.check(lv.eligible(Items.RAISE) and not lv.eligible(Items.HIGH), "三手两种玩法：出加注")
	var n: int = lv._choices_for(false)
	var seen := 0
	for i in 40:     # 没选的不会消失，之后照样能抽到
		lv.draws += 1
		var drawn := lv._draw(n, [] as Array[String])
		seen += drawn.count(String(Items.RAISE))
		if drawn.size() != n:
			t.check(false, "一共 %d 张，加注也占一张：%s" % [n, drawn])
	t.check(seen > 0 and seen < 40, "加注在同一池里随机出（40 次出了 %d 次）" % seen)
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 24), "", "先押着一手")
	lv.taken[String(Items.RAISE)] = 1
	t.eq(int(T.hand(rs)["stake"]), 24, "桌上这一手不变")
	Old._fight(rs, 0, 0)
	_settle(flow)
	t.eq([T.cap(rs), T.heart_cap(rs)], [48, 3], "下一手：金币 48、体力 3")
	t.check(not lv.eligible(Items.RAISE) and not lv.eligible(Items.HIGH), "加注只出一次，大赌局还没到")
	var blue := _give(rs, 2, 2)
	t.eq([Items.check(rs, st, [blue[0]]), Items.check(rs, st, blue)], ["", "blue"], "蓝的每手 1 件")
	st["done"] = {T.FIGHT: 5, T.SEARCH: 1}
	t.check(not lv.eligible(Items.HIGH), "少一种玩法：不出大赌局")
	st["done"] = {T.FIGHT: 4, T.SEARCH: 1, T.ROAD: 1}
	t.check(lv.eligible(Items.HIGH), "六手三种玩法：出大赌局")
	lv.taken[String(Items.HIGH)] = 1
	t.eq([T.cap(rs), T.heart_cap(rs)], [80, 4], "大赌局：金币 80、体力 4")
	var purple := _give(rs, 3, 1)
	t.eq(purple.size(), 1, "有一件紫的")
	t.eq([Items.check(rs, st, [blue[0], purple[0]]), Items.check(rs, st, blue + purple)], ["", "blue"], "蓝和紫合计 2 件")
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 1, T.ITEM, purple), "", "押紫的")
	Old._fight(rs, 0, 0)
	_settle(flow)
	var prizes: Array = T.result(rs)["prizes"]
	t.eq([prizes.size(), rs.items.get_def(StringName(prizes[0]["id"])).rarity], [1, 3], "赢一件紫的")
	t.eq(Items.refuse(rs, st, rs.board.get_item(purple[0])), "purple_done", "本趟再不收紫的")
	t.eq(T.kinds(rs), [T.SEARCH, T.FIGHT, T.ROAD] as Array[String], "这张图三种玩法都有")
	t.check(Items.high_ready({T.FIGHT: 6}, [T.FIGHT], true) and not Items.high_ready({T.FIGHT: 6}, [T.FIGHT], false), "图上只有一种玩法就只要这一种；没选加注不出")
	_end(rs)

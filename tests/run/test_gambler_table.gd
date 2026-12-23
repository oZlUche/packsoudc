## ROLE-GAMBLER-01 赌徒的赌桌：线与赔率、判定、兑付，以及从出征到撤离的整趟
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const PREFIX := "role_gambler_01"
const SEEDS := 1000


static func _content() -> TestSupport.Content:
	var c := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "difficulties"])
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(c.enemies)     # 固定种子：后来才进池的敌人先拿掉
	return c


## 正式出征：带一只包、带 [param funds] 金，站在出生点上
static func _start(c: TestSupport.Content, funds: int, p_seed: int = 5, hp: float = 10000.0) -> GameFlow:
	var flow := S.flow(c, PREFIX, hp)
	flow.meta.funds = 500
	flow.meta.chapter_extractions["free_mode"] = 1
	var gambler := flow.character_of(&"gambler")
	var layout := [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}]
	var rs := flow.begin(c.chapter, null, p_seed, [] as Array[int], gambler, layout, null, &"small", 0, -1, funds)
	if rs != null and rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	return flow


## 走到最近的一个 [param type] 点，停在它的第一屏
static func _go(t: TestCase, flow: GameFlow, type: StringName, screen: int, prepare: Callable = Callable()) -> MapNode:
	var id := _nearest(flow.run, type)
	t.check(id >= 0, "图上有 %s 点" % type)
	if id < 0:
		return null
	var node := flow.run.map.get_node(id)
	if prepare.is_valid():
		prepare.call(node)
	t.check(S.walk_to(flow, id, screen), "走到 %s 点" % type)
	return node


static func _nearest(rs: RunState, type: StringName) -> int:
	var best := -1
	var least := 99999
	for id in rs.map.node_ids():
		var node := rs.map.get_node(id)
		if node.type != type or node.is_visited() or (type == &"extract" and PaidExtracts.fee_of(node) > 0):
			continue
		var d := int(MapNavigator.distance_map(rs.map, id).get(rs.travel.current_id, 99999))
		if d < least:
			least = d
			best = id
	return best


static func _curve(chances: Array) -> Callable:
	return func(node: MapNode) -> void: node.content["search_curve"] = chances


## 现场直接结一场（胜负由 [param winner] 定），扣体力走正式那条路
static func _fight(rs: RunState, winner: int, cost: int) -> void:
	var r := BattleResult.new()
	r.winner = winner
	rs.events.battle_finished.emit(rs.current_node(), r, winner == 0)
	if cost > 0:
		rs.vitality.spend(cost, &"battle_lost")


static func run_unlock(t: TestCase) -> void:
	t.begin("赌徒 · 废墟第一次成功撤离后可选，属性照表")
	var c := _content()
	var flow := S.flow(c, PREFIX)
	flow.playtest_all_characters = false
	var ids := func() -> Array: return flow.characters_for(c.chapter).map(func(ch: CharacterDef) -> StringName: return ch.id)
	t.check(&"gambler" not in ids.call(), "没撤离过不可选")
	flow.meta.chapter_extractions["clockwork_hourglass"] = 1
	t.check(&"gambler" not in ids.call(), "别的图撤离不算")
	flow.meta.chapter_extractions["free_mode"] = 1
	t.check(&"gambler" in ids.call(), "废墟撤离一次后可选")
	var g := flow.character_of(&"gambler")
	t.eq([g.vitality_max, g.weight_capacity, g.board_size], [5, 48, Vector2i(8, 6)], "体力、负重、棋盘")
	t.eq([int(g.base_stats["max_hp"]), int(g.base_stats["max_stamina"]), int(g.base_stats["regen_stamina"])], [180, 120, 8], "生命、耐力、回耐")
	S.cleanup(PREFIX)


static func run_quote(t: TestCase) -> void:
	t.begin("猜大小 · 线与赔率只看公开配置")
	t.eq([T.high_from(23), T.low_to(23), T.tie_at(23)], [3, 2, -1], "2.3：大 3 件起、小 2 件止、不会和")
	t.eq([T.high_from(20), T.low_to(20), T.tie_at(20)], [3, 1, 2], "2.0：正好 2 件是和")
	var flow := _start(_content(), 100)
	var rs := flow.run
	var node := rs.map.get_node(_nearest(rs, &"search"))
	t.eq(T.line10(rs), 18, "最低难度：九成机会 2 件，平均 1.8")
	for row in [[0.1, 2], [0.5, 22], [0.9, 198]]:
		node.content["search_curve"] = [row[0]]
		t.eq(int(T.quote(rs, node, 0, T.HIGH, 20)["net"]), row[1], "遇敌 %.1f 时押大 20 金净赚 %d" % row)
	node.content["search_curve"] = [0.0]
	t.eq(T.quote(rs, node, 0, T.HIGH, 20), {"p": 1.0, "q": 0.0, "net": 0}, "必中的点不赚")
	t.eq(float(T.quote(rs, node, 0, T.LOW, 20)["p"]), 0.0, "押小在这里不会中")
	t.check(T.certain(rs, T.HIGH, node) and not T.certain(rs, T.LOW, node), "必中的方向认得出")
	t.eq([T._search_status(1, T.HIGH, 10), T._search_status(2, T.HIGH, 10)], [T.TIED, T.WON], "界线 1.0：1 件是和、2 件是中")
	node.content.erase("search_curve")
	t.check(int(T.quote(rs, node, 2, T.HIGH, 20)["net"]) > int(T.quote(rs, node, 0, T.HIGH, 20)["net"]), "越往后搜越险，赔得越多")
	rs.dispose()
	S.cleanup(PREFIX)


static func run_always_high(t: TestCase) -> void:
	t.begin("猜大小 · 最低难度一直押大，%d 个种子平均净赚不超过总押金的 3%%" % SEEDS)
	var flow := _start(_content(), 100)
	var rs := flow.run
	var node := rs.map.get_node(_nearest(rs, &"search"))
	var staked := 0
	var net := 0
	for s in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var probe := MapNode.new()
		probe.id = node.id
		probe.type = &"search"
		var ses := SearchSession.new(probe, rs.node_rules.search, rs.items, rng)
		ses.search_floor = SearchSession.floor_for(probe, rs.node_rules.search, rs.difficulty)
		ses.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
		while ses.can_search():
			var k := ses.searches_done
			var win := int(T.quote(rs, probe, k, T.HIGH, 20)["net"])
			var got: Array = ses.search()["found"]
			staked += 20
			net += win if got.size() >= T.high_from(T.line10(rs)) else -20
	t.check(float(net) <= 0.03 * float(staked), "押了 %d，净 %d（%.2f%%）" % [staked, net, 100.0 * net / staked])
	rs.dispose()
	S.cleanup(PREFIX)


static func run_trip(t: TestCase) -> void:
	t.begin("赌徒 · 整趟：押大搜中、存退续玩、同点再押、主动撤离弃注")
	var c := _content()
	var flow := _start(c, 60)
	var rs := flow.run
	t.not_null(rs, "正式出征")
	if rs == null:
		return
	t.eq(rs.wallet.balance, 60, "带 60 金")
	t.check(T.due(rs), "开局就要选")
	t.eq(T.cap(rs), 24, "小图最低难度上限 24")
	t.eq(flow.place_bet(T.SEARCH, T.HIGH, 25), "bad_stake", "超上限不收")
	t.eq(flow.place_bet(T.SEARCH, T.HIGH, 0), "bad_stake", "有钱不能空押")
	t.eq(flow.place_bet(T.SEARCH, T.WIN, 5), "bad_side", "方向对不上不收")
	t.eq(flow.place_bet(T.SEARCH, T.HIGH, 20), "", "押大 20")
	t.eq(rs.wallet.balance, 40, "押金先扣下")
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 5), "not_due", "始终只有一手")
	var node := _go(t, flow, &"search", GameFlow.Screen.SEARCH, _curve([0.0, 0.5, 1.0]))
	if node == null:
		return
	node.content["search_curve"] = [0.1, 0.5, 1.0]
	t.check(T.hand(rs).has("status"), "搜完就锁定结果")
	t.eq(rs.wallet.balance, 40, "搜索屏还没看完，不发钱")
	flow.close_search()
	t.eq(String(T.result(rs)["status"]), T.WON, "押大猜中")
	t.check(T.hand(rs).is_empty() and T.due(rs), "结完就能选下一手")
	var after := rs.wallet.balance
	t.eq(after, 60 + int(T.result(rs)["net"]), "本金退回，另加事先报的净赚")
	t.eq(T.searching(rs), node, "还站在能接着搜的点上")
	t.eq(flow.place_bet(T.SEARCH, T.LOW, 10), "", "同一个点再搜之前换押小")
	t.check(flow.save_and_quit(), "存档退出")
	flow = S.flow(c, PREFIX, 10000.0, null, true)
	t.check(flow.continue_run(), "续玩")
	rs = flow.run
	t.eq(rs.wallet.balance, after - 10, "续玩后钱不变，上一手没有再结")
	t.eq(int(T.hand(rs)["stake"]), 10, "桌上那一手还在")
	S.settle(flow)
	if flow.run.is_over():
		return
	if T.hand(rs).is_empty():
		t.eq(flow.place_bet(T.FIGHT, T.WIN, 5), "", "再押一手")
	var left := rs.wallet.balance
	var stake := int(T.hand(rs)["stake"])
	rs.current_node().type = &"extract"
	t.check(flow.extract(), "主动撤离")
	t.eq(String(T.result(rs)["status"]), T.FORFEIT, "没结的一手算输")
	t.eq([rs.wallet.balance, int(T.result(rs)["stake"])], [left, stake], "押金不退")
	t.check(flow.result != null and flow.result.is_extracted(), "正式撤离结算")
	rs.dispose()
	S.cleanup(PREFIX)


static func run_ambush(t: TestCase) -> void:
	t.begin("猜大小 · 搜到敌人空手算 0 件，打完那一场才结")
	var flow := _start(_content(), 60)
	var rs := flow.run
	t.eq(flow.place_bet(T.SEARCH, T.LOW, 10), "", "押小 10")
	var node := _go(t, flow, &"search", GameFlow.Screen.EVENT, func(n: MapNode) -> void: n.content["search_curve"] = [1.0])
	if node == null:
		return
	var guard := 0
	while not T.hand(rs).has("status") and guard < 6:
		guard += 1
		S.settle_one(flow)
	t.eq(int(T.hand(rs).get("count", -1)), 0, "0 件")
	t.eq(String(T.hand(rs).get("status", "")), T.WON, "押小猜中")
	t.eq(rs.wallet.balance, 50, "遭遇还没打，不发钱")
	var before := rs.wallet.balance
	S.settle(flow)
	t.check(T.hand(rs).is_empty(), "打完就结")
	t.check(rs.wallet.balance >= before + 10, "本金退回")
	rs.dispose()
	S.cleanup(PREFIX)


static func run_real_defeat(t: TestCase) -> void:
	t.begin("赌输赢 · 正式打输一场：先扣体力，回放看完才发双倍")
	var flow := _start(_content(), 60, 5, 1.0)
	var rs := flow.run
	t.eq(flow.place_bet(T.FIGHT, T.LOSE, 20), "", "押自己输 20")
	var node := _go(t, flow, &"battle", GameFlow.Screen.PREBATTLE)
	if node == null or flow.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "停在战前屏")
		return
	var hearts := rs.vitality.current
	flow.start_battle()
	t.eq(int(rs.events.last_battle.get("node", -1)), node.id, "真打了一场")
	t.check(rs.vitality.current < hearts, "先扣体力（%d → %d）" % [hearts, rs.vitality.current])
	t.eq(rs.wallet.balance, 40, "回放没看完不发钱")
	S.settle(flow)
	t.eq(String(T.result(rs).get("status", "")), T.WON, "押输猜中")
	t.eq(rs.wallet.balance, 80, "拿回 40，净赚 20")
	rs.dispose()
	S.cleanup(PREFIX)


static func run_fights(t: TestCase) -> void:
	t.begin("赌输赢 · 猜错、和局、免罚、求饶、战败出局")
	var flow := _start(_content(), 100)
	var rs := flow.run
	for row in [
			["押赢打赢", T.WIN, 0, 0, T.WON, 10], ["押赢打输", T.WIN, 1, 1, T.LOST, -10],
			["押输打赢", T.LOSE, 0, 0, T.LOST, -10], ["押输打输", T.LOSE, 1, 1, T.WON, 10],
			["押输打输但没扣体力", T.LOSE, 1, 0, T.TIED, 0], ["押赢打平", T.WIN, -1, 1, T.TIED, 0]]:
		var money := rs.wallet.balance
		t.eq(flow.place_bet(T.FIGHT, row[1], 10), "", "%s：押上" % row[0])
		_fight(rs, row[2], row[3])
		flow.resume()
		S.settle(flow)
		t.eq(String(T.result(rs)["status"]), row[4], "%s：结果" % row[0])
		t.eq(rs.wallet.balance - money, row[5], "%s：钱" % row[0])
	t.eq(flow.place_bet(T.FIGHT, T.LOSE, 10), "", "再押自己输")
	_fight(rs, 1, 0)
	rs.events.pending_ransom = {"node": rs.travel.current_id, "price": 5, "cost": 1}
	t.check(not T.ready(rs), "天平上还没答复，不结")
	rs.events.pending_ransom = {}
	var kept := rs.wallet.balance
	t.eq(String(T.pay(rs)["status"]), T.TIED, "求饶成了没扣体力：退本金")
	t.eq(rs.wallet.balance, kept + 10, "只退本金")
	t.check(T.pay(rs).is_empty(), "同一手不会再结一次")
	t.eq(flow.place_bet(T.FIGHT, T.LOSE, 10), "", "核心战前押自己输")
	kept = rs.wallet.balance
	_fight(rs, 1, 0)
	rs.fail(&"boss_lost")
	t.eq(String(T.result(rs)["status"]), T.FORFEIT, "败北直接结束，不发")
	t.eq(rs.wallet.balance, kept, "一分没多")
	rs.dispose()
	S.cleanup(PREFIX)


static func run_empty(t: TestCase) -> void:
	t.begin("赌徒 · 没钱空押，照走照撤")
	var flow := _start(_content(), 0)
	var rs := flow.run
	t.eq(T.cap(rs), 0, "没有金币")
	t.eq(flow.place_bet(T.FIGHT, T.LOSE, 0), "bad_stake", "还有体力可押，不能空押")
	rs.vitality.current = 1
	t.check(T.due(rs), "照样要选")
	t.eq(flow.place_bet(T.FIGHT, T.LOSE, 1), "bad_stake", "不能赊账")
	t.eq(flow.place_bet(T.FIGHT, T.LOSE, 0), "", "只剩 1 点体力、没有金币：空押")
	rs.vitality.current = 5
	_fight(rs, 1, 1)
	flow.resume()
	S.settle(flow)
	t.eq([String(T.result(rs)["status"]), rs.wallet.balance], [T.WON, 0], "猜中也没有钱")
	t.check(T.due(rs), "接着选")
	var from := rs.travel.current_id
	t.check(flow.step_to(rs.travel.available_moves()[0]) and rs.travel.current_id != from, "没押也走得动")
	S.settle(flow)
	rs.current_node().type = &"extract"
	t.check(flow.extract() and flow.result.is_extracted(), "没押也撤得走")
	rs.dispose()
	S.cleanup(PREFIX)


static func run_others(t: TestCase) -> void:
	t.begin("别的角色没有赌桌")
	var c := _content()
	var flow := S.flow(c, PREFIX)
	var rs := flow.begin(c.chapter, null, 5, [] as Array[int], flow.character_of(&"astrologer"))
	if rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	t.check(not T.due(rs) and T.hand(rs).is_empty() and flow.place_bet(T.FIGHT, T.WIN, 0) == "not_due", "不弹、不收")
	t.check(not rs.map.layout_meta.has(T.KEY), "存档里不留账")
	rs.dispose()
	S.cleanup(PREFIX)

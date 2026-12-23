## GAMBLER-02 赌赶路与押体力：目的地、数步、报价、结算，以及一整趟
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Old := preload("res://tests/run/test_gambler_table.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const Road := preload("res://core/run/roles/gambler_road.gd")
const PREFIX := "gambler_02"
const MAPS := 25
const HANDS := 1000


static func _end(rs: RunState) -> void:
	rs.dispose()
	S.cleanup(PREFIX)
	S.cleanup(Old.PREFIX)


## 照最短的路，从脚下到 [param to] 依次踩哪些点
static func _path(rs: RunState, to: int) -> Array[int]:
	var out: Array[int] = []
	var at := rs.travel.current_id
	while at != to:
		var here := at
		var best := 999
		for id in rs.travel.graph.neighbors(at):
			var e := MapNavigator.edge_for_step(rs.map, at, id)
			if e == null or e.is_portal() or (id != to and Road._blocked(rs.map.get_node(id))):
				continue
			var d: Array = Road.walks(rs, id).get(to, [999])
			if int(d[0]) < best:
				best = int(d[0])
				here = id
		if here == at:
			return []
		at = here
		out.append(at)
	return out


## 只走路，不碰点上的事
static func _quiet(rs: RunState) -> void:
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type != &"core":
			rs.map.get_node(id).state = MapNode.State.VISITED
	if rs.hunters != null:
		for h in rs.hunters.hunters:
			h.alive = false


static func run_targets(t: TestCase) -> void:
	t.begin("赌赶路 · %d 张图的目的地都走得到，步数对得上，不换点" % MAPS)
	var c := Old._content()
	var seen := {}
	for p_seed in range(1, MAPS + 1):
		var flow := Old._start(c, 30, p_seed)
		var rs := flow.run
		var road := T.road(rs)
		if road.is_empty():
			t.check(false, "种子 %d 没有目的地" % p_seed)
			_end(rs)
			continue
		var id := int(road["id"])
		var steps := int(road["steps"])
		seen[steps] = int(seen.get(steps, 0)) + 1
		var extra := 0 if steps <= 3 else (1 if steps <= 5 else 2)
		var kept := road.duplicate()
		rs.travel.clock.spend(1, &"wait")
		var again := T.road(rs)
		var copy: Dictionary = MapGraph.normalize(JSON.parse_string(JSON.stringify(rs.map.layout_meta[T.KEY])))
		var loaded := Road.offer(rs, copy)
		var fresh := Road.offer(rs, {"seq": 0})
		var ok := steps >= 2 and steps <= 6 and int(road["limit"]) == steps + extra and not MapNodeTypes.STRUCTURAL.has(rs.map.get_node(id).type)
		ok = ok and int(again["id"]) == int(kept["id"]) and int(loaded["id"]) == id and int(fresh["id"]) == id and int(loaded["limit"]) == int(kept["limit"])
		_quiet(rs)
		flow.place_bet(T.ROAD, T.GO, 5)
		var path := _path(rs, id)
		ok = ok and path.size() == steps
		for i in path.size():
			ok = ok and T.steps_left(rs) == int(kept["limit"]) - i and rs.travel.step_to(path[i])
		ok = ok and String(T.hand(rs).get("status", "")) == T.WON and int(T.pay(rs)["back"]) == (7 if steps <= 3 else 10)     # 押 5 金：近处净赚 2，远处净赚 5
		ok = ok and int(T.road(rs).get("id", -1)) != id
		t.check(ok, "种子 %d：%s，走 %s" % [p_seed, kept, path])
		_end(rs)
	t.check(seen.keys().any(func(k: int) -> bool: return k <= 3) and seen.keys().any(func(k: int) -> bool: return k >= 4), "近的远的都抽到过：%s" % seen)


static func run_near_half(t: TestCase) -> void:
	t.begin("赌赶路 · 近处净赚一半、向下取整、至少 1 金；中、远处全额")
	for row in [[2, 20, 10], [3, 17, 8], [3, 1, 1], [3, 0, 0], [4, 20, 20], [6, 17, 17]]:
		t.eq(Road.net_for(row[0], row[1]), row[2], "%d 步、净赚 %d" % [row[0], row[1]])


static func run_steps(t: TestCase) -> void:
	t.begin("赌赶路 · 免费的一步也算、等待不算、传送不算到、步数用完判输、路断了退还")
	var c := Old._content()
	var flow := Old._start(c, 100)
	var rs := flow.run
	_quiet(rs)
	var id := int(T.road(rs)["id"])
	var limit := int(T.road(rs)["limit"])
	flow.place_bet(T.ROAD, T.GO, 10)
	rs.travel.wait(2)
	t.eq(T.steps_left(rs), limit, "原地等待不算步")
	rs.travel.free_step_every = 1
	rs.travel.paid_steps = 1
	var home := rs.travel.current_id
	var next: int = rs.travel.available_moves().filter(func(x: int) -> bool: return x != id)[0]
	rs.travel.step_to(next)
	t.eq([rs.travel.last_cost, T.steps_left(rs)], [0, limit - 1], "免费的一步也算")
	rs.travel.apply(MoveIntent.teleport(next, id, 0))
	t.ne(String(T.hand(rs).get("status", "")), T.WON, "传送过去不算走到")
	rs.travel.apply(MoveIntent.teleport(id, home, 0))
	while not T.hand(rs).has("status"):
		var to: int = next if rs.travel.current_id == home else home
		rs.travel.apply(MoveIntent.teleport(rs.travel.current_id, to, 0))
	t.eq([String(T.hand(rs)["status"]), T.steps_left(rs)], [T.LOST, 0], "步数用完没到：输")
	T.pay(rs)
	t.eq(rs.wallet.balance, 90, "押金没了")
	id = int(T.road(rs)["id"])
	flow.place_bet(T.ROAD, T.GO, 10)
	for e in rs.map.edges_of(id).duplicate():
		rs.map.remove_edge(e)
	rs.travel.step_to(rs.travel.available_moves()[0])
	t.eq(String(T.pay(rs)["status"]), T.TIED, "路断了：退还")
	t.eq(rs.wallet.balance, 90, "押金退回")
	flow.place_bet(T.ROAD, T.GO, 10)
	var h := T.hand(rs)
	h["start"] = rs.travel.distance - int(h["limit"])
	T.on_moved(rs, MoveIntent.step(rs.travel.current_id, int(h["target"]), 1), false)
	t.eq(String(h["status"]), T.LOST, "最后一步被赶了回来：没到")
	_end(rs)


static func run_heart_price(t: TestCase) -> void:
	t.begin("押体力 · 报价照设计稿的五行，猜大小另乘赔率且不超过原数")
	for row in [[&"medium", 0, 5, 0, 1, 10], [&"medium", 0, 2, 0, 1, 16], [&"medium", 0, 2, 3, 1, 23], [&"medium", 0, 3, 2, 2, 36],
			[&"large", 12, 3, 2, 2, 160], [&"medium", 0, 2, 9, 1, 23]]:
		t.eq(int(T.heart_offer(row[0], row[1], row[2], 5, row[3], row[4], 10.0)["net"]), row[5], "%s" % [row])
	var flow := Old._start(Old._content(), 100)
	var rs := flow.run
	var node := rs.map.get_node(Old._nearest(rs, &"search"))
	node.content["search_curve"] = [0.1]
	t.eq(int(T.quote(rs, node, 0, T.HIGH, 1, 36.0)["net"]), 4, "九成会中：只给九分之一")
	t.eq(int(T.quote(rs, node, 0, T.LOW, 1, 36.0)["net"]), 36, "一成会中：不超过原数")
	var around := T.dangers(rs)
	for id in rs.map.node_ids():
		if id not in around and id != rs.travel.current_id and int(MapNavigator.distance_map(rs.map, rs.travel.current_id).get(id, 99)) <= 2:
			rs.map.get_node(id).type = &"random"
	t.eq(T.dangers(rs), around, "看不透的点不算危险，报价不泄露")
	_end(rs)


static func run_hearts(t: TestCase) -> void:
	t.begin("押体力 · 上限、猜错才扣、不会押死、猜中只给金币")
	var flow := Old._start(Old._content(), 0)
	var rs := flow.run
	rs.vitality.current = 1
	t.eq([T.heart_cap(rs), flow.place_bet(T.FIGHT, T.WIN, 1, T.HEART)], [0, "bad_stake"], "只剩 1 点不能押")
	rs.vitality.current = 2
	t.eq(T.heart_cap(rs), 1, "剩 2 点最多押 1 点")
	rs.vitality.current = 5
	t.eq([T.heart_cap(rs), flow.place_bet(T.FIGHT, T.WIN, 3, T.HEART)], [2, "bad_stake"], "最多押 2 点")
	var worth := int(T.heart_quote(rs, 2)["net"])
	t.eq(flow.place_bet(T.FIGHT, T.WIN, 2, T.HEART), "", "押 2 点体力")
	t.eq(rs.vitality.current, 5, "押上时不扣")
	rs.vitality.current = 3     # 途中受伤，报价不变
	Old._fight(rs, 0, 0)
	T.pay(rs)
	t.eq([rs.vitality.current, rs.wallet.balance], [3, worth], "猜中：体力不变，拿到事先报的金币")
	flow.place_bet(T.FIGHT, T.WIN, 2, T.HEART)
	Old._fight(rs, 1, 1)
	t.eq(rs.vitality.current, 2, "败仗先扣 1 点")
	T.pay(rs)
	t.eq([rs.vitality.current, int(T.result(rs)["hearts"]), rs.is_over()], [1, 1, false], "再扣押出的，留 1 点，没把人押死")
	T.state(rs)["hand"] = {"id": 99, "game": T.FIGHT, "side": T.WIN, "stake": 2, "kind": T.HEART, "raw": 10.0, "status": T.LOST}
	T.pay(rs)
	t.eq([rs.vitality.current, int(T.result(rs).get("hearts", -1))], [1, 0], "途中已经掉到 1 点：猜错不再失去")
	rs.vitality.current = 4
	var money := rs.wallet.balance
	flow.place_bet(T.FIGHT, T.LOSE, 1, T.HEART)
	Old._fight(rs, 1, 0)
	T.pay(rs)
	t.eq([rs.vitality.current, rs.wallet.balance, String(T.result(rs)["status"])], [4, money, T.TIED], "押输但败仗没扣体力：不赚不赔")
	flow.resume()
	S.settle(flow)
	flow.place_bet(T.FIGHT, T.WIN, 2, T.HEART)
	rs.current_node().type = &"extract"
	t.check(flow.extract() and flow.result.is_extracted(), "撤得走")
	t.eq([String(T.result(rs)["status"]), rs.vitality.current], [T.FORFEIT, 2], "没结就撤离：扣押出的体力")
	_end(rs)


static func run_always_high(t: TestCase) -> void:
	t.begin("押体力 · 最低难度一直押 1 点体力猜大，%d 手平均净赚不到 2 金" % HANDS)
	var flow := Old._start(Old._content(), 100)
	var rs := flow.run
	var node := rs.map.get_node(Old._nearest(rs, &"search"))
	for hp in [5, 2]:
		rs.vitality.current = hp
		var danger := 0 if hp == 5 else 3
		var raw := float(T.heart_offer(rs.scale_id(), 0, hp, 5, danger, 1, 10.0)["raw"])
		var won := 0
		var lost := 0
		for s in HANDS:
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			var probe := MapNode.new()
			probe.id = node.id
			probe.type = &"search"
			var ses := SearchSession.new(probe, rs.node_rules.search, rs.items, rng)
			ses.search_floor = SearchSession.floor_for(probe, rs.node_rules.search, rs.difficulty)
			ses.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
			var net := int(T.quote(rs, probe, 0, T.HIGH, 1, raw)["net"])
			if (ses.search()["found"] as Array).size() >= T.high_from(T.line10(rs)):
				won += net
			else:
				lost += 1
		t.check(float(won) / HANDS < 2.0, "%d 点体力、附近 %d 处危险：平均赚 %.2f 金，输 %d 点体力" % [hp, danger, float(won) / HANDS, lost])
		print("押体力猜大 hp=%d 危险=%d 平均净赚 %.2f 金 输体力 %d/%d" % [hp, danger, float(won) / HANDS, lost, HANDS])
	_end(rs)


static func run_trip(t: TestCase) -> void:
	t.begin("赌赶路 · 正式出征，押体力赶路，途中存退续玩，走到就结")
	var c := Old._content()
	var flow := Old._start(c, 0, 3)
	var rs := flow.run
	var road := T.road(rs).duplicate()
	var worth := T.road_net(rs, int(T.heart_quote(rs, 1)["net"]))
	t.eq(flow.place_bet(T.ROAD, T.GO, 1, T.HEART), "", "押 1 点体力赶路")
	var path := _path(rs, int(road["id"]))
	t.check(flow.step_to(path[0]), "走第一步")
	S.settle(flow)
	if flow.run.is_over():
		t.check(false, "第一步就结束了")
		return
	var left := T.steps_left(rs)
	t.check(flow.save_and_quit(), "存档退出")
	flow = S.flow(c, Old.PREFIX, 10000.0, null, true)
	t.check(flow.continue_run(), "续玩")
	rs = flow.run
	t.eq([T.steps_left(rs), int(T.hand(rs)["target"])], [left, int(road["id"])], "剩几步、去哪都没变")
	for i in range(1, path.size()):
		flow.step_to(path[i])
		if i < path.size() - 1:
			S.settle(flow)
	S.settle(flow)
	t.eq([String(T.result(rs)["game"]), String(T.result(rs)["status"]), int(T.result(rs)["back"])], [T.ROAD, T.WON, worth], "赶到就结，赢事先报的金币")
	t.check(T.due(rs) and int(T.road(rs).get("id", -1)) != int(road["id"]), "下一手换了目的地")
	_end(rs)

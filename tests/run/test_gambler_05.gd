## GAMBLER-05 赌徒的六张普通牌：每张从一张走到上限；底牌说不会开的一次都不开、赔率跟着改、没有稳赚；和局不算输赢；没选时一样都不变
extends RefCounted

const Amps := preload("res://tests/run/amp_support.gd")
const S := preload("res://tests/run/flow_support.gd")
const Old := preload("res://tests/run/test_gambler_table.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const C := preload("res://core/run/roles/gambler_cards.gd")
const M := preload("res://core/run/roles/gambler_more.gd")
const SEEDS := 2000


static func _start(funds: int = 400) -> GameFlow:
	return Old._start(Old._content(), funds)


static func _end(rs: RunState) -> void:
	rs.dispose()
	S.cleanup(Old.PREFIX)


static func _take(rs: RunState, key: String, n: int = 1) -> void:
	LevelModule.of(rs).taken[String(C.card_id(key))] = n


## 押一手赌输赢并结掉：[param end] = won / lost / tied
static func _hand(t: TestCase, flow: GameFlow, end: String, stake: int = 8) -> Dictionary:
	var rs := flow.run
	t.eq(flow.place_bet(T.FIGHT, T.WIN, stake), "", "押上")
	Old._fight(rs, {T.WON: 0, T.LOST: 1, T.TIED: -1}[end], 0)
	return T.pay(rs)


static func _weapon(rs: RunState) -> ItemInstance:
	for id in rs.items.all_ids():
		var def := rs.items.get_def(id)
		if def.has_tag(&"weapon") and def.cell_count() <= 2 and def.growth == null:
			var it := ItemInstance.create(def)
			if rs.board.try_add(it):
				return it
	return null


static func _armor(rs: RunState) -> int:
	@warning_ignore("integer_division")
	return rs.compile_player(true).baseline.ensure(BattleStats.MAX_ARMOR).base / StatMath.ONE


static func run_cards(t: TestCase) -> void:
	t.begin("六张牌 · 谁都能选，上限照表，奉神时照样管用")
	var flow := _start()
	var rs := flow.run
	var lv := LevelModule.of(rs)
	for row in [[M.LUCKY, 3], [M.OWED, 3], [M.CHANGE, 3], [M.QUIT, 3], [M.LINING, 2], [M.EYE, 1]]:
		var id := C.card_id(row[0])
		t.check(lv.eligible(id) and not lv.rules().is_qual(id), "%s 能出，是普通牌" % id)
		_take(rs, row[0], int(row[1]) - 1)
		t.check(lv.eligible(id), "%s 还差一张" % id)
		_take(rs, row[0], row[1])
		t.check(not lv.eligible(id), "%s 到 %d 张就不再出" % row)
	_end(rs)


static func run_next_fight(t: TestCase) -> void:
	t.begin("手气正好、记着这笔 · 只看最后一手，只管下一场，和局、小注不算")
	var flow := _start()
	var rs := flow.run
	var knife := _weapon(rs)
	var bare := _armor(rs)
	_hand(t, flow, T.WON)
	t.check(not LevelModule.of(rs).god_state.has(M.LAST), "没有牌：什么都不记")
	for n in [1, 2, 3]:
		_take(rs, M.LUCKY, n)
		_take(rs, M.OWED, n)
		_hand(t, flow, T.LOST)
		t.eq([_armor(rs) - bare, Amps.by_item(rs.compile_player(true), M.LUCKY)], [24 * n, {}], "%d 张，输了：护甲" % n)
		_hand(t, flow, T.WON)
		t.eq([_armor(rs) - bare, Amps.by_item(rs.compile_player(true), M.LUCKY)], [0, {knife.uid: 8 * n}], "%d 张，又赢一手：只剩伤害" % n)
	_hand(t, flow, T.TIED)
	t.eq(M.lucky_pct(rs), 24, "和局：不改")
	_hand(t, flow, T.LOST, 5)
	t.eq([M.lucky_pct(rs), M.owed_armor(rs)], [24, 0], "小注输了：不改")
	t.eq(M.notes(rs).size(), 1, "增益栏一格")
	var kept := M.kept(LevelModule.of(rs).god_state)
	t.eq(kept, {M.LAST: T.WON}, "改信留得住")
	M.on_fight(rs)
	t.eq([M.lucky_pct(rs), M.owed_armor(rs), M.notes(rs).size()], [0, 0, 0], "打过一场就用掉")
	_end(rs)


## 正式打一场：开战时带着，打完就没了
static func run_real_fight(t: TestCase) -> void:
	t.begin("记着这笔 · 正式的一场里真的多了护甲，打完用掉")
	var flow := _start()
	var rs := flow.run
	_take(rs, M.OWED, 3)
	_hand(t, flow, T.LOST)
	flow.place_bet(T.FIGHT, T.WIN, 8)
	var want := _armor(rs)
	Old._go(t, flow, &"battle", GameFlow.Screen.PREBATTLE)
	if flow.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "停在战前屏")
		return
	t.eq(M.owed_armor(rs), 72, "走到之前还在")
	flow.start_battle()
	var me: CombatantSpec = rs.events.last_battle.get("player", null)
	if me != null:
		@warning_ignore("integer_division")
		t.eq(me.baseline.ensure(BattleStats.MAX_ARMOR).base / StatMath.ONE, want, "这一场带着")
	t.eq(M.owed_armor(rs), 0, "开打就用掉")
	_end(rs)


## 赌桌上一共给了多少基础经验
static func _bet_xp(lv: LevelModule) -> int:
	var sum := 0.0
	for row: Dictionary in lv.history:
		sum += float(row["gained"]) if String(row["source"]) == "bet" else 0.0
	return roundi(sum / lv.mult())


static func run_quit(t: TestCase) -> void:
	t.begin("见好就收 · 拿到以后的头三次赌赢，每张 5 点")
	for n in [1, 2, 3]:
		var flow := _start()
		var rs := flow.run
		var lv := LevelModule.of(rs)
		_hand(t, flow, T.WON)
		_take(rs, M.QUIT, n)
		_hand(t, flow, T.LOST)
		_hand(t, flow, T.TIED)
		_hand(t, flow, T.WON, 5)
		t.eq(_bet_xp(lv), 0, "输、和、小注都没有")
		for i in 5:
			_hand(t, flow, T.WON)
		t.eq(_bet_xp(lv), 15 * n, "%d 张：一共 %d 点" % [n, 15 * n])
		t.check(not RoleRun.of(rs).card_useful(rs, C.card_id(M.QUIT)), "三次用完，这张不再出")
		_end(rs)


static func run_chest(t: TestCase) -> void:
	t.begin("口袋里的零钱 · 开一个箱子给一次，夹层和重开不再给")
	for n in [0, 1, 2, 3]:
		var flow := _start(100)
		var rs := flow.run
		_take(rs, M.CHANGE, n)
		var ids := rs.map.node_ids().filter(func(id: int) -> bool: return rs.map.get_node(id).type == &"search")
		for i in 2:
			var node := rs.map.get_node(ids[i])
			for again in 2:
				rs.events._chest_session(node, rs.events._chest_search_rules(1, false), rs.events._rng_for(node, "x"), 0, 0, [] as Array[StringName])
				rs.events.current_search = null
		t.eq([rs.wallet.balance - 100, M.chest_coins(rs)], [12 * n, 12 * n], "%d 张、两个箱子" % n)
		var plain := SearchSession.new(rs.map.get_node(ids[2]), rs.node_rules.search, rs.items, RandomNumberGenerator.new())
		M.on_chest(rs, plain)
		t.eq(rs.wallet.balance - 100, 12 * n, "普通搜索没有")
		_end(rs)


static func run_lining(t: TestCase) -> void:
	t.begin("翻口袋 · 押之前不到 60 金，输了退一半，两张退七成五，向下取整")
	for row in [[0, 59, 24, 0], [1, 59, 24, 12], [2, 59, 24, 18], [2, 60, 24, 0], [1, 10, 1, 0], [1, 10, 5, 2]]:
		var flow := _start(int(row[1]))
		var rs := flow.run
		_take(rs, M.LINING, row[0])
		var back := M.refund_of(rs, row[2])
		var r := _hand(t, flow, T.LOST, row[2])
		t.eq([rs.wallet.balance, int(r.get("refund", 0)), back], [int(row[1]) - int(row[2]) + int(row[3]), row[3], row[3]], "%d 张、%d 金押 %d" % [row[0], row[1], row[2]])
		t.eq(GamblerPanel.result_line(rs).contains("退回 %d 金" % int(row[3])), int(row[3]) > 0, "结果里写退了多少：%s" % GamblerPanel.result_line(rs))
		_end(rs)


static func run_lining_edges(t: TestCase) -> void:
	t.begin("翻口袋 · 赢了照常，离开时没结的一手不退")
	var flow := _start(29)
	var rs := flow.run
	_take(rs, M.LINING, 2)
	var r := _hand(t, flow, T.WON, 20)
	t.check(not r.has("refund") and rs.wallet.balance == 49, "赢了照常")
	rs.wallet.balance = 20
	flow.place_bet(T.FIGHT, T.WIN, 20)
	T.close(rs, true)
	t.eq(rs.wallet.balance, 0, "离开时没结的一手不退")
	_end(rs)


## 说的那张从来不开；剩下两张各一半
static func run_deal(t: TestCase) -> void:
	t.begin("看牌的眼睛 · %d 次里，说不会开的一次都不开" % SEEDS)
	var lied := 0
	var said := {-1: 0, 0: 0, 1: 0}
	var upper := 0
	for i in SEEDS:
		var e := M.deal(hash([i, "x"]))
		lied += 1 if int(e["out"]) == int(e["card"]) else 0
		said[int(e["out"])] += 1
		upper += 1 if int(e["card"]) == M.DECK.filter(func(c: int) -> bool: return c != int(e["out"]))[1] else 0
	t.eq(lied, 0, "一次都没有")
	t.check(said.values().all(func(n: int) -> bool: return absi(n - 667) < 90), "三张说到的次数差不多：%s" % said)
	t.check(absi(upper - 1000) < 100, "剩下两张各一半：%d" % upper)


## 正式的规则里搜 [constant SEEDS] 次：件数永远不是「搜到的 + 不会开的那张」
static func run_truth(t: TestCase) -> void:
	t.begin("看牌的眼睛 · 真的搜 %d 次，件数对得上底牌，按报的赔率押不亏不赚" % SEEDS)
	var flow := _start()
	var rs := flow.run
	_take(rs, M.EYE)
	var spot := rs.map.get_node(Old._nearest(rs, &"search"))
	var bad := 0
	var hits := {}
	for i in SEEDS:
		var e := M.deal(hash([i, "truth"]))
		T.state(rs)["hand"] = {"game": T.SEARCH, "side": T.HIGH, "stake": 20, "id": i, "eye": e}
		var probe := MapNode.new()
		probe.id = spot.id
		probe.type = &"search"
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var ses := SearchSession.new(probe, rs.node_rules.search, rs.items, rng)
		ses.search_floor = SearchSession.floor_for(probe, rs.node_rules.search, rs.difficulty)
		ses.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
		var got := ses.search()
		T.on_search(rs, ses, got["found"], got["encounter"])
		var h := T.hand(rs)
		var raw: int = (got["found"] as Array).size()
		if int(h["count"]) == raw + int(e["out"]) or int(h["count"]) != maxi(0, raw + int(e["card"])):
			bad += 1 if raw > 0 else 0
		var q := T.quote(rs, probe, 0, T.HIGH, 20)
		var row: Array = hits.get_or_add(int(e["out"]), [0, 0, float(q["p"])])
		row[0] += 1
		row[1] += 1 if String(h["status"]) == T.WON else 0
	t.eq(bad, 0, "没有一次对不上")
	for out: int in hits:
		var row: Array = hits[out]
		t.check(absf(float(row[1]) / row[0] - float(row[2])) < 0.06, "不会开「%s」：猜中 %.2f，报的 %.2f" % [M.card_name(out), float(row[1]) / row[0], row[2]])
	T.state(rs)["hand"] = {}
	_end(rs)


static func run_eye_flow(t: TestCase) -> void:
	t.begin("看牌的眼睛 · 每张图一次，读档不变，押道具也照新赔率")
	var c := Old._content()
	var flow := Old._start(c, 200)
	var rs := flow.run
	var node := rs.map.get_node(Old._nearest(rs, &"search"))
	var plain := T.quote(rs, node, 0, T.HIGH, 20)
	t.eq(M.eye(rs), {}, "没有牌：没有底牌")
	_take(rs, M.EYE)
	var e := M.eye(rs)
	t.eq(M.eye(rs), e, "再问一次还是那张")
	flow.place_bet(T.FIGHT, T.WIN, 8)
	t.check(not T.hand(rs).has("eye") and not T.state(rs).has(M.EYE_USED), "别的赌局不用掉")
	Old._fight(rs, 0, 0)
	T.pay(rs)
	var q := T.quote(rs, node, 0, T.HIGH, 20)
	t.eq(is_equal_approx(float(q["p"]), float(plain["p"])), int(e["out"]) == -1, "赔率按剩下两张算（不会开 %d）：%s → %s" % [e["out"], plain, q])
	t.eq(T.takes_items(rs, T.SEARCH, T.HIGH), T.quotes(rs, T.HIGH, 1).all(func(r: Dictionary) -> bool: return not T.too_easy(r)), "收不收道具照新赔率")
	t.eq(flow.place_bet(T.SEARCH, T.HIGH, 20), "", "押大")
	t.eq(T.hand(rs)["eye"], e, "锁进这一手")
	t.check(flow.save_and_quit(), "存档退出")
	flow = S.flow(c, Old.PREFIX, 10000.0, null, true)
	t.check(flow.continue_run(), "续玩")
	rs = flow.run
	t.eq([M.eye(rs).get("out"), int(M.opened(T.hand(rs)))], [e["out"], int(e["card"])], "读档后还是那张")
	Old._go(t, flow, &"search", GameFlow.Screen.SEARCH, Old._curve([0.0, 0.5, 1.0]))
	flow.close_search()
	t.eq(int(T.result(rs)["count"]), 2 + int(e["card"]), "搜到 2 件，按底牌算")
	t.eq(M.eye(rs), {}, "这张图用过了")
	_end(rs)


## 赌局期望逐项：每注 20 金，猜大小按正式难度的搜索点；净赚的期望 ÷ 押金
static func run_table(t: TestCase) -> void:
	t.begin("赌局期望 · 猜大小逐项算，有没有底牌都没有稳赚，有底牌时不多赚")
	var flow := _start()
	var rs := flow.run
	var node := rs.map.get_node(Old._nearest(rs, &"search"))
	_take(rs, M.EYE)
	for k in 3:
		for out in [99, -1, 0, 1]:
			for side: String in [T.HIGH, T.LOW]:
				T.state(rs)["hand"] = {"game": T.SEARCH, "stake": 20, "eye": {} if out == 99 else {"out": out, "card": 0}}
				var q := T.quote(rs, node, k, side, 20)
				var p := float(q["p"])
				var lose := float(q["q"])
				var ev := (p * int(q["net"]) - lose * 20.0) / 20.0
				t.check(lose > 0.0 and (out == 99 or ev <= 0.0001), "第 %d 次搜、不会开 %s、押%s：猜中 %.3f，净赚 %d，期望 %+.1f%%" % [k + 1, "无底牌" if out == 99 else str(out), side, p, q["net"], ev * 100.0])
	T.state(rs)["hand"] = {}
	_end(rs)

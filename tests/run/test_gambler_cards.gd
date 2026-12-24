## GAMBLER-04 八张无信者牌、三种手法：哪些手算数、补认只一次、改信暂停、反押锁死、最小注的收益
extends RefCounted

const Amps := preload("res://tests/run/amp_support.gd")
const S := preload("res://tests/run/flow_support.gd")
const Old := preload("res://tests/run/test_gambler_table.gd")
const Way := preload("res://tests/run/test_gambler_road.gd")
const Fury := preload("res://tests/run/test_brutus_fury.gd")
const Strike := preload("res://tests/run/test_strike_69.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const C := preload("res://core/run/roles/gambler_cards.gd")
const HANDS := 1000


static func _start(funds: int = 400) -> GameFlow:
	return Old._start(Old._content(), funds)


static func _end(rs: RunState) -> void:
	rs.dispose()
	S.cleanup(Old.PREFIX)


static func _take(rs: RunState, key: String) -> void:
	var lv := LevelModule.of(rs)
	lv.taken[String(C.card_id(key))] = 1
	lv._apply_now(C.card_id(key))


## 押一手赌输赢，按 [param won] 结掉；[param cost] = 打输扣几点体力
static func _hand(flow: GameFlow, side: String, won: bool, stake: int = 8, kind: String = T.COIN) -> Dictionary:
	var rs := flow.run
	rs.vitality.current = 5
	var why := flow.place_bet(T.FIGHT, side, stake, kind)
	if why != "":
		return {"why": why}
	var fight_won := won == (side == T.WIN)
	Old._fight(rs, 0 if fight_won else 1, 0 if fight_won else 1)
	return T.pay(rs)


static func _book(rs: RunState) -> Array:
	var b := C.book(T.state(rs))
	return [int(b["streak"]), int(b["won"]), int(b["lost"])]


static func run_counts(t: TestCase) -> void:
	t.begin("算不算数 · 最低押注、平局、退注、违约、小注")
	var flow := _start()
	var rs := flow.run
	t.eq(C.least_coin(rs), 8, "小图最低难度：上限 24，至少押 8 金")
	t.eq([ceili(C.map_cap(rs, 30) / 3.0), C.enough(rs, T.COIN, 7), C.enough(rs, T.COIN, 8)], [8, false, true], "7 金不够，8 金够")
	t.eq([C.enough(rs, T.HEART, 1), C.enough(rs, T.ITEM, 1, [[1, 0]]), C.enough(rs, T.ITEM, 2, [[1, 0], [2, 0]]), C.enough(rs, T.ITEM, 1, [[1, 1]])], [true, false, true, true], "体力 1 点、白的 2 件、绿的 1 件")
	_hand(flow, T.WIN, true)
	_hand(flow, T.WIN, true)
	t.eq(_book(rs), [2, 2, 0], "赢两手")
	_hand(flow, T.WIN, true, 5)
	t.eq(_book(rs), [2, 2, 0], "小注赢了不加")
	flow.place_bet(T.FIGHT, T.WIN, 8)
	Old._fight(rs, -1, 0)
	t.eq([String(T.pay(rs)["status"]), _book(rs)], [T.TIED, [2, 2, 0]], "平局：什么都不变")
	flow.place_bet(T.FIGHT, T.LOSE, 8)
	Old._fight(rs, 1, 0)
	t.eq([String(T.pay(rs)["status"]), _book(rs)], [T.TIED, [2, 2, 0]], "打输了没失去体力：退注，不算")
	_hand(flow, T.LOSE, true)
	t.eq(_book(rs), [3, 3, 0], "押输、真的失去体力还活着：算赢")
	_hand(flow, T.WIN, false, 5)
	t.eq(_book(rs), [0, 3, 0], "小注输了：连胜清零，不加输的手数")
	_hand(flow, T.LOSE, false)
	t.eq(_book(rs), [0, 3, 1], "押输却打赢：算输")
	_hand(flow, T.WIN, true)
	flow.place_bet(T.FIGHT, T.WIN, 8)
	T.close(rs, true)
	t.eq(_book(rs), [0, 4, 1], "离开时没分出来：连胜断，不加输的手数")
	_end(rs)


static func run_passives(t: TestCase) -> void:
	t.begin("五张被动 · 选下时补认已有的胜负，只认一次")
	for row in [[[true, true, false], 0, 6, 10], [[false, true, true], 8, 6, 10],
			[[true, true, true, true, true, true, true, true, true, true, true, true], 48, 0, 48]]:
		var flow := _start()
		var rs := flow.run
		var lv := LevelModule.of(rs)
		for won: bool in row[0]:
			_hand(flow, T.WIN, won)
		var armor := _armor(rs)
		var xp := lv.xp
		_take(rs, C.STREAK)
		_take(rs, C.GRIT)
		t.eq([C.streak_pct(rs), C.grit_armor(rs)], [row[1], row[2]], "%s：伤害、护甲" % [row[0]])
		t.eq(_armor(rs) - armor, int(row[2]) * StatMath.ONE, "编译进开战护甲")
		var text := lv.card_text(C.card_id(C.LEARN))
		_take(rs, C.LEARN)
		t.eq(lv.xp - xp, row[3] * lv.mult(), "补发经验")
		t.check(text.contains("得 %d 点经验" % roundi(row[3] * lv.mult())), "牌面先写补发多少：%s" % text)
		if (row[0] as Array).size() == 12:
			for i in 6:
				_hand(flow, T.WIN, false)
			t.eq([C.streak_pct(rs), C.grit_armor(rs), lv.xp - xp], [0, 30, 60.0 * lv.mult()], "再输 6 手：护甲封顶 30，经验一共 60")
			t.check(C.notes(rs).size() == 1, "增益栏只剩百折不挠")
		_end(rs)


static func _armor(rs: RunState) -> int:
	return rs.compile_player(true).baseline.ensure(BattleStats.MAX_ARMOR).base


static func run_damage(t: TestCase) -> void:
	t.begin("常胜之势 · 只加武器的直接伤害")
	var spec := Fury._make_spec(1000)
	spec.amps = [DamageAmp.for_items(C.STREAK, {101: 12})]
	var me := Fury._make_actor(spec, 0, 0)
	var foe := Fury._make_actor(Fury._make_spec(1000), 0, 1)
	var ctx := Strike._ctx(me, foe)
	for row in [[101, DamagePacket.Route.ATTACK, 112], [202, DamagePacket.Route.ATTACK, 100], [101, DamagePacket.Route.DOT, 100], [101, DamagePacket.Route.EFFECT, 100], [101, DamagePacket.Route.REACTION, 100]]:
		t.eq(DamageResolver.deal(ctx, foe, 100 * StatMath.ONE, DamageTypes.PHYSICAL, 0, row[0], row[1], &"x"), row[2] * StatMath.ONE, "%s" % [row])
	var flow := _start()
	var rs := flow.run
	var knife: ItemInstance = null
	for id in rs.items.all_ids():
		var def := rs.items.get_def(id)
		if def.has_tag(&"weapon") and def.cell_count() <= 2 and def.growth == null:
			knife = ItemInstance.create(def)
			if rs.board.try_add(knife):
				break
	for i in 3:
		_hand(flow, T.WIN, true)
	t.check(Amps.by_item(rs.compile_player(true), C.STREAK).is_empty(), "没有牌：不加")
	_take(rs, C.STREAK)
	t.eq(Amps.by_item(rs.compile_player(true), C.STREAK), {knife.uid: 12}, "连胜 3 手：武器 +12%")
	_end(rs)


static func run_alternate(t: TestCase) -> void:
	t.begin("交替下注 · 选下之后新开的两手、玩法不同、后一手猜中，每图三次")
	var flow := _start()
	var rs := flow.run
	_road(flow, true)
	_take(rs, C.ALTERNATE)
	var bonus := func(r: Dictionary) -> int: return int(r.get("bonus", 0))
	t.eq(bonus.call(_hand(flow, T.WIN, true)), 0, "前一手是选牌之前押的：不给")
	var before := rs.wallet.balance
	var row := _road(flow, true)
	t.eq(bonus.call(row), 1, "换了玩法、猜中：上限 24 的 5%% = 1 金")
	t.eq(rs.wallet.balance - before, int(row["back"]) + 1 - int(row["stake"]), "到账")
	t.eq(bonus.call(_road(flow, true)), 0, "同一种玩法：不给")
	t.eq(bonus.call(_hand(flow, T.WIN, false)), 0, "后一手猜错：不给")
	t.eq(bonus.call(_road(flow, true)), 1, "前一手输了也接得上")
	t.eq(bonus.call(_hand(flow, T.WIN, true, 5)), 0, "小注：不给")
	t.eq(bonus.call(_road(flow, true)), 0, "小注把前后断开")
	t.eq(bonus.call(_hand(flow, T.WIN, true)), 1, "第三次")
	t.eq(bonus.call(_road(flow, true)), 0, "满三次不再给")
	_end(rs)


## 押一手赶路，直接到了 / 步数用完
static func _road(flow: GameFlow, won: bool, stake: int = 8) -> Dictionary:
	var rs := flow.run
	T.state(rs)["road_used"] = []
	var why := flow.place_bet(T.ROAD, T.GO, stake)
	if why != "":
		return {"why": why}
	var h := T.hand(rs)
	if won:
		T.on_moved(rs, MoveIntent.step(rs.travel.current_id, int(h["target"]), 1), true)
	else:
		h["status"] = T.LOST
	return T.pay(rs)


static func run_boost(t: TestCase) -> void:
	t.begin("小搏大 · 只乘净赚的金币，反押合在一起乘，最后取整一次")
	t.eq([C._net(100, true, false), C._net(100, false, true), C._net(100, true, true)], [125, 50, 62], "押 100：125、50、62")
	t.eq([C._net(36, true, false), C._net(36, true, true), C._net(1, false, true)], [45, 22, 0], "体力报价 36：45、22；1 金反押不够")
	var flow := _start()
	var rs := flow.run
	flow.place_bet(T.FIGHT, T.WIN, 20)
	_take(rs, C.BOOST)
	Old._fight(rs, 0, 0)
	t.eq(int(T.pay(rs)["back"]), 40, "桌上这一手不变")
	t.eq(int(_hand(flow, T.WIN, true, 20)["back"]), 45, "下一手 20 → 净赚 25")
	t.eq(int(_hand(flow, T.WIN, false, 20)["back"]), 0, "输了照输")
	_end(rs)


## 赌局给的经验一共多少
static func _bet_xp(lv: LevelModule) -> float:
	return lv.history.filter(func(r: Dictionary) -> bool: return r["source"] == "bet").reduce(func(a: float, r: Dictionary) -> float: return a + float(r["gained"]), 0.0)


static func run_faith(t: TestCase) -> void:
	t.begin("改信 · 牌暂停、不计数，改回来原样恢复、不重复发")
	var flow := _start()
	var rs := flow.run
	var lv := LevelModule.of(rs)
	for i in 3:
		_hand(flow, T.WIN, true)
	for key in [C.STREAK, C.LEARN, C.BOOST, C.FLIP]:
		_take(rs, key)
	var god := &"brute"
	flow.place_bet(T.FIGHT, T.WIN, 8)
	t.eq(rs.select_faith(god), "", "改信")
	t.check(not C.has(rs, C.STREAK) and Amps.by_item(rs.compile_player(true), C.STREAK).is_empty() and C.notes(rs).is_empty(), "常胜之势停了")
	t.check(not C.can_use(rs, C.FLIP), "手法停了")
	rs.select_faith(&"")
	var xp := _bet_xp(lv)
	Old._fight(rs, 0, 0)
	T.pay(rs)
	t.eq([_book(rs), _bet_xp(lv)], [[3, 3, 0], xp], "中途改过信的一手不算，也不发经验")
	rs.select_faith(god)
	_hand(flow, T.WIN, true)
	_hand(flow, T.WIN, false)
	t.eq([_book(rs), _bet_xp(lv)], [[3, 3, 0], xp], "奉神时押的不算，输了也不断连胜")
	t.check(not lv.eligible(C.card_id(C.SWAP)), "奉神时八张都抽不到")
	rs.select_faith(&"")
	t.eq([C.streak_pct(rs), _bet_xp(lv)], [12, xp], "改回来：层数还在，经验不重发")
	_hand(flow, T.WIN, true)
	t.eq([_book(rs)[0], _bet_xp(lv) - xp], [4, 4.0 * lv.mult()], "接着算")
	_end(rs)


static func run_swap(t: TestCase) -> void:
	t.begin("偷换底牌 · 件数改一件，只改赌局")
	var flow := _start()
	var rs := flow.run
	flow.place_bet(T.SEARCH, T.HIGH, 8)
	_take(rs, C.SWAP)
	_found(rs, 1)
	t.check(not C.can_swap(rs), "选牌之前押的：不能用")
	T.pay(rs)
	flow.place_bet(T.SEARCH, T.HIGH, 8)
	t.check(not C.can_swap(rs), "还没揭晓：不能用")
	_found(rs, 0)
	t.eq([C.swap_preview(rs, 1)["status"], C.swap_preview(rs, -1)], [T.LOST, {}], "0 件：多算一件还是错，不能再少")
	T.pay(rs)
	flow.place_bet(T.SEARCH, T.HIGH, 8)
	_found(rs, 1)
	t.eq([String(T.hand(rs)["status"]), String(C.swap_preview(rs, 1)["status"])], [T.LOST, T.WON], "1 件是错，算 2 件就中")
	t.eq(flow.use_trick(C.swap.bind(rs, 1)), "", "换")
	t.eq(flow.use_trick(C.swap.bind(rs, 1)), "stale", "每手一次")
	var row := T.pay(rs)
	t.eq([String(row["status"]), int(row["back"])], [T.WON, 8 + int(row["net"])], "按猜中发奖")
	flow.place_bet(T.SEARCH, T.LOW, 8)
	t.check(int(T.quote(rs, rs.current_node(), 0, T.LOW, 8)["net"]) > 70, "押小是冷门")
	_found(rs, 2)
	t.eq([C.swap_preview(rs, -1)["status"], C.swap_preview(rs, -1)["net"]], [T.WON, 4], "换出来的猜中最多赚押金的一半")
	T.pay(rs)
	flow.place_bet(T.SEARCH, T.LOW, 8)
	_found(rs, 1)
	t.check(int(C.swap_preview(rs, -1)["net"]) > 70, "本来就猜中的，净赚不变")
	T.pay(rs)
	_end(rs)


## 搜一次，搜到 [param n] 件
static func _found(rs: RunState, n: int) -> void:
	var probe := MapNode.new()
	probe.id = rs.travel.current_id
	probe.type = &"search"
	var ses := SearchSession.new(probe, rs.node_rules.search, rs.items, RandomNumberGenerator.new())
	ses.searches_done = 1
	var found: Array[StringName] = []
	for i in n:
		found.append(&"x")
	T.on_search(rs, ses, found, {} if n > 0 else {"enemy": "x"})


static func run_step(t: TestCase) -> void:
	t.begin("袖里藏步 · 步数用完、目的地就在隔壁才能多走一步")
	for how in ["use", "skip", "none", "walk", "load"]:
		var flow := _start()
		var rs := flow.run
		Way._quiet(rs)
		if how != "none":
			_take(rs, C.STEP)
		flow.place_bet(T.ROAD, T.GO, 8)
		var h := T.hand(rs)
		var path := Way._path(rs, int(h["target"]))
		h["limit"] = path.size() - 1
		var balance := rs.wallet.balance
		for i in path.size() - 1:
			t.check(not C.can_step(rs), "还没到最后一步")
			rs.travel.step_to(path[i])
		if how == "none":
			t.eq(String(h["status"]), T.LOST, "没有牌：输")
			_end(rs)
			continue
		t.check(C.can_step(rs) and not T.ready(rs) and not h.has("status"), "差一步：等玩家决定")
		if how == "load":
			t.check(flow.save(), "存")
			var again := RunSave.read(flow.items, flow.enemies, flow.sets, flow.save_path)
			t.check(again != null and C.can_step(again), "读档回来还在问")
			if again != null:
				again.dispose()
			_end(rs)
			continue
		if how == "skip":
			flow.give_up_step()
			t.eq([String(T.result(rs)["status"]), rs.wallet.balance], [T.LOST, balance], "认输：当场结")
			_end(rs)
			continue
		if how == "use":
			t.eq(flow.use_trick(C.step.bind(rs)), "", "用")
			t.check(not C.can_step(rs) and T.steps_left(rs) == 1, "多了一步，不能再用")
		rs.travel.step_to(path[-1])
		t.eq(String(h.get("status", "")), T.WON if how == "use" else T.LOST, "走到隔壁：%s" % how)
		_end(rs)


static func run_flip(t: TestCase) -> void:
	t.begin("临场反押 · 换一次、净赚减半、过半锁死，存读不还")
	var flow := _start()
	var rs := flow.run
	_take(rs, C.FLIP)
	_take(rs, C.BOOST)
	# 押赢，打输了、活着：反押后按赢注发奖，不加百折不挠
	rs.vitality.current = 5
	flow.place_bet(T.FIGHT, T.WIN, 20)
	Old._fight(rs, 1, 1)
	t.eq(C.flip_offer(rs)["to_net"], 12, "20 → 25 → 反押 12")
	t.eq(flow.use_trick(C.flip.bind(rs)), "", "反押")
	t.eq(flow.use_trick(C.flip.bind(rs)), "stale", "每手一次")
	var row := T.pay(rs)
	t.eq([String(row["status"]), int(row["back"]), _book(rs)], [T.WON, 32, [1, 1, 0]], "改押输：真的失去体力、活着，算赢")
	# 改押错了：整注输掉
	flow.place_bet(T.FIGHT, T.WIN, 20)
	Old._fight(rs, 0, 0)
	flow.use_trick(C.flip.bind(rs))
	row = T.pay(rs)
	t.eq([String(row["status"]), int(row["back"])], [T.LOST, 0], "改押输却打赢：输掉整注")
	# 过半
	flow.place_bet(T.FIGHT, T.WIN, 20)
	Old._fight(rs, 1, 1)
	flow.shut_flip()
	t.eq(flow.use_trick(C.flip.bind(rs)), "stale", "过半：不能改")
	var again := RunSave.read(flow.items, flow.enemies, flow.sets, flow.save_path)
	t.check(again != null and bool(T.hand(again)["shut"]) and String(T.hand(again)["side"]) == T.WIN, "锁住记进了存档")
	if again != null:
		again.dispose()
	T.pay(rs)
	# 押 1 金、押道具、改信
	_hand(flow, T.WIN, true)
	T.state(rs)["hand"] = {}
	flow.place_bet(T.FIGHT, T.WIN, 1)
	t.eq([C.flip_offer(rs)["to_net"], C.flip(rs)], [0, false], "1 金：反押不到 1 金，不能用")
	T.state(rs)["hand"] = {}
	_end(rs)


static func run_profit(t: TestCase) -> void:
	t.begin("最低难度只押最小注，各 %d 手，带齐小搏大和手法" % HANDS)
	var flow := _start()
	var rs := flow.run
	for key in [C.BOOST, C.SWAP, C.STEP, C.FLIP]:
		_take(rs, key)
	var stake := C.least_coin(rs)
	for side in [T.HIGH, T.LOW]:
		for trick in [false, true]:
			var net := 0
			for i in HANDS:
				net += _search_hand(rs, side, stake, i, trick)
			t.check(net < HANDS * stake * 3, "猜大小%s%s：平均每手 %.2f 金" % [{T.HIGH: "押大", T.LOW: "押小"}[side], "，每次都用偷换底牌" if trick else "", float(net) / HANDS])
	var far := 0
	var near := 0
	var sum := 0
	for i in HANDS:
		rs.wallet.earn(stake, &"test")
		T.state(rs)["road_used"] = []
		T.state(rs)["seq"] = i
		var before := rs.wallet.balance
		if _road(flow, true, stake).has("why"):
			continue
		var got := rs.wallet.balance - before
		sum += got
		if int(T.result(rs)["steps"]) <= 3:
			near += 1
		else:
			far += 1
	t.check(near + far == HANDS, "赌赶路每手都走到：平均每手 %.2f 金（近处 %d 手，远处 %d 手）" % [float(sum) / HANDS, near, far])
	for pct in [50, 70, 90]:
		var plain := 0
		var best := 0
		for i in HANDS:
			var won: bool = i * 37 % 100 < pct
			plain += C._net(stake, true, false) if won else -stake
			best += C._net(stake, true, false) if won else C._net(stake, true, true)
		t.check(best > plain, "赌输赢胜率 %d%%：不反押平均 %.2f 金，每次都反押对 %.2f 金" % [pct, float(plain) / HANDS, float(best) / HANDS])
	_end(rs)


static func _search_hand(rs: RunState, side: String, stake: int, p_seed: int, trick: bool) -> int:
	rs.wallet.earn(stake, &"test")
	var before := rs.wallet.balance
	if T.place(rs, T.SEARCH, side, stake) != "":
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var probe := MapNode.new()
	probe.id = rs.travel.current_id
	probe.type = &"search"
	var ses := SearchSession.new(probe, rs.node_rules.search, rs.items, rng)
	ses.search_floor = SearchSession.floor_for(probe, rs.node_rules.search, rs.difficulty)
	ses.encounter_builder = func() -> Dictionary: return {"enemy": "x"}
	var got: Array[StringName] = []
	got.assign(ses.search()["found"])
	T.on_search(rs, ses, got, {} if not got.is_empty() else {"enemy": "x"})
	if trick and T.hand(rs)["status"] != T.WON:
		for by in [1, -1]:
			if C.swap_preview(rs, by).get("status", "") == T.WON and C.swap(rs, by):
				break
	T.pay(rs)
	return rs.wallet.balance - before

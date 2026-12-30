## ROLE-MERCHANT-01 行商：零本金跑单、绕行、打发猎手、谈判过关；带大钱不能直接过；丢货 / 放弃 / 读档不重复领
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://core/run/roles/merchant_route.gd")
const PREFIX := "role_merchant_01"


static func _merchant() -> CharacterDef:
	return load("res://data/characters/merchant.tres") as CharacterDef


## 废墟、正式出征入口、行商、带 [param funds] 金；站上第一个出生点
static func _depart(t: TestCase, funds: int = 0, seed_: int = 7, diff := &"") -> GameFlow:
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties"])
	var flow := Support.flow(content, PREFIX)
	flow.meta.chapter_extractions[String(R.CHAPTER)] = 1     # 【构造】已在废墟撤离过一次 = 行商已解锁
	flow.meta.funds = maxi(flow.meta.funds, funds)
	var dd: DifficultyDef = null     # 猎手跟着难度的机制来
	for d: DifficultyDef in content.difficulties:
		if d.id == diff:
			dd = d
			flow.meta.grant_unlock(d.requires_unlock)     # 【构造】这一档已解锁
	var rs := flow.begin(content.chapter, null, seed_, [] as Array[int], _merchant(), [], dd, &"", 0, -1, funds)
	t.not_null(rs, "从出征入口以行商开局")
	if rs == null:
		return null
	if rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	return flow


## 挪到 [param id]（传送，不算走一步），把那里弹的事收掉；行商的交货照走（[signal MapTravel.moved]）
static func _put_at(f: GameFlow, id: int) -> void:
	f.run.relocate(MoveIntent.teleport(f.run.travel.current_id, id, 0))
	f.run.events.pending.clear()
	f.run.events.pending_battle = {}
	f.run.events.held_option = {}
	f.resume()


## 承运货从地上拿进背包
static func _pick_cargo(t: TestCase, rs: RunState) -> bool:
	var order := R.current_order(rs)
	var inst := rs.storage.get_item(int(order.get("uid", -1)))
	if inst == null:
		return R.cargo_where(rs, order) == "board"
	rs.storage.remove(inst.uid)
	var ok := rs.board.try_add(inst, true)
	t.check(ok, "第 %d 单的货装进背包" % int(order["n"]))
	return ok


static func _core_id(rs: RunState) -> int:
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"core":
			return id
	return -1


static func run_unlock(t: TestCase) -> void:
	t.begin("行商 · 数据与解锁：废墟首次成功撤离后才能选；借一只 4×2 分栏货箱；承运货 2 格、重 4、委托物")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties"])
	var flow := Support.flow(content, PREFIX)
	flow.playtest_all_characters = false
	var ids := func() -> Array: return flow.characters_for(content.chapter).map(func(c: CharacterDef): return c.id)
	t.check(not ids.call().has(R.CHARACTER), "没在废墟撤离过：不能选")
	t.is_null(flow.begin(content.chapter, null, 3, [] as Array[int], _merchant(), []), "没解锁：出征入口也拒绝")
	flow.meta.chapter_extractions[String(R.CHAPTER)] = 1
	t.check(ids.call().has(R.CHARACTER), "废墟撤离过一次：能选")
	var m := _merchant()
	t.eq([m.base_stats.get("max_hp"), m.base_stats.get("max_stamina"), m.base_stats.get("regen_stamina"), m.vitality_max, m.weight_capacity, m.board_size],
		[190, 105, 8, 5, 60, Vector2i(8, 6)], "属性按数值表")
	var crate := flow.items.get_def(&"merchant_crate")
	var cargo := flow.items.get_def(R.CARGO)
	t.check(crate != null and crate.is_bag and crate.shape.size_rotated(0) == Vector2i(4, 2), "分栏货箱 4×2")
	t.check(cargo != null and cargo.shape.cell_count() == 2 and cargo.weight == 4 and cargo.is_commission(), "承运货 2 格、重 4、委托物（不能卖、不带回）")
	t.check(crate != null and crate.description == "" and cargo != null and cargo.description == "", "道具说明留空")
	Support.cleanup(PREFIX)


static func run_zero_capital(t: TestCase) -> void:
	t.begin("行商 · 零本金一场不打：两单各 35、打发猎手 10，净收益 60，付 50 谈判过关、直接撤离；开下一张主图，不算击杀、不发券、不推进难度")
	var flow := _depart(t, 0)
	if flow == null:
		return
	var rs := flow.run
	t.eq(rs.wallet.balance, 0, "零本金")
	var first := R.current_order(rs)
	t.check(not first.is_empty() and int(first["from"]) == rs.travel.current_id, "出生点上开了第一单")
	t.eq(R.cargo_where(rs, first), "ground", "第一件货在出生点的地上")
	var xp0 := LevelModule.of(rs).xp
	for n in [1, 2]:
		var order := R.current_order(rs)
		t.eq(int(order.get("n", 0)), n, "第 %d 单进行中" % n)
		if order.is_empty() or not _pick_cargo(t, rs):
			return
		_put_at(flow, int(order["to"]))
		t.eq(rs.wallet.balance, 35 * n, "交第 %d 单：+35" % n)
	t.eq(R.done_count(rs), 2, "两单都交了")
	t.check(LevelModule.of(rs).xp > xp0, "交单给了经验")
	t.eq(LevelModule.of(rs).history.filter(func(h: Dictionary) -> bool: return String(h["source"]).begins_with("merchant_order")).size(), 2, "每单记一笔经验")
	t.check(not R.current_order(rs).is_empty(), "第三单接着开")
	# 打发猎手（构造：直接走付钱那一档的结算；猎手的事件屏另见 run_hunter）
	t.check(rs.wallet.spend(R.HUNTER_FEE, &"merchant_bribe"), "【构造】路上付 10 金打发猎手")
	t.eq(R.profit(rs), 60, "本图净收益 60")
	var core := _core_id(rs)
	t.check(core >= 0, "图上有首领点")
	rs.events.pause_before_battle = true
	rs.relocate(MoveIntent.teleport(rs.travel.current_id, core, 0))
	t.eq(String(rs.events.pending_battle.get("type", "")), "core", "站到首领面前，等着开打")
	t.eq(R.pass_reason(rs), "", "净收益满 40、现钱够 50：能谈判")
	var before_unlocks := flow.meta.unlocks.duplicate()
	t.eq(flow.merchant_pass(), "", "谈判过关")
	t.eq(rs.wallet.balance, 10, "付 50 后剩 10")
	t.check(rs.core_negotiated and not rs.boss_cleared, "记成谈判过关，不算击败首领")
	t.check(flow.result != null and flow.result.is_extracted(), "付完直接撤离结算")
	if flow.result == null:
		return
	t.eq(flow.result.reason, &"negotiated", "结算原因：谈判")
	t.check(flow.meta.core_clears.has(R.CHAPTER), "废墟算首胜：开下一张主图")
	t.check(flow.meta.unlocks.has(&"main:clockwork_hourglass") or flow.meta.pending_maps.has(&"clockwork_hourglass"), "机关沙漏开了")
	t.eq(flow.meta.boss_kills, 0, "不记首领击杀")
	t.check(flow.result.tickets.is_empty(), "不发击败券")
	if rs.difficulty != null and rs.difficulty.grants_unlock != &"":
		t.check(not flow.meta.unlocks.has(rs.difficulty.grants_unlock) or before_unlocks.has(rs.difficulty.grants_unlock), "不推进难度")
	t.check(flow.backfill_difficulty_unlocks().is_empty(), "补发难度解锁也不认这一局")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_rich_no_trade(t: TestCase) -> void:
	t.begin("行商 · 带 1000 金不接单：到首领面前不能直接付钱过关（自带的钱不算收益）")
	var flow := _depart(t, 1000)
	if flow == null:
		return
	var rs := flow.run
	t.eq(rs.wallet.balance, 1000, "带了 1000")
	var core := _core_id(rs)
	rs.events.pause_before_battle = true
	rs.relocate(MoveIntent.teleport(rs.travel.current_id, core, 0))
	t.eq(R.pass_reason(rs), R.X_PROFIT, "净收益 0：不能谈判")
	t.check(flow.merchant_pass() != "" and not rs.core_negotiated and rs.wallet.balance == 1000, "按了也不扣钱、不过关")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_lost_and_dropped(t: TestCase) -> void:
	t.begin("行商 · 货没了 = 这单作废、当场开下一单；放弃 = 货收走、作废、开下一单；没货到收货点不付钱")
	var flow := _depart(t, 0)
	if flow == null:
		return
	var rs := flow.run
	var o1 := R.current_order(rs)
	_put_at(flow, int(o1["to"]))
	t.eq([rs.wallet.balance, R.done_count(rs)], [0, 0], "货留在出生点：到了收货点也不付")
	t.eq(R.cargo_where(rs, o1), "ground", "货还在出生点的地上（按点留着）")
	# 【构造】货被毁掉
	R._take_cargo(rs, int(o1["uid"]))
	var here := rs.travel.current_id
	var nb := rs.map.neighbors(here)
	_put_at(flow, nb[0] if not nb.is_empty() else here)
	var st: Array = R.state(rs)["orders"]
	t.eq(String((st[0] as Dictionary)["state"]), R.LOST, "第 1 单作废（货没了）")
	var o2 := R.current_order(rs)
	t.check(int(o2.get("n", 0)) == 2 and int(o2["from"]) == rs.travel.current_id, "第 2 单在当时站的点开")
	t.eq(flow.merchant_abandon(), "", "放弃第 2 单")
	t.eq(R.cargo_where(rs, o2), "", "货收走了")
	t.eq(String((R.state(rs)["orders"][1] as Dictionary)["state"]), R.DROPPED, "第 2 单记放弃")
	t.eq(int(R.current_order(rs).get("n", 0)), 3, "第 3 单开了")
	t.eq(rs.wallet.balance, 0, "作废和放弃都不给钱")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_detour(t: TestCase) -> void:
	t.begin("行商 · 绕行：普通战斗多花 1、精英多花 2；人留在点上，敌人还在；非行商、首领不能绕")
	var flow := _depart(t, 0)
	if flow == null:
		return
	var rs := flow.run
	for type in [&"battle", &"elite"]:
		var id := -1
		for nid in rs.map.node_ids():
			var n := rs.map.get_node(nid)
			if n.type == type and EnemyKit.has_enemy(n.content) and nid != rs.travel.current_id:
				id = nid
				break
		if id < 0:
			continue
		rs.events.pause_before_battle = true
		rs.relocate(MoveIntent.teleport(rs.travel.current_id, id, 0))
		t.eq(R.detour_reason(rs), "", "%s：能绕" % type)
		var clock := rs.travel.clock.total
		var enemy: Variant = rs.map.get_node(id).content.get("enemy")
		t.eq(flow.merchant_detour(), "", "%s：绕开" % type)
		t.eq(rs.travel.clock.total - clock, int(R.DETOUR[type]), "%s：多花 %d" % [type, int(R.DETOUR[type])])
		t.check(rs.events.pending_battle.is_empty() and rs.travel.current_id == id, "%s：这一场清掉，人留在点上" % type)
		t.eq(rs.map.get_node(id).content.get("enemy"), enemy, "%s：敌人还在" % type)
	var core := _core_id(rs)
	rs.relocate(MoveIntent.teleport(rs.travel.current_id, core, 0))
	t.eq(R.detour_reason(rs), R.X_NOT_DETOUR, "首领绕不开")
	rs.character_id = &"brutus"
	t.eq(R.detour_reason(rs), R.X_NOT_MERCHANT, "别的角色没有绕行")
	# CHK-1225-136：绕行把倒计时花光，当场就是行动失败
	rs.character_id = &"merchant"
	rs.events.pending_battle = {}
	for nid in rs.map.node_ids():
		if rs.map.get_node(nid).type == &"battle" and not rs.map.get_node(nid).is_visited() and nid != rs.travel.current_id:
			rs.relocate(MoveIntent.teleport(rs.travel.current_id, nid, 0))
			break
	var cd := CountdownModule.of(rs)
	rs.travel.clock.total += cd.left() - 1
	t.eq([flow.merchant_detour(), cd.left(), rs.end_reason, flow.screen], ["", 0, &"time_out", GameFlow.Screen.RESULT], "剩 1 点还绕：时间用完，进结算")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_hunter(t: TestCase) -> void:
	t.begin("行商 · 猎手面前多两项：付 10 金 / 交一件普通货物打发（算逃掉、猎手歇几步）；付不起的那项锁着")
	var flow := _depart(t, 30, 7, &"ascension_3")
	if flow == null:
		return
	var rs := flow.run
	var hs := rs.hunters
	if hs != null and hs.alive().is_empty():
		hs.spawn()     # 【构造】开局还没到刷猎手的步数：直接刷
	if hs == null or hs.alive().is_empty():
		t.check(false, "刷出猎手（%s %s %s）" % [hs != null, hs.config if hs != null else null, hs.defs.size() if hs != null else -1])
		rs.dispose()
		Support.cleanup(PREFIX)
		return
	var h: Hunter = hs.alive()[0]
	h.node_id = rs.travel.current_id
	hs._engage(h, hs.def_of(h))
	var node := rs.current_node()
	var ev := rs.events.pending_event()
	t.not_null(ev, "猎手的事件屏")
	if ev == null:
		return
	var labels: Array = ev.options.map(func(o: EventOption) -> String: return o.label_for())
	var coin_i := labels.find(R.tx("bribe_coin") % R.HUNTER_FEE)
	var goods_i := labels.find(R.tx("bribe_goods"))
	t.check(coin_i >= 0 and goods_i >= 0, "多了「付 10 金」「交货」两项")
	var ctx := rs.events._event_ctx(node)
	t.eq((ev.options[goods_i] as EventOption).locked_reason(ctx), R.tx(R.X_NO_GOODS), "背包里没有普通货：交货那项锁着")
	t.eq(rs.events.choose(coin_i), true, "选付钱")
	t.eq(rs.wallet.balance, 20, "扣 10 金")
	t.check(h.alive and h.cooldown > 0, "猎手还在、歇几步")
	t.check(rs.events.pending.is_empty() and rs.events.pending_battle.is_empty() and not rs.is_over(), "没开战")
	# CHK-1225-137：锁着的不拿去交；一摞只交一件
	var cloth := ItemInstance.create(rs.items.get_def(&"wool_cloth"))
	t.check(rs.board.try_add(cloth, true), "放一件普通货")
	cloth.set_locked(true)
	t.check(R.bribe_goods(rs) != cloth, "锁着的不交")
	cloth.set_locked(false)
	cloth.set_stack(3)
	t.check(R.bribe_goods(rs) == cloth, "解开就能交")
	t.eq(R.bribe(rs, h.uid, false), "", "交货")
	t.eq([rs.board.has_item(cloth.uid), cloth.stack_count()], [true, 2], "三件交一件")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_save_load(t: TestCase) -> void:
	t.begin("行商 · 读档：交过的单不再付；运输单账、谈判记号读回")
	var flow := _depart(t, 0)
	if flow == null:
		return
	var rs := flow.run
	var o1 := R.current_order(rs)
	_pick_cargo(t, rs)
	_put_at(flow, int(o1["to"]))
	t.eq(rs.wallet.balance, 35, "交了第一单")
	var c := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties"])
	var back := RunState.from_dict(rs.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back == null:
		return
	t.eq(R.state(back), R.state(rs), "运输单账读回")
	t.eq(back.wallet.balance, 35, "钱读回")
	R.on_moved(back, int(o1["to"]))
	t.eq(back.wallet.balance, 35, "同一个点再结一次：不重复付")
	back.core_negotiated = true
	var again := RunState.from_dict(back.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.check(again != null and again.core_negotiated, "谈判记号读回")
	t.check(not rs.to_dict().has("core_negotiated"), "没谈判：不写键")
	rs.dispose()
	Support.cleanup(PREFIX)

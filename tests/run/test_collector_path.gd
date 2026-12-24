## ROLE-COLLECTOR-01 收藏家：从正式入口解锁、选人、带展品出征，走步收钱、猎手挂起只发一次、存读余数、撤离拍卖与分账入营地
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const X := preload("res://core/run/roles/collector_exhibit.gd")
const PREFIX := "role_collector_path"


static func _ids(f: GameFlow, c: TestSupport.Content) -> Array:
	return f.characters_for(c.chapter).map(func(ch: CharacterDef): return ch.id)


static func run(t: TestCase) -> void:
	t.begin("ROLE-COLLECTOR-01 · 解锁、出征、巡展、存读、闭展拍卖")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var flow := Support.flow(content, PREFIX)
	flow.playtest_all_characters = false
	var collector := load("res://data/characters/collector.tres") as CharacterDef
	t.not_null(collector, "收藏家已导入")
	if collector == null:
		return
	t.eq(collector.loan_kit, [{"id": "display_case", "x": 0, "y": 0}], "配发 6×6 展示柜，靠左上")
	t.check(&"collector" not in _ids(flow, content), "新档不可选")
	Support.pass_tutorials(flow)
	flow.meta.codex["linen_bolt"] = 1
	t.check(&"collector" not in _ids(flow, content), "只带出过一种普通物品仍不可选")
	flow.meta.codex["bandage"] = 1
	t.check(&"collector" in _ids(flow, content), "图鉴开放且带出过两种普通物品：可选")
	# 从仓库带三件出征：唯一的包是展示柜，带进来的都落在柜里
	var picks: Array[int] = []
	for id in [&"linen_bolt", &"wool_cloth", &"brass_gear"]:
		var inst := ItemInstance.create(content.items.get_def(id))
		t.check(flow.meta.warehouse.try_add(inst, true), "仓库里放一件 %s" % id)
		picks.append(inst.uid)
	flow.meta.funds = 1001
	var rs := flow.begin(content.chapter, null, 5, picks, collector, [], null, &"", 0, -1, 1001)
	t.not_null(rs, "从出征入口开局")
	if rs == null:
		return
	if rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	t.eq(rs.board.size, Vector2i(8, 8), "棋盘 8×8")
	t.eq(rs.vitality.maximum, 2, "探索体力 2")
	var a := X.appraise(rs.board)
	t.eq(a.uids.size(), 3, "三件都在柜里")
	t.eq(a.combos, ["crafted", "material"], "开工艺展与原料展")
	t.check(BattleCompiler.compile_board(rs.board).items.is_empty(), "柜内物品不参战")

	# 走一步：先入账再轮到新节点的事
	var paid: Array = []
	rs.wallet.changed.connect(func(_b: int, delta: int, why: StringName):
		if why == &"exhibit":
			paid.append(delta))
	var lv := LevelModule.of(rs)
	var xp_before := lv.xp if lv != null else 0.0
	var expect := X.step(a, 0, 0)
	var dest := _quiet_neighbor(rs)
	t.check(dest >= 0, "有相邻的点")
	if dest < 0:
		return
	t.check(flow.step_to(dest), "走一步")
	t.eq(paid, [int(expect.gold)] if int(expect.gold) > 0 else [], "按锁定估值发金币")
	t.eq(int(rs.exhibit.get("gold_rem", -1)), int(expect.gold_rem), "金币余数记下")
	t.eq(int(rs.exhibit.get("xp_rem", -1)), int(expect.xp_rem), "经验余数记下")
	if lv != null and int(expect.xp) > 0:
		t.check(lv.xp > xp_before, "经验到账")
	Support.settle(flow)

	# 猎手挂起：挂着不发；进去时发一次；取消不发
	var gate := rs.travel.arrival_gate
	paid.clear()
	rs.travel.arrival_gate = func(intent: MoveIntent, first: bool) -> bool:
		gate.call(intent, first)
		return true
	var back := _quiet_neighbor(rs)
	t.check(rs.travel.step_to(back), "挂起一次进点")
	t.check(rs.travel.is_holding(), "挂着")
	t.eq(paid, [], "挂着不发")
	t.check(rs.travel.finish_arrival(), "接着进点")
	var once := paid.size()
	t.check(once <= 1, "进去只发一次")
	rs.travel.finish_arrival()
	t.eq(paid.size(), once, "重复接着进不再发")
	paid.clear()
	var other := _quiet_neighbor(rs)
	rs.travel.step_to(other)
	rs.travel.cancel_arrival()
	t.eq(paid, [], "取消进点不发")
	rs.travel.arrival_gate = gate
	Support.settle(flow)

	# 存读：余数原样读回
	var rem := rs.exhibit.duplicate(true)
	rem.erase("locked")
	t.check(flow.save_and_quit(), "存档退出")
	flow = Support.flow(content, PREFIX, 10000.0, null, true)
	flow.playtest_all_characters = false
	t.check(flow.continue_run(), "续玩")
	rs = flow.run
	if rs == null:
		return
	var back_rem := rs.exhibit.duplicate(true)
	back_rem.erase("locked")
	t.eq({"g": int(back_rem.get("gold_rem", 0)), "x": int(back_rem.get("xp_rem", 0))},
		{"g": int(rem.get("gold_rem", 0)), "x": int(rem.get("xp_rem", 0))}, "余数跨存档保留")

	# 撤离：柜内交付拍卖，柜外带回，钱包分账
	rs.vitality.current = maxi(rs.vitality.current, 20)     # 柜里的不参战、路上遇敌必输；这里只看撤离结账，别让半路的遭遇把局打没
	var exit_id := _nearest_free_exit(rs)
	t.check(exit_id >= 0 and Support.walk_to(flow, exit_id, GameFlow.Screen.EVENT), "走到免费撤离点")
	var shown_uids: Array = X.appraise(rs.board).uids
	var shown_value := 0
	for uid in shown_uids:
		shown_value += ItemValue.of_instance(rs.board.get_item(uid))
	var purse := rs.wallet.balance
	var funds_before := flow.meta.funds
	if flow.screen == GameFlow.Screen.EVENT:
		flow.choose_event(0)
	if flow.result == null and not rs.is_over():
		flow.extract()
	var res := flow.result
	t.check(res != null and res.is_extracted(), "撤离结算")
	if res == null or not res.is_extracted():
		return
	@warning_ignore("integer_division")
	var cut := purse / 2
	t.eq(res.exhibit_delivered, shown_uids, "交付的就是柜内展品")
	t.eq(res.exhibit_total, shown_value, "交付总值")
	@warning_ignore("integer_division")
	t.eq(res.exhibit_auction, shown_value / 2, "拍卖款一半")
	t.eq([res.balance, res.collector_cut], [purse - cut, cut], "钱包五五分账，奇数归玩家")
	t.check(res.carried.all(func(i: ItemInstance) -> bool: return not shown_uids.has(i.uid)), "交付的不进带回棋盘")
	flow.finish_result()
	t.eq(flow.meta.funds - funds_before, res.balance, "没选去向前只入账玩家那一半")
	t.eq(flow.meta.vault.closings.size(), 1, "一笔闭展等着选")
	t.eq(flow.settle_closing("auction"), "", "选拍卖")
	t.eq(flow.meta.funds - funds_before, res.balance + res.exhibit_auction, "营地入账 = 玩家那一半 + 拍卖款，各一次")
	var again := flow.meta.absorb(res)
	t.check(again.is_empty() or int(again.get("funds", 0)) == 0, "同一局重复结算不再发")
	t.eq(flow.meta.funds - funds_before, res.balance + res.exhibit_auction, "读档 / 重开结算不再领")
	t.eq(flow.meta.vault.closings.size(), 0, "也不再多一笔待选")
	flow.store_all()
	for id in [&"linen_bolt", &"wool_cloth", &"brass_gear"]:
		t.check(not flow.meta.warehouse.items().any(func(i: ItemInstance) -> bool: return i.def.id == id), "%s 交给了收藏家" % id)
	rs.dispose()
	Support.cleanup(PREFIX)


## 相邻、没有事件屏要处理的点（走过的点优先），没有就随便一个相邻点
static func _quiet_neighbor(rs: RunState) -> int:
	var fallback := -1
	for n in rs.travel.available_moves():
		var node := rs.map.get_node(n)
		if node.is_visited() or NodeEvents.effective_type(node) in [&"empty", &"spawn"]:
			return n
		if fallback < 0:
			fallback = n
	return fallback


static func _nearest_free_exit(rs: RunState) -> int:
	var best_id := -1
	var best := 99999
	for id in rs.map.node_ids():
		var node := rs.map.get_node(id)
		if NodeEvents.effective_type(node) != &"extract" or PaidExtracts.fee_of(node) > 0:
			continue
		var d := int(MapNavigator.distance_map(rs.map, id).get(rs.travel.current_id, 99999))
		if d < best:
			best = d
			best_id = id
	return best_id

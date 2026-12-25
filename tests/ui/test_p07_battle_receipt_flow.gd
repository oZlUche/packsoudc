## P07-L1-15 战后金币实收 A1：正式流程（[GameFlow] 出发、真实地图与敌人、真实经济规则）。
## 候选开着出发建账；真打最近的战斗点：账上实收 = 钱包实际增量，基础 = 经济规则现算；看完战果与搜刮钱包不再动。
## 关候选同种子同一场：钱包增量一样，没有账、存档没有这个键。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const B := preload("res://core/run/p07/p07_battle_receipt.gd")
const PREFIX := "p07_battle_receipt"


## 离当前最近、还没去过、有敌人的普通战斗点
static func _near(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id):
			if best < 0 or int(dist[id]) < int(dist[best]) or (int(dist[id]) == int(dist[best]) and id < best):
				best = id
	return best


## 正式出发、出生点、钱包起 88；真打最近的战斗点并看完。返回 {run, node, delta, won, base}（没走成 = 空）
static func _play(t: TestCase, root: Window, on: bool) -> Dictionary:
	var g := Formal.game(root, PREFIX + ("_on" if on else "_off"))
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = on
	flow.settings.p07_faith_runs = on
	flow.settings.p07_encounter = on
	var run := Formal.depart(g, int(R.ROUTE["seed"]))
	if run == null or not flow.pick_spawn(int(R.ROUTE["entry"])):
		t.check(false, "正式出发、出生点 %d" % R.ROUTE["entry"])
		R._free(g)
		return {}
	var tough := run.player_baseline.duplicate() as CombatantBaseline     # 测试控制：只保证打赢，不碰钱
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	run.wallet.balance = 88
	var node := run.map.get_node(_near(run))
	var base := run.economy.battle_reward(int(node.content.get("strength", 0)), float(EnemyPlacer.depths_of(run.map).get(node.id, 0.0)), run.chapter.difficulty)
	var won := run.events.fight_content(node, node.type, node.content)
	flow._flush()
	var delta := run.wallet.balance - 88
	var paid := B.current(run)
	Support.settle(flow)
	var out := {"run": run, "node": node.id, "delta": delta, "won": won, "base": base, "paid": paid, "after": run.wallet.balance,
		"saved": run.to_dict(), "slot": flow.settings.save_slot}
	R._free(g)
	return out


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-15 · 正式流程种子 38：出发建账；真打最近的战斗点，账上实收 = 钱包增量、基础 = 经济规则；LIVE-SIGHT-01：关着试用开关也照样建账、钱一样")
	var on := _play(t, root, true)
	if on.is_empty():
		return
	var run: RunState = on["run"]
	t.check(bool(on["won"]), "打赢了（测试控制生命）")
	t.eq([B.mine(run), int(run.battle_receipt["slot"]), String(run.battle_receipt["map"])], [true, int(on["slot"]), String(run.chapter.id)], "出发建账：本局、存档槽、地图")
	var paid: Dictionary = on["paid"]
	t.eq([paid.get("state"), paid.get("node"), paid.get("base"), paid.get("got"), paid.get("before"), paid.get("after")],
		[B.PAID, on["node"], on["base"], on["delta"], 88, 88 + int(on["delta"])], "已入账：这个点、基础 = 经济规则现算、实收 = 钱包增量、前 88")
	t.check(int(on["delta"]) > 0, "这一场真的有钱（%d）" % on["delta"])
	t.eq(int(on["after"]), 88 + int(on["delta"]), "看完战果和搜刮：钱包不再动（界面没有发奖权）")
	t.eq(B.book(run).size(), 1, "一场一笔")
	t.check((on["saved"] as Dictionary).has("battle_receipt"), "存档带着这本账")
	var off := _play(t, root, false)
	if off.is_empty():
		return
	var run_off: RunState = off["run"]
	t.eq([off["node"], off["delta"], off["base"]], [on["node"], on["delta"], on["base"]], "关候选同种子：同一个点、同一笔钱、同一个基础")
	t.eq([B.mine(run_off), (off["saved"] as Dictionary).has("battle_receipt"), int((off["paid"] as Dictionary).get("got", -1))], [true, true, int(off["delta"])], "LIVE-SIGHT-01：试用开关关着也建账、存档带着、实收 = 钱包增量")


## 正式出发、真打最近的战斗点，排到战果页（还没看）。返回 {g, flow, run, node, delta}（没走成 = 空）
static func _to_battle(t: TestCase, root: Window, tag: String) -> Dictionary:
	var g := Formal.game(root, PREFIX + "_" + tag)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true
	var run := Formal.depart(g, int(R.ROUTE["seed"]))
	if run == null or not flow.pick_spawn(int(R.ROUTE["entry"])):
		t.check(false, "正式出发、出生点 %d" % R.ROUTE["entry"])
		R._free(g)
		return {}
	var tough := run.player_baseline.duplicate() as CombatantBaseline     # 测试控制：只保证打赢，不碰钱
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	var node := run.map.get_node(_near(run))
	var back := MapNavigator.distance_map(run.map, node.id)
	var guard := 0
	while run.travel.current_id != node.id and guard < 12:     # 一步步走过去（路上的点照常处理）
		guard += 1
		var cur := run.travel.current_id
		var next := -1
		for mv in MapNavigator.available_moves(run.map, cur):
			if back.has(mv) and int(back[mv]) < int(back.get(cur, 999)) and (next < 0 or int(back[mv]) < int(back[next])):
				next = mv
		if next < 0 or not flow.step_to(next):
			break
		if next != node.id:
			Support.settle(flow)
	t.check(run.travel.current_id == node.id and flow.screen == GameFlow.Screen.PREBATTLE, "走到最近的战斗点 %d（战前屏）" % node.id)
	run.wallet.balance = 88
	flow.start_battle()     # 真开战：战前屏「开战」那一下
	return {"g": g, "flow": flow, "run": run, "node": node, "delta": run.wallet.balance - 88}


static func frame_loot_row(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-15 · 战利品页不再写金币（作者 12-25：顶端栏已经有了）：顶端栏的数是现在的余额；收起 = 这一笔已离开，钱包不动")
	var d := _to_battle(t, root, "loot")
	if d.is_empty():
		return
	var g: Node = d["g"]
	var flow: GameFlow = d["flow"]
	var run: RunState = d["run"]
	var battle = g.overlay()
	battle._view.skip_to_end()
	t.check(battle.receipt_row() == null, "有战利品页：战果页不写")
	battle.proceed()
	var loot = g.overlay()
	t.check(loot != null and flow.screen == GameFlow.Screen.LOOT, "到了战利品页")
	if loot != null and flow.screen == GameFlow.Screen.LOOT:
		t.check(loot.find_child("BattleReceipt", true, false) == null, "没有金币那一行")
		var id := String(B.current(run)["id"])
		t.eq(String(flow.last_payload.get("receipt", "")), id, "这一页认这一笔（按结算身份）")
		var before := run.wallet.balance
		t.eq(before, 88 + int(d["delta"]), "钱已经进了钱包")
		loot.to_map()
		t.eq([B.entry(run, id)["state"], run.wallet.balance], [B.LEFT, before], "收起 = 这一笔已离开；钱包不动")
	R._free(g)


static func frame_battle_row(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-15 · A2 无物可搜：战果页看完在「继续」右边写余额与本战 +N；离开战果页 = 已离开")
	var d := _to_battle(t, root, "noloot")
	if d.is_empty():
		return
	var g: Node = d["g"]
	var flow: GameFlow = d["flow"]
	var run: RunState = d["run"]
	var got := int(d["delta"])
	# 构造：这一场没有战利品（尸体是空的那种）—— 战利品页从队里拿掉、待拾取清空
	flow._queue = flow._queue.filter(func(e: Dictionary) -> bool: return int(e["screen"]) != GameFlow.Screen.LOOT)
	run.pending_loot = null
	var battle = g.overlay()
	t.check(battle != null and battle.has_method("receipt_row"), "战果页")
	if battle == null or not battle.has_method("receipt_row"):
		R._free(g)
		return
	t.check(battle.receipt_row() == null, "没看完：还不写")
	battle._view.skip_to_end()
	var row: P07BattleReceiptRow = battle.receipt_row()
	var id := String(B.current(run)["id"])
	t.check(row != null and row.receipt_id == id and row.text() == "　".join([SaveReport.COIN + str(88 + got), B.tx("gain") % str(got), B.tx("paid")]),
		"看完：「继续」右边写金币图 + 余额、本战 +%d、已入账" % got)
	battle.proceed()
	t.eq(B.entry(run, id)["state"], B.LEFT, "离开战果页：这一笔已离开")
	R._free(g)

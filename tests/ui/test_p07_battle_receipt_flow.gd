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
	t.begin("P07-L1-15 · 正式流程种子 38：候选开着出发建账；真打最近的战斗点，账上实收 = 钱包增量、基础 = 经济规则；关候选同一场钱一样、没有账")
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
	t.eq([run_off.battle_receipt, (off["saved"] as Dictionary).has("battle_receipt")], [{}, false], "关着：没有账、存档没有这个键")

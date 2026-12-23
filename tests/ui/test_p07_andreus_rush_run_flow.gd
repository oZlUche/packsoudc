## P07-L1-08 A1 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开，出发页点「无信者」）。
## 种子 38 的图：26 狂战士（邻 15 搜索、16 搜索、34 撤离）；27 学徒法师（邻 17 事件、35 商店）。
## 拿牌前先走到 17 → 6 级位拿暗记（站在 17，不追认）→ 16（26 记一笔，来自 16）→ 17（拿牌后头一回到：27 记一笔）→ 16（到过，不变）→
## 15（26 第二笔，来自 15）→ 存档读回（一样）→ 地图层画两处箭头与纸签 → 26 战前屏偷袭键旁写「×2 多削 10% 共 40%」→ 偷袭：
## 对手生命上限按 40% 一次取整（手算对照）、偷袭只扣一次、26 的记清掉、27 的留着 → 27 进场不偷袭：记清掉不用。
## 对照：无信出发但拿谈判不拿暗记，走同样的路一笔不记，26 偷袭照 30%。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const PREFIX := "p07_andreus_rush_run"
const SEED := 38
const ENTRY := 7
const BERSERKER := 26
const MAGE := 27


static func _depart(root: Window) -> Node:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	var fac := Pantheon.faction()
	if fac != null:
		flow.meta.commissions.arrived[String(fac.id)] = 1
	flow.new_run()
	var setup = g.base()
	if not setup.choose_god(&""):
		return g
	Formal.depart(g, SEED)
	if (g.flow as GameFlow).run != null:
		(g.flow as GameFlow).run.andreus_ten = {}     # 整合：同一开关下十牌（L1-18）会接手这几张；这里测本卡原来的接法，先关掉十牌
	return g


## 6 级位点 [param cid]
static func _take(t: TestCase, g: Node, cid: String) -> bool:
	var run: RunState = g.flow.run
	L4._to_level(LevelModule.of(run), 6)
	var map = g.base()
	map.show_level_pick()
	L4._past_normals(map.level_pick_panel())
	var panel: LevelPickPanel = map.level_pick_panel()
	var card: Button = panel.find_child("Own_" + cid, true, false) as Button if panel != null else null
	t.check(card != null, "6 级质变位摆着 %s" % cid)
	if card == null:
		return false
	card.pressed.emit()
	if map.level_pick_open():
		map.close_level_pick()
	return P07FaithlessRun.chosen(run).has(cid)


## 现在地图上的记：{战斗点: [来向]}
static func _marks(run: RunState) -> Dictionary:
	var out := {}
	for row in P07AndreusRushRun.view(run):
		out[int(row["at"])] = row["from"]
	return out


static func _walk(t: TestCase, flow: GameFlow, id: int) -> void:
	t.check(Support.walk_to(flow, id) and flow.run.travel.current_id == id, "走到 %d（%s）" % [id, flow.run.map.get_node(id).type])


## 手算：偷袭削 [param pct]%，只取整一次（同 [method AssaultSkill.prepare_battle] 的写法，这里另写一份）
static func _hand(max_hp: int, pct: int) -> int:
	return maxi(1, int(roundf(float(max_hp) * (1.0 - pct / 100.0))))


## 走到战斗点的战前屏
static func _pre(t: TestCase, g: Node, id: int):
	var flow: GameFlow = g.flow
	t.check(Support.walk_to(flow, id, GameFlow.Screen.PREBATTLE), "走到 %d 的战前屏" % id)
	var pre = g.overlay()
	return pre if pre != null and pre.screen == GameFlow.Screen.PREBATTLE else null


static func frame_marks(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-08 A1 · 正式路线：拿牌前到过不算、拿牌当刻不追认、拿牌后头一回步行到达给相邻普通战斗点留记、两个方向两记、回访不刷新、读回一样、地图箭头与纸签、偷袭按 40% 一次取整、进场清记")
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	t.check(flow.pick_spawn(ENTRY), "出生点 %d" % ENTRY)
	var tough := run.player_baseline.duplicate() as CombatantBaseline     # 测试控制：只抬生命上限，路上的仗打得过；削减、偷袭都不碰
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	_walk(t, flow, 17)
	t.eq(run.andreus_rush, {}, "拿牌前走到 17：没有暗记账")
	t.check(_take(t, g, P07AndreusRushRun.MARKS), "6 级位拿暗记")
	t.eq(_marks(run), {}, "拿牌当刻站在 17：不追认")
	_walk(t, flow, 16)
	t.eq(_marks(run), {BERSERKER: [16]}, "16（搜索点）：相邻的 26 记一笔，来自 16；34 撤离、7 出生不是战斗点")
	_walk(t, flow, 17)
	t.eq(_marks(run), {BERSERKER: [16], MAGE: [17]}, "回到 17：拿牌后头一回步行到达，27 记一笔")
	_walk(t, flow, 16)
	t.eq(_marks(run), {BERSERKER: [16], MAGE: [17]}, "再到 16：到过，不刷新")
	_walk(t, flow, 15)
	t.eq(_marks(run), {BERSERKER: [16, 15], MAGE: [17]}, "15（搜索点）：26 第二个方向")
	var rows := P07AndreusRushRun.view(run)
	t.eq(rows.map(func(r: Dictionary) -> Array: return [r["at"], r["n"], r["extra"], r["pct"]]), [[BERSERKER, 2, 10, 40], [MAGE, 1, 5, 35]], "多削与合计：26 +10% 共 40%，27 +5% 共 35%")
	var kept := run.andreus_rush.duplicate(true)
	t.check(flow.save() and flow.continue_run() and flow.run != run, "存档、读回（同一章同一局）")
	run = flow.run
	t.eq([run.andreus_rush["seen"], run.andreus_rush["marks"]], [kept["seen"], kept["marks"]], "读回：到过的点和记一样")
	_walk(t, flow, 16)
	t.eq(_marks(run), {BERSERKER: [16, 15], MAGE: [17]}, "读回后再到 16：到过，不刷新")
	var map = g.base()
	var layer: P07AndreusRushRunLayer = map.rush_layer()
	t.not_null(layer, "地图上有暗记层")
	if layer != null:
		t.eq(layer.rows().map(func(r: Dictionary) -> String: return P07AndreusRushRunLayer.badge(r)),
			[P07AndreusRushRun.tx("badge") % [10, 40], P07AndreusRushRun.tx("badge") % [5, 35]], "纸签：+10% · 共 40%；+5% · 共 35%")
	var uses := run.skills.uses_of(O.AMBUSH)
	var pre = _pre(t, g, BERSERKER)
	if pre == null:
		L4._free(g)
		return
	var line: Label = pre.marks_line()
	t.check(line != null and line.text == P07AndreusRushRun.tx("pre") % [2, 10, 40], "偷袭键旁写：×2 多削 10% 共 40%")
	var foe_hp: int = run.events.pending_battle_spec().max_hp
	t.eq(pre.ambush(), "", "偷袭")
	var last: Dictionary = run.andreus_rush.get("last", {})
	t.eq([int(last.get("node", -1)), int(last.get("used", -1)), int(last.get("pct", -1)), int(last.get("hp_before", -1))], [BERSERKER, 2, 40, foe_hp], "这一场：用两记，共削 40%")
	t.eq(int(last.get("hp_after", -1)), _hand(foe_hp, 40), "生命上限 %d → 按 40%% 一次取整（手算 %d）" % [foe_hp, _hand(foe_hp, 40)])
	var fought: CombatantSpec = run.events.last_battle.get("enemy", null)
	t.eq(fought.max_hp if fought != null else -1, _hand(foe_hp, 40), "真打的那一场对手就是这个上限")
	t.eq(run.skills.uses_of(O.AMBUSH), uses - 1, "偷袭只扣一次")
	t.eq(_marks(run), {MAGE: [17]}, "26 的记清掉，27 的留着")
	Support.settle(flow)
	var pre2 = _pre(t, g, MAGE)
	if pre2 == null:
		L4._free(g)
		return
	t.eq([pre2.marks_line() != null, (pre2.marks_line() as Label).text if pre2.marks_line() != null else ""], [true, P07AndreusRushRun.tx("pre") % [1, 5, 35]], "27 战前屏：×1 多削 5% 共 35%")
	var uses2 := run.skills.uses_of(O.AMBUSH)
	t.check(pre2.start_battle(), "不偷袭，直接开战")
	last = run.andreus_rush.get("last", {})
	t.eq([int(last.get("node", -1)), int(last.get("used", -1)), int(last.get("cleared", -1)), run.skills.uses_of(O.AMBUSH)], [MAGE, 0, 1, uses2], "进场没偷袭：记清掉、不用、不扣次")
	t.eq(_marks(run), {}, "图上没有记了")
	L4._free(g)
	Support.cleanup(PREFIX)


static func frame_without(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-08 A1 · 对照：无信出发但 6 级拿谈判 → 同样的路一笔不记，地图层不画，26 偷袭照 30%")
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	flow.pick_spawn(ENTRY)
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	t.check(_take(t, g, "01P2"), "6 级位拿谈判")
	for id in [16, 15]:
		_walk(t, flow, id)
	t.eq([run.andreus_rush, P07AndreusRushRun.view(run)], [{}, [] as Array[Dictionary]], "没有暗记账，图上不画")
	var map = g.base()
	t.eq(map.rush_layer().rows(), [] as Array[Dictionary], "地图层没有行")
	var pre = _pre(t, g, BERSERKER)
	if pre == null:
		L4._free(g)
		return
	t.check(pre.marks_line() == null, "偷袭键旁没有暗记那一行")
	var foe_hp: int = run.events.pending_battle_spec().max_hp
	t.eq(pre.ambush(), "", "偷袭")
	var fought: CombatantSpec = run.events.last_battle.get("enemy", null)
	t.eq(fought.max_hp if fought != null else -1, _hand(foe_hp, 30), "照原偷袭 30%%（%d → %d）" % [foe_hp, _hand(foe_hp, 30)])
	L4._free(g)
	Support.cleanup(PREFIX)


static func frame_cases(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-08 A1 · 随机点揭晓后按实际类型算、精英不吃记、换敌换型清记（构造：改点上的内容）、搜索遭遇与猎手打法不清也不用、换章新账")
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	flow.pick_spawn(ENTRY)
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	t.check(_take(t, g, P07AndreusRushRun.MARKS), "出生点上拿暗记")
	_walk(t, flow, 8)
	_walk(t, flow, 9)
	t.eq(_marks(run), {}, "8 搜索、9 事件：邻点 10 是精英、没有普通战斗点")
	_walk(t, flow, 19)
	var kind := O.type_of(run.map.get_node(19))
	var counts := kind != &"battle" and kind != &"elite" and kind != &"core" and not MapNodeTypes.STRUCTURAL.has(kind)
	t.eq([kind != &"random", _marks(run)], [true, {20: [19], 29: [19]} if counts else {}], "19 随机点踩上揭晓为 %s：按揭晓后的类型算" % kind)
	# 构造：把 29 上的敌人换掉 → 记清掉；把 20 的类型改成事件 → 记清掉
	var n29 := run.map.get_node(29)
	n29.content["enemy"] = "butcher"
	var n20 := run.map.get_node(20)
	n20.content["resolved_type"] = "event"
	t.eq(_marks(run), {}, "换敌、换型：这两处的记都清掉")
	var book: Array = run.andreus_rush["log"]
	t.check(book.any(func(r: Dictionary) -> bool: return int(r.get("cleared", -2)) == 29 and String(r.get("why", "")) == O.CLR_ENEMY)
		and book.any(func(r: Dictionary) -> bool: return int(r.get("cleared", -2)) == 20 and String(r.get("why", "")) == O.CLR_TYPE), "账里记下为什么清")
	n20.content.erase("resolved_type")
	# 搜索遭遇、猎手：在 26 上留两记后，用 26 的敌人打一场搜索遭遇 / 猎手打法（构造），记不动、也不用
	for id in [18, 17, 16, 15]:
		_walk(t, flow, id)
	t.eq(_marks(run).get(BERSERKER, []), [16, 15], "26 两记")
	var n26 := run.map.get_node(BERSERKER)
	for type in [&"search", HunterSystem.TYPE]:
		run.skills.armed.append(String(O.AMBUSH))
		run.events.fight_content(n26, type, n26.content.duplicate(true), null, 0)
		Support.settle(flow)
		t.eq([_marks(run).get(BERSERKER, []), int(run.andreus_rush["last"].get("node", -1))], [[16, 15], -1], "%s 打法：26 的记不动、不用" % type)
		run.skills.armed.clear()
	# 换章：账上写的章不是这一章 → 下次读就是新账
	run.andreus_rush["chapter"] = "another_chapter"
	t.eq([_marks(run), (P07AndreusRushRun.state(run)["seen"] as Array).size()], [{}, 0], "换章：旧记、到过的点都不带")
	L4._free(g)
	Support.cleanup(PREFIX)

## P04-5 返修（Codex c3d54b121 第 2 条）· A3 确定性：同一个搜索点、同一串操作跑两遍，第二遍在中间插入悬停（悬浮窗和构筑提示）、
## 取消（开试摆挪了又撤销、不确认）、重载（存档退出、换一个游戏场景读回再进这个点）和遭遇，对照之后的随机结果：
## 每次搜到的定义、词条、遭遇与否，以及之后那一场战斗和战利品。走真游戏场景和出发页（[code]p04_formal.gd[/code]）
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const PREFIX := "p04seq"


static func _line(inst: ItemInstance) -> String:
	return "%s%s" % [inst.def.id, JSON.stringify(ItemAffixes.of(inst).get("rolls", []))]


## 一次搜索的记录：第几次、搜到的（定义 + 词条，按定义排序，不含编号）、遭遇了谁
static func _record(session: SearchSession, res: Dictionary) -> String:
	var got: Array = session.last_new.map(func(i: ItemInstance) -> String: return _line(i))
	got.sort()
	var enc: Dictionary = res.get("encounter", {})
	return "第%d搜:%s%s" % [session.searches_done, ",".join(got), (" 遭遇 " + String(enc.get("enemy", "?"))) if not enc.is_empty() else ""]


## 悬停：对搜到的每一件和背包里的每一件生成悬浮窗正文与构筑提示（玩家把鼠标放上去时界面调的就是这两个）
static func _hover(run: RunState, list: Array) -> int:
	var n := 0
	for raw in list + run.board.items():
		var inst := raw as ItemInstance
		ItemTooltip.describe_full(inst, run.board)
		BuildTip.rows(inst, run.board, [] as Array[int], run.active_faith_id())
		n += 1
	return n


## 取消：开试摆、把背包里第一件非包的东西挪到地上，再撤销；不确认就关掉
static func _cancel(t: TestCase, run: RunState) -> void:
	var trial := Trial.new(run)
	var before := run.board.to_dict()
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if not run.board.acts_as_bag(inst.def):
			t.check(trial.move(inst.uid, inst.origin, inst.rotation, [] as Array[int], true), "试摆里挪了 %s" % inst.def.id)
			t.check(trial.undo(), "撤销")
			break
	t.eq(run.board.to_dict(), before, "没确认：背包原样")


## 每打完一场记一行（搜索遭遇的那一场也记）
static func _watch(run: RunState, out: Array[String]) -> void:
	run.events.battle_finished.connect(func(n: MapNode, res: BattleResult, won: bool):
		out.append("战斗 %d:%s %.1f 秒" % [n.id, "胜" if won else "负", res.duration_sec()]))


## 跑一遍：出发 → 出生点 → 搜索点，连搜 [param times] 次；[param noisy] 时第一次搜完插入悬停、取消、重载，
## 重载后从事件屏再进这个点接着搜。之后走最近的战斗点，记战斗和战利品。返回记录
static func play(t: TestCase, root: Window, route: Dictionary, times: int, noisy: bool) -> Array[String]:
	var out: Array[String] = []
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	var run := Formal.depart(g, int(route["seed"]))
	if run == null:
		g.free()
		return out
	flow.pick_spawn(int(route["entry"]))
	flow.step_to(int(route["node"]))
	var node_id := int(route["node"])
	_watch(run, out)
	flow.choose_event(0)     # 事件屏「搜索」= 开会话并搜第一次
	var session := run.events.current_search
	if session == null:
		g.free()
		return out
	out.append(_record(session, {"encounter": session.encounter}))
	for raw in session.last_new:
		flow.seen_loot[(raw as ItemInstance).uid] = true
	if noisy:
		t.check(_hover(run, session.last_new) > 0, "悬停：搜到的和背包里的都看过")
		_cancel(t, run)
		t.check(flow.close_search(), "关掉搜索屏（亮过的落到地上）→ 事件屏「再搜 / 走」")
		t.eq(flow.screen, GameFlow.Screen.EVENT, "停在「再搜 / 走」")
		t.check(flow.save_and_quit(), "就在这一屏存档退出")
		g.free()
		g = Formal.game(root, PREFIX, true)
		flow = g.flow
		t.check(flow.continue_run(), "换场景读回")
		run = flow.run
		_watch(run, out)
		t.eq(run.travel.current_id, node_id, "还站在这个搜索点")
		t.eq(flow.screen, GameFlow.Screen.EVENT, "读回来还是「再搜 / 走」")
		t.check(flow.choose_event(0), "选「再搜」")
		session = run.events.current_search
		t.not_null(session, "重载后接着搜同一个点")
		if session == null:
			g.free()
			return out
		out.append(_record(session, {"encounter": session.encounter}))     # 「再搜」那一下已经搜了第二次
		for raw in session.last_new:
			flow.seen_loot[(raw as ItemInstance).uid] = true
	while session != null and session.active and session.searches_done < times and session.can_search():
		var res := session.search()
		out.append(_record(session, res))
		for raw in session.last_new:
			flow.seen_loot[(raw as ItemInstance).uid] = true
		if noisy:
			_hover(run, session.last_new)
	if session != null and not session.encounter.is_empty():
		t.eq(session.last_new.size(), 0, "遭遇的那一次没有东西")
	if noisy and flow.screen == GameFlow.Screen.PREBATTLE:
		# 遭遇：战前准备屏上再悬停、存档退出、换场景读回，再开打
		_hover(run, [])
		t.check(flow.save_and_quit(), "遭遇的战前准备屏上存档退出")
		g.free()
		g = Formal.game(root, PREFIX, true)
		flow = g.flow
		t.check(flow.continue_run(), "读回")
		run = flow.run
		_watch(run, out)
		t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "读回来还是这场遭遇的战前准备")
		session = run.events.current_search
	if session != null and session.active:
		session.leave()
	Support.settle(flow)
	var battle := Loop._nearest(run, &"battle")
	if battle >= 0:
		Support.walk_to(flow, battle, GameFlow.Screen.LOOT)
		if run.pending_loot != null:
			var loot: Array = run.pending_loot.items().map(func(i: ItemInstance) -> String: return _line(i))
			loot.sort()
			out.append("战利品:" + ",".join(loot))
	g.free()
	Support.cleanup(PREFIX)
	return out


const ROUTES := [{"seed": 16, "entry": 7, "node": 16}, {"seed": 10, "entry": 6, "node": 5}, {"seed": 38, "entry": 4, "node": 13}]


static func frame_same_node_interleaved(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A3 同一个搜索点：第一次搜完插入悬停、取消、关屏、在「再搜 / 走」上存档读档，遭遇时在战前准备屏再存档读档；之后每次搜到的定义、词条、遭遇，下一场战斗和战利品，都和连着搜的那一遍一样。换三个种子")
	for route in ROUTES:
		var plain := play(t, root, route, 3, false)
		var noisy := play(t, root, route, 3, true)
		print("[p04-seq] 种子 %d 点 %d 连着搜：%s" % [int(route["seed"]), int(route["node"]), plain])
		print("[p04-seq] 种子 %d 点 %d 插入后：%s" % [int(route["seed"]), int(route["node"]), noisy])
		t.check(plain.size() >= 3, "种子 %d：有记录（%d 条）" % [int(route["seed"]), plain.size()])
		t.eq(noisy, plain, "种子 %d：插入悬停、取消、重载、遭遇后逐条一样" % int(route["seed"]))

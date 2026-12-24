## P07-L1-10 正式流程（Godot 4.7.1，安德烈乌斯 7×6，种子 38，候选开关开，出发页奉蛮神）：
## 依次打图上的战斗，直到有一场真实受伤得了至少两层怒气、写了压怒线索 → 本局记下（和战记那条一致，战记写出来）→
## 普通选牌框下附「压怒」（复述那一笔、按它说清立即少几层与何时回来）→ 跳过：三张牌不变、局内随机流不动、同一时机重开不再弹 →
## 读档后下一次普通选牌再附 → 接受：本趟有效、存盘；之后的一场不再放线索规则、接上压怒（A2），战记写压下 / 生效，记下这一场的账
## → 改信离开蛮神：试用作废、不再附。另：万神院蛮神那一行（账号已发现才有，开关写账号）；开着偏好的下一趟直接「选用」。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Clue := preload("res://core/run/p07/p07_brute_delay_run_clue.gd")
const PREFIX := "p07_brute_delay_run"
const BRUTE := &"brute"
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")


## 打一处还没去过的战斗点（普通战斗先，其次精英），返回进战斗屏的载荷
static func _battle(g: Node, flow: GameFlow, run: RunState) -> Dictionary:
	var node: MapNode = null
	for kind in [&"battle", &"elite"]:
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if node == null and n.type == kind and not n.is_visited() and EnemyKit.has_enemy(n.content):
				node = n
	if node == null:
		return {}
	var payload := {}
	var grab := func(sc: int, p: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	run.events.fight_content(node, node.type, node.content)
	flow._flush()
	flow.screen_changed.disconnect(grab)
	var screen = g.overlay()
	if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
		screen.view().skip_to_end()
	return payload


static func _to_normal_pick(lv: LevelModule) -> void:
	var guard := 0
	while lv.pending() > 0 and P07SunRun.window_of(lv) == "" and guard < 10:
		guard += 1
		lv.pick(0)
	guard = 0
	while lv.pending() <= 0 and guard < 400:
		guard += 1
		lv.gain(5.0, &"test")


## 此刻编出来的本方有没有线索规则（前后两条）
static func _clue_rules(run: RunState) -> int:
	var n := 0
	for r in run.compile_player(true).set_rules:
		if Clue.of(r) != null:
			n += 1
	return n


## 此刻编出来的本方有没有压怒那两条
static func _delay_rules(run: RunState) -> int:
	var n := 0
	for r in run.compile_player(true).set_rules:
		if P07BruteDelayEffect.of(r) != null:
			n += 1
	return n


## 这一场压下那条写的暂存到几秒
static func _due(r: BattleResult) -> int:
	for row in P07BruteDelay.lines_of(r.log if r != null else []):
		if String(row["act"]) == "split":
			return int(row["due"])
	return -1


static func _disk(flow: GameFlow) -> Dictionary:
	var disk := JSON.parse_string(FileAccess.get_file_as_string(flow.save_path)) as Dictionary
	return ((disk.get("run", disk) as Dictionary).get("brute_delay_run", {}) as Dictionary) if disk != null else {}


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-10 · 正式背包：奉蛮神 → 实战写压怒线索 → 选牌附「压怒」说清少几层、何时回来 → 跳过不重弹 → 读档再附 → 接受存盘、线索规则撤下 → 改信作废")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true
	t.check(Formal.open_temple(flow, BRUTE), "蛮神神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, BRUTE)
	t.not_null(run, "出发奉蛮神")
	if run == null:
		R._free(g)
		return
	t.eq([run.active_faith_id(), run.brute_delay_run.get("run_key", ""), run.brute_delay_run.get("faith", ""), run.brute_delay_run.get("clue", null)],
		[BRUTE, run.run_id, "brute", {}], "候选开关开着：出发建了本局状态")
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点 %d" % R.ROUTE["entry"])
	t.eq(_clue_rules(run), 2, "还没接受：编出来的本方怒气规则前后各一条线索规则")
	# 测试控制：起手生命扛不住连打几场；只把生命上限调到 10000（怒气按失去的生命计层，不受上限影响）。出手、得层、记录都不碰
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	var clue := {}
	var fought := 0
	var result: BattleResult = null
	while clue.is_empty() and fought < 4:
		fought += 1
		var p := _battle(g, flow, run)
		if p.is_empty():
			break
		result = p.get("result", null)
		clue = P07BruteDelayRun.clue_in(result)
		Support.settle(flow)
	t.check(not clue.is_empty(), "第 %d 场真实战斗写了压怒线索" % fought)
	if clue.is_empty() or run.is_over():
		R._free(g)
		return
	t.check(int(clue["n"]) >= 2 and int(clue["amount"]) > 0 and String(clue["src"]) in ["hit", "dot"], "那一笔：真实失去生命、至少两层（%d 层）" % int(clue["n"]))
	var kept: Dictionary = run.brute_delay_run["clue"]
	t.eq([kept.get("n"), kept.get("end"), kept.get("dur"), kept.get("hits"), int(run.brute_delay_run["clues"])],
		[int(clue["n"]), int(clue["end"]), int(clue["dur"]), (clue["hits"] as Array).size(), 1], "本局记下的和那场战记里那条一致")
	var head := P07BruteDelayRunText.tx("clue_log") % [P07BruteDelayRunText.tx("src_hit" if String(clue["src"]) == "hit" else "src_dot"),
		P07BruteDelayRunText.num(int(clue["amount"])), int(clue["n"]), P07BruteDelayRunText.num(int(clue["end"]))]
	var said := ""
	for l in BattleNarrator.lines(result, ["a", "b"], [CombatantSpec.item_names(null, flow.items), {}]):
		if BattleNarrator.plain(l).contains(head):
			said = BattleNarrator.plain(l)
	t.check(said != "", "战记里写出来：%s" % said)
	var map = g.base()
	var lv := LevelModule.of(run)
	_to_normal_pick(lv)
	t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
	var box: P07BruteDelayRunBox = map.brute_delay_run_box()
	t.not_null(box, "选牌框下附「压怒」")
	var offer_before := lv.offer()
	var rng_before := run.rng.to_dict()
	if box != null:
		var clue_l := box.find_child("BruteClue", true, false) as Label
		t.eq(clue_l.text if clue_l != null else "", P07BruteDelayRun.tx("clue") % P07BruteDelayRun.clue_line(kept), "复述上次见到的那一笔")
		var pv := box.find_child("BrutePreview", true, false) as Label
		var parts := P07BruteDelay.split(int(kept["n"]))
		t.eq(pv.text if pv != null else "", P07BruteDelayRun.tx("preview") % [int(parts["later"]), int(parts["now"]), int(parts["later"]),
			P07BruteDelayRunText.num(int(P07BruteDelay.times_of(0, int(kept["dur"]))["due"])), P07BruteDelayRunText.num(int(kept["dur"]))], "按那一笔：立即少几层、几秒后回来、再持续多久")
		box.answer(false)
	t.eq(lv.offer(), offer_before, "跳过：三张牌不变")
	t.eq(run.rng.to_dict(), rng_before, "附压怒、跳过不动局内随机流")
	t.check(not P07BruteDelayRun.active(run), "跳过不消耗、不生效")
	map.close_level_pick()
	map.show_level_pick()
	t.is_null(map.brute_delay_run_box(), "同一时机重开：不再弹")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	# 存读：落盘的那份读回来一样
	flow.save()
	t.eq(P07BruteDelayRun.load_state(_disk(flow)), run.brute_delay_run, "存盘的压怒状态读回一致")
	_to_normal_pick(lv)
	map.show_level_pick()
	box = map.brute_delay_run_box()
	t.not_null(box, "下一次普通选牌：再附")
	if box != null:
		box.answer(true)
	t.check(P07BruteDelayRun.active(run), "接受：本趟有效")
	t.eq(String(_disk(flow).get("trial_run", "")), run.run_id, "接受即存盘")
	t.eq(_clue_rules(run), 0, "接受后：不再放线索规则")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	t.eq(_delay_rules(run), 2, "接受后：怒气规则前后接压怒两条")
	# A2：接受后的下一场真实战斗
	var p2 := _battle(g, flow, run)
	var r2: BattleResult = p2.get("result", null)
	var acc := P07BruteDelayRun.account(r2)
	t.check(not acc.is_empty() and int(acc["later"]) >= 1, "接受后的一场：第一笔合格怒气压下 %s 层" % acc.get("later", 0))
	var last: Dictionary = run.brute_delay_run["last"]
	t.eq([last.get("n"), last.get("later"), last.get("entered"), last.get("found")], [acc.get("n"), acc.get("later"), acc.get("entered"), acc.get("found")], "记下这一场的账")
	var lines: Array[String] = []
	for l in BattleNarrator.lines(r2, ["a", "b"], [CombatantSpec.item_names(null, flow.items), {}]):
		lines.append(BattleNarrator.plain(l))
	t.check(lines.any(func(x: String) -> bool: return x.ends_with(P07BruteDelayRunText.tx("split") % [int(acc["n"]), int(acc["now"]), int(acc["later"]), P07BruteDelayRunText.num(_due(r2))])), "战记写压下")
	if bool(acc["entered"]):
		t.check(lines.any(func(x: String) -> bool: return x.ends_with(P07BruteDelayRunText.tx("enter") % int(acc["later"]))), "战记写暂存的生效")
	t.eq(bool(run.brute_delay_run["discovered"]), bool(acc["found"]), "发现只照这一场的账（起手没有按层增伤的牌 = 不算）")
	Support.settle(flow)
	t.eq(run.select_faith(&"sun"), "", "地图上改奉日神")
	t.check(not P07BruteDelayRun.active(run) and String(run.brute_delay_run["trial_run"]) == "", "改信离开蛮神：本趟试用作废")
	_to_normal_pick(lv)
	map.show_level_pick()
	t.is_null(map.brute_delay_run_box(), "不奉蛮神：不附")
	map.close_level_pick()
	R._free(g)


static func frame_pantheon(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-10 · 万神院：账号没发现不显示蛮神那一行；发现后显示「已发现【压怒】」+ 开关，开关写账号并落盘；开着偏好的下一趟直接「选用」")
	var g := Formal.game(root, PREFIX + "_pan")
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true
	var panel = PantheonPanelScript.new()
	panel.setup(flow, PantheonPanelScript.VIEW)
	root.add_child(panel)
	t.check(panel.find_child("BruteMemory", true, false) == null, "没发现：没有那一行")
	panel.free()
	flow.meta.brute_share = {"discovered": true, "prefer": false}     # 测试控制：账号已发现（发现的来路在核心测试里）
	panel = PantheonPanelScript.new()
	panel.setup(flow, PantheonPanelScript.VIEW)
	root.add_child(panel)
	var row := panel.find_child("BruteMemory", true, false)
	t.not_null(row, "发现后：有那一行")
	if row != null:
		t.eq((row.find_child("Known", true, false) as Label).text, P07BruteDelayRun.tx("known"), "「已发现【压怒】」")
	t.check(panel.set_brute_memory(true) and P07BruteDelayRun.prefer(flow.meta), "打开：账号记偏好")
	var back := MetaSave.read(flow.items, flow.meta_path)
	t.eq(back.brute_share if back != null else {}, {"discovered": true, "prefer": true}, "落盘")
	panel.free()
	t.check(Formal.open_temple(flow, BRUTE), "蛮神神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, BRUTE)
	if run == null:
		t.check(false, "出发奉蛮神")
		R._free(g)
		return
	t.check(P07BruteDelayRun.preferred(run) and (run.brute_delay_run["clue"] as Dictionary).is_empty(), "下一趟开局拍下偏好，还没见过线索")
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点")
	var map = g.base()
	_to_normal_pick(LevelModule.of(run))
	map.show_level_pick()
	var box: P07BruteDelayRunBox = map.brute_delay_run_box()
	t.not_null(box, "第一次普通选牌直接附")
	if box != null:
		t.eq((box.find_child("BruteTitle", true, false) as Label).text, P07BruteDelayRun.tx("title_again"), "写「选用【压怒】」")
		t.eq((box.find_child("BruteAccept", true, false) as Button).text, P07BruteDelayRun.tx("use"), "键是「选用」")
		t.is_null(box.find_child("BrutePreview", true, false), "没见过线索：不编造「少几层」")
		box.answer(true)
	t.check(P07BruteDelayRun.active(run), "选用：本趟有效")
	map.close_level_pick()
	_pick_after_box_gone(t, map, LevelModule.of(run))
	R._free(g)


## 清单第 12 条：选牌框下附的那块先没了，再选牌 —— 不留抓着已释放节点的回调；还在时照旧跟着收，只收一次
static func _pick_after_box_gone(t: TestCase, map: Object, lv: LevelModule) -> void:
	var before := lv.picked.get_connections().size()
	var gone := Control.new()
	map._close_on_pick(lv, gone)
	t.eq(lv.picked.get_connections().size(), before + 1, "接上了")
	gone.free()
	t.eq(lv.picked.get_connections().size(), before, "那块先没了：跟着断开")
	var box := Control.new()
	map.add_child(box)
	map._close_on_pick(lv, box)
	lv.picked.emit(&"")
	t.check(box.is_queued_for_deletion(), "选完牌：那块跟着收")
	t.eq(box.get_incoming_connections().filter(func(c: Dictionary) -> bool: return (c["signal"] as Signal).get_name() == &"picked").size(), 0, "只收一次")

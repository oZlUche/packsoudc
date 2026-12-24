## P07-L1-05 正式流程（Godot 4.7.1，安德烈乌斯 7×6，种子 38，候选开关开，出发页奉日神）：
## 依次打图上的普通战斗，直到有一场写了昼夜线索 → 本局记下（和战记那条一致）→ 普通选牌框下附「借明」（复述线索）→
## 跳过：三张牌不变、同一时机重开不再弹 → 下一次接受 → 走到下一处战斗点的战前屏：多一枚「借明」键，弹选择（列背包里的武器）→
## 确认（存盘、键上写那件）→ 开战：日神后面接借明，战记里有让出 / 取回 / 作废，打完锁定清掉、记下这一场的账。
## 另：万神院日神那一行（账号已发现才有，开关写账号）；选择面板（含混原因、不能接收的灰着）。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_sun_run"
const SUN := &"sun"
## 种子 38：兑现之后去的短战（白昼就打完）
const SHORT_NODE := 27
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")


static func _clue_of(r: BattleResult) -> Dictionary:
	if r == null:
		return {}
	for raw in r.log:
		var e := raw as BattleEvent
		if e.side == 0 and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07SunRunText.CLUE_KEY:
			return e.payload
	return {}


static func _next_battle(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id):
			if best < 0 or int(dist[id]) < int(dist[best]):
				best = id
	return best


## 打一处还没去过的精英点（起手装备打普通战斗不到 6 秒就结束，进不了黑夜；精英点打得久），没有就打普通战斗点
static func _battle(g: Node, flow: GameFlow, run: RunState) -> Dictionary:
	var node: MapNode = null
	for kind in [&"elite", &"battle"]:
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


## 下一处还没去过、有敌人的 [param kind] 点（离当前最近的）
static func _next_of(run: RunState, kind: StringName) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == kind and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id):
			if best < 0 or int(dist[id]) < int(dist[best]):
				best = id
	return best


## 战前屏开战（已确认 [param chosen]），返回这一场借明的账；核对接上了、接收的是那件、打完清锁定
static func _go(t: TestCase, flow: GameFlow, pre, chosen: int, tag: String) -> Dictionary:
	var payload := {}
	var grab := func(sc: int, p: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	t.check(pre.start_battle(), "%s：开战" % tag)
	flow.screen_changed.disconnect(grab)
	var res: BattleResult = payload.get("result", null)
	var lines := P07SunCarry.lines_of(res.log) if res != null else []
	t.check(not lines.is_empty() and String(lines[0]["act"]) == "open" and int(lines[0]["recv"]) == chosen, "%s：日神后面接了借明，接收的是选的那件" % tag)
	var dry: bool = bool(lines[0].get("dry", true)) if not lines.is_empty() else true
	t.eq(dry, not P07SunRun.LIVE, "%s：实打" % tag)
	var acc := P07SunCarry.account(lines)
	t.check(int(acc["given"]) == int(acc["cashed"]) + int(acc["lapsed"]), "%s：让出的 = 取回的 + 作废的（%s / %s / %s）" % [tag, acc["given"], acc["cashed"], acc["lapsed"]])
	var run := flow.run
	t.eq([run.sun_run["plan"], run.sun_run["armed"]], [{}, {}], "%s：打完，定的与锁定都清掉" % tag)
	return acc


static func _to_normal_pick(lv: LevelModule) -> void:
	var guard := 0
	while lv.pending() > 0 and P07SunRun.window_of(lv) == "" and guard < 10:
		guard += 1
		lv.pick(0)
	guard = 0
	while lv.pending() <= 0 and guard < 400:
		guard += 1
		lv.gain(5.0, &"test")


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-05 · 正式背包：奉日神 → 实战写昼夜线索 → 选牌附「借明」→ 跳过不重弹 → 下次接受 → 战前屏选武器确认 → 普通点夜里取回、记发现 → 短战一笔未兑现")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true
	t.check(Formal.open_temple(flow, SUN), "日神神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, SUN)
	t.not_null(run, "出发奉日神")
	if run == null:
		R._free(g)
		return
	t.eq([run.active_faith_id(), run.sun_run.get("run_key", ""), run.sun_run.get("faith", ""), run.sun_run.get("clue", null)], [SUN, run.run_id, "sun", {}], "候选开关开着：出发建了本局状态")
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点 %d" % R.ROUTE["entry"])
	# 测试控制：先打精英点，起手生命扛不住就倒；只把生命上限调到 10000，让战斗打进黑夜。昼夜、出手、记录都不碰
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	for id in run.map.node_ids():     # FOE-EVEN-01 把对手的生命压下来了：对手也抬一倍，不然没到黑夜就打完
		var n := run.map.get_node(id)
		if id != SHORT_NODE and EnemyKit.has_enemy(n.content):
			n.content[EnemyKit.HP_MULT] = float(n.content.get(EnemyKit.HP_MULT, 1.0)) * 2.0
	var clue := {}
	var fought := 0
	var result: BattleResult = null
	while clue.is_empty() and fought < 4:
		fought += 1
		var p := _battle(g, flow, run)
		if p.is_empty():
			break
		result = p.get("result", null)
		clue = _clue_of(result)
		Support.settle(flow)
	t.check(not clue.is_empty(), "第 %d 场真实战斗写了昼夜线索" % fought)
	if clue.is_empty() or run.is_over():
		R._free(g)
		return
	var kept: Dictionary = run.sun_run["clue"]
	t.eq([kept.get("day_uid", 0), kept.get("night_uid", 0), int(run.sun_run["clues"])], [clue["day_uid"], clue["night_uid"], 1], "本局记下的线索和那场战记里那条一致")
	var said := false
	for l in BattleNarrator.lines(result, ["a", "b"], [CombatantSpec.item_names(null, flow.items), {}]):
		said = said or BattleNarrator.plain(l).contains(P07SunRunText.tx("clue_log").get_slice("%s", 0))
	t.check(said, "战记里写出来")
	var map = g.base()
	var lv := LevelModule.of(run)
	_to_normal_pick(lv)
	t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
	var box: P07SunRunBox = map.sun_run_box()
	t.not_null(box, "选牌框下附「借明」")
	var offer_before := lv.offer()
	var rng_before := run.rng.to_dict()
	if box != null:
		var clue_l := box.find_child("SunClue", true, false) as Label
		t.eq(clue_l.text if clue_l != null else "", P07SunRun.tx("clue") % P07SunRun.clue_line(kept), "复述上次见到的线索")
		t.eq((box.find_child("SunTitle", true, false) as Label).text, P07SunRun.tx("title"), "第一次：可以试用")
		box.answer(false)
	t.eq(lv.offer(), offer_before, "跳过：三张牌不变")
	t.eq(run.rng.to_dict(), rng_before, "附借明、跳过不动局内随机流")
	map.close_level_pick()
	map.show_level_pick()
	t.is_null(map.sun_run_box(), "同一时机重开：不再弹")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	_to_normal_pick(lv)
	map.show_level_pick()
	box = map.sun_run_box()
	t.not_null(box, "下一次普通选牌：再附")
	if box != null:
		box.answer(true)
	t.check(P07SunRun.active(run), "接受：本趟有效")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	Support.settle(flow)
	var target := _next_battle(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到下一处战斗点 %d" % target)
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "到了战前屏")
		R._free(g)
		return
	t.not_null(pre.sun_button(), "多一枚「借明」键")
	var before_state := JSON.stringify(run.to_dict())
	var pick: P07SunRunPick = pre.open_sun_pick()
	t.not_null(pick, "弹选择")
	if pick == null:
		R._free(g)
		return
	var rec := P07SunRun.receivers(run)
	t.eq(rec["why"], "", "这一场昼夜对照不含混")
	t.eq(pick.find_children("SunWeapon_*", "Button", true, false).size(), (rec["rows"] as Array).size(), "背包里的武器一件一键")
	t.eq(JSON.stringify(run.to_dict()), before_state, "打开选择不改局内状态")
	var ok := pick.find_child("SunConfirm", true, false) as Button
	t.check(ok != null and not ok.disabled, "「确认借明」可以按")
	if ok != null:
		ok.pressed.emit()
	var chosen := int(P07SunRun.plan_now(run).get("uid", 0))
	t.eq(chosen, pick.chosen, "确认：绑在这一场")
	t.eq(pre.sun_button().text, P07SunRun.tx("key_set") % String(P07SunRun.plan_now(run).get("name", "")), "战前屏的键写上那件")
	var disk := JSON.parse_string(FileAccess.get_file_as_string(flow.save_path)) as Dictionary
	t.eq(int(((disk.get("run", disk) as Dictionary).get("sun_run", {}) as Dictionary).get("plan", {}).get("uid", 0)) if disk != null else 0, chosen, "确认即存盘")
	pre.close_sun_pick()
	var acc2 := _go(t, flow, pre, chosen, "兑现路线（普通战斗点 %d）" % target)
	t.check(int(acc2.get("cashed", 0)) > 0 and int(acc2.get("gain", 0)) > 0 and bool(acc2.get("sure", false)), "夜里取回、目标确实多损失")
	t.check(bool(run.sun_run["discovered"]) and String(run.sun_run["found"]) != "", "兑现：记发现")
	var last: Dictionary = run.sun_run["last"]
	t.eq([last.get("given", -1), last.get("cashed", -1), last.get("gain", -1)], [acc2["given"], acc2["cashed"], acc2["gain"]], "记下这一场的账（战前屏「上一场」那一句照它写）")
	Support.settle(flow)
	# 未兑现路线：短战，白昼让出后没进黑夜就打完
	t.check(Support.walk_to(flow, SHORT_NODE, GameFlow.Screen.PREBATTLE), "走到战斗点 %d" % SHORT_NODE)
	pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE or run.is_over():
		t.check(false, "到了战斗点 %d 的战前屏" % SHORT_NODE)
		R._free(g)
		return
	pick = pre.open_sun_pick()
	t.check(pick != null and pick.find_child("SunLast", true, false) != null, "战前屏写上一场的账")
	(pick.find_child("SunConfirm", true, false) as Button).pressed.emit()
	chosen = int(P07SunRun.plan_now(run).get("uid", 0))
	pre.close_sun_pick()
	var acc := _go(t, flow, pre, chosen, "未兑现路线（战斗点 %d）" % SHORT_NODE)
	t.check(int(acc.get("given", 0)) > 0 and int(acc.get("cashed", -1)) == 0 and int(acc.get("lapsed", 0)) == int(acc.get("given", 0)), "白昼让出了，没进黑夜就打完：一笔未兑现，作废")
	t.check(bool(run.sun_run["discovered"]) and int((run.sun_run["last"] as Dictionary).get("cashed", -1)) == 0, "未兑现这一场不改已有发现、账照这一场")
	R._free(g)


static func frame_pick_panel(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-05 · 选择面板：能接收的才能选、不能的灰着写原因；确认 → 已定、取消；含混的一场只写原因；收起")
	var was := UiText.lang
	UiText.lang = "zh"
	var data := {"why": "", "basic": 15.0, "rows": [{"uid": 3, "name": "盾", "label": "盾", "why": "receiver_gone"}, {"uid": 5, "name": "长剑", "label": "长剑（1 行 2 列）", "why": ""}, {"uid": 7, "name": "短剑", "label": "短剑", "why": ""}]}
	var pick := P07SunRunPick.new(data)
	root.add_child(pick)
	t.eq(pick.current, 5, "默认第一件能选的")
	t.eq((pick.find_child("SunPlanLead", true, false) as Label).text, "选一件这一战能在夜里出手的武器。白昼让出 15% 增伤，等它在夜里打中。", "说明一句")
	var shield := pick.find_child("SunWeapon_3", true, false) as Button
	t.check(shield != null and shield.disabled and shield.tooltip_text == "选的不是这一战自己出手的武器。", "不能接收的灰着、悬停写原因")
	(pick.find_child("SunWeapon_7", true, false) as Button).pressed.emit()
	t.eq(pick.current, 7, "换一件")
	var sent := [0]
	pick.submitted.connect(func(x: int) -> void: sent[0] = x)
	(pick.find_child("SunConfirm", true, false) as Button).pressed.emit()
	t.eq(sent[0], 7, "确认：交出那件")
	t.eq((pick.find_child("SunSet", true, false) as Label).text, "这一场已定：短剑 在夜里取回。开战时锁定。", "写明这一场已定")
	t.check(pick.find_children("SunWeapon_*", "Button", true, false).all(func(b: Button) -> bool: return b.disabled), "定了：先取消再换")
	var gone := [false]
	pick.cancelled.connect(func() -> void: gone[0] = true)
	(pick.find_child("SunCancel", true, false) as Button).pressed.emit()
	t.check(gone[0] and pick.chosen == 0 and pick.find_child("SunConfirm", true, false) != null, "取消：回到能确认")
	var shut := [false]
	pick.closed.connect(func() -> void: shut[0] = true)
	(pick.find_child("SunClose", true, false) as Button).pressed.emit()
	t.check(shut[0], "「收起」")
	pick.free()
	var murky := P07SunRunPick.new({"why": "overlap", "basic": 15.0, "rows": data["rows"]})
	root.add_child(murky)
	t.eq((murky.find_child("SunClosed", true, false) as Label).text, "这一场有时同时算白昼和黑夜。", "含混：只写原因")
	t.is_null(murky.find_child("SunConfirm", true, false), "含混：不给确认")
	murky.free()
	var empty := P07SunRunPick.new({"why": "", "basic": 15.0, "rows": [data["rows"][0]]})
	root.add_child(empty)
	t.not_null(empty.find_child("SunNone", true, false), "没有能接收的：写照原路")
	t.is_null(empty.find_child("SunConfirm", true, false), "没有能接收的：不给确认")
	empty.free()
	UiText.lang = was


static func frame_pantheon(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-05 · 万神院：账号没发现不显示日神那一行；发现后显示「已发现【借明】」+ 开关，开关写账号并落盘")
	var g := Formal.game(root, PREFIX + "_pan")
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true
	var panel = PantheonPanelScript.new()
	panel.setup(flow, PantheonPanelScript.VIEW)
	root.add_child(panel)
	t.check(panel.find_child("SunMemory", true, false) == null, "没发现：没有那一行")
	panel.free()
	flow.meta.sun_share = {"discovered": true, "prefer": false}
	panel = PantheonPanelScript.new()
	panel.setup(flow, PantheonPanelScript.VIEW)
	root.add_child(panel)
	var row := panel.find_child("SunMemory", true, false)
	t.not_null(row, "发现后：有那一行")
	if row != null:
		t.eq((row.find_child("Known", true, false) as Label).text, P07SunRun.tx("known"), "「已发现【借明】」")
	t.check(panel.set_sun_memory(true) and P07SunRun.prefer(flow.meta), "打开：账号记偏好")
	var back := MetaSave.read(flow.items, flow.meta_path)
	t.eq(back.sun_share if back != null else {}, {"discovered": true, "prefer": true}, "落盘")
	panel.free()
	R._free(g)

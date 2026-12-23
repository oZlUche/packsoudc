## P07-L1-12 正式流程（Godot 4.7.1，安德烈乌斯 7×6，种子 38，候选开关开，出发页奉技巧）：
## 依次打图上的战斗，直到有一场叠过连击且两把不同武器各自自主出手 → 本局记下线索 → 普通选牌附「让手」（复述两件与连击）→
## 跳过：三张牌不变、局内随机流不动、同一时机重开不再弹 → 读档后下一次普通选牌再附 → 接受：本趟有效、存盘 →
## 下一场战前屏多「让手」键：列武器的格位、出手顺序、耗耐力与冷却；同一件、后面的让给前面的都拒绝并写原因；换方向、定下（存盘）、
## 取消；同名的另一件换上原位不沿用、挪位置不沿用 → 改信离开技巧：试用与计划作废、战前屏没有键。
## A2：定「匕首（4, 0）让给 匕首（5, 1）」开打 —— 真实装备（满耐力）：0.6 秒两件同刻就绪但耐力够两件，不让、不发现，战记写原因；
## 测试控制只把耐力上限调到 10（冷却一律不动）：真的让出、接手实付并自主出手 → 本局发现 → 战败结算记进账号 → 万神院一行与偏好（只建议）。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_skill_yield_run"
const SKILL := &"skill"
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
## A2 正式路线的那一对（战前屏按出手顺序的行号）：匕首（4, 0）让给 匕首（5, 1）
const PAIR := [1, 3]
## A2 测试控制：耐力上限（冷却不动）
const CONTROL_STAMINA := 10.0


## 打一处还没去过的战斗点（普通战斗先，其次精英），返回进战斗屏的载荷
static func _battle(_g: Node, flow: GameFlow, run: RunState) -> Dictionary:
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
	# 不在这里把战斗屏放到底：技巧的连击机制事件在战记里没有对应文字（已报修复区），放到底会刷格式错误；结算不靠战斗屏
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


static func _disk(flow: GameFlow) -> Dictionary:
	var disk := JSON.parse_string(FileAccess.get_file_as_string(flow.save_path)) as Dictionary
	return ((disk.get("run", disk) as Dictionary).get("skill_yield_run", {}) as Dictionary) if disk != null else {}


## 走到离得最近的、还没去过的战斗点的战前屏。返回战前屏（没走到 = null）
static func walk_to_prebattle(g: Node, flow: GameFlow) -> Variant:
	var run := flow.run
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	if best < 0 or not Support.walk_to(flow, best, GameFlow.Screen.PREBATTLE):
		return null
	var pre = g.overlay()
	return pre if pre != null and pre.screen == GameFlow.Screen.PREBATTLE else null


## 出发奉技巧、走到出生点，打到写出线索为止：{g, flow, run, clue, fought}（出发失败 = 空）
static func depart_to_clue(t: TestCase, root: Window, prefix: String = PREFIX, lang: String = "") -> Dictionary:
	var g := Formal.game(root, prefix)
	if lang != "":
		UiText.lang = lang     # 截图工具：中英文（游戏一建好就按设置文件设回默认语言）
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	t.check(Formal.open_temple(flow, SKILL), "技巧神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, SKILL)
	t.not_null(run, "出发奉技巧")
	if run == null:
		R._free(g)
		return {}
	t.eq([run.active_faith_id(), run.skill_yield_run.get("run_key", ""), run.skill_yield_run.get("clue", null)], [SKILL, run.run_id, {}], "候选开关开着：出发建了本局状态")
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点 %d" % R.ROUTE["entry"])
	# 测试控制：只把生命上限调到 10000，为连打几场；出手、耐力、连击都不碰
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	var clue := {}
	var fought := 0
	var result: BattleResult = null
	while clue.is_empty() and fought < 4 and not run.is_over():
		fought += 1
		var p := _battle(g, flow, run)
		if p.is_empty():
			break
		result = p.get("result", null)
		Support.settle(flow)
		clue = run.skill_yield_run.get("clue", {})
	return {"g": g, "flow": flow, "run": run, "clue": clue, "result": result, "fought": fought}


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-12 · 正式背包：奉技巧 → 实战记下两件武器与连击 → 选牌附「让手」→ 跳过不重弹 → 读档再附 → 接受存盘 → 改信作废")
	var s := depart_to_clue(t, root)
	if s.is_empty():
		return
	var g: Node = s["g"]
	var flow: GameFlow = s["flow"]
	var run: RunState = s["run"]
	var clue: Dictionary = s["clue"]
	t.check(not clue.is_empty(), "第 %d 场真实战斗记下了让手线索" % int(s["fought"]))
	if clue.is_empty() or run.is_over():
		R._free(g)
		return
	var res: BattleResult = s["result"]
	var me := CombatantRuntime.from_spec(run.compile_player(true), 0)
	var again := P07SkillYieldRun.clue_of(res, func(uid: int) -> bool: return SkillMomentum.is_weapon(me, uid))
	t.eq([clue["a"]["uid"], clue["a"]["fires"], clue["b"]["uid"], clue["b"]["fires"], clue["combo"]],
		[again.get("a", {}).get("uid"), again.get("a", {}).get("fires"), again.get("b", {}).get("uid"), again.get("b", {}).get("fires"), again.get("combo")], "本局记下的和那场战记读出来的一致")
	t.check(int(clue["a"]["uid"]) != int(clue["b"]["uid"]) and String(clue["a"]["def"]) != "" and String(clue["b"]["def"]) != "", "两件不同的实物：%s / %s" % [clue["a"]["def"], clue["b"]["def"]])
	var map = g.base()
	var lv := LevelModule.of(run)
	_to_normal_pick(lv)
	t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
	var box: P07SkillYieldRunBox = map.skill_yield_run_box()
	t.not_null(box, "选牌框下附「让手」")
	var offer_before := lv.offer()
	var rng_before := run.rng.to_dict()
	if box != null:
		var clue_l := box.find_child("YieldClue", true, false) as Label
		t.eq(clue_l.text if clue_l != null else "", P07SkillYieldRun.tx("clue") % P07SkillYieldRun.clue_line(run, clue), "复述两件与连击")
		box.answer(false)
	t.eq(lv.offer(), offer_before, "跳过：三张牌不变")
	t.eq(run.rng.to_dict(), rng_before, "附让手、跳过不动局内随机流")
	map.close_level_pick()
	map.show_level_pick()
	t.is_null(map.skill_yield_run_box(), "同一时机重开：不再弹")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	flow.save()
	t.eq(P07SkillYieldRun.load_state(_disk(flow)), run.skill_yield_run, "存盘的让手状态读回一致")
	_to_normal_pick(lv)
	map.show_level_pick()
	box = map.skill_yield_run_box()
	t.not_null(box, "下一次普通选牌：再附")
	if box != null:
		box.answer(true)
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	t.check(P07SkillYieldRun.active(run), "接受：本趟有效")
	t.eq(String(_disk(flow).get("trial_run", "")), run.run_id, "接受即存盘")
	t.eq(run.select_faith(&"sun"), "", "地图上改奉日神")
	t.check(not P07SkillYieldRun.active(run), "改信离开技巧：本趟试用作废")
	R._free(g)


static func frame_pick(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-12 · 战前屏「让手」：列格位、顺序、消耗与冷却 → 拒绝对照 → 换方向、定下存盘、取消 → 同名替换与挪位置都不沿用")
	var s := depart_to_clue(t, root, PREFIX + "_pick")
	if s.is_empty():
		return
	var g: Node = s["g"]
	var flow: GameFlow = s["flow"]
	var run: RunState = s["run"]
	if (s["clue"] as Dictionary).is_empty() or run.is_over():
		t.check(false, "走到线索")
		R._free(g)
		return
	run.skill_yield_run["offer_window"] = "t"     # 测试控制：选牌附属位的接受在上一帧走过，这里直接按同一入口接受
	t.eq(flow.skill_yield_run_answer("t", true), P07SkillYieldRun.REASON_ACCEPTED, "接受")
	var pre = walk_to_prebattle(g, flow)
	t.not_null(pre, "走到下一处战斗的战前屏")
	if pre == null:
		R._free(g)
		return
	var key: Button = pre.yield_button()
	t.check(key != null and key.text == P07SkillYieldRun.tx("key"), "战前屏有「让手」键")
	var pick: P07SkillYieldRunPick = pre.open_yield_pick()
	t.not_null(pick, "弹出选择")
	if pick == null:
		R._free(g)
		return
	var rows := P07SkillYieldRun.rows(run)
	t.check(rows.size() >= 2, "背包里的武器 %d 件" % rows.size())
	var first := rows[0] as Dictionary
	for r in rows:
		var twins := rows.filter(func(x: Dictionary) -> bool: return x["name"] == r["name"]).size()
		var key_r := pick.find_child("YieldFrom_%d" % int(r["uid"]), true, false) as Button
		var at_r: Array = r["at"]
		t.eq(key_r.text if key_r != null else "", P07SkillYieldRun.tx("at_name") % [r["name"], int(at_r[0]), int(at_r[1])] if twins > 1 else String(r["name"]),
			"键上的名字：同名的带格位（%s）" % r["label"])
	var inst := run.board.get_item(int(first["uid"]))
	var at: Array = first["at"]
	t.eq([at[0], at[1], first["order"]], [inst.origin.x, inst.origin.y, 1], "第一行写实物的格位、第 1 个出手")
	var row_l := pick.find_child("YieldRow_%d" % int(first["uid"]), true, false) as Label
	t.check(row_l != null and row_l.text.contains(TextTemplate.num(StatMath.to_float(int(first["cost"])))) and int(first["cost"]) > 0, "写耗多少耐力：%s" % (row_l.text if row_l != null else ""))
	var a := int(rows[0]["uid"])
	var b := int(rows[1]["uid"])
	pick.pick_from(a)
	pick.pick_to(a)
	t.eq(pick.why(), P07SkillYieldRun.why_text(String(P07SkillYield.R_SAME)), "同一件：拒绝")
	t.check((pick.find_child("YieldConfirm", true, false) as Button).disabled, "拒绝时「定下」灰着")
	pick.pick_to(b)
	pick.swap()
	t.eq([pick.yielder, pick.receiver, pick.why()], [b, a, P07SkillYieldRun.why_text(String(P07SkillYield.R_ORDER))], "换方向：后面的让给前面的 → 拒绝（让出的要排在前面）")
	pick.swap()
	t.eq(pick.why(), "", "%s 让给 %s：行" % [rows[0]["name"], rows[1]["name"]])
	(pick.find_child("YieldConfirm", true, false) as Button).pressed.emit()
	var plan := P07SkillYieldRun.plan_now(run)
	t.eq([plan.get("yielder", {}).get("uid"), plan.get("receiver", {}).get("uid")], [a, b], "定下")
	t.eq(P07SkillYieldRun.load_state(_disk(flow)).get("plan"), run.skill_yield_run["plan"], "定下即存盘")
	t.eq(key.text, P07SkillYieldRun.tx("key_set") % P07SkillYieldRun.pair_text(run, a, b), "键上写「X 让给 Y」")
	pick = pre.open_yield_pick()
	t.eq([pick.yielder, pick.receiver, pick.has_plan], [a, b, true], "再打开：显示定下的那一对")
	(pick.find_child("YieldCancel", true, false) as Button).pressed.emit()
	t.eq([run.skill_yield_run["plan"], key.text], [{}, P07SkillYieldRun.tx("key")], "取消让手：计划清掉、键恢复")
	pre.close_yield_pick()
	t.eq(flow.skill_yield_set(a, b), "", "重新定下")
	# 同名替换：接手那件拿下，换一件同定义的新实物放回原位原朝向
	var old := run.board.get_item(b)
	var origin := old.origin
	var rot := old.rotation
	run.board.remove(b)
	var twin := ItemInstance.create(old.def)
	t.check(run.board.place(twin, origin, rot), "同名的另一件放回原位")
	t.check(P07SkillYieldRun.plan_now(run).is_empty() and P07SkillYieldRun.plan_stale(run), "同名替换：计划不沿用，战前提示重选")
	run.board.remove(twin.uid)
	t.check(run.board.place(old, origin, rot), "原来那件放回")
	t.check(not P07SkillYieldRun.plan_now(run).is_empty(), "原物原位：计划算数")
	run.board.remove(b)
	var spot := run.board.find_first_fit(old.def, false)
	var found := bool(spot.get("found", false))
	var to: Vector2i = Vector2i(spot["origin"]) if found else origin
	var moved := found and to != origin
	run.board.place(old, to, int(spot["rotation"]) if found else rot)
	if moved:
		t.check(P07SkillYieldRun.plan_now(run).is_empty(), "挪了位置：计划不沿用")
	run.board.remove(b)
	run.board.place(old, origin, rot)
	t.eq(run.select_faith(&"sun"), "", "改奉日神")
	t.eq([P07SkillYieldRun.active(run), run.skill_yield_run["plan"]], [false, {}], "改信离开技巧：试用与计划作废")
	R._free(g)


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-12 · 候选开关关着：出发不建状态、存档不写键")
	var g := Formal.game(root, PREFIX + "_off")
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_battle_coins = false
	flow.settings.p07_encounter = false
	t.check(Formal.open_temple(flow, SKILL), "技巧神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, SKILL)
	t.not_null(run, "出发奉技巧")
	if run == null:
		R._free(g)
		return
	t.eq([run.skill_yield_run, run.to_dict().has("skill_yield_run")], [{}, false], "没有状态、存档不写键")
	R._free(g)


## 接受让手、定那一对、按「开战」打下一处战斗：{g, flow, run, result, y, r, pre_line}（走不到 = 空）。[param stamina] > 0 = 测试控制耐力上限
static func _live(t: TestCase, root: Window, prefix: String, stamina: float, lang: String = "") -> Dictionary:
	var s := depart_to_clue(t, root, prefix, lang)
	if s.is_empty():
		return {}
	var g: Node = s["g"]
	var flow: GameFlow = s["flow"]
	var run: RunState = s["run"]
	if (s["clue"] as Dictionary).is_empty() or run.is_over():
		t.check(false, "走到线索")
		R._free(g)
		return {}
	run.skill_yield_run["offer_window"] = "t"     # 测试控制：选牌附属位的接受在 frame_route 走过，这里直接按同一入口接受
	flow.skill_yield_run_answer("t", true)
	if stamina > 0.0:
		var b := run.player_baseline.duplicate() as CombatantBaseline
		b.base_stats = b.base_stats.duplicate()
		b.base_stats[BattleStats.MAX_STAMINA] = stamina
		run.player_baseline = b
	var pre = walk_to_prebattle(g, flow)
	t.not_null(pre, "走到下一处战斗的战前屏")
	if pre == null:
		R._free(g)
		return {}
	var rows := P07SkillYieldRun.rows(run)
	var y := int(rows[PAIR[0]]["uid"])
	var r := int(rows[PAIR[1]]["uid"])
	t.eq(flow.skill_yield_set(y, r), "", "定下 %s" % P07SkillYieldRun.pair_text(run, y, r))
	var payload := {}
	var grab := func(sc: int, p: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	pre.start_battle()
	flow.screen_changed.disconnect(grab)
	var res: BattleResult = payload.get("result", null)
	t.not_null(res, "打完一场")
	return {"g": g, "flow": flow, "run": run, "result": res, "y": y, "r": r}


static func frame_live(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-12 · A2 正式背包：匕首（4, 0）让给 匕首（5, 1）—— 真实装备满耐力：同刻就绪但耐力够两件，不让、不发现，战记写原因；计划下一场照用")
	var s := _live(t, root, PREFIX + "_live", 0.0)
	if s.is_empty() or s["result"] == null:
		return
	var run: RunState = s["run"]
	var res: BattleResult = s["result"]
	var acc := P07SkillYieldRun.account_of(res, int(s["y"]), int(s["r"]))
	var last: Dictionary = run.skill_yield_run["last"]
	t.check(not last.is_empty() and String(last.get("battle", "")) != "", "本局记了这一场的账")
	last = last.duplicate()
	last.erase("battle")
	t.eq(last, acc, "本局记的账和那场战记重读的一致")
	t.eq([acc["opened"], acc["closed"], int(acc["together"]) > 0, acc["yield_at"], acc["found"], acc["end_why"]],
		[true, "", true, -1, false, String(P07SkillYield.R_BOTH)], "真实装备：开了，同时就绪 %d 次（首次 %s 秒），耐力够两件 → 不让" % [int(acc["together"]), P07SkillYieldRunText.secs(int((acc["passes"] as Array)[0][0]) if not (acc["passes"] as Array).is_empty() else -1)])
	t.check(not bool(run.skill_yield_run["discovered"]), "没让：不发现")
	var said: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and P07SkillYieldRunText.handles(e.payload):
			var line := P07SkillYieldRunText.log_text(e.payload, func(_uid: int) -> String: return "x")
			if line != "":
				said.append(line)
	t.eq(said, [P07SkillYieldRunText.tx("l_open") % ["x", "x"], P07SkillYieldRunText.tx("l_end") % P07SkillYieldRunText.why_text(String(P07SkillYield.R_BOTH))], "战记两句：开了、没让的原因")
	t.eq(run.skill_yield_run["armed"], {}, "打完：锁定作废")
	t.check(not P07SkillYieldRun.plan_now(run).is_empty(), "计划留着，下一场照用")
	R._free(s["g"])


static func frame_found(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-12 · A2 测试控制耐力上限 10（冷却不动）：真的让出、接手实付并自主出手 → 本局发现 → 战败结算记进账号 → 万神院一行、偏好只建议")
	var s := _live(t, root, PREFIX + "_found", CONTROL_STAMINA)
	if s.is_empty() or s["result"] == null:
		return
	var g: Node = s["g"]
	var flow: GameFlow = s["flow"]
	var run: RunState = s["run"]
	var res: BattleResult = s["result"]
	var acc := P07SkillYieldRun.account_of(res, int(s["y"]), int(s["r"]))
	t.eq([acc["found"], int(acc["yield_at"]) >= 0, int(acc["paid"]) > 0, int(acc["ny"]) > 0, int(acc["nr"]) > 0], [true, true, true, true, true],
		"让出在 %s 秒：有 %s，两件要 %s + %s，接手实付 %s、剩 %s，让出方下次 %s 秒" % [P07SkillYieldRunText.secs(int(acc["yield_at"])), P07SkillYieldRunText.num(int(acc["have"])),
		P07SkillYieldRunText.num(int(acc["ny"])), P07SkillYieldRunText.num(int(acc["nr"])), P07SkillYieldRunText.num(int(acc["paid"])), P07SkillYieldRunText.num(int(acc["left"])), P07SkillYieldRunText.secs(int(acc["next"]))])
	t.check(int(acc["have"]) >= int(acc["ny"]) and int(acc["have"]) >= int(acc["nr"]) and int(acc["have"]) < int(acc["ny"]) + int(acc["nr"]), "那一刻：单独各付得起、合计不够")
	t.eq(int(acc["left"]), int(acc["have"]) - int(acc["paid"]), "剩下的 = 那一刻的耐力 − 接手实付")
	var y := int(s["y"])
	var at := int(acc["yield_at"])
	var y_fired := 0
	var y_skipped := 0
	for raw in res.log:
		var e := raw as BattleEvent
		if e.time == at and e.side == 0 and e.get_int(&"uid") == y:
			if e.name == BattleEvent.ITEM_FIRED:
				y_fired += 1
			elif e.name == BattleEvent.ITEM_SKIPPED:
				y_skipped += 1
	t.eq([y_fired, y_skipped], [0, 0], "让出方那一刻没有出手、也不算缺耐")
	t.check(int(acc["next"]) > at, "让出方照常进冷却：下次就绪在后面")
	t.eq([run.skill_yield_run["discovered"], run.skill_yield_run["found"]], [true, run.skill_yield_run["last"]["battle"]], "本局发现（那一场）")
	t.eq(flow.meta.skill_share, {}, "局内发现：结算前账号不动")
	var pre_line := P07SkillYieldRun.last_line(run)
	t.check(pre_line.contains(P07SkillYieldRunText.num(int(acc["paid"]))), "战前屏写上一场：%s" % pre_line)
	run.fail(&"test")
	flow.resume()
	t.check(flow.last_skill_found, "战败结算：记进账号")
	t.eq(flow.meta.skill_share, {"discovered": true, "prefer": false}, "已发现、偏好默认关")
	var back := MetaSave.read(flow.items, flow.meta_path)
	t.eq(back.skill_share if back != null else {}, {"discovered": true, "prefer": false}, "落盘")
	var panel = PantheonPanelScript.new()
	panel.setup(flow, PantheonPanelScript.VIEW)
	root.add_child(panel)
	var row := panel.find_child("SkillMemory", true, false)
	t.not_null(row, "万神院：有「已发现【让手】」那一行")
	if row != null:
		t.eq((row.find_child("Known", true, false) as Label).text, P07SkillYieldRun.tx("known"), "「已发现【让手】」")
	t.check(panel.set_skill_memory(true) and P07SkillYieldRun.prefer(flow.meta), "打开：账号记偏好")
	panel.free()
	t.check(Formal.open_temple(flow, SKILL), "技巧神殿开着")
	var next := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, SKILL)
	if next == null:
		t.check(false, "下一趟出发")
		R._free(g)
		return
	t.check(P07SkillYieldRun.preferred(next) and not P07SkillYieldRun.active(next), "下一趟：偏好拍下，不自动生效")
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点")
	var map = g.base()
	_to_normal_pick(LevelModule.of(next))
	map.show_level_pick()
	var box: P07SkillYieldRunBox = map.skill_yield_run_box()
	t.not_null(box, "第一次普通选牌直接附")
	if box != null:
		t.eq([(box.find_child("YieldTitle", true, false) as Label).text, (box.find_child("YieldAccept", true, false) as Button).text],
			[P07SkillYieldRun.tx("title_again"), P07SkillYieldRun.tx("use")], "写「选用【让手】」，键是「选用」")
	R._free(g)

## P07-L1-03 第三段 · 核心：战前主动改主目标（默认原推荐；可选的主目标 = 对手实有的本领；换了主目标副目标刷新；绑到这一场、开战锁定、编译用它）；
## 主恢复、副护甲的那一场；账号记得狩猎的发现（结算才记、只记一次、第一档线索不算、战败也留、默认不推荐）与偏好（开局拍下、下趟直接给「选用」），
## 存读与坏值、和大地的记录互不相干
extends RefCounted

const H := preload("res://tests/run/test_p07_hunt_run.gd")


static func run_main_plan(t: TestCase) -> void:
	t.begin("P07-L1-03 第三段 · 主目标可改：默认原推荐；可选的只有对手实有的；副目标跟着主目标刷新；暴露 / 只有一种不能改")
	var was := UiText.lang
	UiText.lang = "zh"
	var full := CombatantRuntime.from_spec(H._foe(100.0, 20.0, true), 1)
	var p := P07HuntRun.plan(full)
	t.eq([p["main"], p["mains"]], ["armor", ["armor", "regen", "tempo"]], "默认主护甲（原推荐），可选护甲 / 恢复 / 攻击节奏")
	p = P07HuntRun.plan(full, "", 3, 6, "regen")
	t.eq([p["reason"], p["main"], p["options"], p["second"]], ["ok", "regen", ["armor", "tempo"], "armor"], "改成主恢复：副目标刷新为护甲 / 攻击节奏，默认护甲")
	t.eq(P07HuntRun.plan_lines(p), ["主目标：恢复", "保留：恢复第一档（第 3 点）", "放弃：恢复第二档的加深（第 6 点）", "改为：护甲第一档（第 6 点）"] as Array[String], "预览四行按新主目标写")
	t.eq(P07HuntRun.plan(full, "regen", 3, 6, "regen")["reason"], "same", "副目标和改过的主目标相同：拒绝")
	t.eq(P07HuntRun.plan(full, "", 3, 6, "exposed")["main"], "armor", "暴露不能当主目标：回原推荐")
	var no_regen := CombatantRuntime.from_spec(H._foe(100.0, 0.0, true), 1)
	t.eq(P07HuntRun.plan(no_regen, "", 3, 6, "regen")["main"], "armor", "对手没有恢复：主目标回原推荐")
	var one := CombatantRuntime.from_spec(H._foe(0.0, 0.0, true), 1)
	p = P07HuntRun.plan(one, "", 3, 6, "armor")
	t.eq([p["reason"], p["main"], p["mains"]], ["only_one", "tempo", ["tempo"]], "只会出手：只有一种，照原拆解专拆")
	var dummy := CombatantRuntime.from_spec(H._foe(0.0, 0.0, false), 1)
	p = P07HuntRun.plan(dummy, "", 3, 6, "tempo")
	t.eq([p["reason"], p["main"], p["mains"]], ["exposed_only", "exposed", []], "木桩：只能暴露，没得改")
	UiText.lang = was


## 分标那一份的拆解：主 [param main]、副 [param second]
static func _me_main(main: StringName, second: StringName) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(4, 4), 1, false)
	b.place(ItemInstance.create(H.Comp._weapon("t_bow", ["1"], 10.0, 0.5, ["weapon", "ranged"])), Vector2i(0, 0), 0)
	var base := HuntDismantlePerk.new().rule_at()
	(base.effects[0] as HuntDismantle).clue = true
	var effects: Array[CombatEffect] = [P07HuntRunSplit.from(base.effects[0] as HuntDismantle, main, second)]
	base.effects = effects
	var rules: Array[AbilityRule] = [base]
	return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(5000.0), [] as Array[StatModifier], rules)


static func run_main_battle(t: TestCase) -> void:
	t.begin("P07-L1-03 第三段 · 主恢复、副护甲那一场：第一档落在恢复，第二档改落护甲第一档；和主护甲、副恢复那一场对照")
	var was := UiText.lang
	UiText.lang = "zh"
	var rev := BattleSim.run(_me_main(&"regen", &"armor"), H._foe(100.0, 20.0, true), H._rng(5), 10.0)
	var marks := H._keyed(rev, "hunt_mark")
	t.eq(marks.size(), 1, "定标一次")
	var lines := H._keyed(rev, HuntDismantle.SPLIT_KEY)
	t.eq(lines.size(), 1, "第二档一条分标")
	if lines.size() == 1:
		var p: Dictionary = lines[0]
		t.eq([p["main"], p["second"], p["main_value"]], ["regen", "armor", 2], "主目标恢复：第一档每秒 −2；副目标护甲")
		t.eq([p["kind"], p["target"]], ["replace", "armor"], "第二档改落护甲第一档")
	t.eq(H._axis(rev, StatAxes.REGEN_HP), -2, "恢复轴只落第一档 −2（第二档没加深恢复）")
	var fwd := BattleSim.run(H._me_split(&"regen"), H._foe(100.0, 20.0, true), H._rng(5), 10.0)
	var fl := H._keyed(fwd, HuntDismantle.SPLIT_KEY)
	t.eq([fl[0]["main"], fl[0]["target"]] if fl.size() == 1 else [], ["armor", "regen"], "对照：默认主护甲、副恢复")
	var plain := BattleSim.run(H._me(true), H._foe(100.0, 20.0, true), H._rng(5), 10.0)
	t.eq([H._keyed(plain, HuntDismantle.SPLIT_KEY).size(), H._keyed(plain, "hunt_stage2").size()], [0, 1], "对照：原拆解只加深主目标")
	UiText.lang = was


static func run_main_submit(t: TestCase) -> void:
	t.begin("P07-L1-03 第三段 · 改过的主目标绑这一场、开战锁定、编译用它；对手没有的主目标拒绝；不传主目标 = 原推荐")
	var run: RunState = null
	var node: MapNode = null
	for seed_ in range(143, 163):     # 找一张图上有两样本领以上对手（普通 / 精英）的局
		run = H._hunt_run(seed_)
		if run == null:
			continue
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if node == null and (n.type == &"battle" or n.type == &"elite") and EnemyKit.has_enemy(n.content):
				run.events.pending_battle = {"node": n.id, "type": String(n.type), "content": n.content.duplicate(true), "kind": "node", "loss_cost": 0}
				if (P07HuntRun.plan(P07HuntRun.foe_of(run))["mains"] as Array).size() > 1:
					node = n
		if node != null:
			break
		run.events.pending_battle = {}
		run.dispose()
		run = null
	if node == null:
		t.check(false, "种子 143～162 都没有两样本领以上的对手")
		return
	P07HuntRun.start(run)
	run.hunt_run["trial_run"] = run.run_id
	run.events.pending_battle = {"node": node.id, "type": String(node.type), "content": node.content.duplicate(true), "kind": "node", "loss_cost": 0}
	var p := P07HuntRun.plan(P07HuntRun.foe_of(run))
	var other := String((p["mains"] as Array)[1])
	t.eq(P07HuntRun.submit(run, "", "exposed"), P07HuntRun.REASON_STALE, "对手没有的主目标：拒绝，不悄悄换回推荐")
	t.eq(P07HuntRun.plan_now(run), {}, "拒绝后没绑")
	var q := P07HuntRun.plan(P07HuntRun.foe_of(run), "", 3, 6, other)
	if String(q["reason"]) != P07HuntRun.REASON_OK:
		t.eq(P07HuntRun.submit(run, "", other), String(q["reason"]), "改了主目标后只剩一种：照原（%s）" % q["reason"])
	else:
		t.eq(P07HuntRun.submit(run, String(q["second"]), other), P07HuntRun.REASON_SET, "主目标改成 %s 后确认" % other)
		t.eq([P07HuntRun.plan_now(run).get("primary", ""), P07HuntRun.plan_now(run).get("secondary", "")], [other, String(q["second"])], "绑的是改过的主目标")
		var armed := P07HuntRun.arm(run)
		t.eq(armed.get("primary", ""), other, "开战锁定改过的主目标")
		var mark := ""
		for r in run.compile_player().set_rules:
			for e in (r as AbilityRule).effects:
				if e is P07HuntRunSplit:
					mark = String((e as P07HuntRunSplit).mark)
		t.eq(mark, other, "编译：分标那一份的主目标是改过的")
		P07HuntRun.disarm(run)
	P07HuntRun.submit(run, String(p["second"]))
	t.eq(P07HuntRun.plan_now(run).get("primary", ""), String(p["main"]), "不传主目标：原推荐")
	run.events.pending_battle = {}
	run.dispose()


static func run_memory(t: TestCase) -> void:
	t.begin("P07-L1-03 第三段 · 账号记得狩猎的发现：结算才记、只记一次、线索不算；没发现不能开偏好；开了偏好下趟拍下、直接给「选用」；存读与坏值；和大地互不相干")
	var meta := MetaState.new()
	t.check(not P07HuntRun.discovered(meta) and not P07HuntRun.set_prefer(meta, true), "没发现：不能开偏好")
	var run := H._hunt_run(144)
	if run == null:
		t.check(false, "开局")
		return
	P07HuntRun.start(run, meta)
	t.check(not P07HuntRun.preferred(run), "没偏好的局")
	run.hunt_run["clue"] = {"mark": "armor", "value": 3, "others": ["regen"], "battle": "k0"}
	run.hunt_run["clues"] = 1
	t.check(not P07HuntRun.commit(meta, run) and meta.hunt_share.is_empty(), "只见过第一档线索：不算发现，账号不写")
	run.hunt_run["discovered"] = true
	var earth0 := meta.earth_share.duplicate()
	t.check(P07HuntRun.commit(meta, run), "本局发现了：结算记进账号")
	t.eq(meta.hunt_share, {"discovered": true, "prefer": false}, "记上发现，默认不推荐")
	t.check(not P07HuntRun.commit(meta, run), "再结算一次：不重记")
	t.eq(meta.earth_share, earth0, "大地的记录不动")
	t.check(P07HuntRun.set_prefer(meta, true) and P07HuntRun.prefer(meta), "主动开偏好")
	var back := MetaState.from_dict(meta.to_dict(), run.items)
	t.eq(back.hunt_share if back != null else {}, {"discovered": true, "prefer": true}, "存读")
	var bad := meta.to_dict()
	bad["hunt_share"] = "oops"
	var b2 := MetaState.from_dict(bad, run.items)
	var b2_share: Dictionary = b2.hunt_share if b2 != null else {"missing": true}
	t.eq(b2_share, {}, "坏值 = 未发现")
	bad.erase("hunt_share")
	var b3 := MetaState.from_dict(bad, run.items)
	var b3_share: Dictionary = b3.hunt_share if b3 != null else {"missing": true}
	t.eq(b3_share, {}, "旧档没有这个键 = 未发现")
	var next := H._hunt_run(145)
	if next != null:
		P07HuntRun.start(next, meta)
		t.check(P07HuntRun.preferred(next), "下趟开局拍下偏好")
		P07HuntRun.set_prefer(meta, false)
		t.check(P07HuntRun.preferred(next), "在途改偏好不追改这一趟")
		var lv := LevelModule.of(next)
		H._to_normal_pick(lv)
		var w := P07HuntRun.offer(next)
		t.check(w != "", "没见线索也给「选用」（发现过、开了偏好）")
		t.eq(P07HuntRun.answer(next, w, false), P07HuntRun.REASON_SKIPPED, "跳过照常")
		t.check(not P07HuntRun.active(next), "跳过：本趟没接受，仍要玩家自己接受")
		var st := P07HuntRun.load_state(JSON.parse_string(JSON.stringify(next.hunt_run)))
		t.eq(bool(st.get("prefer", false)), true, "读档留着开局拍下的偏好")
		next.dispose()
	run.dispose()


## 受控身份：测试开局奉狩猎（种子 [constant ROUTE_SEED]），背包换成真实的中期装备（不改生命、伤害或对手的任何数值）
const ROUTE_SEED := 5
const ROUTE_NODE := 32
const ROUTE_KIT := [&"plate_cuirass", &"legion_tower_shield", &"bonesteel_greatsword", &"greatsword", &"longbow"]


## 蛮兵这一身：这条路线定下时摆出来的那一套。写死，随机池以后加道具不会把护甲换掉
const ROUTE_FOE := [{"id": "bag_leather", "at": [0, 0], "rot": 0}, {"id": "bag_long", "at": [3, 0], "rot": 1}, {"id": "bag_small", "at": [4, 0], "rot": 0},
	{"id": "bottomless_sack_2", "at": [4, 2], "rot": 0}, {"id": "club", "at": [0, 0], "rot": 0}, {"id": "plate_cuirass", "at": [3, 0], "rot": 1},
	{"id": "crab_pincer", "at": [4, 3], "rot": 1}]


static func _route_run() -> RunState:
	var run := H._hunt_run(ROUTE_SEED)
	if run == null:
		return null
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	for iid in ROUTE_KIT:
		board.try_add(ItemInstance.create(run.items.get_def(iid)))
	run.board = board
	run.map.get_node(ROUTE_NODE).content["items"] = ROUTE_FOE.duplicate(true)
	return run


## 接受试用、按 [param main] / [param second] 确认、开战锁定、真实打一场（fight_content）、交回结果。返回 [结果, 战斗键, 分标那条]
static func _route_fight(run: RunState, meta: MetaState, main: String, second: String) -> Array:
	P07HuntRun.start(run, meta)
	run.hunt_run["trial_run"] = run.run_id
	var n := run.map.get_node(ROUTE_NODE)
	run.events.pending_battle = {"node": n.id, "type": String(n.type), "content": n.content.duplicate(true), "kind": "node", "loss_cost": 0}
	var why := P07HuntRun.submit(run, second, main)
	P07HuntRun.arm(run)
	run.events.pending_battle = {}
	var f := H._fight(run, n)
	var res: BattleResult = f[0]
	P07HuntRun.receive(run, res, String(f[1]))
	P07HuntRun.disarm(run)
	var line := {}
	for p in (H._keyed(res, HuntDismantle.SPLIT_KEY) if res != null else []):
		line = p
	return [res, why, line]


static func run_route(t: TestCase) -> void:
	t.begin("P07-L1-03 第三段 · 不抬数值的生效路线：种子 5 点 32 蛮兵（护甲 + 武器），真实中期装备；默认主护甲副攻击节奏 → 第二档改落 −9%、胜、发现、结算记进账号；改主攻击节奏副护甲另走一场")
	var n0 := _route_run()
	if n0 == null:
		t.check(false, "开局")
		return
	var node := n0.map.get_node(ROUTE_NODE)
	t.eq([String(node.type), String(node.content.get("enemy", ""))], ["battle", "brute"], "种子 5 点 32 是普通战斗点，对手蛮兵")
	t.eq(n0.board.items().size(), ROUTE_KIT.size(), "五件真实装备都放进背包（不改数值）")
	n0.dispose()
	var meta := MetaState.new()
	var run := _route_run()
	var got := _route_fight(run, meta, "", "tempo")
	var res: BattleResult = got[0]
	var line: Dictionary = got[2]
	t.eq(got[1], P07HuntRun.REASON_SET, "默认主目标（原推荐护甲）、副攻击节奏：确认")
	t.check(res != null and res.winner == 0, "真实打完、获胜（%.1f 秒）" % (StatMath.to_float(res.duration) if res != null else -1.0))
	t.eq([line.get("main", ""), line.get("target", ""), line.get("kind", ""), line.get("value", -1)], ["armor", "tempo", "replace", 9], "第二档改落攻击节奏第一档：实际 −9%")
	t.check(bool(run.hunt_run["discovered"]), "副目标真的拆掉了：本局发现")
	t.check(P07HuntRun.commit(meta, run) and P07HuntRun.discovered(meta) and not P07HuntRun.prefer(meta), "结算：记进账号，默认不推荐")
	run.dispose()
	var rev := _route_run()
	got = _route_fight(rev, MetaState.new(), "tempo", "armor")
	line = got[2]
	t.eq(got[1], P07HuntRun.REASON_SET, "改主目标攻击节奏、副护甲：确认")
	t.eq([line.get("main", ""), line.get("second", "")], ["tempo", "armor"], "改过的主目标进了战斗：主攻击节奏、副护甲（第二档 %s → %s，实际 %s）" % [line.get("kind", "?"), line.get("target", "?"), line.get("value", "?")])
	t.eq([line.get("main_value", -1), line.get("kind", ""), line.get("target", ""), line.get("value", -1)], [9, "replace", "armor", 0], "主攻击节奏第一档 −9%；第二档改落护甲时护甲已空：实际 −0（不补主目标）")
	t.check(not bool(rev.hunt_run["discovered"]), "副目标空甲、没真拆掉：不记发现")
	rev.dispose()

## P07-L1-03 狩猎分标实战（docs/collaboration/推进/发布/P07-L1-03.md）· 第一段核心：
## 第一档落下那一下另记一条真实线索（拆的是什么、实际多少、还有什么可拆）、关掉时战斗逐条不变；
## 本局状态（出发建、旧局没有、存读、改信停用）；真实战斗交来才记、同一结果不重记；普通选牌附「分标」、跳过不重弹、接受本趟有效；
## 战前预览：主目标照原推荐、副目标只列实有的、只有一种 / 只能暴露各一句；二线判定未接通，提交一律拒绝。
## 预期数照拆解规则手抄，不从被测代码生成：第一档 −10%，攻击速度一层 3% → 3 层，实际 −9%；
## 攒点只算打进生命的直击，护甲 100 的对手第一档落下时护甲早已打空 → 护甲实际 −0（线索照实写）。
extends RefCounted

const Comp := preload("res://tests/battle/test_compiler.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _me(clue: bool) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(4, 4), 1, false)
	b.place(ItemInstance.create(Comp._weapon("t_bow", ["1"], 10.0, 0.5, ["weapon", "ranged"])), Vector2i(0, 0), 0)
	var rule := HuntDismantlePerk.new().rule_at()
	(rule.effects[0] as HuntDismantle).clue = clue
	var rules: Array[AbilityRule] = [rule]
	return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(5000.0), [] as Array[StatModifier], rules)


## 对手：[param armor] 护甲上限、[param regen] 每秒恢复、[param armed] 有没有一把会出手的武器
static func _foe(armor: float, regen: float, armed: bool) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(4, 4), 1, false)
	if armed:
		b.place(ItemInstance.create(Comp._weapon("t_foe", ["1"], 4.0, 1.0, ["weapon", "melee"])), Vector2i(0, 0), 0)
	var base := CombatantBaseline.with_hp(5000.0)
	base.base_stats["max_armor"] = armor
	base.base_stats["regen_hp"] = regen
	return BattleCompiler.compile_board(b, base)


static func _clues(res: BattleResult) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == HuntDismantle.CLUE_KEY:
			out.append(e)
	return out


## 战记逐条（去掉线索那条）：名字、时间、哪一方、载荷（物件编号两份各自生成、事件序号因多一条而后移，不比）
static func _trace(res: BattleResult) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if String(e.payload.get("key", "")) == HuntDismantle.CLUE_KEY:
			continue
		var p := e.payload.duplicate()
		p.erase("uid")
		p.erase("root")
		out.append([e.name, e.time, e.side, JSON.stringify(p)])
	return out


static func run_clue_battle(t: TestCase) -> void:
	t.begin("P07-L1-03 · 线索：第一档那一下记拆了什么、实际多少、还有什么可拆；关掉时其余战记逐条不变")
	var was := UiText.lang
	UiText.lang = "zh"
	var on := BattleSim.run(_me(true), _foe(0.0, 0.0, true), _rng(3), 10.0)
	var off := BattleSim.run(_me(false), _foe(0.0, 0.0, true), _rng(3), 10.0)
	var c := _clues(on)
	t.eq(c.size(), 1, "会打人的对手：第一档一条线索（第二档不再记）")
	if c.size() == 1:
		var p: Dictionary = (c[0] as BattleEvent).payload
		t.eq([p["mark"], p["value"], p["others"]], ["tempo", 9, []], "攻击节奏、实际 −9%（3 层 × 3%）、没有别的可拆")
		t.eq(HuntDismantle.clue_text(p), "拆解第一档：攻击速度 −9%。这名对手没有第二种可拆的本领", "战记那一句")
		var said := false
		for l in BattleNarrator.lines(on, ["我", "对手"]):
			said = said or BattleNarrator.plain(l).contains("拆解第一档：攻击速度 −9%")
		t.check(said, "战记里写出来")
	t.eq(_clues(off).size(), 0, "关掉：没有线索")
	t.eq(_trace(on), _trace(off), "其余战记逐条相同（不动随机流、不改拆解）")
	t.eq([on.winner, on.duration], [off.winner, off.duration], "胜负、时长相同")
	var armored := BattleSim.run(_me(true), _foe(100.0, 20.0, true), _rng(4), 10.0)
	c = _clues(armored)
	t.eq(c.size(), 1, "有护甲的对手：一条线索")
	if c.size() == 1:
		var p: Dictionary = (c[0] as BattleEvent).payload
		t.eq([p["mark"], p["value"], p["empty"], p["others"]], ["armor", 0, true, ["regen", "tempo"]], "护甲早已打空：实际 0（照实），标明已空；还有恢复、攻击节奏")
		t.eq(HuntDismantle.clue_text(p), "拆解第一档：护甲已空，本档未削减。对手还有恢复、攻击节奏可拆", "战记那一句（QA-Hunt-Split：不写「护甲 −0」）")
	UiText.lang = "en"
	t.check(HuntDismantle.clue_text({"mark": "regen", "value": 2, "others": ["tempo"]}).begins_with("Dismantle stage 1: Recovery −2/s."), "英文")
	UiText.lang = was


## 奉狩猎开局，7×7 棋盘上放两把长剑（起手棋盘是空的，打不出直击就攒不到点）
static func _hunt_run(seed_: int) -> RunState:
	var run := G._start(seed_, &"hunt")
	if run == null:
		return null
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(0, 0))
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(2, 0))
	run.board = board
	run._sync_faith_selection()
	return run


static func _has_clue_rule(run: RunState) -> int:
	for r in run.compile_player().set_rules:
		for e in (r as AbilityRule).effects:
			if e is HuntDismantle:
				return 1 if (e as HuntDismantle).clue else 0
	return -1


## 打一场真实战斗（[param node]），返回 [结果, 战斗键]
static func _fight(run: RunState, node: MapNode) -> Array:
	var got: Array = [null]
	var grab := func(_n: MapNode, r: BattleResult, _w: bool) -> void: got[0] = r
	run.events.battle_finished.connect(grab)
	run.events.fight_content(node, &"battle", node.content)
	run.events.battle_finished.disconnect(grab)
	return [got[0], P07EarthEvents.battle_of(run, run.events.last_battle)]


## 依次打图上有敌人的普通战斗点，直到有一场拆到第一档（起手装备打穿护甲要几下，不是每场都到）。返回 [结果, 战斗键, 打了几场]
static func _fight_to_clue(run: RunState) -> Array:
	var n := 0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if node.type != &"battle" or not EnemyKit.has_enemy(node.content):
			continue
		n += 1
		var f := _fight(run, node)
		if f[0] != null and not _clues(f[0]).is_empty():
			return [f[0], f[1], n]
		if n >= 6:
			break
	return [null, "", n]


static func _to_normal_pick(lv: LevelModule) -> void:
	var guard := 0
	while lv.pending() > 0 and P07HuntRun.window_of(lv) == "" and guard < 10:
		guard += 1
		lv.pick(0)
	guard = 0
	while lv.pending() <= 0 and guard < 400:
		guard += 1
		lv.gain(5.0, &"test")


static func run_state_flow(t: TestCase) -> void:
	t.begin("P07-L1-03 · 本局状态：旧局没有 = 原路；出发建；真实战斗记线索、同一结果不重记；附分标 → 跳过不重弹 → 接受 → 存读 → 改信停用")
	var old := _hunt_run(141)
	if old == null:
		t.check(false, "开局")
		return
	t.eq(old.hunt_run, {}, "旧局：没有状态")
	t.eq(_has_clue_rule(old), 0, "旧局：拆解照旧，不记线索")
	t.check(not old.to_dict().has("hunt_run"), "旧局：存档不写键")
	t.eq(P07HuntRun.offer(old), "", "旧局：不附分标")
	old.dispose()
	var run := _hunt_run(141)
	P07HuntRun.start(run)
	t.eq([run.hunt_run["run_key"], run.hunt_run["faith"], run.hunt_run["clue"], run.hunt_run["trial_run"]], [run.run_id, "hunt", {}, ""], "出发建状态：远征、狩猎、还没线索、没试用")
	t.eq(_has_clue_rule(run), 1, "编译：拆解开线索")
	t.eq(P07HuntRun.offer(run), "", "没见过线索：不附")
	var f := _fight_to_clue(run)
	var res: BattleResult = f[0]
	t.check(res != null and String(f[1]) != "", "真实战斗拆到第一档（第 %d 场）" % int(f[2]))
	if res == null:
		run.dispose()
		return
	var got := P07HuntRun.receive(run, res, String(f[1]))
	var expect: Dictionary = {}
	for e in _clues(res):
		if (e as BattleEvent).side == 0:
			expect = (e as BattleEvent).payload
	t.check(not expect.is_empty(), "这一场到了第一档、战记里有线索")
	t.eq([got.get("mark", ""), got.get("value", -1), got.get("battle", "")], [expect.get("mark", "?"), expect.get("value", -2), String(f[1])], "记下这一场的线索（和战记那条一致）")
	t.eq(run.hunt_run["clues"], 1, "见过一次")
	P07HuntRun.receive(run, res, String(f[1]))
	t.eq(run.hunt_run["clues"], 1, "同一结果再交：不重记")
	t.eq(P07HuntRun.receive(run, res, ""), {}, "没有战斗键（预览 / 回放）：不收")
	# 选牌
	var lv := LevelModule.of(run)
	_to_normal_pick(lv)
	var w := P07HuntRun.window_of(lv)
	t.check(w != "", "到了一次普通选牌")
	t.eq(P07HuntRun.offer(run), w, "见过线索 + 普通选牌：附分标")
	var picks_before: Array = lv.current_pick().get("cards", []).duplicate()
	t.eq(P07HuntRun.answer(run, w, false), P07HuntRun.REASON_SKIPPED, "跳过")
	t.eq(P07HuntRun.offer(run), "", "同一时机不重弹")
	t.eq(lv.current_pick().get("cards", []), picks_before, "附 / 跳过不动这次的牌")
	t.check(not P07HuntRun.active(run), "跳过：不生效")
	lv.pick(0)
	_to_normal_pick(lv)
	var w2 := P07HuntRun.window_of(lv)
	t.eq(P07HuntRun.offer(run), w2, "下次普通选牌：再附")
	t.eq(P07HuntRun.answer(run, w, true), P07HuntRun.REASON_STALE, "旧时机的窗口：拒绝")
	t.eq(P07HuntRun.answer(run, w2, true), P07HuntRun.REASON_ACCEPTED, "接受")
	t.eq(P07HuntRun.answer(run, w2, true), P07HuntRun.REASON_STALE, "连点：认作过期，不多领")
	t.check(P07HuntRun.active(run), "本趟生效")
	t.eq(P07HuntRun.offer(run), "", "接受了：不再附")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.check(back != null and back.hunt_run == run.hunt_run, "存读往返：状态逐字相同")
	if back != null:
		back.selected_faith = run.selected_faith
		t.check(P07HuntRun.active(back), "读回来照样生效")
		back.dispose()
	t.eq(P07HuntRun.load_state({"v": 2, "run_key": "x"}), {}, "版本不对：当没有")
	t.eq(P07HuntRun.load_state("bad"), {}, "坏数据：当没有")
	run.selected_faith = &"sun"
	run._sync_faith_selection()
	t.check(not P07HuntRun.active(run), "改信：停用")
	t.eq([run.hunt_run["faith"], run.hunt_run["trial_run"]], ["sun", ""], "旧确认失效")
	t.eq(_has_clue_rule(run), -1, "不奉狩猎：没有拆解")
	t.eq(P07HuntRun.receive(run, res, "other"), {}, "不奉狩猎：不收线索")
	run.dispose()


static func run_plan(t: TestCase) -> void:
	t.begin("P07-L1-03 · 战前预览：主目标照原推荐、副目标只列实有的；只有一种 / 只能暴露各一句；没接受 / 没有待打的一场不能确认")
	var was := UiText.lang
	UiText.lang = "zh"
	var full := CombatantRuntime.from_spec(_foe(100.0, 20.0, true), 1)
	var p := P07HuntRun.plan(full)
	t.eq([p["reason"], p["main"], p["options"], p["second"]], ["ok", "armor", ["regen", "tempo"], "regen"], "护甲 + 恢复 + 武器：主护甲，副默认恢复")
	t.eq(P07HuntRun.plan_lines(p), ["主目标：护甲", "保留：护甲第一档（第 3 点）", "放弃：护甲第二档的加深（第 6 点）", "改为：恢复第一档（第 6 点）"] as Array[String], "四行")
	p = P07HuntRun.plan(full, "tempo")
	t.eq([p["reason"], p["second"]], ["ok", "tempo"], "换成攻击节奏")
	t.eq(P07HuntRun.plan(full, "exposed")["second"], "regen", "暴露不是可选的副目标：回默认")
	t.eq(P07HuntRun.plan(full, "armor")["reason"], "same", "副目标和主目标相同：拒绝")
	var one := CombatantRuntime.from_spec(_foe(0.0, 0.0, true), 1)
	p = P07HuntRun.plan(one)
	t.eq([p["reason"], p["main"], p["options"]], ["only_one", "tempo", []], "只会出手：只有一种")
	t.eq(P07HuntRun.plan_lines(p), ["主目标：攻击节奏", "这名对手没有第二种可拆的本领，本场照原拆解。"] as Array[String], "说清照原拆解")
	var dummy := CombatantRuntime.from_spec(_foe(0.0, 0.0, false), 1)
	p = P07HuntRun.plan(dummy)
	t.eq([p["reason"], p["main"]], ["exposed_only", "exposed"], "木桩：只能暴露")
	t.eq(P07HuntRun.plan(null)["reason"], "off", "没有对手")
	var run := _hunt_run(142)
	if run != null:
		P07HuntRun.start(run)
		t.eq(P07HuntRun.submit(run, "regen"), P07HuntRun.REASON_OFF, "没接受试用：拒绝")
		run.hunt_run["trial_run"] = run.run_id
		t.eq(P07HuntRun.submit(run, "regen"), P07HuntRun.REASON_NO_BATTLE, "接受了，但没有待打的一场：拒绝")
		t.eq(P07HuntRun.stages(run), Vector2i(3, 6), "两档点数取自神坛那条拆解")
		run.dispose()
	UiText.lang = was



## 分标那一份的拆解（主护甲、副 [param second]）对 [method _foe]
static func _me_split(second: StringName) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(4, 4), 1, false)
	b.place(ItemInstance.create(Comp._weapon("t_bow", ["1"], 10.0, 0.5, ["weapon", "ranged"])), Vector2i(0, 0), 0)
	var base := HuntDismantlePerk.new().rule_at()
	(base.effects[0] as HuntDismantle).clue = true
	var effects: Array[CombatEffect] = [P07HuntRunSplit.from(base.effects[0] as HuntDismantle, &"", second)]
	base.effects = effects
	var rules: Array[AbilityRule] = [base]
	return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(5000.0), [] as Array[StatModifier], rules)


static func _keyed(res: BattleResult, key: String) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.side == 0 and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == key:
			out.append(e.payload)
	return out


static func _axis(res: BattleResult, axis: StringName) -> int:
	var n := 0
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.AXIS_SHIFTED and e.side == 1 and e.get_name(&"axis") == axis:
			n += e.get_int(&"delta")
	return n


static func run_split_battle(t: TestCase) -> void:
	t.begin("P07-L1-03 第二段 · 分标那一场：第一档照原（主护甲），第二档改落副目标第一档（只落一个），战记两个目标各自的实际值；和 L2-01 判定一致；副目标对手没有 = 照原")
	var was := UiText.lang
	UiText.lang = "zh"
	var foe := _foe(100.0, 20.0, true)
	var split := BattleSim.run(_me_split(&"regen"), foe, _rng(5), 10.0)
	var plain := BattleSim.run(_me(true), _foe(100.0, 20.0, true), _rng(5), 10.0)
	t.eq(_keyed(split, "hunt_stage1").size(), 1, "第一档一次")
	t.eq(_keyed(split, "hunt_stage2").size(), 0, "改落副目标：不记「拆到了第二档」")
	t.eq(_keyed(plain, "hunt_stage2").size(), 1, "对照：原拆解到第二档")
	var lines := _keyed(split, HuntDismantle.SPLIT_KEY)
	t.eq(lines.size(), 1, "第二档一条分标")
	if lines.size() == 1:
		var p: Dictionary = lines[0]
		t.eq([p["kind"], p["main"], p["target"], p["value"], p["main_value"]], ["replace", "armor", "regen", 2, 0], "改落恢复：每秒 −2（20 的 10% 向上取整）；主目标护甲第一档实际 −0")
		t.eq(HuntDismantle.split_text(p), "分标第二档：每秒恢复 −2（副目标第一档）。主目标停在第一档：护甲已空，本档未削减", "战记那一句：两个单位各写各的（QA-Hunt-Split：主目标护甲已空不写 −0）")
	t.eq(_axis(split, StatAxes.REGEN_HP), -2, "恢复轴：只落 −2（副目标第一档）")
	t.eq(_axis(plain, StatAxes.REGEN_HP), 0, "对照：原拆解不碰恢复")
	var judge := P07HuntSplit.judge(P07HuntSplit.params(), P07HuntSplit.plan(&"armor", &"regen", P07HuntSplit.facts_of(CombatantRuntime.from_spec(foe, 1))),
		P07HuntSplit.hits_of(split.log), 0, P07HuntSplit.facts_of(CombatantRuntime.from_spec(foe, 1)))
	t.eq([String(judge["decision"].get("kind", "")), String(judge["decision"].get("target", "")), judge["discovered"]], ["replace", "regen", true], "L2-01 判定对同一串命中：改落恢复、算发现")
	var tempo := BattleSim.run(_me_split(&"tempo"), _foe(100.0, 20.0, true), _rng(5), 10.0)
	lines = _keyed(tempo, HuntDismantle.SPLIT_KEY)
	t.eq([lines[0]["target"], lines[0]["value"]] if lines.size() == 1 else [], ["tempo", 9], "副目标攻击节奏：−9%（3 层 × 3%）")
	var missing := BattleSim.run(_me_split(&"regen"), _foe(100.0, 0.0, true), _rng(5), 10.0)
	t.eq([_keyed(missing, HuntDismantle.SPLIT_KEY).size(), _keyed(missing, "hunt_stage2").size()], [0, 1], "对手没有恢复：开战核对不成，照原拆解到第二档，不记分标")
	UiText.lang = was


static func run_submit_arm(t: TestCase) -> void:
	t.begin("P07-L1-03 第二段 · 确认绑这一场、取消不消耗、开战锁定、换对手不算；编译换成分标；打完作废；改信清掉；发现只认改落副目标且真拆掉")
	var run := _hunt_run(143)
	if run == null:
		t.check(false, "开局")
		return
	P07HuntRun.start(run)
	run.hunt_run["trial_run"] = run.run_id
	var node: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if node == null and n.type == &"battle" and EnemyKit.has_enemy(n.content):
			node = n
	run.events.pending_battle = {"node": node.id, "type": "battle", "content": node.content.duplicate(true), "kind": "node", "loss_cost": 0}
	var p := P07HuntRun.plan(P07HuntRun.foe_of(run))
	t.check(not P07HuntRun.foe_of(run) == null, "战前那一场的对手")
	var second := String(p["options"][0]) if not (p["options"] as Array).is_empty() else ""
	if second == "":
		t.eq(P07HuntRun.submit(run, "regen"), String(p["reason"]), "这名对手只有一种：不能确认（%s）" % p["reason"])
		run.events.pending_battle = {}
		run.dispose()
		return
	t.eq(P07HuntRun.submit(run, second), P07HuntRun.REASON_SET, "确认")
	t.eq(P07HuntRun.plan_now(run).get("secondary", ""), second, "绑在这一场")
	P07HuntRun.cancel(run)
	t.eq(P07HuntRun.plan_now(run), {}, "取消：不消耗")
	t.check(P07HuntRun.active(run), "取消后试用还在")
	P07HuntRun.submit(run, second)
	run.events.pending_battle["content"] = {"enemy": "someone_else"}
	t.eq(P07HuntRun.plan_now(run), {}, "换了对手：不算")
	t.eq(P07HuntRun.arm(run), {}, "开战锁定：换了对手的一律清掉")
	run.events.pending_battle["content"] = node.content.duplicate(true)
	P07HuntRun.submit(run, second)
	var armed := P07HuntRun.arm(run)
	t.eq(armed.get("secondary", ""), second, "开战锁定这一场")
	t.eq(run.hunt_run["plan"], {}, "定的那份交给锁定")
	var found := false
	for r in run.compile_player().set_rules:
		for e in (r as AbilityRule).effects:
			found = found or (e is P07HuntRunSplit and String((e as P07HuntRunSplit).secondary) == second)
	t.check(found, "编译：拆解换成分标的那一份")
	P07HuntRun.disarm(run)
	t.eq(P07HuntRun.armed(run), {}, "打完：锁定作废")
	for r in run.compile_player().set_rules:
		for e in (r as AbilityRule).effects:
			t.check(not (e is P07HuntRunSplit), "作废后编译照原")
	# 发现
	var res := BattleSim.run(_me_split(&"regen"), _foe(100.0, 20.0, true), _rng(5), 10.0)
	P07HuntRun.receive(run, res, "k1")
	t.eq([run.hunt_run["discovered"], run.hunt_run["found"], run.hunt_run["splits"]], [true, "k1", 1], "改落副目标、真拆掉：发现")
	P07HuntRun.receive(run, res, "k1")
	t.eq(run.hunt_run["splits"], 1, "同一结果再交：不重记")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.eq([back.hunt_run["discovered"], back.hunt_run["found"], back.hunt_run["armed"]], [true, "k1", {}], "存读：发现留着，锁定不跨档")
	back.dispose()
	P07HuntRun.submit(run, second)
	run.selected_faith = &"sun"
	run._sync_faith_selection()
	t.eq([run.hunt_run["plan"], run.hunt_run["armed"]], [{}, {}], "改信：定的分标清掉")
	run.events.pending_battle = {}
	run.dispose()

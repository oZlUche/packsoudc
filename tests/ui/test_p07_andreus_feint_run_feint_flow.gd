## P07-L1-09 A2 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开，出发页点「无信者」）。玩家看到的字暂写「假退」（开场裁定第 7 条）。
## 6 级位拿 01S4 → 26（狂战士）战前屏：多一枚「假退」键 → 关闭（什么都不动）→ 选短剑后把它拿下来再确认（不行）→ 放回去、偷袭次数清零，
## 确认两次：只开一场、不扣偷袭次数、对手生命上限不削；短剑原定 1.0 秒那下被扣住，狂战士 1.2 秒第一击实扣 11 后立刻出手、多 12，
## 之后从实际出手重计间隔。再用同一份编好的玩家构造两场：对手不出手 → 第 3 秒到点出手多 12；对手 1 血 → 打完时还扣着 → 作废。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const A1 := preload("res://tests/ui/test_p07_andreus_feint_run_flow.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")
const PREFIX := "p07_andreus_feint_run_feint"


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _fires(result: BattleResult, uid: int) -> Array:
	var out: Array = []
	for e in result.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
			out.append(e.time)
	return out


static func _acts(result: BattleResult, act: String) -> Array:
	return O.lines_of(result.log).filter(func(r: Dictionary) -> bool: return String(r["act"]) == act)


static func frame_feint(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-09 A2 · 正式路线：假退放弃偷袭、不扣次；扣住短剑到狂战士 1.2 秒第一击后出手 +12、原定时无第二下；取消、换装失效、零次数可用、重复确认；构造：到点 +12、战终作废")
	var g := A1._depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	t.check(flow.pick_spawn(A1.ENTRY), "出生点 %d" % A1.ENTRY)
	A1._tough(run)
	t.check(A1._take(t, g, P07AndreusFeintRun.FEINT), "6 级位拿 01S4")
	t.check(P07AndreusFeintRun.feint_held(run), "拿着")
	var sword := 0
	for it in run.board.items():
		var inst := it as ItemInstance
		if inst != null and inst.def != null and inst.def.id == &"shortsword":
			sword = inst.uid
			break
	t.check(sword != 0, "背包里有短剑")
	t.check(Support.walk_to(flow, A1.BERSERKER, GameFlow.Screen.PREBATTLE), "走到 26 的战前屏")
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		L4._free(g)
		return
	t.not_null(pre.feint_button(), "战前屏有「假退」键")
	var pick: P07AndreusFeintRunPick = pre.open_feint_pick()
	t.not_null(pick, "按下弹选武器")
	if pick == null:
		L4._free(g)
		return
	t.check(pick.text().contains(P07AndreusFeintRun.tx("lead") % [TextTemplate.num(O.FEINT_WAIT), O.FEINT_HIT, O.FEINT_SAFE]), "写明：放弃偷袭、最晚 3 秒、多 12 / 20")
	var key := pick.find_child("FeintWeapon_%d" % sword, true, false) as Button
	t.check(key != null and not key.disabled, "短剑能选")
	var uses := run.skills.uses_of(O.AMBUSH)
	pre.close_feint_pick()
	t.eq([pre.feint_pick(), run.skills.uses_of(O.AMBUSH), run.events.pending_battle.is_empty(), run.has_meta(P07AndreusFeintRun.META)], [null, uses, false, false], "关闭：不扣次、仗还等着、没定假退")
	pick = pre.open_feint_pick()
	pick.select(sword)
	var off := run.board.remove(sword)
	t.eq(pre.feint(sword), P07AndreusFeintRun.tx("x_weapon") % P07AndreusFeintRun.tx("w_no_item"), "短剑拿下来后再确认：不行，写原因")
	t.eq([run.events.pending_battle.is_empty(), run.has_meta(P07AndreusFeintRun.META)], [false, false], "不开战、没定假退")
	t.check(pick.text().contains(P07AndreusFeintRun.tx("w_no_item")), "原因写回那一块")
	t.check(off != null and run.board.place(off, off.origin, off.rotation), "短剑放回原位")
	pre.close_feint_pick()
	run.skills.uses_left[String(O.AMBUSH)] = 0
	pick = pre.open_feint_pick()
	t.check(pick.find_child("FeintConfirm", true, false) != null, "偷袭次数清零也能假退")
	pick.select(sword)
	var sent := [0]
	pick.submitted.connect(func(_uid: int) -> void: sent[0] += 1)
	var seen := []
	run.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _won: bool) -> void: seen.append(res))
	var foe_hp: int = run.events.pending_battle_spec().max_hp
	var idle := run.events.pending_battle_spec()     # 构造用的两份对手（同一份编译，开打前取）
	var frail := run.events.pending_battle_spec()
	pick.confirm()
	pick.confirm()
	t.eq([sent[0], seen.size()], [1, 1], "按两次「假退开战」：只发一次、只打一场")
	t.eq(run.skills.uses_of(O.AMBUSH), 0, "不扣偷袭次数")
	var fought: CombatantSpec = run.events.last_battle.get("enemy", null)
	t.eq(fought.max_hp if fought != null else -1, foe_hp, "放弃偷袭：对手生命上限不削")
	t.eq(flow.feint_battle(sword), UiText.t("pre.no_battle"), "打完再确认：没有等着的仗")
	t.check(not run.has_meta(P07AndreusFeintRun.META), "定的假退已撤")
	if seen.is_empty():
		L4._free(g)
		return
	var result: BattleResult = seen[0]
	var holds := _acts(result, E.A_HOLD)
	t.eq(holds.map(func(r: Dictionary) -> Array: return [int(r["uid"]), int(r["natural"]), int(r["until"])]), [[sword, _fp(1.0), _fp(3.0)]], "开场扣住短剑：原定 1.0 秒，最晚 3.0 秒")
	var gos := _acts(result, E.A_GO)
	t.eq(gos.map(func(r: Dictionary) -> Array: return [int(r["t"]), int(r["amount"]), bool(r["safe"])]), [[_fp(1.4), _fp(14.0), false]], "狂战士 1.4 秒第一击实扣 14（整合后数值）：放手")
	var hits := _acts(result, E.A_HIT)
	t.eq(hits.map(func(r: Dictionary) -> Array: return [int(r["t"]), int(r["uid"]), int(r["bonus"]), String(r["by"])]), [[_fp(1.4), sword, 12, E.BY_HIT]], "短剑 1.4 秒出手，这一下多 12（来袭掉了血）")
	t.check(hits.all(func(r: Dictionary) -> bool: return int(r["raw_after"]) - int(r["raw_before"]) == _fp(12.0)), "原始伤害只多那 12")
	var fires := _fires(result, sword)
	t.check(not fires.is_empty() and int(fires[0]) == _fp(1.4) and not fires.has(_fp(1.0)), "原定 1.0 秒那一下没有出（实际首下 1.4 秒）")
	t.check(fires.size() >= 2 and int(fires[1]) - int(fires[0]) >= _fp(1.0) and not fires.has(_fp(2.0)), "从实际出手重计间隔：第二下 %.2f 秒，不在原定的 2.0 秒" % [StatMath.to_float(int(fires[1])) if fires.size() >= 2 else -1.0])
	t.eq(_acts(result, E.A_FAIL).size() + _acts(result, E.A_LAPSE).size(), 0, "没有作废")
	var names := {sword: "短剑"}
	var said := BattleNarrator.lines(result, ["me", "foe"], [names, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	for want in [P07AndreusFeintRunText.log_text(holds[0], func(u: int) -> String: return String(names.get(u, "?"))),
			P07AndreusFeintRunText.log_text(gos[0], func(u: int) -> String: return String(names.get(u, "?"))),
			P07AndreusFeintRunText.log_text(hits[0], func(u: int) -> String: return String(names.get(u, "?")))]:
		t.check(said.any(func(l: String) -> bool: return l.ends_with(want)), "战记写：%s" % want)
	# 构造：同一份编好的玩家挂同一条假退规则，换两种对手
	var me := run.compile_player(false)
	me.set_rules.append(P07AndreusOpenerEffect.rule_for(false, 0, sword))
	if idle != null:
		idle.items = [] as Array[CompiledItem]
		idle.set_rules = [] as Array[AbilityRule]
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var r1 := BattleSim.run(me, idle, rng, 8.0)
		var h1 := _acts(r1, E.A_HIT)
		t.eq(h1.map(func(r: Dictionary) -> Array: return [int(r["t"]), int(r["bonus"]), String(r["by"])]), [[_fp(3.0), 12, E.BY_TIME]], "构造对手不出手：第 3 秒到点出手，多 12")
		t.check(not _fires(r1, sword).has(_fp(1.0)) and not _fires(r1, sword).has(_fp(2.0)), "原定 1.0、2.0 秒都没出")
	if frail != null:
		frail.max_hp = _fp(1.0)
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 1
		var r2 := BattleSim.run(me, frail, rng2, 8.0)
		t.eq(_acts(r2, E.A_LAPSE).map(func(r: Dictionary) -> Array: return [int(r["uid"]), String(r["was"])]), [[sword, "hold"]], "构造对手 1 血：战斗先结束，还扣着 → 作废")
		t.eq(_acts(r2, E.A_HIT).size(), 0, "没有加值")
	L4._free(g)
	Support.cleanup(PREFIX)


static func frame_without(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-09 A2 · 对照：只拿先手准备不拿 01S4 → 战前屏没有「假退」，直接确认被拒")
	var g := A1._depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	flow.pick_spawn(A1.ENTRY)
	A1._tough(run)
	t.check(A1._take(t, g, P07AndreusFeintRun.PREP), "6 级位拿先手准备")
	t.check(Support.walk_to(flow, A1.BERSERKER, GameFlow.Screen.PREBATTLE), "走到 26 的战前屏")
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		L4._free(g)
		return
	t.check(pre.feint_button() == null and pre.open_feint_pick() == null, "没有「假退」键")
	t.eq(flow.feint_battle(3), P07AndreusFeintRun.tx("x_not_held"), "直接确认：还没有拿到这张牌")
	t.eq(run.events.pending_battle.is_empty(), false, "仗还等着")
	L4._free(g)
	Support.cleanup(PREFIX)

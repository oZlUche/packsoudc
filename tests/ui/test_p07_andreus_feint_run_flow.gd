## P07-L1-09 A1 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开，出发页点「无信者」）。
## 6 级位拿先手准备 → 存档读回 → 26（狂战士）战前屏直接开战：前三次自主武器命中对手依次 +3、+6、+9，第一次实际掉血即中断；
## 每一下的原始伤害只多那一笔、照原类型；战记写加了多少、为什么中断。原配三件武器在狂战士 1.2 秒第一击前就打满三次（用完）；
## 只留一把短剑再打一次：1.0 秒 +3，1.2 秒挨打掉血即中断，之后吃药回血也不重开。对照：拿谈判不拿先手、改信暂停，同一场没有一条先手记录。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")
const PREFIX := "p07_andreus_feint_run"
const SEED := 38
const ENTRY := 7
const BERSERKER := 26


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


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


static func _tough(run: RunState) -> void:
	var tough := run.player_baseline.duplicate() as CombatantBaseline     # 测试控制：只抬生命上限，路上的仗打得过；伤害、计时不碰
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough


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


## 走到 26 的战前屏按「开战」。返回这一场的结果（没打成 = null）
static func _fight(t: TestCase, g: Node) -> BattleResult:
	var flow: GameFlow = g.flow
	t.check(Support.walk_to(flow, BERSERKER, GameFlow.Screen.PREBATTLE), "走到 26 的战前屏")
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		return null
	var seen := []
	flow.run.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _won: bool) -> void: seen.append(res))
	t.check(pre.start_battle(), "开战")
	return seen[0] if not seen.is_empty() else null


## 玩家第一次实际掉血的时刻与量（{} = 没掉过）
static func _first_loss(result: BattleResult) -> Dictionary:
	for e in result.log:
		if e.side != 0:
			continue
		if e.name == BattleEvent.DAMAGE and e.get_int(&"amount") > 0:
			return {"t": e.time, "amount": e.get_int(&"amount")}
		if e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("key", "")) == String(BattleStats.RES_HP) and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST) and int(e.payload.get("delta", 0)) < 0:
			return {"t": e.time, "amount": -int(e.payload.get("delta", 0))}
	return {}


static func frame_prep(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-09 A1 · 正式路线：拿先手准备、读回，26 开战：前三次自主命中对手 +3/+6/+9，第一次实际掉血即中断，战记写明")
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	t.check(flow.pick_spawn(ENTRY), "出生点 %d" % ENTRY)
	_tough(run)
	t.check(_take(t, g, P07AndreusFeintRun.PREP), "6 级位拿先手准备")
	t.check(P07AndreusFeintRun.prep_held(run), "拿着先手准备")
	var fx := E.of(P07AndreusFeintRun.rule(run))
	t.check(fx != null and fx.prep and fx.rush_uid == 0 and fx.feint_uid == 0, "这一局编进玩家的开场规则：只开先手")
	t.check(flow.save() and flow.continue_run() and flow.run != run, "存档、读回")
	run = flow.run
	t.check(P07AndreusFeintRun.prep_held(run), "读回：仍拿着")
	var spec := run.compile_player(true)
	t.eq(spec.set_rules.filter(func(r: AbilityRule) -> bool: return E.of(r) != null).size(), 1, "编出来的玩家只多一条开场规则")
	var result := _fight(t, g)
	if result == null:
		L4._free(g)
		return
	var lines := O.lines_of(result.log)
	var opens := lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == E.A_OPEN)
	t.check(opens.size() == 1 and bool(opens[0]["prep"]), "开场一条：先手开着")
	var preps := lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == E.A_PREP)
	var ends := lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == E.A_PREP_END)
	var loss := _first_loss(result)
	t.check(not preps.is_empty() and preps.size() <= 3, "加了 %d 次（最多三次）" % preps.size())
	t.eq(preps.map(func(r: Dictionary) -> int: return int(r["bonus"])), [3, 6, 9].slice(0, preps.size()), "依次 +3、+6、+9")
	t.eq(preps.map(func(r: Dictionary) -> int: return int(r["n"])), [1, 2, 3].slice(0, preps.size()), "第 1、2、3 次")
	t.check(preps.all(func(r: Dictionary) -> bool: return int(r["raw_after"]) - int(r["raw_before"]) == _fp(float(int(r["bonus"])))), "每一下原始伤害只多那一笔")
	var weapons := {}
	for it in run.board.items():
		var inst := it as ItemInstance
		if inst != null and inst.def != null and inst.def.tags.has(&"weapon"):
			weapons[inst.uid] = true
	t.check(preps.all(func(r: Dictionary) -> bool: return weapons.has(int(r["uid"]))), "加给的都是棋盘上的武器")
	# 每一条加值都落在一次自主出手之后、打到对手身上
	var ok_hits := true
	for r in preps:
		var hit := false
		for e in result.log:
			if e.name == BattleEvent.DAMAGE and e.time == int(r["t"]) and e.side == 1 and e.get_int(&"uid") == int(r["uid"]):
				hit = true
				break
		ok_hits = ok_hits and hit
	t.check(ok_hits, "每一下都是同一时刻那件对对手的伤害")
	t.eq(ends.size(), 1, "先手结束一次")
	if not ends.is_empty():
		var end: Dictionary = ends[0]
		if preps.size() < 3:
			t.eq([String(end["why"]), int(end["t"]), int(end.get("amount", -1))], [E.E_HIT, int(loss.get("t", -1)), int(loss.get("amount", -1))],
				"第一次实际掉血（%.1f 秒，%d）即中断" % [StatMath.to_float(int(loss.get("t", 0))), StatMath.to_int(int(loss.get("amount", 0)))])
		else:
			t.eq(String(end["why"]), E.E_DONE, "三次都加完")
		t.check(preps.all(func(r: Dictionary) -> bool: return int(r["t"]) <= int(end["t"])), "中断之后不再加")
	var said := BattleNarrator.lines(result, ["me", "foe"], [{}, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	var want_end := P07AndreusFeintRunText.log_text(ends[0], func(_u: int) -> String: return "") if not ends.is_empty() else "?"
	t.check(said.any(func(l: String) -> bool: return l.ends_with(want_end)), "战记写中断：%s" % want_end)
	t.check(said.filter(func(l: String) -> bool: return l.contains(P07AndreusFeintRunText.tx("prep").substr(0, 5))).size() == preps.size(), "战记每次加值一句")
	L4._free(g)
	Support.cleanup(PREFIX)


static func frame_interrupt(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-09 A1 · 正式路线换装：只留一把短剑，26 开战：1.0 秒 +3，1.2 秒第一次实际掉血即中断，之后回血不重开、不再加")
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	flow.pick_spawn(ENTRY)
	# 不抬生命上限：药会在掉血后真的用上（核「治疗不重开」）
	t.check(_take(t, g, P07AndreusFeintRun.PREP), "6 级位拿先手准备")
	var kept := 0
	for it in run.board.items():
		var inst := it as ItemInstance
		if inst == null or inst.def == null or not inst.def.tags.has(&"weapon"):
			continue
		if kept == 0 and inst.def.id == &"shortsword":
			kept = inst.uid
		else:
			run.board.remove(inst.uid)
	t.check(kept != 0, "棋盘上只留一把短剑")
	var result := _fight(t, g)
	if result == null:
		L4._free(g)
		return
	var lines := O.lines_of(result.log)
	var preps := lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == E.A_PREP)
	var ends := lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == E.A_PREP_END)
	var loss := _first_loss(result)
	t.eq(preps.map(func(r: Dictionary) -> Array: return [int(r["uid"]), int(r["bonus"])]), [[kept, 3]], "掉血前只打出一下：短剑 +3")
	t.check(not preps.is_empty() and int(preps[0]["t"]) < int(loss.get("t", 0)), "那一下在第一次掉血之前")
	t.eq(ends.map(func(r: Dictionary) -> Array: return [String(r["why"]), int(r["t"]), int(r.get("amount", -1)), int(r["used"]), int(r["left"])]),
		[[E.E_HIT, int(loss.get("t", -1)), int(loss.get("amount", -1)), 1, 2]], "受到攻击实际掉血即中断，用了 1 次、余下 2 次作废")
	var healed := false
	var later_hits := 0
	for e in result.log:
		if e.side == 0 and e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("key", "")) == String(BattleStats.RES_HP) and int(e.payload.get("delta", 0)) > 0 and e.time > int(loss.get("t", 0)):
			healed = true
		if e.side == 1 and e.name == BattleEvent.DAMAGE and e.get_int(&"uid") == kept and e.time > int(loss.get("t", 0)):
			later_hits += 1
	t.check(healed, "掉血后药用上了，生命回升")
	t.check(later_hits > 0, "中断后短剑照常还在打（%d 下）" % later_hits)
	t.eq(lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == E.A_PREP and int(r["t"]) > int(loss.get("t", 0))).size(), 0,
		"回血后也不重开、不再加")
	var said := BattleNarrator.lines(result, ["me", "foe"], [{}, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	var want := P07AndreusFeintRunText.tx("end_hit") % P07AndreusFeintRunText.num(int(loss.get("amount", 0)))
	t.check(said.any(func(l: String) -> bool: return l.ends_with(want)), "战记写：%s" % want)
	L4._free(g)
	Support.cleanup(PREFIX)


static func frame_without(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-09 A1 · 对照：无信出发但 6 级拿谈判 → 26 同一场没有先手记录；拿了先手后改信 → 暂停，不编进玩家")
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	flow.pick_spawn(ENTRY)
	_tough(run)
	t.check(_take(t, g, "01P2"), "6 级位拿谈判")
	t.check(not P07AndreusFeintRun.prep_held(run) and P07AndreusFeintRun.rule(run) == null, "没拿先手：没有开场规则")
	var result := _fight(t, g)
	t.check(result != null and O.lines_of(result.log).is_empty(), "26 这一场没有一条开场记录")
	L4._free(g)
	# 改信暂停（构造：拿了先手后奉神）
	var g2 := _depart(root)
	var run2: RunState = g2.flow.run
	if run2 == null:
		t.check(false, "再出发")
		L4._free(g2)
		Support.cleanup(PREFIX)
		return
	g2.flow.pick_spawn(ENTRY)
	t.check(_take(t, g2, P07AndreusFeintRun.PREP), "6 级位拿先手准备")
	run2.select_faith(&"hunt")
	t.check(not P07AndreusFeintRun.prep_held(run2) and run2.compile_player(true).set_rules.all(func(r: AbilityRule) -> bool: return E.of(r) == null), "改信：暂停，不编进玩家")
	L4._free(g2)
	Support.cleanup(PREFIX)

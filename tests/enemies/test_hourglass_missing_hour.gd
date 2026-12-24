## HOUR-BOSS-03：少掉的一小时（设计稿 docs/plans/2026-12-24-third-bosses.md「少掉的一小时」）——
## 三种位置各打一次：那 5 秒双方都不出手，持续伤害和回复照走，到点的等这一段过完马上出手；敌情写的次数和真打一致；
## 三位首领机会一样，没掷中他的种子和原来一样；多出来的一小时每趟一次
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const Trophy := preload("res://tests/run/test_trophy_01.gd")
const BOSS := &"missing_hour"
const SEC := StatMath.ONE
const TIER := 3
const KIT := ["bloodletter", "steel_stiletto", "siege_hammer", "salve"]


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _foe(c: TestSupport.Content, from: int, hp := 9000) -> CombatantSpec:
	var content: Dictionary = Trio._build(c, BOSS, TIER, 0)["content"]
	content[MissingHour.KEY] = from
	var spec := EnemyKit.spec_of(content, c.enemies, c.pool, c.items)
	spec.max_hp = hp * SEC
	return spec


## 在不在少掉的那一段里（头尾两个时刻不算：头上那一刻先停手，尾上那一刻马上出手，另外查）
static func _inside(time: int, from: int) -> bool:
	var at := time % MissingHour.ROUND
	return at >= from * SEC and at < from * SEC + MissingHour.GAP


static func run_gap(t: TestCase) -> void:
	t.begin("HOUR-BOSS-03 · 三种位置各打一次：少掉的 5 秒双方都不出手，流血和回复照走；到点的一过完马上出手；重打一致")
	var c := _c()
	for from in MissingHour.STARTS:
		var me := Trio._player(c, KIT, 9000.0)
		var foe := _foe(c, from)
		t.eq(foe.trick_value, from, "哪一段")
		var pack := BattleDiagPack.capture(me, foe, Trio._rng("hour"), 45.0, null)
		var r := BattleSim.run(me, foe, Trio._rng("hour"), 45.0)
		pack.expected = BattleDiagPack.summary(r)
		t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
		var fired := [0, 0]
		var stray := 0
		var ends := 0
		var bleeding := 0
		for e in r.log:
			if e.name == BattleEvent.ITEM_FIRED:
				fired[e.side] += 1
				stray += int(_inside(e.time, from))
				ends += int(e.time % MissingHour.ROUND == (from * SEC + MissingHour.GAP) % MissingHour.ROUND)
			elif e.name == BattleEvent.DAMAGE and _inside(e.time, from):
				bleeding += 1
		t.eq(stray, 0, "第 %d 秒起没人出手" % from)
		t.check(fired[0] > 6 and fired[1] > 6 and ends >= 2, "别的时候照打 %s，过完马上出手 %d" % [str(fired), ends])
		t.check(bleeding > 0, "流血照走 %d" % bleeding)
		var text := "\n".join(BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "他"], [{}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l)))
		t.eq(text.count("这一小时少掉了"), 3 if from == 5 else 2, "战记一圈写一行")
	t.eq(MissingHour.start_of(0), 5, "没写哪一段的照 5 秒")


static func run_wait(t: TestCase) -> void:
	t.begin("HOUR-BOSS-03 · 那一段里：排着的挪到段尾，提前不进来，新排的也不早于段尾；身上状态的不动；回复照走")
	var c := _c()
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": 1000.0, "max_stamina": 160.0, "regen_stamina": 12.0}
	var ctx := BattleContext.new()
	ctx.sides = [CombatantRuntime.from_spec(BattleCompiler.compile(Bosses._board(t, c, [["knife", Vector2i(0, 0)]]), CompileInput.of(base)), 0), CombatantRuntime.from_spec(_foe(c, 5), 1)] as Array[CombatantRuntime]
	for s in ctx.sides:
		s.bind_context(ctx)
	var me := ctx.sides[0]
	var rt: RuleRuntime = me.rules.filter(func(x: RuleRuntime) -> bool: return x.source_uid != 0)[0]
	var bleed := RuleRuntime.create(rt.rule, 0, BuffInstance.new(), 0)
	ctx.schedule.push(6 * SEC, rt)
	ctx.schedule.push(7 * SEC, bleed)
	ctx.now = 5 * SEC
	FoeTrick.resolve_due(ctx)
	t.eq(ctx.schedule.peek_time(), 7 * SEC, "状态的还在第 7 秒")
	t.check(ItemHold.holds(me, rt, 9 * SEC) and not ItemHold.holds(me, rt, 10 * SEC), "带动不了，到第 10 秒为止")
	t.eq(ctx.schedule.advance_time(rt, 4 * SEC, 6 * SEC), 10 * SEC, "提前不进来")
	ctx.schedule.pop()
	ctx.schedule.pop()
	ctx.schedule.push(8 * SEC, rt)
	t.eq(ctx.schedule.peek_time(), 10 * SEC, "新排的也等")
	var regen := me.stat(BattleStats.REGEN_STAMINA)
	me.resources.change(BattleStats.RES_STAMINA, -150 * SEC, BattleEvent.REASON_COST)
	me.settle_regen(5 * SEC)
	var had := me.resources.current(BattleStats.RES_STAMINA)
	me.settle_regen(8 * SEC)
	t.check(regen > 0 and me.resources.current(BattleStats.RES_STAMINA) > had, "耐力照回")


static func run_blood(t: TestCase) -> void:
	t.begin("HOUR-BOSS-03 · 流血、中毒只对他有用，另外两位照旧免疫")
	var c := _c()
	var foe := _foe(c, 5)
	t.check(not foe.immune_buffs.has(&"bleed") and not foe.immune_buffs.has(&"poison"), "他不免疫")
	for id: StringName in [&"great_clock", &"pendulum_foreman"]:
		t.check(c.enemies.enemy(id).immune_buffs.has(&"bleed") or EnemyKit.spec_of(Trio._build(c, id, TIER, 0)["content"], c.enemies, c.pool, c.items).immune_buffs.has(&"bleed"), String(id))


static func frame_drop(t: TestCase, _root: Window) -> void:
	t.begin("HOUR-BOSS-03 · 多出来的一小时：他一半掉；用掉一件行动钟 +6，每趟一次；存读照旧；去第二张图时用过没用过跟着走，多的钟不跟")
	var c := Trophy._content()
	var drops := 0
	for i in 40:
		drops += int((Trio._build(_c(), BOSS, TIER, i)["content"].get("spoils", []) as Array).has("spare_hour"))
	t.check(drops >= 10 and drops <= 30, "%d / 40" % drops)
	var r := Trophy._haul(t, c, &"clockwork_hourglass")
	var clock := CountdownModule.of(r)
	r.board = Trophy._board(c)
	r.travel.clock.total = 12
	var one := Trophy._add(r, &"spare_hour", Vector2i(0, 0))
	var two := Trophy._add(r, &"spare_hour", Vector2i(1, 0))
	var was := clock.left()
	var heard := [0]
	clock.given.connect(func() -> void: heard[0] += 1)
	t.eq(clock.to_dict().has("hour_used"), false, "没用过不写字段")
	var panel := preload("res://tests/ui/test_prebattle_no_drop_249.gd")._panel(r, "")
	var act := func(uid: int) -> ItemActions.Action: return panel.board_actions(uid).filter(func(a: ItemActions.Action) -> bool: return a.id == &"spare_hour")[0]
	one.set_locked(true)
	t.check(not act.call(one.uid).enabled, "锁着的点不了")
	one.set_locked(false)
	t.check(act.call(one.uid).enabled, "右键能用")
	act.call(one.uid).run.call()
	t.eq([clock.left(), r.board.has_item(one.uid), heard[0]], [was + 6, false, 1], "多 6 点，东西没了")
	t.eq([clock.spare_hour_why(), clock.use_spare_hour(two), clock.left(), r.board.has_item(two.uid)], ["spare_hour.used", false, was + 6, true], "第二件这一趟用不了")
	t.check(not act.call(two.uid).enabled, "灰着")
	panel.free()
	var back := CountdownModule.new()
	back.restore(clock.to_dict())
	t.eq([back.hour_used, back.hour_clock, back.carry_value], [true, 6, clock.carry_value], "存读")
	t.eq(LinkedTrip.MODULES[&"countdown"], ["carry_value", "hour_used"], "跟着走的")


static func frame_run(t: TestCase, root: Window) -> void:
	t.begin("HOUR-BOSS-03 · 正式开局：三位首领机会一样，三种位置都有；没掷中他的种子和原来一样；迹象、次数和真打是同一份")
	var game: Node = Setup._game(root, "missing_hour")
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.core_clears.append(&"clockwork_hourglass")
	var rs := f.begin(f.chapter_of(&"clockwork_hourglass"), null, 3, [] as Array[int], null, [], preload("res://tests/map/test_map03_thunder_ridge.gd")._normal(f), &"small")
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	var core := Q._core(rs)
	var initial := core.content.duplicate(true)
	var seen := {}
	var starts := {}
	var kept := 0
	var held := rs.run_seed
	for s in 300:
		rs.run_seed = 5000 + s
		core.content = initial.duplicate(true)
		var got := HourglassCore.build(rs, core, rs.difficulty, {})
		seen[got.get("enemy", "")] = int(seen.get(got.get("enemy", ""), 0)) + 1
		if got.get("enemy", "") == "missing_hour":
			starts[got[MissingHour.KEY]] = int(starts.get(got[MissingHour.KEY], 0)) + 1
			t.check(HourglassCore.valid(rs, got), "编得出")
		elif s < 40:
			kept += 1
			t.check(str(got) == str(HourglassCore.build_pair(rs, core, rs.difficulty, {})), "种子 %d 照旧" % rs.run_seed)
	rs.run_seed = held
	t.check(int(seen.get("missing_hour", 0)) >= 75 and int(seen.get("missing_hour", 0)) <= 125 and seen.size() == 3 and kept > 15, "机会 %s" % str(seen))
	t.eq(starts.size(), 3, "三种位置 %s" % str(starts))
	while core.content.get("enemy", "") != "missing_hour":
		rs.core_reward = {}
		rs.run_seed += 1
		core.content = initial.duplicate(true)
		HourglassCore.apply(rs, rs.difficulty, {})
	t.eq(rs.core_reward, {}, "没有另一套核心奖励")
	if rs.sign_enemy != "":
		t.check(Signs.message(rs, core, 1).contains("四点到五点之间"), Signs.message(rs, core, 1))
		t.check(Signs.message(rs, core, 2).contains("少掉的一小时"), Signs.message(rs, core, 2))
	rs.player_baseline = CombatantBaseline.with_hp(100000)
	for id: StringName in [&"war_pack", &"longsword", &"knife", &"warding_charm"]:
		S.activate(rs, id)
	rs.travel.start_at(core.id)
	rs.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	f._go(GameFlow.Screen.PREBATTLE, f._prebattle_payload())
	var spec := rs.events.pending_battle_spec()
	t.check(FoeTrick.intel(spec).contains("第 %d～%d 秒" % [spec.trick_value, spec.trick_value + 5]), FoeTrick.intel(spec))
	var counts := rs.events.hour_preview(spec)
	var weapons := rs.battle_board().items().filter(func(i: ItemInstance) -> bool: return i.def.has_tag(&"weapon"))
	t.eq(counts.size(), weapons.size(), "每件武器都写了")
	var dial := game.find_child("MissingDial", true, false) as MissingDial
	t.check(dial != null and dial.visible and dial.from == spec.trick_value, "钟面")
	var fought: Array = []
	rs.events.battle_finished.connect(func(_n: MapNode, got: BattleResult, _w: bool) -> void: fought.append(got))
	var me := rs.hooks.preview_spec() as CombatantSpec
	rs.events.start_pending_battle()
	var done := fought[0] as BattleResult
	var last := StatMath.to_float(done.duration)
	print("真打 %.1f 秒，次数 %s" % [last, str(counts)])
	var real := MissingHour.read(done.log, me)
	for uid: int in counts:
		if last > 40.0:
			t.eq(real[uid], counts[uid], "两圈都打满")
		elif last > 20.0:
			t.eq(real[uid][0], counts[uid][0], "第一圈")
		t.check(counts[uid][0] > 0, "第一圈有出手")
	t.check(last > 20.0, "至少打满一圈")
	game.free()
	S.cleanup("missing_hour")

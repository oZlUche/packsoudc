## MINE-BOSS-03 提灯的监工（设计稿 docs/plans/2026-12-24-lamp-foreman.md）——
## 灯路和敌情画的一致，每次挪动的时间对；一格照到就算；敲灯、半血变大；五种灯贴着的一直亮；监工的灯头 8 秒急速；小背包他多一成生命
extends RefCounted

const D := preload("res://tests/battle/test_map07_d_bosses.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Mine4 := preload("res://tests/battle/test_map04_c_bosses.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const S := preload("res://tests/run/flow_support.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const BOSS := &"lamp_foreman"


static func _uid(board: GridInventory, id: StringName) -> int:
	return D._uid(board, id)


static func _grid(t: TestCase, c: TestSupport.Content, size: Vector2i, kit: Array) -> GridInventory:
	var board := GridInventory.new(size, 0, false)
	for row: Array in kit:
		t.check(board.place(ItemInstance.create(c.items.get_def(StringName(String(row[0])))), row[1]), "摆得下 %s" % str(row))
	return board


## 真的监工，生命改大，打不死
static func _boss(c: TestSupport.Content, board: GridInventory, me: CombatantSpec, hp := 90000.0) -> CombatantSpec:
	var foe := Bosses._foe(c, BOSS, D.TIER, 0)
	foe.max_hp = StatMath.from_float(hp)
	LampSweep.aim(foe, board, me)
	return foe


static func _moves(r: BattleResult) -> Array[BattleEvent]:
	return D._rows(r).filter(func(e: BattleEvent) -> bool: return e.payload.has("lamp"))


static func run_path(t: TestCase) -> void:
	t.begin("灯路：从左上开始之字形往下；边上不满 3×3 的照样算一块；整块没有格子的跳过；再接 4×4 那一趟")
	var c := D._c()
	var at := func(rows: Array[Array], side: int) -> Array: return rows.filter(func(b: Array) -> bool: return b[0] == side).map(func(b: Array) -> Array: return b.slice(1, 5))
	var plan := LampSweep.plan(_grid(t, c, Vector2i(8, 7), []), CombatantSpec.new())
	t.eq(at.call(plan, 3), [[0, 0, 3, 3], [3, 0, 3, 3], [6, 0, 2, 3], [6, 3, 2, 3], [3, 3, 3, 3], [0, 3, 3, 3], [0, 6, 3, 1], [3, 6, 3, 1], [6, 6, 2, 1]], "8×7 分九块")
	t.eq(at.call(plan, 4), [[0, 0, 4, 4], [4, 0, 4, 4], [4, 4, 4, 3], [0, 4, 4, 3]], "变大以后四块")
	var bags := GridInventory.new(Vector2i(10, 8), 0, true)
	for spot: Vector2i in [Vector2i(1, 1), Vector2i(7, 5)]:
		t.check(bags.place(ItemInstance.create(c.items.get_def(&"bag_leather")), spot), "放包 %s" % spot)
	var frame := LampSweep.frame_of(bags)
	plan = LampSweep.plan(bags, CombatantSpec.new())
	t.eq(frame.position, Vector2i(1, 1), "从包的外框算起")
	t.check(plan.all(func(b: Array) -> bool: return LampSweep.covered_in(bags, Rect2i(b[1], b[2], b[3], b[4])) > 0), "没有格子的块跳过")
	t.check(at.call(plan, 3).size() < ceili(frame.size.x / 3.0) * ceili(frame.size.y / 3.0), "真的跳过了几块")
	t.eq(LampSweep.plan(null, CombatantSpec.new()), [] as Array[Array], "没有棋盘不报错")


static func run_times(t: TestCase) -> void:
	t.begin("每 4 秒一挪，每第 4 镐敲灯多停 2 秒；敌情上画的秒数就是打起来的秒数，走完从头来")
	var c := D._c()
	var board := _grid(t, c, Vector2i(6, 5), [["knife", Vector2i(0, 0)], ["steel_axe", Vector2i(5, 0)]])
	var me := D._me(board, 90000.0)
	var foe := _boss(c, board, me)
	t.eq(LampSweep.swing_of(foe), StatMath.from_float(2.4), "一镐 2.4 秒")
	t.eq(LampSweep.arrivals(9, LampSweep.swing_of(foe)).map(func(x: int) -> float: return StatMath.to_float(x)), [0.0, 4.0, 8.0, 14.0, 18.0, 24.0, 28.0, 34.0, 38.0], "9.6、19.2、28.8 秒敲灯，各多停 2 秒")
	var r := BattleSim.run(me, foe, Trio._rng("lamp"), 60.0)
	var moves := _moves(r)
	var want := LampSweep.arrivals(moves.size(), LampSweep.swing_of(foe))
	t.eq(moves.map(func(e: BattleEvent) -> int: return e.time), want, "一分钟里每次挪动的时刻")
	t.eq(moves.slice(0, 6).map(func(e: BattleEvent) -> Array: return e.payload["lamp"]), [[0, 0, 3, 3], [3, 0, 3, 3], [3, 3, 3, 2], [0, 3, 3, 2], [0, 0, 3, 3], [3, 0, 3, 3]], "照的几块，走完从头来")
	var knocks := D._rows(r).filter(func(e: BattleEvent) -> bool: return e.payload.has("armor"))
	t.eq(knocks.slice(0, 2).map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [9.6, 19.2], "敲灯的时刻")
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("lamp"), 60.0, null)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	var text := D._text(r, board)
	t.check(text.any(func(x: String) -> bool: return x.contains("灯照到第 1 块，照着")) and text.any(func(x: String) -> bool: return x.contains("敲了一下灯，灯多停 2 秒，护甲 +40")), "战记")
	t.check(not BattleInputCodec.encode(Trio._player(c, ["knife"], 100.0), [] as Array[AbilityRule], {}).has("trick_blocks"), "平常的战斗包不多字段")


static func run_dark(t: TestCase) -> void:
	t.begin("没照到的急速 −50%，有一格照到就照常；开战第一轮就算；敲灯加 40 护甲")
	var c := D._c()
	var board := _grid(t, c, Vector2i(6, 5), [["knife", Vector2i(0, 0)], ["steel_great_axe", Vector2i(2, 0)], ["steel_axe", Vector2i(5, 0)]])
	var me := D._me(board, 90000.0)
	var foe := _boss(c, board, me)
	var rt := CombatantRuntime.from_spec(me, 0)
	var boss := CombatantRuntime.from_spec(foe, 1)
	var ctx := BattleContext.create(rt, boss, Trio._rng("dark"))
	var rate := func(id: StringName) -> float: return StatMath.to_float(rt.item_stat(_uid(board, id), BattleStats.HASTE, StatMath.ONE))
	t.eq([rate.call(&"knife"), rate.call(&"steel_great_axe"), rate.call(&"steel_axe")], [1.0, 1.0, 0.5], "第一块：小刀整件在里面，巨斧一列在里面，斧头在外面")
	t.eq(ctx.initial_cooldowns(0)[_uid(board, &"steel_axe")], StatMath.from_float(1.8), "斧头第一下 0.9 秒变 1.8 秒")
	boss.trick.resolve(ctx, boss)
	boss.trick.resolve(ctx, boss)
	t.eq([rate.call(&"knife"), rate.call(&"steel_great_axe"), rate.call(&"steel_axe")], [0.5, 1.0, 1.0], "挪到第二块")
	var had := boss.resources.maximum(BattleStats.RES_ARMOR) if boss.resources.has(BattleStats.RES_ARMOR) else 0
	var rule: RuleRuntime = boss.rules.filter(func(x: RuleRuntime) -> bool: return boss.tags_of(x.source_uid).has(&"weapon"))[0]
	for i in 4:
		boss.trick.after_fire(RuleContext.create(ctx, boss, rule), true)
	t.eq(boss.resources.maximum(BattleStats.RES_ARMOR) - had, 40 * StatMath.ONE, "四镐一次，40 护甲")


static func run_half(t: TestCase) -> void:
	t.begin("生命掉到一半：灯当场变 4×4，从左上重新走，每 3 秒一挪；回血以后不变回去")
	var c := D._c()
	var board := _grid(t, c, Vector2i(6, 5), [["steel_axe", Vector2i(5, 0)]])
	var me := D._me(board, 90000.0)
	var boss := CombatantRuntime.from_spec(_boss(c, board, me, 1000.0), 1)
	var rt := CombatantRuntime.from_spec(me, 0)
	var ctx := BattleContext.create(rt, boss, Trio._rng("half"))
	var lamp := boss.trick as LampSweep
	lamp.resolve(ctx, boss)
	ctx.now = 2 * StatMath.ONE
	var hit := func(n: float) -> void: DamageResolver.deal(ctx, boss, StatMath.from_float(n), DamageTypes.BLEED, 0, 0, DamagePacket.Route.EFFECT, "test")
	hit.call(499.0)
	t.eq([lamp.size, lamp.due()], [3, 4 * StatMath.ONE], "还差一点")
	hit.call(1.0)
	t.eq([lamp.size, lamp.at, lamp.due()], [4, 0, 5 * StatMath.ONE], "变大，3 秒后挪")
	boss.heal(ctx, StatMath.from_float(400.0))
	hit.call(400.0)
	t.eq([lamp.size, lamp.due()], [4, 5 * StatMath.ONE], "再掉一次不重来")
	ctx.now = lamp.due()
	lamp.resolve(ctx, boss)
	t.eq([lamp.at, lamp.due(), rt.slowed.is_empty()], [1, 8 * StatMath.ONE, true], "第二块照着斧头")


static func run_lamps(t: TestCase) -> void:
	t.begin("五种灯：整件贴在它四周一圈里的一直亮，伸出去一格就不算")
	var c := D._c()
	for id in LampSweep.LAMPS:
		var board := _grid(t, c, Vector2i(8, 7), [[String(id), Vector2i(4, 4)], ["knife", Vector2i(3, 4)], ["steel_great_axe", Vector2i(6, 4)], ["quenched_dagger", Vector2i(0, 0)]])
		var dark := LampSweep.dimmed(board, D._me(board))
		t.eq([dark.has(_uid(board, &"knife")), dark.has(_uid(board, &"steel_great_axe")), dark.has(_uid(board, &"quenched_dagger"))], [false, true, true], String(id))


static func run_small(t: TestCase) -> void:
	t.begin("16 格以内的背包，他生命多一成；再填一次不会叠；背包变大就收回")
	var c := D._c()
	var small := _grid(t, c, Vector2i(4, 4), [["knife", Vector2i(0, 0)]])
	var big := _grid(t, c, Vector2i(6, 5), [["knife", Vector2i(0, 0)]])
	var foe := Bosses._foe(c, BOSS, D.TIER, 0)
	var hp := foe.max_hp
	for i in 2:
		LampSweep.aim(foe, small, D._me(small))
		t.eq(foe.max_hp, roundi(hp * 1.1), "小背包")
	t.check(LampSweep.intel(foe).contains("生命多 10%"), "敌情写明")
	LampSweep.aim(foe, big, D._me(big))
	t.eq([foe.max_hp, LampSweep.intel(foe).contains("你的包小")], [hp, false], "大背包")


static func run_foreman_lamp(t: TestCase) -> void:
	t.begin("监工的灯：紧挨着的东西头 8 秒急速 +30%，隔一格的没有；8 秒以后照常；悬停写得出来")
	var c := D._c()
	var board := _grid(t, c, Vector2i(8, 7), [["foreman_lamp", Vector2i(0, 0)], ["steel_axe", Vector2i(1, 0)], ["knife", Vector2i(3, 0)]])
	var me := D._me(board, 90000.0)
	var axe := _uid(board, &"steel_axe")
	var gaps := func(spec: CombatantSpec, uid: int) -> Array:
		var last := 0.0
		var out := []
		for e in BattleSim.run(spec, Trio._player(c, [], 90000.0), Trio._rng("glow"), 12.0).log:
			if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
				out.append(snappedf(StatMath.to_float(e.time) - last, 0.01))
				last = StatMath.to_float(e.time)
		return out
	var got: Array = gaps.call(me, axe)
	t.eq("%.2f %.2f" % [got[0], got[-1]], "0.69 0.90", "斧头 0.9 秒：头 8 秒 0.69 秒，之后 0.9 秒")
	t.eq((gaps.call(me, _uid(board, &"knife")) as Array).min(), (gaps.call(me, _uid(board, &"knife")) as Array).max(), "隔一格的小刀前后一样")
	t.eq(BattleInputCodec.encode(me, [] as Array[AbilityRule], {})["items"].filter(func(x: Dictionary) -> bool: return x.has("early")).size(), 1, "战斗包只多这一件的字段")
	var tip := AdjacencyText.grant(c.items.get_def(&"foreman_lamp").adjacency)
	t.check(tip.contains("头 8 秒") and tip.contains("+30%"), "悬停：%s" % tip)


static func run_in_run(t: TestCase) -> void:
	t.begin("一局里：迹象、敌情；战前画的灯路和开战的一样；掉监工的灯")
	var got := Mine4._with_boss(t, Base._content(), BOSS)
	if got.is_empty():
		return
	var r: RunState = got[1]
	var core := Mine4._core(r)
	t.check(Signs.message(r, core, 1).contains("粉笔线") and Signs.message(r, core, 2).contains("提灯的监工"), "两条迹象")
	r.travel.start_at(core.id)
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	var spec := r.events.pending_battle_spec()
	t.eq([spec.trick_blocks, spec.trick_uids], [LampSweep.plan(r.battle_board(), r.compile_player(true)), LampSweep.dimmed(r.battle_board(), r.compile_player(true))], "敌情按现在的背包")
	t.check(FoeTrick.intel(spec).contains("【急速】−50%"), "敌情有一行")
	t.check(str(r.enemies.enemy(BOSS).loot_chance).contains("foreman_lamp"), "掉监工的灯")
	r.dispose()
	S.cleanup(Mine4.SLOT)
	S.cleanup(Mine4.Mine.SLOT)

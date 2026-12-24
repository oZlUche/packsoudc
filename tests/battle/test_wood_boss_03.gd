## WOOD-BOSS-03 数年轮的樵夫（设计稿 docs/plans/2026-12-24-ring-counter.md）——
## 数到 12 到 7 每一档、抬手 1 秒；百器、宠物、追加、没命中都算；5 秒不出手也劈；三成以后换手不再数；敌情估的第一斧和实打对得上；有年轮的木墩
extends RefCounted

const D := preload("res://tests/battle/test_map07_d_bosses.gd")
const M6 := preload("res://tests/battle/test_map06_d_bosses.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Hundred := preload("res://tests/run/test_skill_hundred_01.gd")
const Kits := preload("res://tools/sim/boss_kits.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const S := preload("res://tests/run/flow_support.gd")
const BOSS := RingCount.BOSS


static func _grid(t: TestCase, c: TestSupport.Content, size: Vector2i, kit: Array) -> GridInventory:
	var board := GridInventory.new(size, 0, false)
	for row: Array in kit:
		t.check(board.place(ItemInstance.create(c.items.get_def(StringName(String(row[0])))), row[1]), "摆得下 %s" % str(row))
	return board


static func _boss(c: TestSupport.Content, hp := 0.0) -> CombatantSpec:
	var foe := Bosses._foe(c, BOSS, D.TIER, 0)
	if hp > 0.0:
		foe.max_hp = StatMath.from_float(hp)
	return foe


static func _ctx(me: CombatantSpec, foe: CombatantSpec) -> BattleContext:
	return BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), Trio._rng("rings"))


static func _chops(r: BattleResult) -> Array[int]:
	var out: Array[int] = []
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 1:
			out.append(e.time)
	return out


static func run_steps(t: TestCase) -> void:
	t.begin("每出手 12、11、10、9、8、7、7 次一斧，抬手 1 秒；战记、战斗包重跑一致")
	var c := D._c()
	var board := _grid(t, c, Vector2i(8, 7), [["steel_axe", Vector2i(0, 0)], ["knife", Vector2i(4, 0)], ["salve", Vector2i(6, 0)]])
	var me := D._me(board, 90000.0)
	var foe := _boss(c, 90000.0)
	var r := BattleSim.run(me, foe, Trio._rng("rings"), 60.0)
	var weapons := board.items().filter(func(i: ItemInstance) -> bool: return i.def.has_tag(&"weapon")).map(func(i: ItemInstance) -> int: return i.uid)
	var n := 0
	var got := []
	var at: Array[int] = []
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") in weapons:
			n += 1
		elif e.name == BattleEvent.EFFECT_RESOLVED and e.payload.has("counted"):
			got.append([n, e.get_int(&"counted")])
			at.append(e.time + RingCount.WINDUP)
			n = 0
	t.eq(got.slice(0, 8), [[12, 12], [11, 11], [10, 10], [9, 9], [8, 8], [7, 7], [7, 7], [7, 7]], "药膏不算，两把武器合在一起数")
	t.eq(_chops(r).slice(0, 8), at.slice(0, 8), "抬手 1 秒后落下")
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("rings"), 60.0, null)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	t.check(D._text(r, board).any(func(x: String) -> bool: return x.contains("数到 12，抬起了斧子")), "战记")


static func run_all_strikes(t: TestCase) -> void:
	t.begin("宠物、没命中、百器都算一次")
	var c := D._c()
	for id in ["pet_ember_pup", "knife"]:
		var board := _grid(t, c, Vector2i(8, 7), [[id, Vector2i(0, 0)]])
		var alone := _ctx(D._me(board), _boss(c))
		var tally := alone.sides[1].trick as RingCount
		tally.item_fired(alone, 0, board.items()[0].uid, false)
		t.eq(tally.count, 1, id)
		tally.item_fired(alone, 1, 1, true)
		t.eq(tally.count, 1, "他自己出手不算")
	var ghost := _boss(c, 90000.0)
	ghost.only_damage_type = DamageTypes.FIRE
	var knife := D._me(_grid(t, c, Vector2i(8, 7), [["knife", Vector2i(0, 0)]]), 90000.0)
	var r := BattleSim.run(knife, ghost, Trio._rng("miss"), 20.0)
	t.eq(r.log.any(func(e: BattleEvent) -> bool: return e.payload.get("counted", 0) == 12), true, "打不着他也数到 12")
	var run := Hundred._run()
	var spec := Hundred._spec(run, Hundred._board(run, ["knife", "steel_axe", "short_spear"])[0], 5000.0)
	var ctx := _ctx(spec, _boss(c, 90000.0))
	var res := BattleSim.run_context(ctx, 20.0)
	var trick := ctx.sides[1].trick as RingCount
	var fired := res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0).size()
	var cards := Hundred._hits(res).size()
	var spent := 0
	for e in res.log:
		spent += int(e.payload.get("counted", 0)) if e.name == BattleEvent.EFFECT_RESOLVED else 0
	t.check(cards > 0, "百器打出 %d 下" % cards)
	t.eq(spent + trick.count, fired + cards, "出手 + 百器 = 数到的")
	run.dispose()


static func run_idle(t: TestCase) -> void:
	t.begin("5 秒没出手，抬手 1 秒劈一斧；落下再等 5 秒；也让下一斧少数一次")
	var c := D._c()
	var ctx := _ctx(D._me(_grid(t, c, Vector2i(8, 7), []), 90000.0), _boss(c))
	var r := BattleSim.run_context(ctx, 20.0)
	t.eq(_chops(r).map(func(x: int) -> float: return StatMath.to_float(x)), [6.0, 12.0, 18.0], "第 6、12、18 秒")
	t.eq((ctx.sides[1].trick as RingCount).need(), 9, "下一斧数到 9")
	t.check(D._text(r, GridInventory.new(Vector2i(2, 2), 0, false)).any(func(x: String) -> bool: return x.contains("等得不耐烦")), "战记")


static func run_bare(t: TestCase) -> void:
	t.begin("生命到三成：抬着的那一斧也不劈了，改用手每 1.6 秒一下，不再数")
	var c := D._c()
	var ctx := _ctx(D._me(_grid(t, c, Vector2i(8, 7), []), 90000.0), _boss(c, 1000.0))
	var boss: CombatantRuntime = ctx.sides[1]
	var trick := boss.trick as RingCount
	ctx.now = 2 * StatMath.ONE
	for i in 12:
		trick.extra_strike(ctx, 0)
	t.eq(trick.due(), 3 * StatMath.ONE, "抬手")
	DamageResolver.deal(ctx, boss, StatMath.from_float(699.0), DamageTypes.BLEED, 0, 0, DamagePacket.Route.EFFECT, "test")
	t.eq(trick.due(), 3 * StatMath.ONE, "还差一点")
	DamageResolver.deal(ctx, boss, StatMath.from_float(1.0), DamageTypes.BLEED, 0, 0, DamagePacket.Route.EFFECT, "test")
	t.eq(trick.due(), -1, "三成，斧子扔了")
	trick.extra_strike(ctx, 0)
	t.eq([trick.count, boss.stacks_of(RingCount.MARK)], [0, 0], "不再数，头上的数也没了")
	var r := BattleSim.run_context(ctx, 8.0)
	t.eq(_chops(r).map(func(x: int) -> String: return "%.1f" % StatMath.to_float(x)), ["3.6", "5.2", "6.8"], "手刨从这时起每 1.6 秒")


static func run_forecast(t: TestCase) -> void:
	t.begin("敌情：十二套构筑估的第一斧和实打相差不超过半秒；能挨几斧跟着生命变；斧子不会暴击")
	var c := D._c()
	var body := CombatantBaseline.new()
	body.base_stats = Kits.BODY
	var worst := 0.0
	var seen_chops := 0
	for kit: String in Kits.KITS:
		var board := GridInventory.new(Kits.SIZE, 0, false)
		for id: String in Kits.KITS[kit]:
			board.try_add(ItemInstance.create(c.items.get_def(StringName(id))), true)
		var me := BattleCompiler.compile(board, CompileInput.of(body))
		var foe := _boss(c)
		RingCount.aim(foe, me)
		t.check(foe.trick_value > 0, kit)
		for s in 5:
			var r := BattleSim.run(me, foe, Trio._rng([kit, s]))
			var at := RingCount._first_chop(r)
			if at > 0:     # 运气好先打到三成，就没有这一斧
				seen_chops += 1
				worst = maxf(worst, absf(StatMath.to_float(at - foe.trick_value)))
	t.check(seen_chops >= 50 and worst <= 0.5, "60 场里最多差 %.2f 秒" % worst)
	var naked := func(hp: float) -> CombatantSpec: return D._me(GridInventory.new(Vector2i(4, 4), 0, false), hp)
	t.eq([100.0, 300.0, 5000.0].map(func(hp: float) -> int: return RingCount.bears(_boss(c), naked.call(hp))), [1, 3, 9], "第几斧倒下，最多数到 9")
	var seen := _boss(c)
	RingCount.aim(seen, naked.call(300.0))
	var text := FoeTrick.intel(seen)
	t.check(text.contains("第 6 秒落第一斧，第 3 斧会劈倒你"), text)


static func run_stump(t: TestCase) -> void:
	t.begin("有年轮的木墩：挨着的武器合计每出手 12 次，接着命中的那一下翻倍；没挨着的不算")
	var c := D._c()
	var kit := [["ringed_stump", Vector2i(2, 2)], ["knife", Vector2i(1, 2)], ["steel_axe", Vector2i(4, 2)], ["shortsword", Vector2i(7, 0)]]
	var board := _grid(t, c, Vector2i(9, 7), kit)
	var near := [D._uid(board, &"knife"), D._uid(board, &"steel_axe")]
	var me := D._me(board, 90000.0)
	for it in me.items:
		it.stats.ensure(BattleStats.CRIT_CHANCE).base = 0
	var r := BattleSim.run(me, Trio._player(c, [], 90000.0), Trio._rng("stump"), 30.0)
	var hits := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and not e.payload.has("pure") and not e.payload["crit"])
	var least := func(uid: int) -> int: return hits.filter(func(e: BattleEvent) -> bool: return e.get_int(&"uid") == uid).map(func(e: BattleEvent) -> int: return e.get_int(&"amount")).min()
	var n := 0
	var big := []
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") in near:
			n += 1
		elif e in hits and e.get_int(&"amount") >= int(least.call(e.get_int(&"uid"))) * 1.9:
			big.append([n, e.get_int(&"uid") in near])
	t.eq(big.slice(0, 3), [[13, true], [25, true], [37, true]], "第 13、25、37 下翻倍")


static func run_in_run(t: TestCase) -> void:
	t.begin("一局里：迹象、敌情按现在的背包、必掉木墩")
	var f := M6._facing(t, BOSS)
	if f == null:
		return
	var r := f.run
	r.sign_enemy = String(BOSS)
	var core := WoodCore.core_node(r)
	t.check(Signs.message(r, core, 1).contains("树桩") and Signs.message(r, core, 2).contains("数年轮的樵夫"), "两条迹象")
	var spec := r.events.pending_battle_spec()
	var again := EnemyKit.spec_of(core.content, r.enemies, r.pool, r.items, true)
	RingCount.aim(again, r.compile_player(true))
	t.eq([spec.trick_value, spec.trick_rows], [again.trick_value, again.trick_rows], "敌情按现在的背包")
	t.check(FoeTrick.intel(spec).contains("他劈一斧 140"), FoeTrick.intel(spec))
	t.check(absf(StatMath.to_float(spec.max_hp) - 1150.0 * 2.4) <= 6.0, "生命 %s" % StatMath.to_float(spec.max_hp))
	t.eq(r.enemies.enemy(BOSS).loot_chance.get("ringed_stump", 0), 1, "必掉木墩")
	r.dispose()
	S.cleanup(M6.Wood.SLOT)

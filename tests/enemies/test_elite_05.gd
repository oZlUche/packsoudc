## ELITE-05：废墟、沙漏、山径各一名精英（设计稿 docs/plans/2026-12-24-elites-5.md）——
## 秉烛的：三支蜡烛各减两成，暴击或单下 40 吹灭一支；一对铜偶：武器轮流打，差超过三成少的那个补血；走索的：走到中间的 2 秒才挨得实。
## 三张图的精英点各有两成换成新的一位，没换到的点一处不变
extends RefCounted

const E1 := preload("res://tests/enemies/test_elite_01.gd")
const E3 := preload("res://tests/enemies/test_elite_03.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Locals := preload("res://tests/enemies/test_hunter_02_locals.gd")
const CANDLE := &"candle_keeper"
const TWINS := &"brass_twins"
const ROPE := &"rope_walker"
const WHERE := {CANDLE: [&"free_mode", &"standard_ruins"], TWINS: [&"clockwork_hourglass", &"clockwork"], ROPE: [&"thunder_ridge", &"thunder_ridge"]}
const ARMS := {CANDLE: ["candle_snuffer"], TWINS: ["doll_saber", "doll_saber"], ROPE: ["balance_pole"]}
const FIGHTS := 40
## 每名：[打得轻松的, 打得费劲的]
const KITS := {
	CANDLE: [2, ["granite_maul", "round_shield", "salve"], ["knife", "knife", "knife", "knife"]],
	TWINS: [3, ["steel_broadsword", "steel_broadsword"], ["granite_maul", "knife"]],
	ROPE: [3, ["granite_maul", "round_shield", "salve"], ["warhammer", "knife"]],
}


static func _ctx(c: TestSupport.Content, id: StringName) -> BattleContext:
	var ctx := BattleContext.new()
	var me := E1._me(GridInventory.new(Vector2i(8, 7), 0, false), 9000.0)
	ctx.sides.assign([CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(Locals._foe(c, id), 1)])
	for s in ctx.sides:
		(s as CombatantRuntime).bind_context(ctx)
	if (ctx.sides[1] as CombatantRuntime).trick.due() == 0:
		FoeTrick.resolve_due(ctx)
	return ctx


## 打一下，返回真掉了多少。用雷电打，格挡不挡
static func _hit(ctx: BattleContext, amount: float, crit := false, pure := false, route := DamagePacket.Route.ATTACK) -> float:
	var him := ctx.sides[1] as CombatantRuntime
	var p := DamagePacket.create(DamageTypes.LIGHTNING, StatMath.from_float(amount), him, 0, 0, route)
	p.crit = crit
	p.pure = pure
	var before := him.resources.current(BattleStats.RES_HP)
	DamageResolver.resolve(ctx, p)
	return snappedf(StatMath.to_float(before - him.resources.current(BattleStats.RES_HP)), 0.01)


static func run_candles(t: TestCase) -> void:
	t.begin("ELITE-05 · 秉烛的：39 吹不灭、40 吹得灭、暴击多轻都灭；这一下按吹灭前减；全灭停 2 秒，不再点回来")
	var c := E1._c()
	var ctx := _ctx(c, CANDLE)
	var him := ctx.sides[1] as CombatantRuntime
	var trick := him.trick as CandleGuard
	t.eq([trick.lit, him.stacks_of(CandleGuard.MARK)], [3, 3], "开战三支")
	t.eq([_hit(ctx, 39.0), trick.lit], [15.6, 3], "39：减六成，没灭")
	t.eq([_hit(ctx, 40.0), trick.lit, him.stacks_of(CandleGuard.MARK)], [16.0, 2, 2], "40：还按三支减，灭一支")
	t.eq([_hit(ctx, 5.0, true), trick.lit], [3.0, 1], "5 点的暴击也灭一支，按两支减四成")
	t.eq([_hit(ctx, 50.0, false, false, DamagePacket.Route.EFFECT), trick.lit], [40.0, 1], "不是武器打的：减两成，吹不灭")
	t.eq([_hit(ctx, 10.0, false, true), trick.lit], [10.0, 1], "真实伤害不减")
	t.check(him.held.is_empty(), "还没停")
	ctx.now = 3 * StatMath.ONE
	t.eq([_hit(ctx, 40.0), trick.lit, him.stacks_of(CandleGuard.MARK)], [32.0, 0, 0], "最后一支")
	t.check(not him.held.is_empty() and him.held.values().all(func(x: int) -> bool: return x == 5 * StatMath.ONE), "停到 5 秒")
	t.eq([_hit(ctx, 40.0), trick.lit], [40.0, 0], "以后照算")
	var foe := Locals._foe(c, CANDLE)
	var uid := Locals._weapon(foe, &"candle_snuffer")
	foe.max_hp = StatMath.from_float(90000.0)
	var r := BattleSim.run(E1._me(E3._kit(t, c, ["granite_maul", "warhammer"]), 90000.0, 9000.0), foe, Trio._rng(1), 30.0)
	var notes := Locals._notes(r)
	t.eq(notes.map(func(e: BattleEvent) -> int: return e.get_int(&"left")), [2, 1, 0], "一场吹三回")
	var dark := StatMath.to_float(notes[-1].time)
	t.check(not Locals._fires(r, 1, uid).any(func(x: float) -> bool: return x > dark and x < dark + 2.0), "停的两秒里没出手")
	t.check(Locals._fires(r, 1, uid).any(func(x: float) -> bool: return x >= dark + 2.0), "之后接着打")


static func run_twins(t: TestCase) -> void:
	t.begin("ELITE-05 · 一对铜偶：轮流挨打，打过头的不算；差正好三成不补，多一点就补 8；倒下的不起来，它那把刀停了")
	var c := E1._c()
	var ctx := _ctx(c, TWINS)
	var him := ctx.sides[1] as CombatantRuntime
	var trick := him.trick as TwinDolls
	var half := trick.half
	var whole := him.resources.current(BattleStats.RES_HP)
	t.eq([trick.hp[0] + trick.hp[1], absi(trick.hp[0] - trick.hp[1]) <= 1], [whole, true], "各一半")
	_hit(ctx, 10.0)
	_hit(ctx, 20.0)
	t.eq([half - trick.hp[0], whole - half - trick.hp[1]], [StatMath.from_float(10.0), StatMath.from_float(20.0)], "一下左、一下右")
	@warning_ignore("integer_division")
	trick.hp = [half, half - half * TwinDolls.GAP / 100]
	t.check(not trick.gap_open(), "正好三成：不补")
	trick.hp[1] -= 1
	t.check(trick.gap_open(), "多一点：补")
	him.resources.change(BattleStats.RES_HP, trick.hp[0] + trick.hp[1] - him.resources.current(BattleStats.RES_HP), BattleEvent.REASON_DAMAGE)
	var low := trick.hp[1]
	ctx.now = StatMath.ONE
	FoeTrick.resolve_due(ctx)
	t.eq([trick.hp[0], trick.hp[1] - low], [half, TwinDolls.MEND], "补给少的那个 8 点")
	trick.hp = [StatMath.from_float(30.0), StatMath.from_float(80.0)]
	him.resources.change(BattleStats.RES_HP, StatMath.from_float(110.0) - him.resources.current(BattleStats.RES_HP), BattleEvent.REASON_DAMAGE)
	t.eq([_hit(ctx, 500.0), trick.hp[0]], [30.0, 0], "左边只剩 30，打 500 也只掉 30")
	t.eq(him.held.size(), 1, "左边那把刀停了")
	ctx.now = 2 * StatMath.ONE
	FoeTrick.resolve_due(ctx)
	t.eq(trick.hp[0], 0, "倒下的不补")
	t.eq([_hit(ctx, 10.0), _hit(ctx, 10.0), trick.hp[1]], [10.0, 10.0, StatMath.from_float(60.0)], "之后都打右边")
	t.eq(_hit(ctx, 500.0), 60.0, "右边也倒")
	t.check(not him.is_alive(), "两个都倒才算赢")
	for kit: Array in [["granite_maul", "knife"], ["steel_twin_blades", "poison_vial"]]:
		var r := BattleSim.run(E1._me(E3._kit(t, c, kit), 90000.0, 9000.0), EnemyKit.spec_of(Trio._build(c, TWINS, 3, 0)["content"], c.enemies, c.pool, c.items), Trio._rng(2), 120.0)
		var left := {}
		for e in r.log:
			if e.name in [BattleEvent.STATUS_STACKED, BattleEvent.STATUS_UNSTACKED] and TwinDolls.MARKS.has(e.get_name(&"buff")):
				left[e.get_name(&"buff")] = e.get_int(&"stacks")
		t.eq([r.winner, left.values()], [0, [0, 0]], "%s 打完，两格都归零" % str(kit))


static func run_rope(t: TestCase) -> void:
	t.begin("ELITE-05 · 走索的：2 秒到 4 秒之间照算，1.99 和 4.00 都减半；6 秒一趟；真实伤害不减")
	var c := E1._c()
	for row: Array in [[0.0, 10.0], [1.99, 10.0], [2.0, 20.0], [3.99, 20.0], [4.0, 10.0], [7.99, 10.0], [8.0, 20.0], [10.0, 10.0]]:
		var ctx := _ctx(c, ROPE)
		ctx.now = StatMath.from_float(row[0])
		t.eq(_hit(ctx, 20.0), row[1], "%.2f 秒打 20" % row[0])
		t.eq(_hit(ctx, 20.0, false, true), 20.0, "%.2f 秒真实伤害" % row[0])
	var foe := Locals._foe(c, ROPE)
	var r := BattleSim.run(E1._me(E3._kit(t, c, ["knife"]), 90000.0), foe, Trio._rng(1), 15.0)
	var marks := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.get_name(&"buff") == RopeWalk.MARK)
	t.eq(marks.map(func(e: BattleEvent) -> int: return e.time), [2 * StatMath.ONE, 8 * StatMath.ONE, 14 * StatMath.ONE], "头上的标记")
	t.check(marks.all(func(e: BattleEvent) -> bool: return e.get_int(&"expires_at") == e.time + RopeWalk.MIDDLE), "带 2 秒倒数")


static func run_intel(t: TestCase) -> void:
	t.begin("ELITE-05 · 战前敌情写的数就是打的数，中英文都有；台词至少九句")
	var c := E1._c()
	var want := {CANDLE: ["3", "20%", "40", "2"], TWINS: ["30%", "8"], ROPE: ["6", "2", "4", "50%"]}
	var lang := UiText.lang
	for l: String in ["zh", "en"]:
		UiText.lang = l
		for id: StringName in want:
			var text := FoeTrick.intel(Locals._foe(c, id))
			t.check(want[id].all(func(x: String) -> bool: return text.contains(x)) and not text.contains("%d"), text)
	UiText.lang = lang
	for id: StringName in WHERE:
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/authoring/barks/%s.json" % id))
		t.check(raw["lines"].size() >= 9 and raw["lines"].all(func(x: Dictionary) -> bool: return x["text"] != "" and x["texts"]["en"] != ""), "%s 的台词，中英文都写了" % id)


static func run_replay(t: TestCase) -> void:
	t.begin("ELITE-05 · 三名：战斗包存盘再重跑逐项一致；四档配装只有自己的武器、都摆得下")
	var c := E1._c()
	var me := E1._me(E3._kit(t, c, ["knife", "steel_round_shield", "poison_vial", "salve"]))
	for id: StringName in WHERE:
		var foe := EnemyKit.spec_of(Trio._build(c, id, 3, 0)["content"], c.enemies, c.pool, c.items)
		var pack := BattleDiagPack.capture(me, foe, Trio._rng("replay"), 60.0, null)
		pack.expected = BattleDiagPack.summary(BattleSim.run(me, foe, Trio._rng("replay"), 60.0))
		t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "%s" % id)
		var bad: Array = []
		for tier in 4:
			for i in 15:
				var built := Trio._build(c, id, tier, i)
				var arms := Trio._ids(built["content"]).filter(func(x: String) -> bool: return c.items.get_def(StringName(x)).has_tag(&"weapon"))
				if arms != ARMS[id] or not EnemyKit.unplaced_items(built["content"], c.items).is_empty():
					bad.append([tier, i, arms])
		t.eq(bad, [], "%s 的配装" % id)


static func run_wins(t: TestCase) -> void:
	t.begin("ELITE-05 · 每名都有一类打得轻松、一类打得费劲，差两成以上（生命 250，各 40 场）")
	var c := E1._c()
	for id: StringName in KITS:
		var got: Array[int] = []
		for i in [1, 2]:
			var me := E1._me(E3._kit(t, c, KITS[id][i]), 250.0)     # FOE-EVEN-01
			var w := 0
			for n in FIGHTS:
				w += 1 if BattleSim.run(me, EnemyKit.spec_of(Trio._build(c, id, KITS[id][0], n)["content"], c.enemies, c.pool, c.items), Trio._rng(["fight", n])).winner == 0 else 0
			got.append(w)
		t.check(got[0] - got[1] >= FIGHTS / 5.0, "%s：%s" % [id, str(got)])


static func run_share(t: TestCase) -> void:
	t.begin("ELITE-05 · 三张图的精英点各两成换成新的一位；没换到的逐点一样，普通点从不出现")
	var c := E1._c()
	for id: StringName in WHERE:
		var pool := c.enemies.pool(WHERE[id][1])
		var rows := pool.entries.duplicate()
		var seen := 0
		var moved := 0
		var wrong := 0
		for i in 1000:
			var n := MapNode.new()
			n.type = &"elite" if i < 800 else &"battle"
			n.content_seed = i * 7919 + 13
			n.danger = 1
			n.layout = {"kind": "inner"}
			var got: Array = []
			for with_row: bool in [true, false]:
				pool.entries.assign(rows if with_row else rows.filter(func(e: EnemyPoolEntry) -> bool: return e.enemy != id))
				var rng := RandomNumberGenerator.new()
				rng.seed = n.content_seed
				got.append(EnemyPlacer.pick(pool, c.enemies, n, 2, rng).enemy)
			if got[0] == id:
				seen += 1
				wrong += 1 if n.type != &"elite" else 0
			elif got[0] != got[1]:
				moved += 1
		pool.entries.assign(rows)
		t.eq([moved, wrong], [0, 0], "%s：没换到的不变，普通点没有" % id)
		t.check(seen > 130 and seen < 190, "%s：800 个精英点出现 %d 次" % [id, seen])


static func run_map(t: TestCase) -> void:
	t.begin("ELITE-05 · 正式开局：只在自己那张图的精英点；普通点不变；读档不换人")
	E1.check_map(t, WHERE, "elite_05")

## FOE-NEW-01：渡口、林海、船骸各两名新敌人 —— 各自的本事两侧都测、只在自己那张图、战前写的和开战一致，以及用试用台各打一场
extends RefCounted

const Base := preload("res://tests/enemies/test_frozen_ford_enemies.gd")
const PREFIX := "user://test_foe_new_01"
const HOME := {"frozen_ford": [&"snow_sweeper", &"bell_seal"], "tangled_wood": [&"seed_spitter", &"shed_skin"], "stranded_hulk": [&"barnacle_pack", &"net_mender"]}


static func _content(map: String) -> TestSupport.Content:
	return TestSupport.load_content(map, ["characters", "events", "loadouts", "difficulties", "carry"])


static func _map_of(id: StringName) -> String:
	for map: String in HOME:
		if HOME[map].has(id):
			return map
	return ""


## 两边都不出手的一场，手动挨打、手动拨钟
static func _ctx(id: StringName, hp: float = 5000.0) -> BattleContext:
	var c := _content(_map_of(id))
	var foe := Base._foe(c, id, 1)
	foe.max_hp = StatMath.from_float(hp)
	return BattleContext.create(CombatantRuntime.from_spec(Base._me(c, [&"salve"], 5000.0), 0), CombatantRuntime.from_spec(foe, 1), RandomNumberGenerator.new())


static func _hit(ctx: BattleContext, side: int, dmg: float, route := DamagePacket.Route.ATTACK, type: StringName = DamageTypes.PHYSICAL) -> int:
	var before: int = ctx.sides[side].resources.current(BattleStats.RES_HP)
	DamageResolver.deal(ctx, ctx.sides[side], StatMath.from_float(dmg), type, 1 - side, 1 if route == DamagePacket.Route.ATTACK else 0, route)
	return StatMath.to_int(before - ctx.sides[side].resources.current(BattleStats.RES_HP))


static func _at(ctx: BattleContext, sec: float) -> void:
	ctx.now = StatMath.from_float(sec)
	FoeTrick.resolve_due(ctx)


static func _buff(id: String) -> BuffDef:
	return load(ContentPaths.asset_file("buffs", id)) as BuffDef


static func run_defs(t: TestCase) -> void:
	t.begin("FOE-NEW-01 · 六名各在自己那张图，权重和同图的一样；战前说明、短句都有；别的图里没有；不进固定种子")
	var later := (load("res://tests/run/p04_formal.gd") as GDScript).get_script_constant_map()["LATER_ENEMIES"] as Array
	for map: String in HOME:
		var c := _content(map)
		var rows := {}
		for e in c.pool.entries:
			rows[e.enemy] = e
		for id: StringName in HOME[map]:
			t.eq([Array(rows[id].node_types), rows[id].weight], [[&"battle", &"elite"], 2.0], "%s 普通战和精英点" % id)
			var spec := Base._foe(c, id, 1)
			t.check(FoeTrick.intel(spec) != "" and "\n".join(StatsStrip.specials_of(spec)).contains(FoeTrick.intel(spec)), "%s 的本事写在战前敌情里" % id)
			var barks := load("res://data/barks/%s.tres" % id) as BarkDef
			t.eq([barks.lines_for(&"open", BarkLine.STRONG).size(), barks.lines_for(&"foe_low", BarkLine.STRONG).size()], [2, 2], "%s 开场、你快倒下各两句" % id)
			t.check(later.has(id), "%s 不进固定种子" % id)
			for pool_id in c.enemies._pools:
				if String(pool_id) != map:
					t.check(not (c.enemies._pools[pool_id] as EnemyPool).entries.any(func(e: EnemyPoolEntry) -> bool: return e.enemy == id), "%s 不在 %s" % [id, pool_id])


static func run_same(t: TestCase) -> void:
	t.begin("FOE-NEW-01 · 三张图原来的敌人逐种子一样：拿掉新敌人的敌池抽出来的身上东西不变")
	for map: String in HOME:
		var c := _content(map)
		var plain := c.pool.duplicate() as EnemyPool
		plain.entries = c.pool.entries.filter(func(e: EnemyPoolEntry) -> bool: return not HOME[map].has(e.enemy))
		var bad := []
		for e in plain.entries:
			for s in 5:
				var made := []
				for pool: EnemyPool in [c.pool, plain]:
					var rng := RandomNumberGenerator.new()
					rng.seed = s
					made.append(JSON.stringify(EnemyPlacer.build_content(c.enemies.enemy(e.enemy), pool, c.items, 1, rng)))
				if made[0] != made[1]:
					bad.append([e.enemy, s])
		t.eq(bad, [], map)


static func run_sweep(t: TestCase) -> void:
	t.begin("扫雪的 · 5 秒前不扫；到 5 秒你的增益各掉一层、减益不动，他的【寒冷】全清")
	var ctx := _ctx(&"snow_sweeper")
	var me: CombatantRuntime = ctx.sides[0]
	var him: CombatantRuntime = ctx.sides[1]
	me.apply_buff(_buff("resin"), 3, 0)
	me.apply_buff(_buff("blood_rage"), 1, 0)
	me.apply_buff(_buff("poison"), 2, 0)
	him.apply_buff(_buff("chill"), 4, 0)
	_at(ctx, 4.9)
	t.eq([me.stacks_of(&"resin"), him.stacks_of(&"chill")], [3, 4], "4.9 秒还没扫")
	_at(ctx, 5.0)
	t.eq([me.stacks_of(&"resin"), me.stacks_of(&"blood_rage"), me.stacks_of(&"poison"), him.stacks_of(&"chill")], [2, 0, 2, 0], "扫一下")
	_at(ctx, 10.0)
	t.eq(me.stacks_of(&"resin"), 1, "再扫一下")


static func run_dive(t: TestCase) -> void:
	t.begin("挂铃铛的海豹 · 刚好一半不下水，低于一半才下；3 秒里打不中、持续伤害照掉；出来回一成；只有一次")
	var ctx := _ctx(&"bell_seal", 1000.0)
	var it: CombatantRuntime = ctx.sides[1]
	_hit(ctx, 1, 500.0, DamagePacket.Route.EFFECT)
	t.eq([StatMath.to_int(it.resources.current(BattleStats.RES_HP)), it.trick.due()], [500, -1], "刚好一半：不下")
	ctx.now = StatMath.from_float(1.0)
	_hit(ctx, 1, 10.0, DamagePacket.Route.EFFECT)
	t.eq(it.trick.due(), ctx.now, "低于一半：下")
	_at(ctx, 1.0)
	t.eq(it.stacks_of(BellDive.MARK), 1, "头上写着在水下")
	t.eq(_hit(ctx, 1, 50.0), 0, "打不中")
	t.eq(_hit(ctx, 1, 50.0, DamagePacket.Route.ATTACK, DamageTypes.BLEED), 0, "真实的也打不中")
	ctx.now = StatMath.from_float(3.9)
	t.eq(_hit(ctx, 1, 20.0, DamagePacket.Route.DOT), 20, "持续伤害照掉")
	t.eq(_hit(ctx, 1, 50.0), 0, "3.9 秒还在水下")
	_at(ctx, 4.0)
	t.eq(StatMath.to_int(it.resources.current(BattleStats.RES_HP)), 570, "出来：470 + 100")
	t.check(_hit(ctx, 1, 50.0) > 0, "打得中了")
	_hit(ctx, 1, 150.0, DamagePacket.Route.EFFECT)
	t.eq(it.trick.due(), -1, "再低于一半也不下了")


static func run_dive_dead(t: TestCase) -> void:
	t.begin("挂铃铛的海豹 · 一下打死的不下水；水下被毒死的不再回血")
	var ctx := _ctx(&"bell_seal", 100.0)
	_hit(ctx, 1, 500.0, DamagePacket.Route.EFFECT)
	t.eq((ctx.sides[1] as CombatantRuntime).trick.due(), -1, "打死了")
	ctx = _ctx(&"bell_seal", 100.0)
	_hit(ctx, 1, 60.0, DamagePacket.Route.EFFECT)
	_at(ctx, 0.0)
	_hit(ctx, 1, 60.0, DamagePacket.Route.DOT)
	ctx.sides[1].dead = true
	_at(ctx, 3.0)
	t.eq(ctx.sides[1].resources.current(BattleStats.RES_HP), 0, "没活过来")


static func run_seed(t: TestCase) -> void:
	t.begin("吐籽的花 · 两把武器轮着粘，从左上角的开始；粘上那把这一轮慢 0.4 秒；没有武器就不粘")
	var c := _content("tangled_wood")
	var board := GridInventory.new(Vector2i(8, 6), 0, false)
	for id: StringName in [&"knife", &"shortsword"]:
		board.try_add(ItemInstance.create(c.items.get_def(id)))
	var me := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(100000.0)))
	var arms := SeedSpit.weapons_of(board, me)
	t.eq(arms.size(), 2, "两把")
	var foe := Base._foe(c, &"seed_spitter", 1)
	foe.max_hp = StatMath.from_float(100000.0)
	var clean := _fired(Base._run(me, foe), arms[0])
	foe.trick_uids = arms
	var log := Base._run(me, foe)
	var seeded: Array[int] = []
	for e in log.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"trick") == &"seed_spit":
			seeded.append(e.get_int(&"seeded"))
			t.check(e.time % SeedSpit.EVERY == 0 or seeded.size() > 6, "每 4 秒") if seeded.size() <= 2 else null
	t.eq(seeded.slice(0, 4), [arms[0], arms[1], arms[0], arms[1]], "轮着粘")
	var slow := _fired(log, arms[0])
	var i := 0
	while i < slow.size() and slow[i] == clean[i]:
		i += 1
	t.check(clean[i] >= SeedSpit.EVERY, "第一粒之前一样")
	t.eq(slow[i] - clean[i], SeedSpit.SLOW, "那一下晚 0.4 秒")
	t.eq(SeedSpit.weapons_of(GridInventory.new(Vector2i(2, 2)), me), [] as Array[int], "空背包没有")


static func _fired(res: BattleResult, uid: int) -> Array[int]:
	var out: Array[int] = []
	for e in res.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
			out.append(e.time)
	return out


static func run_skin(t: TestCase) -> void:
	t.begin("蜕皮的 · 头 5 下武器命中减半，第 6 下照吃；持续伤害不减也不算数；皮掉光以后出手快三成")
	var ctx := _ctx(&"shed_skin")
	var it: CombatantRuntime = ctx.sides[1]
	_at(ctx, 0.0)
	t.eq(it.stacks_of(SkinShed.MARK), 5, "五层旧皮")
	t.eq(_hit(ctx, 1, 40.0, DamagePacket.Route.DOT), 40, "持续伤害不减")
	t.eq(it.stacks_of(SkinShed.MARK), 5, "也不算一下")
	var hits := []
	for i in 6:
		hits.append(_hit(ctx, 1, 40.0))
	t.eq(hits, [20, 20, 20, 20, 20, 40], "前五下一半")
	t.eq([it.stacks_of(SkinShed.MARK), it.trick.period(null, 1300)], [0, 1000], "皮没了，冷却短到一点三分之一")
	t.eq(SkinShed.new().period(null, 1300), 1300, "皮还在时照旧")


static func run_barnacle(t: TestCase) -> void:
	t.begin("长满藤壶的箱子 · 不出手；6 秒长一格、每格挡 3；30 秒裂开打 60、藤壶掉光，再从头长")
	var ctx := _ctx(&"barnacle_pack")
	var me: CombatantRuntime = ctx.sides[0]
	var box: CombatantRuntime = ctx.sides[1]
	_at(ctx, 5.9)
	t.eq(box.stacks_of(BarnacleGrow.BUFF), 0, "5.9 秒没长")
	for i in 4:
		_at(ctx, 6.0 * (i + 1))
	t.eq(box.stacks_of(BarnacleGrow.BUFF), 4, "24 秒四格")
	t.eq([_hit(ctx, 1, 40.0), _hit(ctx, 1, 40.0, DamagePacket.Route.ATTACK, DamageTypes.BLEED)], [28, 40], "挡 12；真实伤害不挡")
	var before := me.resources.current(BattleStats.RES_HP)
	_at(ctx, 30.0)
	t.eq([StatMath.to_int(before - me.resources.current(BattleStats.RES_HP)), box.stacks_of(BarnacleGrow.BUFF)], [60, 0], "裂开")
	_at(ctx, 36.0)
	t.eq(box.stacks_of(BarnacleGrow.BUFF), 1, "重新长")
	var c := _content("stranded_hulk")
	var fought := Base._run(Base._me(c, [&"salve"], 100.0), Base._foe(c, &"barnacle_pack", 0))
	t.check(not fought.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 1), "它一下也没出手")
	t.eq(fought.winner, 1, "一直不打它，还是会输")


static func run_net(t: TestCase) -> void:
	t.begin("补网的 · 先罩东西最多的 2×2，罩过的不再罩，轮完从头；7 秒一网停 2 秒；空背包罩不着")
	var c := _content("stranded_hulk")
	var board := GridInventory.new(Vector2i(8, 6), 0, false)
	var put := func(id: StringName, at: Vector2i) -> int:
		var one := ItemInstance.create(c.items.get_def(id))
		t.check(board.place(one, at, 0), "放 %s" % id)
		return one.uid
	var far: int = put.call(&"shortsword", Vector2i(7, 0))
	var a: int = put.call(&"knife", Vector2i(0, 3))
	var b: int = put.call(&"knife", Vector2i(1, 3))
	var me := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(100000.0)))
	var nets := NetThrow.plan(board, me)
	t.eq(nets, [[a, b], [far]], "挨着的两把先罩")
	t.eq(NetThrow.plan(GridInventory.new(Vector2i(4, 4)), me), [], "空背包")
	var foe := Base._foe(c, &"net_mender", 1)
	foe.max_hp = StatMath.from_float(100000.0)
	foe.trick_uids.assign([a, b, far])
	foe.trick_rows.assign([0, 0, 1])
	var fight := Base._run(me, foe)
	var thrown := []
	for e in fight.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"trick") == &"net_throw" and thrown.size() < 3:
			thrown.append([StatMath.to_int(e.time), e.payload["stopped"]])
	t.eq(thrown, [[7, [a, b]], [14, [far]], [21, [a, b]]], "7 秒一网，轮着来")
	t.check(not _fired(fight, a).any(func(at: int) -> bool: return at > 7 * StatMath.ONE and at < 9 * StatMath.ONE), "罩住的 2 秒里没出手")
	t.check(_fired(fight, far).any(func(at: int) -> bool: return at > 7 * StatMath.ONE and at < 9 * StatMath.ONE), "没罩住的照打")


static func run_asked(t: TestCase) -> void:
	t.begin("战前写的头一网 = 开战头一网；挪开以后马上变")
	var f := NodeTrial.new_flow(PREFIX)
	t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "net_mender", "chapter": "stranded_hulk", "items": "knife,shortsword"}), "", "进得去")
	var ask := Base._foe(_content("stranded_hulk"), &"net_mender", 1)
	FoePrepare.apply(f.run, ask)
	t.check(ask.trick_uids.size() > 0 and FoeTrick.intel(ask).contains(ask.trick_names[0]), "写着：%s" % FoeTrick.intel(ask))
	for uid in f.run.board.items().map(func(x: ItemInstance) -> int: return x.uid):
		f.run.board.remove(uid)
	FoePrepare.apply(f.run, ask)
	t.eq([ask.trick_uids.size(), FoeTrick.intel(ask).ends_with(UiText.t("trick.net_none"))], [0, true], "空背包")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_trial(t: TestCase) -> void:
	t.begin("六名各在试用台打一场：打得完，战记写着那一手")
	for map: String in HOME:
		for id: StringName in HOME[map]:
			var f := NodeTrial.new_flow(PREFIX)
			t.eq(NodeTrial.enter(f, {"kind": "battle", "id": String(id), "chapter": map, "items": "knife,shortsword"}), "", "%s 进得去" % id)
			f.run.player_baseline = CombatantBaseline.with_hp(100000.0)
			var fought: Array[BattleResult] = []
			f.run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _ok: bool) -> void: fought.append(r))
			var rows := NodeTrial.play(f)
			t.check(rows.any(func(r: Dictionary) -> bool: return r["screen"] == "战斗"), "%s 打完了" % id)
			var told: Array[String] = []
			for e in fought[0].log:
				if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == FoeTrick.EFFECT:
					told.append(FoeTrick.message(e, func(uid: int) -> String: return "#%d" % uid))
			t.check((not told.is_empty() or id == &"snow_sweeper") and not told.has(""), "%s：%s" % [id, told.slice(0, 1)])
			NodeTrial.leave(f)
			NodeTrial.remove_saves(f)

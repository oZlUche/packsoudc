## MAP07-B：缆鼠、压舱工、灯水母 —— 各自的本事、只在船骸出现、战前写的和开战一致，以及用试用台各打一场
extends RefCounted

const Base := preload("res://tests/enemies/test_frozen_ford_enemies.gd")
const PREFIX := "user://test_map07_b"
const IDS := [&"rope_rat", &"ballast_hand", &"lamp_jelly"]
const ARMS := [&"rat_teeth", &"ballast_hook", &"jelly_tendril"]


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("stranded_hulk", ["characters", "events", "loadouts", "difficulties", "carry"])


static func run_defs(t: TestCase) -> void:
	t.begin("船骸三名敌人 · 首测数值、敌池、种族、战前说明、短句；别的图里没有")
	var c := _content()
	var rows := {}
	for e in c.pool.entries:
		rows[e.enemy] = e
	for i in IDS.size():
		var id: StringName = IDS[i]
		t.eq(Array(rows[id].node_types), [&"battle", &"elite"], "%s 普通战和精英点" % id)
		var spec := Base._foe(c, id, 1)
		t.check(FoeTrick.intel(spec) != "" and "\n".join(StatsStrip.specials_of(spec)).contains(FoeTrick.intel(spec)), "%s 的本事写在战前敌情里" % id)
		var d := c.enemies.enemy(id)
		t.eq([d.base_stats.get("max_hp"), d.base_stats.get("block", 0)], [[155, 1], [195, 2], [190, 0]][i].map(func(x: int) -> Variant: return x), "%s 的生命和格挡" % id)
		var one := ItemInstance.create(c.items.get_def(ARMS[i]))
		t.check(one.def.is_no_random_source() and one.def.description == "" and ItemValue.of_instance(one) > 0, "%s 只从敌人身上掉、说明留空、卖得掉" % ARMS[i])
		t.check(ResourceLoader.exists("res://data/barks/%s.tres" % id), "%s 有短句" % id)
	t.eq(IDS.map(func(id: StringName) -> bool: return c.enemies.enemy(id).is_wild()), [true, false, true], "鼠和水母是野兽，压舱工是人")
	for pool_id in c.enemies._pools:
		if pool_id != &"stranded_hulk":
			t.check(not (c.enemies._pools[pool_id] as EnemyPool).entries.any(func(e: EnemyPoolEntry) -> bool: return IDS.has(e.enemy)), "%s 里没有" % pool_id)


static func _ctx(c: TestSupport.Content, id: StringName) -> BattleContext:
	var foe := Base._foe(c, id, 1)
	foe.max_hp = StatMath.from_float(5000.0)
	return BattleContext.create(CombatantRuntime.from_spec(Base._me(c, [&"salve"], 5000.0), 0), CombatantRuntime.from_spec(foe, 1), RandomNumberGenerator.new())


static func _hit(ctx: BattleContext, side: int, dmg: float, route := DamagePacket.Route.ATTACK) -> void:
	DamageResolver.deal(ctx, ctx.sides[side], StatMath.from_float(dmg), DamageTypes.PHYSICAL, 1 - side, 1 if route == DamagePacket.Route.ATTACK else 0, route)


static func run_rat(t: TestCase) -> void:
	t.begin("缆鼠 · 每咬中一下少 3 点耐力，见底为止；它挨打不扣")
	var ctx := _ctx(_content(), &"rope_rat")
	var me: CombatantRuntime = ctx.sides[0]
	var full := me.resources.current(BattleStats.RES_STAMINA)
	_hit(ctx, 0, 8.0)
	_hit(ctx, 0, 8.0)
	t.eq(full - me.resources.current(BattleStats.RES_STAMINA), 6 * StatMath.ONE, "两口 6 点")
	_hit(ctx, 1, 8.0)
	t.eq(full - me.resources.current(BattleStats.RES_STAMINA), 6 * StatMath.ONE, "你打它不扣")
	me.resources.change(BattleStats.RES_STAMINA, -(me.resources.current(BattleStats.RES_STAMINA) - StatMath.ONE), &"test")
	_hit(ctx, 0, 8.0)
	t.eq(me.resources.current(BattleStats.RES_STAMINA), 0, "只剩 1 点就扣到 0")
	_hit(ctx, 0, 8.0)
	t.eq(me.resources.current(BattleStats.RES_STAMINA), 0, "不会变负")


static func run_ballast(t: TestCase) -> void:
	t.begin("压舱工 · 护甲 = 最重一件 × 5，最多 60；换下重物马上变，战前写的和开战一致")
	t.eq([0, 1, 11, 12, 30].map(BallastLoad.armor_of), [0, 5, 55, 60, 60], "每点 5，封顶 60")
	var f := NodeTrial.new_flow(PREFIX)
	t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "ballast_hand", "chapter": "stranded_hulk", "items": "linen_bolt,warhammer"}), "", "进得去")
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "停在战前")
	var run := f.run
	var hammer: ItemInstance = null
	for it: ItemInstance in run.board.items():
		if it.def.id == &"warhammer":
			hammer = it
	var heavy := ItemWeight.of_in(hammer, run.board)
	var ask := _asked(f)
	t.eq([ask.trick_value, ask.trick_names], [heavy, [Names.of_item(hammer)]], "认得出是战锤")
	t.check(FoeTrick.intel(ask).contains(" %d " % BallastLoad.armor_of(heavy)), "写着得几点：%s" % FoeTrick.intel(ask))
	run.board.remove(hammer.uid)
	var light := _asked(f)
	t.check(light.trick_value < heavy and light.trick_value > 0, "放下战锤：%d → %d" % [heavy, light.trick_value])
	run.player_baseline = CombatantBaseline.with_hp(100000.0)
	var fought: Array[BattleResult] = []
	run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _ok: bool) -> void: fought.append(r))
	f.start_battle()
	var got := -1
	for e in fought[0].log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"trick") == &"ballast_load":
			got = StatMath.to_int(e.get_int(&"amount"))
	t.eq(got, BallastLoad.armor_of(light.trick_value), "开战就是战前写的数")
	for uid in run.board.items().map(func(x: ItemInstance) -> int: return x.uid):
		run.board.remove(uid)
	var bare := _asked(f)
	t.eq([bare.trick_value, FoeTrick.intel(bare).ends_with(UiText.t("trick.ballast_none"))], [0, true], "空背包：没有护甲")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


## 战前敌情此刻问到的对手
static func _asked(f: GameFlow) -> CombatantSpec:
	var foe := Base._foe(_content(), &"ballast_hand", 1)
	FoePrepare.apply(f.run, foe)
	return foe


## 4 秒里挨 [param hits]，到点回了多少血
static func _mended(c: TestSupport.Content, hits: Array, route := DamagePacket.Route.ATTACK) -> int:
	var ctx := _ctx(c, &"lamp_jelly")
	var foe: CombatantRuntime = ctx.sides[1]
	for h: float in hits:
		_hit(ctx, 1, h, route)
	var low := foe.resources.current(BattleStats.RES_HP)
	ctx.now = LampMend.EVERY
	FoeTrick.resolve_due(ctx)
	return StatMath.to_int(foe.resources.current(BattleStats.RES_HP) - low)


static func run_jelly(t: TestCase) -> void:
	t.begin("灯水母 · 4 秒里挨 39 点照样回 14，40 点就不回；持续伤害也算；每 4 秒重新数")
	var c := _content()
	t.eq(_mended(c, [39.0]), 14, "39 点：回 14")
	t.eq(_mended(c, [40.0]), 0, "40 点：不回")
	t.eq(_mended(c, [20.0, 19.0]), 14, "合计 39")
	t.eq(_mended(c, [20.0, 20.0]), 0, "合计 40")
	t.eq(_mended(c, [20.0, 20.0], DamagePacket.Route.DOT), 0, "持续伤害一样数")
	var ctx := _ctx(c, &"lamp_jelly")
	var foe: CombatantRuntime = ctx.sides[1]
	_hit(ctx, 1, 25.0)
	t.eq(foe.stacks_of(LampMend.MARK), 15, "状态栏写着还差 15")
	_hit(ctx, 1, 15.0)
	t.eq(foe.stacks_of(LampMend.MARK), 0, "够了就收起")
	ctx.now = LampMend.EVERY
	FoeTrick.resolve_due(ctx)
	_hit(ctx, 1, 10.0)
	t.eq(foe.stacks_of(LampMend.MARK), 30, "下一段从头数")
	var low := foe.resources.current(BattleStats.RES_HP)
	ctx.now = LampMend.EVERY * 2
	FoeTrick.resolve_due(ctx)
	t.eq(StatMath.to_int(foe.resources.current(BattleStats.RES_HP) - low), 14, "第二段没够，回 14")


static func run_poison(t: TestCase) -> void:
	t.begin("灯水母 · 触须命中附 1 层中毒")
	var c := _content()
	var res := Base._run(Base._me(c, [&"salve"], 5000.0), Base._foe(c, &"lamp_jelly", 0))
	var first := 0
	for e in res.log:
		if e.name == BattleEvent.STATUS_STACKED and e.side == 0 and e.get_name(&"buff") == &"poison":
			first = e.get_int(&"delta")
			break
	t.eq(first, 1, "一层")


static func run_trial(t: TestCase) -> void:
	t.begin("三名各在试用台打一场：打得完，读档接得上，战记写着那一手")
	for id: StringName in IDS:
		var f := NodeTrial.new_flow(PREFIX)
		t.eq(NodeTrial.enter(f, {"kind": "battle", "id": String(id), "chapter": "stranded_hulk", "items": "shortsword,linen_bolt"}), "", "%s 进得去" % id)
		f.run.player_baseline = CombatantBaseline.with_hp(100000.0)
		var fought: Array[BattleResult] = []
		f.run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _ok: bool) -> void: fought.append(r))
		var rows := NodeTrial.play(f)
		t.check(rows.any(func(r: Dictionary) -> bool: return r["screen"] == "战斗"), "%s 打完了" % id)
		var told := 0
		for e in fought[0].log:
			if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == FoeTrick.EFFECT:
				told += 1
				if told == 1:
					t.check(FoeTrick.message(e, Callable()) != "", "%s 战记有字" % id)
		t.check(told > 0, "%s 用过本事" % id)
		NodeTrial.leave(f)
		NodeTrial.remove_saves(f)

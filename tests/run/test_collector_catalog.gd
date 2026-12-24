## COLLECTOR-02 收藏家【开幕献礼】与【展品图录】Ⅰ：展柜材质凑组合，01–12 各触发一次、数值和强化上限照表；
## 空手靠连弩台打赢普通敌人；展品不当武器；改信后暂停；同一份锁定结果打两次逐条一样
extends RefCounted

const Cat := preload("res://core/run/roles/collector_catalog.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "collector_catalog"
const ONE := StatMath.ONE


static func run_table(t: TestCase) -> void:
	t.begin("COLLECTOR-02 · 组合表：最低需求即亮、包含关系都保留、强化各材质各计两次；开幕献礼只开 01–06")
	t.eq(Cat.COMBOS.size(), 24, "二十四条")
	var have := {&"metal": 2, &"wood": 2}
	t.eq(Cat.lit(have, 1).keys(), ["crossbow"], "金金木木：只亮连弩台")
	have = {&"metal": 2, &"wood": 2, &"stone": 1, &"gem": 2}
	t.eq(Cat.lit(have, 1).keys(), ["crossbow", "wall", "cannon", "echo", "ram"], "设计稿静态核对第一行：01、02、05、08、09")
	t.eq(Cat.lit(have, 0).keys(), ["crossbow", "wall", "cannon"], "只有开幕献礼：图录那几条不亮")
	have = {&"metal": 2, &"wood": 2, &"stone": 1, &"gem": 4}
	var v := Cat.values(Cat.lit(have, 1))
	t.eq(int(v["cannon"]["pct"]), 50, "多两晶：炮伤 50%")
	t.eq(int(v["echo"]["pct"]), 45, "留声机 45%")
	have = {&"metal": 9, &"wood": 9, &"stone": 9}
	v = Cat.values(Cat.lit(have, 1))
	t.eq([int(v["crossbow"]["dmg"]), int(v["crossbow"]["every_ms"])], [12, 3600], "连弩台：金、木各计到两次")
	t.eq(int(v["wall"]["armor"]), 24, "铁壁：石计到两次 18+6")
	t.eq(int(v["ram"]["strip"]), 10, "攻城锤：石计到两次 6+4")
	var lows := Cat.values(Cat.lit({&"metal": 2, &"wood": 2, &"stone": 1, &"herb": 2, &"cloth": 2, &"leather": 2, &"gem": 2,
		&"bone": 2, &"flesh": 1, &"clay": 2}, 1))
	var want := {"crossbow": {"arrows": 2, "dmg": 10, "every_ms": 4000}, "wall": {"armor": 18}, "incense": {"heal": 6, "every_ms": 4000},
		"decoy": {"pct": 35}, "cannon": {"pct": 40}, "feast": {"dmg": 16}, "urn": {"heal": 16}, "echo": {"pct": 35},
		"ram": {"strip": 6}, "flask": {"stamina": 3, "gap_ms": 2000}, "grind": {"dmg": 8, "gap_ms": 3000}, "quickdraw": {"pct": 18}}
	for k in want:
		t.eq(lows.get(k, {}), want[k], "%s 数值（多一皮、一草、一布各强化一次）" % k)
	t.eq(Cat.missing(Cat.COMBOS[0], {&"metal": 2, &"wood": 1}), 1, "差一件")


static func _player(exhibit: Dictionary, items: Array = []) -> CombatantSpec:
	var s := H._spec(100.0, items)
	s.baseline = StatSet.new()
	s.baseline.set_base(BattleStats.MAX_ARMOR, 0)
	s.baseline.set_base(BattleStats.MAX_STAMINA, 100 * ONE)
	CollectorBattle.arm(s, exhibit)
	return s


static func _foe(hp: float, armor: int = 0, items: Array = []) -> CombatantSpec:
	var s := H._spec(hp, items)
	s.baseline = StatSet.new()
	s.baseline.set_base(BattleStats.MAX_ARMOR, armor * ONE)
	return s


## 定时打一下的武器：[param at] 秒一次、每次 [param dmg]
static func _gun(uid: int, at: float, dmg: float) -> CompiledItem:
	var cd := CooldownCadence.new()
	cd.seconds = at
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = dmg
	var it := H._compiled(uid, "gun", {}, [H._rule(OnSchedule.new(), cd, [e])])
	it.tags = [&"weapon"] as Array[StringName]
	return it


static func _ctx(a: CombatantSpec, b: CombatantSpec) -> BattleContext:
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), RandomNumberGenerator.new())
	ctx.overtime = null
	return ctx


static func _hp(ctx: BattleContext, side: int) -> int:
	return (ctx.sides[side] as CombatantRuntime).resources.current(BattleStats.RES_HP)


static func _res(ctx: BattleContext, side: int, key: StringName) -> int:
	return (ctx.sides[side] as CombatantRuntime).resources.current(key)


static func run_timed(t: TestCase) -> void:
	t.begin("COLLECTOR-02 · 定时：铁壁开场加甲；攻城锤先削甲再射两箭；连弩台开场及每 4 秒；回春香满首个周期；提神袋实际回血才回耐、2 秒一次")
	var ex := Cat.values(Cat.lit({&"metal": 2, &"wood": 2, &"stone": 1}, 1))
	var ctx := _ctx(_player(ex), _foe(1000.0, 10))
	H._advance_to(ctx, 0.001)
	t.eq(_res(ctx, 0, BattleStats.RES_ARMOR), 18 * ONE, "铁壁：开场 18 甲")
	t.eq(_res(ctx, 1, BattleStats.RES_ARMOR), 0, "攻城锤削 6 甲后第一箭吃掉剩下 4 甲")
	t.eq(_hp(ctx, 1), (1000 - 6 - 10) * ONE, "两箭：6 + 10 落血")
	H._advance_to(ctx, 3.9)
	t.eq(_hp(ctx, 1), 984 * ONE, "4 秒前不再射")
	H._advance_to(ctx, 4.0)
	t.eq(_hp(ctx, 1), 964 * ONE, "第 4 秒第二轮")
	# 磨牙罐：攻城锤削到零就算破甲
	ex = Cat.values(Cat.lit({&"metal": 2, &"wood": 2, &"stone": 1, &"bone": 2, &"clay": 1}, 1))
	ctx = _ctx(_player(ex), _foe(1000.0, 6))
	H._advance_to(ctx, 0.001)
	t.eq(_hp(ctx, 1), (1000 - 8 - 20) * ONE, "磨牙罐：削到零破甲 8 点，再两箭 20")
	# 回春香 + 提神袋
	ex = Cat.values(Cat.lit({&"wood": 2, &"herb": 2, &"leather": 1, &"flesh": 1}, 1))
	t.eq(ex.keys(), ["incense", "flask"], "回春香与提神袋")
	ctx = _ctx(_player(ex), _foe(1000.0))
	var me := ctx.sides[0] as CombatantRuntime
	me.resources.change(BattleStats.RES_HP, -50 * ONE, BattleEvent.REASON_DAMAGE)
	me.resources.change(BattleStats.RES_STAMINA, -100 * ONE, BattleEvent.REASON_COST)
	H._advance_to(ctx, 3.9)
	t.eq(_hp(ctx, 0), 50 * ONE, "回春香等满首个周期")
	H._advance_to(ctx, 4.0)
	t.eq(_hp(ctx, 0), 56 * ONE, "第 4 秒回 5+1（草多一件）")
	t.eq(_res(ctx, 0, BattleStats.RES_STAMINA), 3 * ONE, "实际回血：提神袋回 3 耐力")


static func run_hits(t: TestCase) -> void:
	t.begin("COLLECTOR-02 · 受伤：替身衣只减第一下；碎晶炮按实扣补甲并反击；封瓮半血急救一次")
	var ex := Cat.values(Cat.lit({&"cloth": 2, &"leather": 1}, 0))
	var ctx := _ctx(_player(ex), _foe(1000.0, 0, [_gun(9, 1.0, 20.0)]))
	H._advance_to(ctx, 1.0)
	t.eq(_hp(ctx, 0), 86 * ONE, "替身衣：第一下 20 减 30% 落 14")
	H._advance_to(ctx, 2.0)
	t.eq(_hp(ctx, 0), 66 * ONE, "第二下照打 20")
	# 碎晶炮：5 甲 100 血挨 17 → 掉 12 血，补 12 甲，打出 4
	ex = Cat.values(Cat.lit({&"metal": 1, &"gem": 2}, 0))
	var me_spec := _player(ex)
	me_spec.baseline.set_base(BattleStats.MAX_ARMOR, 5 * ONE)
	ctx = _ctx(me_spec, _foe(1000.0, 0, [_gun(9, 1.0, 17.0)]))
	H._advance_to(ctx, 1.0)
	t.eq(_hp(ctx, 0), 88 * ONE, "掉 12 血")
	t.eq(_res(ctx, 0, BattleStats.RES_ARMOR), 12 * ONE, "补等量护甲 12")
	t.eq(_hp(ctx, 1), 996 * ONE, "炮伤 12 × 40% 向下取整 4")
	# 封瓮
	ex = Cat.values(Cat.lit({&"clay": 2, &"cloth": 1}, 1))
	ctx = _ctx(_player(ex), _foe(1000.0, 0, [_gun(9, 1.0, 60.0)]))
	H._advance_to(ctx, 1.0)
	t.eq(_hp(ctx, 0), 56 * ONE, "降到 40 → 封瓮回 16")
	H._advance_to(ctx, 1.5)
	(ctx.sides[0] as CombatantRuntime).heal(ctx, 50 * ONE)
	H._advance_to(ctx, 2.0)
	t.eq(_hp(ctx, 0), 40 * ONE, "第二次跌破半血不再急救（每战一次）")


static func run_foe_hits(t: TestCase) -> void:
	t.begin("COLLECTOR-02 · 打敌人：猎宴首次跨半血追击；留声机复现柜外武器首次扣血 35%；快拔套缩短柜外武器首次等待")
	var ex := Cat.values(Cat.lit({&"bone": 2, &"flesh": 1}, 0))
	var ctx := _ctx(_player(ex, [_gun(1, 1.0, 60.0)]), _foe(100.0))
	H._advance_to(ctx, 1.0)
	t.eq(_hp(ctx, 1), (100 - 60 - 16) * ONE, "猎宴：跨过半血追击 16")
	ex = Cat.values(Cat.lit({&"wood": 2, &"gem": 2}, 1))
	t.eq(ex.keys(), ["echo"], "只亮留声机")
	ctx = _ctx(_player(ex, [_gun(1, 1.0, 20.0)]), _foe(1000.0))
	H._advance_to(ctx, 1.0)
	t.eq(_hp(ctx, 1), (1000 - 20 - 7) * ONE, "留声机：20 × 35% 向下取整 7")
	H._advance_to(ctx, 2.0)
	t.eq(_hp(ctx, 1), (1000 - 47) * ONE, "第二下不再复现")
	ex = Cat.values(Cat.lit({&"cloth": 1, &"leather": 2, &"wood": 1}, 1))
	t.eq(ex.keys(), ["quickdraw"], "只亮快拔套")
	ctx = _ctx(_player(ex, [_gun(1, 1.0, 20.0)]), _foe(1000.0))
	H._advance_to(ctx, 0.84)
	t.eq(_hp(ctx, 1), 1000 * ONE, "0.84 秒还没出手")
	H._advance_to(ctx, 0.85)
	t.eq(_hp(ctx, 1), 980 * ONE, "首次等待缩短 15%：0.85 秒出手")
	H._advance_to(ctx, 1.84)
	t.eq(_hp(ctx, 1), 980 * ONE, "之后照原冷却")
	H._advance_to(ctx, 1.85)
	t.eq(_hp(ctx, 1), 960 * ONE, "第二下在 1.85 秒")


static func run_replay(t: TestCase) -> void:
	t.begin("COLLECTOR-02 · 同一份锁定结果打两次逐条一样；没开放、没亮的不写进战斗")
	var ex := Cat.values(Cat.lit({&"metal": 2, &"wood": 2, &"stone": 2, &"gem": 2, &"bone": 2, &"flesh": 1, &"clay": 1}, 1))
	var a := BattleSim.run_context(_ctx(_player(ex), _foe(400.0, 30, [_gun(9, 1.5, 12.0)])))
	var b := BattleSim.run_context(_ctx(_player(ex), _foe(400.0, 30, [_gun(9, 1.5, 12.0)])))
	t.eq([a.winner, a.duration, a.log.size()], [b.winner, b.duration, b.log.size()], "胜负、时长、日志条数一样")
	var ctx := _ctx(_player({}), _foe(100.0))
	t.eq(CollectorBattle.of(ctx.sides[0]).next_due(ctx, ctx.sides[0]), -1, "没有组合：不进主循环")


## 一局：收藏家带展品出征
static func _begin(t: TestCase, ids: Array) -> Array:
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var flow := Support.flow(content, PREFIX)
	flow.playtest_all_characters = false
	Support.pass_tutorials(flow)
	flow.meta.codex["linen_bolt"] = 1
	flow.meta.codex["bandage"] = 1
	var picks: Array[int] = []
	for id in ids:
		var inst := ItemInstance.create(content.items.get_def(id))
		flow.meta.warehouse.try_add(inst, true)
		picks.append(inst.uid)
	var collector := (load("res://data/characters/collector.tres") as CharacterDef).duplicate() as CharacterDef
	collector.starting_bags = [] as Array[StringName]     # 只留展示柜，柜外的地方由各条自己摆
	var rs := flow.begin(content.chapter, null, 5, picks, collector, [], null, &"", 0, -1, 0)
	if rs != null and rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	t.not_null(rs, "开局")
	return [flow, content, rs]


static func run_flow(t: TestCase) -> void:
	t.begin("COLLECTOR-02 · 正式一局：没拿牌不亮；拿开幕献礼后亮、写进战斗；空手靠连弩台打赢普通敌人；展品不参战；改信后暂停")
	var got := _begin(t, [&"copper_ore", &"copper_ore", &"oak_log", &"wooden_stick", &"gravestone_shard"])
	var _flow := got[0] as GameFlow
	var content := got[1] as TestSupport.Content
	var rs := got[2] as RunState
	if rs == null:
		return
	var have := Cat.counts(rs.board)
	t.eq([int(have.get(&"metal", 0)), int(have.get(&"wood", 0)), int(have.get(&"stone", 0))], [2, 2, 1], "柜里：金 2、木 2、石 1")
	t.eq(CollectorBattle.lit(rs.compile_player()), {}, "没拿开幕献礼：不亮")
	t.eq(Cat.board_rows(rs), [] as Array[Dictionary], "没拿牌：展柜旁不列")
	var lv := LevelModule.of(rs)
	t.check(lv.eligible(Cat.CARD_OPENING), "无信者：开幕献礼能出")
	t.check(not lv.eligible(Cat.CARD_CATALOG), "图录要先拿开幕献礼")
	lv.taken[String(Cat.CARD_OPENING)] = 1
	t.check(lv.eligible(Cat.CARD_CATALOG), "拿了开幕献礼：图录能出")
	var spec := rs.compile_player()
	t.eq(CollectorBattle.lit(spec).keys(), ["crossbow", "wall"], "亮连弩台、铁壁（攻城锤要图录）")
	t.check(spec.items.is_empty(), "展品不当武器（空手）")
	var rows := Cat.board_rows(rs)
	t.eq(rows.filter(func(r: Dictionary) -> bool: return bool(r["lit"])).map(func(r: Dictionary) -> String: return String(r["key"])), ["crossbow", "wall"], "展柜旁列已亮的")
	t.eq(rows.filter(func(r: Dictionary) -> bool: return not bool(r["lit"])).map(func(r: Dictionary) -> String: return String(r["key"])), ["incense"], "差一件的：回春香（缺草药）")
	var foe := EnemyKit.spec_of({"enemy": "raider", "strength": 0, "board": [4, 3], "items": [{"id": "knife", "at": [0, 0], "rot": 0}]},
		content.enemies, content.pool, content.items)
	t.not_null(foe, "普通敌人")
	if foe != null:
		var r := BattleSim.run(spec, foe, RandomNumberGenerator.new())
		t.eq(r.winner, 0, "空手靠连弩台和铁壁打赢普通敌人（%.1f 秒）" % StatMath.to_float(r.duration))
	lv.taken[String(Cat.CARD_CATALOG)] = 1
	t.check(lv.eligible(Cat.CARD_CATALOG), "图录选了一级：还能再选")
	t.eq(CollectorBattle.lit(rs.compile_player()).keys(), ["crossbow", "wall", "ram"], "图录开了：攻城锤亮")
	t.check(String(preload("res://ui/game/inventory_panel.gd").combo_text(rs)).contains(Cat.combo_name("ram")), "列表写出攻城锤")
	rs.selected_faith = &"brute"
	t.eq(CollectorBattle.lit(rs.compile_player()), {}, "改信（奉了神）：已选的暂停")
	Support.cleanup(PREFIX)

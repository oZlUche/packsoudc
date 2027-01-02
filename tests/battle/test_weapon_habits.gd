## WEAPON-01：赶车鞭、抛网、石连枷、釉刃、回旋骨镖、拦路长枪 —— 每把的出手习惯在战斗里、提示上、战报里都对得上
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const NEW: Array[StringName] = [&"drover_whip", &"casting_net", &"stone_flail", &"glazed_knife", &"return_dart", &"toll_pike"]


## [[id, 位置, 转几下], ...] → 体质给定的一方
static func _kit(db: ItemDatabase, rows: Array, hp: float = 100000.0, stamina: float = 1000.0, regen: float = 100.0) -> CombatantSpec:
	var board := U1._board()
	for r: Array in rows:
		if U1._put(board, db, r[0], r[1], r[2] if r.size() > 2 else 0) == null:
			TestCase.misplaced(r[0])
	return U1._spec(board, hp, stamina, regen)


static func _uid(spec: CombatantSpec, id: StringName) -> int:
	for it: CompiledItem in spec.items:
		if it.def_id == id:
			return it.source_uid
	return 0


static func _sec(fp: int) -> float:
	return roundi(StatMath.to_float(fp) * 100.0) / 100.0


## side 这一方 [param id] 出手的时刻（秒）
static func _fires(r: BattleResult, spec: CombatantSpec, id: StringName, side: int = 0) -> Array:
	var out := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == side and e.get_int(&"uid") == _uid(spec, id):
			out.append(_sec(e.time))
	return out


## [param side] 挨的每一下 [时刻, 结算前的伤害]
static func _hits(r: BattleResult, side: int = 1) -> Array:
	var out := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == side:
			out.append([_sec(e.time), roundi(StatMath.to_float(e.get_int(&"raw")))])
	return out


static func _phase(r: BattleResult, phase: String) -> Array:
	return U1._effect(r, WeaponHabits.EFFECT).filter(func(e: BattleEvent) -> bool: return String(e.payload["phase"]) == phase)


## 关掉暴击，伤害数才好对
static func _steady(spec: CombatantSpec) -> CombatantSpec:
	for it: CompiledItem in spec.items:
		it.stats.ensure(BattleStats.CRIT_CHANCE).base = 0
	return spec


#region 数据
static func run_catalog(t: TestCase) -> void:
	t.begin("WEAPON-01 · 六把都在：格数、稀有度、说明留空，搜得到")
	var db := U1._db()
	var want := {&"drover_whip": [3, 1], &"casting_net": [4, 1], &"stone_flail": [6, 2], &"glazed_knife": [2, 2], &"return_dart": [3, 2], &"toll_pike": [4, 3]}
	var cands := SearchSession.candidates(SearchRules.new(), db)
	for id: StringName in NEW:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.rarity, d.description], want[id] + [""], "%s 格数、稀有度、说明空" % id)
		t.check(d.material != "metal" and not d.is_no_random_source() and cands.has(id), "%s 不是金属，搜得到" % id)
#endregion


#region 赶车鞭
static func run_whip(t: TestCase) -> void:
	t.begin("WEAPON-01 · 赶车鞭：命中后右边挨着的武器提前；摆在左边、隔一格、不是武器都不动；耐力照付")
	var db := U1._db()
	var whip := [&"drover_whip", Vector2i(2, 0)]
	var first := func(rows: Array) -> Array:
		var spec := _kit(db, rows)
		return _fires(U1._fight(spec, U1._dummy(), 9.0), spec, &"granite_maul")
	var plain: Array = first.call([[&"granite_maul", Vector2i(3, 0)]])
	var led: Array = first.call([whip, [&"granite_maul", Vector2i(3, 0)]])
	t.eq([plain[0], led[0]], [2.6, 2.1], "2.6 秒的锤，1.2 秒那一鞭让它提前 0.5")
	t.check(led.size() > plain.size(), "九秒里多出手：%d 比 %d" % [led.size(), plain.size()])
	t.eq(first.call([[&"granite_maul", Vector2i(0, 0)], [&"drover_whip", Vector2i(3, 0)]]), plain, "锤在鞭子左边：不动")
	t.eq(first.call([whip, [&"granite_maul", Vector2i(4, 0)]]), plain, "隔一格：不动")
	var poor := _kit(db, [whip, [&"granite_maul", Vector2i(3, 0)]], 100000.0, 5.0, 0.0)
	t.eq(_fires(U1._fight(poor, U1._dummy(), 9.0), poor, &"granite_maul"), [], "付不起锤自己的耐力：推到零也打不出来")


static func run_two_whips(t: TestCase) -> void:
	t.begin("WEAPON-01 · 两根鞭子面对面：互相推，比一根快，不会没完没了")
	var db := U1._db()
	var spec := _kit(db, [[&"drover_whip", Vector2i(0, 0)], [&"drover_whip", Vector2i(1, 0), 2]])
	var r := U1._fight(spec, U1._dummy(), 6.0)
	t.check(not _phase(r, WeaponHabits.PUSH).is_empty(), "推动了")
	t.check(U1._count(r, BattleEvent.ITEM_FIRED, 0) > 10 and U1._count(r, BattleEvent.ITEM_FIRED, 0) < 20, "六秒里总共出手 %d 次" % U1._count(r, BattleEvent.ITEM_FIRED, 0))
	var rules: Array[AbilityRule] = []
	var back := BattleInputCodec.decode(BattleInputCodec.encode(spec, rules, {}), rules)
	t.eq(U1._fight(back, U1._dummy(), 6.0).log.size(), r.log.size(), "战斗输入写出再读回，打出来一样")
#endregion


#region 抛网
static func run_net(t: TestCase) -> void:
	t.begin("WEAPON-01 · 抛网：命中后对手最快就绪的那把推迟 0.8 秒，别的不动；已走的冷却不清")
	var db := U1._db()
	var foe := _kit(db, [[&"granite_maul", Vector2i(0, 0)], [&"decapitator_blade", Vector2i(3, 0)]])
	var me := _kit(db, [[&"casting_net", Vector2i(0, 0)]])
	var r := U1._fight(me, foe, 4.6)
	t.eq(_fires(r, foe, &"granite_maul", 1).slice(0, 1), [3.4], "2.0 秒的网：2.6 秒的锤改到 3.4")
	t.eq(_fires(r, foe, &"decapitator_blade", 1), [], "第二网落在最快的斩首刀上，4.5 秒没能出手")
	var bare := U1._fight(me, U1._dummy(), 5.0)
	t.eq(_phase(bare, WeaponHabits.DELAY).size(), 0, "对手没有武器：什么也不缠")


static func run_net_on_organs(t: TestCase) -> void:
	t.begin("WEAPON-01 · 抛网打魔兽：器官也算它的武器")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var def := c.enemies.enemy(&"flame_wolf")
	var wolf := EnemyKit.spec_of(EnemyPlacer.build_content(def, c.pool, c.items, def.strength, rng)["content"], c.enemies, c.pool, c.items)
	wolf.max_hp = StatMath.from_float(100000.0)
	t.check(not _phase(U1._fight(_kit(c.items, [[&"casting_net", Vector2i(0, 0)]]), wolf, 6.0), WeaponHabits.DELAY).is_empty(), "缠住了")
#endregion


#region 石连枷、釉刃
static func run_flail(t: TestCase) -> void:
	t.begin("WEAPON-01 · 石连枷：16、16、56 一轮；下一场从头轮；空心环复制的是当下那一下")
	var db := U1._db()
	var me := _steady(_kit(db, [[&"stone_flail", Vector2i(0, 0)]]))
	var seq := func(res: BattleResult) -> Array: return _hits(res).map(func(h: Array) -> int: return h[1])
	var r := U1._fight(me, U1._dummy(), 6.1)
	t.eq(seq.call(r), [16, 16, 56, 16, 16], "五下")
	t.eq(_phase(r, WeaponHabits.SMASH).size(), 1, "战报只在砸实那一下写")
	t.eq(seq.call(U1._fight(me, U1._dummy(), 1.3)), [16], "再打一场：从第一下起")


static func run_echo(t: TestCase) -> void:
	t.begin("WEAPON-01 · 空心环让石连枷再结算一次：两下一样重，轮次不多走")
	var db := U1._db()
	var me := _steady(_kit(db, [[&"stone_flail", Vector2i(0, 0)]]))
	var rt := RuleRuntime.create((me.items[0] as CompiledItem).rules[0], (me.items[0] as CompiledItem).source_uid)
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(U1._dummy(), 1), RandomNumberGenerator.new())
	var rc := RuleContext.create(ctx, ctx.sides[0], rt)
	var steps := []
	for i in 3:
		(rt.rule.effects[0] as CycleDamage).apply(rc)
		steps.append(rt.state[CycleDamage.STEP])
		ctx.echoing += 1
		(rt.rule.effects[0] as CycleDamage).apply(rc)
		ctx.echoing -= 1
		steps.append(rt.state[CycleDamage.STEP])
	t.eq(steps, [0, 0, 1, 1, 2, 2], "复制不往下轮")


static func run_knife(t: TestCase) -> void:
	t.begin("WEAPON-01 · 釉刃：20 起，每命中一次 −1，停在 6；下一场恢复")
	var db := U1._db()
	var me := _steady(_kit(db, [[&"glazed_knife", Vector2i(0, 0)]]))
	var r := U1._fight(me, U1._dummy(), 13.0)
	var got: Array = _hits(r).map(func(h: Array) -> int: return h[1])
	t.eq(got.slice(0, 3) + got.slice(13, 17), [20, 19, 18, 7, 6, 6, 6], "一路往下，停在 6")
	t.eq(_phase(r, WeaponHabits.WORN).size(), 1, "磨光只写一次")
	t.eq(_hits(U1._fight(me, U1._dummy(), 0.8))[0][1], 20, "下一场恢复")
#endregion


#region 回旋骨镖
static func run_dart(t: TestCase) -> void:
	t.begin("WEAPON-01 · 回旋骨镖：0.8 秒后飞回来，一半伤害，算同一把，不付耐力，不再飞")
	var db := U1._db()
	var me := _steady(_kit(db, [[&"return_dart", Vector2i(0, 0)]], 100000.0, 7.0, 0.0))
	var r := U1._fight(me, U1._dummy(), 8.0)
	t.eq(_hits(r), [[1.7, 22], [2.5, 11]], "耐力只够扔一次：去一下、回一下")
	t.eq(_fires(r, me, &"return_dart").size(), 1, "飞回来不算出手")
	var uids := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1).map(func(e: BattleEvent) -> int: return e.get_int(&"uid"))
	t.check(uids.size() == 2 and uids[0] == uids[1], "两下记在同一把上")
#endregion


#region 拦路长枪
static func run_pike(t: TestCase) -> void:
	t.begin("WEAPON-01 · 拦路长枪：对手武器每出手一次，这次冷却缩短 0.4 秒；对快手明显比对慢手快")
	var db := U1._db()
	var me := _kit(db, [[&"toll_pike", Vector2i(0, 0)]])
	var count := func(rows: Array) -> int:
		return _fires(U1._fight(me, _kit(db, rows), 24.1), me, &"toll_pike").size()
	var still := _fires(U1._fight(me, U1._dummy(), 24.1), me, &"toll_pike").size()
	var slow: int = count.call([[&"decapitator_blade", Vector2i(0, 0)]])
	var fast: int = count.call([[&"steel_stiletto", Vector2i(0, 0)], [&"bonefang_dagger", Vector2i(1, 0)]])
	t.eq(still, 10, "对手不出手：2.4 秒一枪")
	t.check(slow - still <= 2 and fast >= still * 3 / 2.0, "对慢手 %d 枪，对两把匕首 %d 枪" % [slow, fast])
	t.check(not _phase(U1._fight(me, _kit(db, [[&"steel_stiletto", Vector2i(0, 0)]]), 5.0), WeaponHabits.HURRY).is_empty(), "战报写早了多少")
	var pikes := _kit(db, [[&"toll_pike", Vector2i(0, 0)], [&"toll_pike", Vector2i(1, 0)]])
	var r := U1._fight(pikes, pikes, 12.0)
	t.check(U1._count(r, BattleEvent.ITEM_FIRED, 0) < 40, "两边都带枪也停得下来：%d 枪" % U1._count(r, BattleEvent.ITEM_FIRED, 0))


static func run_enemy_holds(t: TestCase) -> void:
	t.begin("WEAPON-01 · 敌人拿着时同样生效")
	var db := U1._db()
	var foe := _kit(db, [[&"drover_whip", Vector2i(0, 0)], [&"casting_net", Vector2i(1, 0)], [&"stone_flail", Vector2i(3, 0)], [&"glazed_knife", Vector2i(5, 0)], [&"return_dart", Vector2i(6, 0)], [&"toll_pike", Vector2i(5, 2)]])
	var r := U1._fight(_kit(db, [[&"shortsword", Vector2i(0, 0)]]), foe, 14.0)
	for phase: String in [WeaponHabits.PUSH, WeaponHabits.DELAY, WeaponHabits.SMASH, WeaponHabits.WORN, WeaponHabits.RETURN, WeaponHabits.HURRY]:
		var got := _phase(r, phase)
		t.check(not got.is_empty() and got.all(func(e: BattleEvent) -> bool: return e.side == 1), "%s 发生在敌人那边" % phase)
#endregion


#region 字
static func run_words(t: TestCase) -> void:
	t.begin("WEAPON-01 · 提示写清习惯，战报点得出是哪一把")
	var db := U1._db()
	var want := {&"drover_whip": "相邻的武器下次出手提前0.5秒", &"casting_net": "对手最先就绪的武器推迟0.8秒", &"stone_flail": "3击为一轮伤害依次为161656",
		&"glazed_knife": "最低为6", &"return_dart": "0.8秒后返回", &"toll_pike": "本武器剩余冷却缩短0.4秒"}
	for id: StringName in want:
		var tip: String = ItemTooltip.describe_full(ItemInstance.create(db.get_def(id)))["text"]
		var plain := RegEx.create_from_string("\\[[^\\]]*\\]").sub(tip, "", true)
		plain = RegEx.create_from_string("[\\s　]|res://[a-z_/0-9]*\\.png").sub(plain, "", true)
		t.check(plain.contains(want[id]), "%s：%s" % [id, plain])
	var text := ""
	var board := U1._board()
	U1._put(board, db, &"drover_whip", Vector2i(0, 0))
	U1._put(board, db, &"granite_maul", Vector2i(1, 0))
	var me := U1._spec(board, 1000.0, 1000.0, 100.0)
	for row: Dictionary in BattleNarrator.lines(U1._fight(me, U1._dummy(), 3.0), ["我", "他"]):
		text += BattleNarrator.plain(row) + "\n"
	t.check(text.contains("提前 0.5 秒"), "战报：%s" % text.left(300))


static func run_shown_weapon_tip(t: TestCase) -> void:
	t.begin("WEAPON-01 · 展示柜里的武器不参战，提示照样有字")
	var X := preload("res://tests/run/test_collector_exhibit.gd")
	var db := U1._db()
	var board: GridInventory = X._board(db)
	var inst: ItemInstance = null
	for item in board.items():
		if item.def.bag_exhibit:
			inst = X._put(board, db, &"drover_whip", item.origin)
	t.check(inst != null and BattleCompiler.compile_board(board).item_of(inst.uid) == null, "在柜里，不参战")
	if inst != null:
		t.check(String(ItemTooltip.describe_full(inst, board)["body"]).contains("提前"), "提示写得出来")
#endregion

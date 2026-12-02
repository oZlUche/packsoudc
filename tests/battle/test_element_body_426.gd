## 426（作者 2026-11-30）：元素之躯 —— 同属性伤害免疫（按改过之后的类型判，真实伤害照常），
## 另外两种元素 ×1.5 自己一个乘区（易伤轴、按类型的易伤之后相乘，乘完才扣护甲）；物理、毒素、流血不变
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")
const R := preload("res://tests/battle/test_reactions_175.gd")


static func _foe(body: StringName, stats: Dictionary = {}) -> CombatantSpec:
	var s := P._defender(stats)
	s.element_body = body
	return s


static func _hit_once(attacker: CombatantSpec, foe: CombatantSpec) -> BattleContext:
	var ctx := H._battle(attacker, foe)
	P._run(ctx)
	return ctx


static func _hp_after(amount: float, type: StringName, foe: CombatantSpec) -> int:
	return P._hp(_hit_once(P._attacker(amount, type), foe), 1)


static func _damage_events(ctx: BattleContext, side: int) -> Array:
	var out: Array = []
	for e in ctx.log:
		if (e as BattleEvent).name == BattleEvent.DAMAGE and (e as BattleEvent).side == side:
			out.append(e)
	return out


static func run_immune_and_boost(t: TestCase) -> void:
	t.begin("426 · 元素之躯：同属性 0、另外两种 ×1.5、物理毒素流血不变")
	DamageTypes.reset_to_builtins()
	t.eq(_hp_after(20.0, DamageTypes.FIRE, _foe(DamageTypes.FIRE)), 100, "火打火焰之躯：0")
	t.eq(_hp_after(20.0, DamageTypes.ICE, _foe(DamageTypes.FIRE)), 70, "冰打火焰之躯：20 × 1.5 = 30")
	t.eq(_hp_after(20.0, DamageTypes.LIGHTNING, _foe(DamageTypes.FIRE)), 70, "闪电打火焰之躯：30")
	t.eq(_hp_after(20.0, DamageTypes.FIRE, _foe(DamageTypes.ICE)), 70, "火打冰霜之躯：30")
	t.eq(_hp_after(20.0, DamageTypes.LIGHTNING, _foe(DamageTypes.LIGHTNING)), 100, "闪电打雷电之躯：0")
	t.eq(_hp_after(20.0, DamageTypes.PHYSICAL, _foe(DamageTypes.FIRE)), 80, "物理：照常 20")
	t.eq(_hp_after(20.0, DamageTypes.POISON, _foe(DamageTypes.FIRE)), 70, "毒素打元素灵：也 ×1.5（426 第九节）")
	t.eq(_hp_after(20.0, DamageTypes.BLEED, _foe(DamageTypes.FIRE)), 80, "流血（真实）：照常 20")
	t.eq(_hp_after(20.0, DamageTypes.ICE, P._defender()), 80, "没有元素之躯：照常 20")

	var pure := P._attacker(20.0, DamageTypes.FIRE)
	((pure.items[0] as CompiledItem).rules[0].effects[0] as DealDamage).pure = true
	t.eq(P._hp(_hit_once(pure, _foe(DamageTypes.FIRE)), 1), 80, "火的真实伤害：不取消")
	var pure_ice := P._attacker(20.0, DamageTypes.ICE)
	((pure_ice.items[0] as CompiledItem).rules[0].effects[0] as DealDamage).pure = true
	t.eq(P._hp(_hit_once(pure_ice, _foe(DamageTypes.FIRE)), 1), 80, "冰的真实伤害：也不放大")

	var ctx := _hit_once(P._attacker(20.0, DamageTypes.FIRE), _foe(DamageTypes.FIRE))
	var evs := _damage_events(ctx, 1)
	t.eq(evs.size(), 1, "免疫的那一下照发 damage 事件")
	if evs.size() == 1:
		var e := evs[0] as BattleEvent
		t.check(e.get_bool(&"immune") and e.get_bool(&"cancelled"), "带 immune（飘「免疫」）和 cancelled")
	var ctx2 := _hit_once(P._attacker(20.0, DamageTypes.ICE), _foe(DamageTypes.FIRE))
	var evs2 := _damage_events(ctx2, 1)
	t.check(evs2.size() == 1 and not (evs2[0] as BattleEvent).get_bool(&"immune"), "放大的那一下不带 immune")


static func run_separate_multiplier(t: TestCase) -> void:
	t.begin("426 · 元素之躯是独立乘区：和易伤、按类型的易伤相乘；乘完才扣护甲")
	DamageTypes.reset_to_builtins()
	var vul := _foe(DamageTypes.FIRE)
	vul.axes = {StatAxes.DAMAGE_TAKEN: 4}     # 易伤 4 层 = +20%
	t.eq(_hp_after(20.0, DamageTypes.ICE, vul), 64, "20 × 1.2 × 1.5 = 36（不是相加的 34）")
	var organ := _foe(DamageTypes.FIRE)
	organ.taken_pct = 20.0     # 按类型的易伤那一步（和剧毒同一处）
	t.eq(_hp_after(20.0, DamageTypes.LIGHTNING, organ), 64, "受到伤害 +20% 再 ×1.5：36")
	var armored := _hit_once(P._attacker(20.0, DamageTypes.ICE), _foe(DamageTypes.FIRE, {"max_armor": 40.0}))
	t.eq(P._shield(armored, 1), 10, "护甲扣的是放大后的 30")
	t.eq(P._hp(armored, 1), 100, "血不动")
	var custom := _foe(DamageTypes.FIRE)
	custom.element_body_taken = 2.0
	t.eq(_hp_after(20.0, DamageTypes.ICE, custom), 60, "倍率在数据里：2.0 → 40")


static func run_dot_and_effect_routes(t: TestCase) -> void:
	t.begin("426 · 元素之躯：持续伤害、效果打的同属性也是 0，另外两种照样 ×1.5")
	DamageTypes.reset_to_builtins()
	var ctx := H._battle(P._defender(), _foe(DamageTypes.FIRE))
	P._start(ctx)
	var victim := ctx.sides[1]
	t.eq(DamageResolver.deal(ctx, victim, StatMath.from_float(8.0), DamageTypes.FIRE, -1, 0, DamagePacket.Route.DOT), 0, "灼伤每秒的火：0")
	t.eq(DamageResolver.deal(ctx, victim, StatMath.from_float(8.0), DamageTypes.FIRE, 0, 0, DamagePacket.Route.EFFECT), 0, "效果打的火（爆燃这类）：0")
	t.eq(StatMath.to_int(DamageResolver.deal(ctx, victim, StatMath.from_float(8.0), DamageTypes.ICE, 0, 0, DamagePacket.Route.EFFECT)), 12, "效果打的冰：8 × 1.5 = 12")
	t.eq(P._hp(ctx, 1), 88, "只扣了冰那 12")


static func run_compile_and_codec(t: TestCase) -> void:
	t.begin("426 · 元素之躯从编译输入带进单位，诊断包来回不丢，特殊能力签写一行")
	var inp := CompileInput.new()
	inp.element_body = &"ice"
	inp.element_body_taken = 1.5
	var spec := BattleCompiler.compile(GridInventory.new(Vector2i(3, 3)), inp)
	t.eq(spec.element_body, &"ice", "编译：冰霜之躯")
	var rt := CombatantRuntime.from_spec(spec, 1)
	t.eq(rt.element_body, &"ice", "运行时带着")
	t.eq(rt.element_body_factor, StatMath.from_float(1.5), "倍率 1.5（定点）")
	var rules: Array[AbilityRule] = []
	var back := BattleInputCodec.decode(BattleInputCodec.encode(spec, rules, {}), rules)
	t.eq(back.element_body, &"ice", "诊断包来回：属性")
	t.eq(back.element_body_taken, 1.5, "诊断包来回：倍率")
	var old := BattleInputCodec.encode(spec, rules, {})
	old.erase("element_body")
	old.erase("element_body_taken")
	t.eq(BattleInputCodec.decode(old, rules).element_body, &"", "老诊断包：没有")
	var lines := StatsStrip.specials_of(spec)
	t.eq(lines.size(), 1, "特殊能力签多一条")
	if lines.size() == 1:
		t.check(lines[0].contains("冰霜之躯") and lines[0].contains("1.5"), "写名字和倍率：%s" % lines[0])
	t.eq(StatsStrip.element_body_line(&"fire", 1.5), "【火焰之躯】：始终带火元素（只引发反应），免疫火焰伤害，受到冰霜、闪电、毒素伤害 ×1.5", "火焰之躯那一行")
	t.eq(StatsStrip.element_body_line(&"poison", 1.5), "【毒素之躯】：始终带毒元素（只引发反应），免疫毒素伤害，受到火焰、冰霜、闪电伤害 ×1.5", "毒素之躯那一行")
	var def := EnemyDef.new()
	t.eq(def.element_body, &"", "敌人默认没有")
	t.eq(def.element_body_taken, 1.5, "默认倍率 1.5")


## 开战后给元素之躯那一方（side 1）施加 [param n] 层 [param id]
static func _aura_ctx(body: StringName) -> BattleContext:
	var ctx := R._run([])
	ctx.sides[1].element_body = body
	return ctx


static func run_aura(t: TestCase) -> void:
	t.begin("426（作者 12-01）· 元素之躯始终带本属性的印：同属性状态挂不上；别的元素每次都反应、全量算 N、它的印不耗")
	var ctx := _aura_ctx(&"fire")
	var rc := R._rc(ctx)
	R._apply("scorch", 3).apply(rc)
	t.eq(ctx.sides[1].stacks_of(&"scorch"), 0, "火焰之躯：灼伤挂不上（不受影响）")
	t.eq(R._reactions(ctx).size(), 0, "同属性不反应")
	R._apply("chill", 3).apply(rc)
	t.eq(R._reactions(ctx), [&"fire_ice"] as Array[StringName], "冰打上来：火冰反应")
	t.eq(ctx.sides[1].stacks_of(&"chill"), 0, "寒冷全被反应吃掉，不留在身上")
	var evs: Array = []
	for e in ctx.log:
		if (e as BattleEvent).name == BattleEvent.EFFECT_RESOLVED and String((e as BattleEvent).payload.get("effect", "")) == ReactionResolver.EFFECT:
			evs.append(e)
	t.check(evs.size() == 1 and (evs[0] as BattleEvent).get_int(&"stacks") == 3, "N = 新来的 3 层")
	R._apply("numb", 2).apply(rc)
	t.eq(ReactionResolver.reactions_in(ctx.log).size(), 2, "再来雷：又反应一次（印没被耗掉）")
	t.eq(ctx.sides[1].stacks_of(&"numb"), 0, "麻痹也不留")
	t.check(ReactionResolver.mark_stacks(ctx.sides[1], &"fire") > 1000, "反应里火印算很多层")
	t.eq(ReactionResolver.mark_stacks(ctx.sides[0], &"fire"), 0, "没有元素之躯的一方：照旧按身上的层数")

	var plain := R._run([])
	R._apply("chill", 3).apply(R._rc(plain))
	t.eq(plain.sides[1].stacks_of(&"chill"), 3, "对照：普通敌人寒冷照常叠 3 层")
	t.eq(R._reactions(plain).size(), 0, "也不反应")


static func run_toxic_body(t: TestCase) -> void:
	t.begin("426 第九节 · 毒素之躯（软泥怪）：毒素 0，火冰雷 ×1.5，物理流血照常；中毒挂不上，灼伤每次爆燃，流血留不下")
	DamageTypes.reset_to_builtins()
	t.eq(_hp_after(20.0, DamageTypes.POISON, _foe(DamageTypes.POISON)), 100, "直接毒素伤害：0")
	for ty in [DamageTypes.FIRE, DamageTypes.ICE, DamageTypes.LIGHTNING]:
		t.eq(_hp_after(20.0, ty, _foe(DamageTypes.POISON)), 70, "%s：×1.5" % ty)
	t.eq(_hp_after(20.0, DamageTypes.PHYSICAL, _foe(DamageTypes.POISON)), 80, "物理照常")
	t.eq(_hp_after(20.0, DamageTypes.BLEED, _foe(DamageTypes.POISON)), 80, "流血（真实）照常")
	var ctx := H._battle(P._defender(), _foe(DamageTypes.POISON))
	P._start(ctx)
	t.eq(DamageResolver.deal(ctx, ctx.sides[1], StatMath.from_float(8.0), DamageTypes.POISON, -1, 0, DamagePacket.Route.DOT), 0, "中毒每秒那一下：0")

	var a := _aura_ctx(&"poison")
	var rc := R._rc(a)
	R._apply("poison", 3).apply(rc)
	t.eq(a.sides[1].stacks_of(&"poison"), 0, "中毒挂不上")
	R._apply("scorch", 2).apply(rc)
	R._apply("scorch", 2).apply(rc)
	t.eq(R._reactions(a), [&"fire_poison"] as Array[StringName], "灼伤打上去：火毒反应")
	var n := 0
	for e in a.log:
		if (e as BattleEvent).name == BattleEvent.EFFECT_RESOLVED and String((e as BattleEvent).payload.get("effect", "")) == ReactionResolver.EFFECT:
			n += 1
	t.eq(n, 2, "两次灼伤，两次反应（印不耗）")
	R._apply("bleed", 3).apply(rc)
	t.eq(a.sides[1].stacks_of(&"bleed"), 0, "流血留不下（被反应吃掉）")

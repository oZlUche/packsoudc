## 报告 478：独立伤害增幅器（[DamageAmp]）与角色基类（[RoleBattle]、[RoleRun]）本身的规则。各张牌的数值在各自的测试里
extends RefCounted

const Fury := preload("res://tests/run/test_brutus_fury.gd")
const ONE := StatMath.ONE


static func _ring(amps: Array[DamageAmp], foe_lost: int = 0) -> BattleContext:
	var spec := Fury._make_spec(1000)
	spec.amps = amps
	return BattleContext.create(Fury._make_actor(spec, 0, 0), Fury._make_actor(Fury._make_spec(1000), foe_lost, 1), RandomNumberGenerator.new())


static func _hit(ctx: BattleContext, raw: int = 100, uid: int = 0) -> float:
	return StatMath.to_float(DamageResolver.deal(ctx, ctx.sides[1], raw * ONE, DamageTypes.PHYSICAL, 0, uid, DamagePacket.Route.ATTACK, "test"))


static func run_stacking(t: TestCase) -> void:
	t.begin("伤害增幅器 · 同号相加、异号相乘")
	t.eq(_hit(_ring([DamageAmp.make(&"a", 10), DamageAmp.make(&"a", 10)])), 120.0, "同一张牌两层：+20%")
	t.eq(_hit(_ring([DamageAmp.make(&"a", 10), DamageAmp.make(&"b", 10)])), 121.0, "两张牌：1.1 × 1.1")
	t.eq(_hit(_ring([])), 100.0, "没有就是原伤害")
	t.eq(_hit(_ring([DamageAmp.make(&"a", 10, DamageAmp.When.FOE_UNDER_HALF)], 500)), 100.0, "对手正好一半：不算")
	t.eq(_hit(_ring([DamageAmp.make(&"a", 10, DamageAmp.When.FOE_UNDER_HALF)], 501)), 110.0, "对手低于一半：算")
	var by := DamageAmp.for_items(&"c", {7: 50})
	by.once = true
	var ctx := _ring([by])
	t.eq([_hit(ctx, 100, 8), _hit(ctx, 100, 7), _hit(ctx, 100, 7)], [100.0, 150.0, 100.0], "只给一件、只用一次")
	t.eq(_hit(_ring([by]), 100, 7), 150.0, "用掉的记在这一场，下一场还有")
	t.eq(DamageAmp.swing(ctx.sides[0], 100 * ONE, [DamageAmp.make(&"d", 20, DamageAmp.When.ALWAYS, DamageAmp.At.SWING)]), 120 * ONE, "这一次出手自己带的")


static func run_card_is_data(t: TestCase) -> void:
	t.begin("伤害增幅器 · 困兽之力只是数据")
	var defs := RunBuffs.load_all()
	var card: RunBuffDef = defs[&"card_brutus_fury"]
	var ctx := RunBuffs.context([card, card])
	t.eq(ctx.amps.size(), 2, "一层一条")
	t.eq([ctx.amps[0].id, ctx.amps[0].bonus, ctx.amps[0].when], [&"card_brutus_fury", StatMath.from_percent(8), DamageAmp.When.SELF_HALF], "编号、8%、半血")
	t.check("8" in card.effects[0].describe(), "说明写得出数值")


static func run_roles(t: TestCase) -> void:
	t.begin("角色基类 · 没搬的角色什么都不做")
	t.check(RoleRun.of(null).get_script() == RoleRun, "没有局")
	for id in RoleRun.ALL:
		t.check(load(RoleRun.ALL[id]).new() is RoleRun, "%s 继承 RoleRun" % id)
	var spec := Fury._make_spec(1000)
	BrutusBattle.of(spec).swing = {3: 8}
	var a := CombatantRuntime.from_spec(spec, 0)
	BrutusBattle.of(a).swing[3] = 40
	BrutusBattle.of(a).spent_life = true
	var b := CombatantRuntime.from_spec(spec, 0)
	t.eq([BrutusBattle.of(b).swing[3], BrutusBattle.of(b).spent_life], [8, false], "两场各用各的一份")

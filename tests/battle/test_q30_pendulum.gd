extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const Pipeline := preload("res://tests/battle/test_damage_pipeline.gd")
const U := StatMath.ONE


static func _battle(cut: int, block: int = 0) -> BattleContext:
	var spec := Pipeline._defender({"block":block})
	spec.pendulum_cut = cut
	return H._battle(H._spec(100, []), spec)


static func _hit(ctx: BattleContext, at: int, raw: int = 8) -> DamagePacket:
	ctx.now = at
	var p := DamagePacket.create(DamageTypes.PHYSICAL, raw * U, ctx.sides[1], 0, 7, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, p)
	return p


static func run(t: TestCase) -> void:
	t.begin("Q30 逆摆窗口与同刻次序")
	for level in 13:
		var cut := 2 if level <= 3 else (3 if level <= 8 else 4)
		t.eq(PendulumPhase.reduction(level),cut,"进阶档位")
		var ctx := _battle(cut)
		for pair in [[0,-cut],[4*U-1,-cut],[4*U,6],[4*U,0],[4*U+1,0],[8*U-1,0],[8*U,-cut],[8*U+1,-cut],[12*U-1,-cut],[12*U,6],[12*U+1,0]]:
			var p := _hit(ctx,pair[0])
			t.eq(p.pendulum,pair[1]*U,"窗口")
			t.eq(p.pendulum_after if p.pendulum != 0 else p.final,(8+pair[1])*U,"本击")
	t.eq(_hit(_battle(4),0,1).final,0,"最低零")
	t.eq(_hit(_battle(0),4*U).final,8*U,"非监工")
	var blocked := _battle(3,20)
	t.eq(_hit(blocked,4*U).block,14*U,"格挡吃掉加伤")
	t.eq(_hit(blocked,4*U).pendulum,0,"已消费")
	t.eq(_hit(blocked,28*U).pendulum,6*U,"空窗不累计")
	t.eq(_hit(_battle(3),4*U).pendulum,6*U,"新战重置")
	var c := _battle(2)
	c.now = 4*U
	for kind in ["pure","cancelled","inverted","self","dot","effect","reaction","unknown","zero","immune"]:
		var p := DamagePacket.create(DamageTypes.PHYSICAL,U,c.sides[1],0,7,DamagePacket.Route.ATTACK)
		match kind:
			"self": p.source_side = 1
			"unknown": p.source_side = -1
			"zero": p.raw = 0
			"dot": p.route = DamagePacket.Route.DOT
			"effect": p.route = DamagePacket.Route.EFFECT
			"reaction": p.route = DamagePacket.Route.REACTION
			"immune": c.sides[1].element_body = p.type
			_: p.set(kind,true)
		DamageResolver.resolve(c,p)
		t.eq(p.pendulum,0,kind)
		t.eq(c.sides[1].pendulum_window,-1,"不消耗")
		c.sides[1].element_body = &""
	t.eq(_hit(c,4*U).pendulum,6*U,"有效首击")
	t.eq(HourglassCore.clock_weight({}),60,"均未见")
	t.eq(HourglassCore.clock_weight({"great_clock":{}}),30,"只见大钟")
	t.eq(HourglassCore.clock_weight({"pendulum_foreman":{}}),70,"只见监工")
	t.eq(HourglassCore.clock_weight({"great_clock":{},"pendulum_foreman":{}}),50,"均已见")

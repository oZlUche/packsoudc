extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")
const U := StatMath.ONE


static func run_card(t: TestCase) -> void:
	t.begin("自主出手组和首次实付")
	for dual in [false, true]:
		var a := A._def(&"first", [A._rule(OnSchedule.new(), 1.0, [A._hit(10)], [A._stamina(4)])])
		var b := A._def(&"second", [A._rule(OnSchedule.new(), 1.5, [A._hit(10)], [A._stamina(4)])])
		a.tags.assign([&"weapon", &"melee"])
		b.tags.assign([&"weapon", &"ranged"])
		if dual:
			b.tags.append(&"melee")
		var ctx := A._ctx(A._row([a, b]).board)
		var actor: CombatantRuntime = ctx.sides[0]
		MarcusBattle.of(actor).team = {"fit": 5, "combined": 2, "rotation": 3}
		BattleSim.run_context(ctx, 1.6)
		t.eq(ctx.sides[1].resources.current(BattleStats.RES_HP), (980 if dual else 978) * U, "协同排除双标")
		t.eq(actor.resources.current(BattleStats.RES_STAMINA), 13 * U, "磨合只返一次")
		t.eq(MarcusBattle.of(actor).team.get("seen", []).size(), 2, "轮休两件")

	# 口粮是布鲁图斯的、磨合是马库斯的：一个单位只有一个角色（478），分开量
	var kits: Array[ItemDef] = []
	for id: StringName in [&"first", &"second"]:
		var d := A._def(id, [A._rule(OnSchedule.new(), 1.0 if id == &"first" else 1.5, [A._hit(10)], [A._stamina(4)])])
		d.tags.assign([&"weapon", &"melee"])
		kits.append(d)
	var road := A._ctx(A._row(kits).board)
	BrutusBattle.of(road.sides[0]).ration_pct = 10
	BattleSim.run_context(road, 1.6)
	t.eq((road.sides[0] as CombatantRuntime).resources.current(BattleStats.RES_STAMINA), 14 * U, "两层口粮只返一次")

	var units := A._ctx(A._row([]).board).sides[0] as CombatantRuntime
	units.base.ensure(BattleStats.REGEN_STAMINA).base = 10 * U
	MarcusBattle.of(units).team = {"fit": 0, "combined": 0, "rotation": 2}
	for uid in [1, 1, 2, 3, 4]:
		MarcusBattle.of(units).fire(units, RuleContext.new(), uid, 0)
	t.eq(units.base.total_of(BattleStats.REGEN_STAMINA), roundi(11.8 * U), "轮休重复不算且最多三件，按原值加成")

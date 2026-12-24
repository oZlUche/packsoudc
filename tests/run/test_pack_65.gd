extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")
const BR := preload("res://core/run/brutus_road.gd")


class FakeRun:
	extends RunState
	var weight_value: int = 0
	var capacity_value: int = 0

	func carry_weight() -> int:
		return weight_value

	func carry_capacity() -> int:
		return capacity_value


static func _make_run(hearts: int, weight: int, capacity: int, reserve: int, unload: int) -> RunState:
	var run := FakeRun.new()
	run.weight_value = weight
	run.capacity_value = capacity
	run.map = MapGraph.new()
	run.character_id = &"brutus"
	run.vitality = Vitality.new(maxi(8, hearts), hearts)
	run.modules[LevelModule.ID] = LevelModule.new()
	var lv := LevelModule.of(run)
	lv.taken["card_brutus_reserve"] = reserve
	lv.taken["card_brutus_unload"] = unload
	return run


static func _spec() -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.baseline = StatSet.new()
	spec.max_hp = 300 * StatMath.ONE
	spec.baseline.ensure(BattleStats.MAX_HP).base = 300 * StatMath.ONE
	return spec


static func _armor(spec: CombatantSpec) -> int:
	return spec.baseline.ensure(BattleStats.MAX_ARMOR).base


static func _weapon(cost: float) -> ItemDef:
	return A._def(&"unload_weapon", [A._rule(OnSchedule.new(), 1.0, [A._hit(1.0)], [A._stamina(cost)])])


static func _test_compile(t: TestCase) -> void:
	t.begin("布鲁图斯开战快照：留有余力、卸肩、上限与负例")
	var spec := _spec()
	BR.compile(_make_run(8, 40, 100, 0, 0), spec)
	t.eq(_armor(spec), 0, "两项都未选：护甲 0")
	t.eq(BrutusBattle.of(spec).unload_fp, 0, "两项都未选：卸肩 0")

	spec = _spec()
	BR.compile(_make_run(8, 40, 100, 1, 0), spec)
	t.eq(_armor(spec), 12 * StatMath.ONE, "8 心、300 生命、留有余力 1 层：12 甲")
	t.eq(BrutusBattle.of(spec).unload_fp, 0, "只选留有余力：卸肩 0")

	spec = _spec()
	BR.compile(_make_run(8, 40, 100, 0, 1), spec)
	t.eq(_armor(spec), 0, "只选卸肩：护甲 0")
	t.eq(BrutusBattle.of(spec).unload_fp, StatMath.from_float(9.6), "40 重、卸肩 1 层：回 9.6 耐力")

	spec = _spec()
	BR.compile(_make_run(8, 40, 100, 1, 1), spec)
	t.eq(_armor(spec), 12 * StatMath.ONE, "两项同选：留有余力仍为 12 甲")
	t.eq(BrutusBattle.of(spec).unload_fp, StatMath.from_float(9.6), "两项同选：卸肩仍为 9.6")

	spec = _spec()
	BR.compile(_make_run(8, 40, 100, 7, 7), spec)
	t.eq(_armor(spec), 60 * StatMath.ONE, "留有余力封顶 5 层：60 甲")
	t.eq(BrutusBattle.of(spec).unload_fp, 48 * StatMath.ONE, "卸肩封顶 5 层：40 重回 48")

	spec = _spec()
	BR.compile(_make_run(8, 120, 40, 0, 1), spec)
	t.eq(BrutusBattle.of(spec).unload_fp, StatMath.from_float(9.6), "负重超过额定按额定 40 计：回 9.6")

	spec = _spec()
	BR.compile(_make_run(0, 40, 40, 1, 0), spec)
	t.eq(_armor(spec), 0, "0 心：留有余力得 0 甲")

	spec = _spec()
	BR.compile(_make_run(8, 0, 40, 0, 1), spec)
	t.eq(BrutusBattle.of(spec).unload_fp, 0, "0 重：卸肩回 0")


static func _test_runtime(t: TestCase) -> void:
	t.begin("卸肩：首件武器自主实付后回复一次，不溢出不误触，与口粮及抡圆共存")
	var r := A._row([_weapon(10.0)])
	var ctx := A._ctx(r["board"])
	var me := ctx.sides[0] as CombatantRuntime
	A._put(ctx, BattleStats.RES_STAMINA, 20.0)
	BrutusBattle.of(me).unload_fp = 8 * StatMath.ONE
	A._run(ctx, 1.05)
	t.eq(A._cur(ctx), 18, "20 − 10 + 8 = 18")
	t.eq(BrutusBattle.of(me).unload_fp, 0, "首件实付后消耗卸肩")
	var second := A._ctx(A._row([_weapon(10.0)]).board)
	BrutusBattle.of(second.sides[0]).unload_fp = 8 * StatMath.ONE
	A._run(second, 2.05)
	t.eq(A._cur(second), 8, "第二次自主实付不再回复：18 − 10 = 8")

	var r0 := A._row([_weapon(10.0)])
	var ctx0 := A._ctx(r0["board"])
	A._put(ctx0, BattleStats.RES_STAMINA, 20.0)
	A._run(ctx0, 1.05)
	t.eq(A._cur(ctx0), 10, "未选卸肩：只扣 10")

	var r1 := A._row([A._callee([A._stamina(10.0)]), A._driver()])
	var ctx1 := A._ctx(r1["board"])
	var me1 := ctx1.sides[0] as CombatantRuntime
	A._put(ctx1, BattleStats.RES_STAMINA, 20.0)
	BrutusBattle.of(me1).unload_fp = 8 * StatMath.ONE
	A._run(ctx1, 1.05)
	t.eq(A._cur(ctx1), 10, "调用出手实付不触发卸肩")
	t.eq(BrutusBattle.of(me1).unload_fp, 8 * StatMath.ONE, "非自主不消耗卸肩")

	var nw := _weapon(10.0)
	nw.tags.clear()
	var r2 := A._row([nw])
	var ctx2 := A._ctx(r2["board"])
	var me2 := ctx2.sides[0] as CombatantRuntime
	A._put(ctx2, BattleStats.RES_STAMINA, 20.0)
	BrutusBattle.of(me2).unload_fp = 8 * StatMath.ONE
	A._run(ctx2, 1.05)
	t.eq(A._cur(ctx2), 10, "非武器自主实付不触发卸肩")
	t.eq(BrutusBattle.of(me2).unload_fp, 8 * StatMath.ONE, "非武器不消耗卸肩")

	var r3 := A._row([_weapon(0.0)])
	var ctx3 := A._ctx(r3["board"])
	var me3 := ctx3.sides[0] as CombatantRuntime
	A._put(ctx3, BattleStats.RES_STAMINA, 20.0)
	BrutusBattle.of(me3).unload_fp = 8 * StatMath.ONE
	A._run(ctx3, 1.05)
	t.eq(A._cur(ctx3), 20, "零实付不回复")
	t.eq(BrutusBattle.of(me3).unload_fp, 8 * StatMath.ONE, "零实付不消耗")

	var r4 := A._row([_weapon(1.0)])
	var ctx4 := A._ctx(r4["board"])
	var me4 := ctx4.sides[0] as CombatantRuntime
	A._put(ctx4, BattleStats.RES_STAMINA, 19.0)
	BrutusBattle.of(me4).unload_fp = 8 * StatMath.ONE
	A._run(ctx4, 1.05)
	t.eq(A._cur(ctx4), 20, "回复不溢出：19 − 1 + 8 封顶 20")
	t.eq(BrutusBattle.of(me4).unload_fp, 0, "即使溢出也消耗一次")

	var r5 := A._row([_weapon(4.0)])
	var ctx5 := A._ctx(r5["board"])
	var me5 := ctx5.sides[0] as CombatantRuntime
	var uid5: int = r5["uids"][0]
	A._put(ctx5, BattleStats.RES_STAMINA, 10.0)
	BrutusBattle.of(me5).ration_pct = 10
	BrutusBattle.of(me5).swing[uid5] = 50
	BrutusBattle.of(me5).unload_fp = 2 * StatMath.ONE
	A._run(ctx5, 1.05)
	t.eq(A._cur(ctx5), 12, "口粮 2 + 抡圆 2 + 卸肩 2 独立叠加：10 − 4 + 6 = 12")
	t.eq(BrutusBattle.of(me5).ration_pct, 0, "口粮仍只返一次")
	t.eq(BrutusBattle.of(me5).unload_fp, 0, "卸肩仍只返一次")

	var r6 := A._row([_weapon(10.0), _weapon(10.0)])
	var ctx6 := A._ctx(r6["board"])
	var me6 := ctx6.sides[0] as CombatantRuntime
	A._put(ctx6, BattleStats.RES_STAMINA, 20.0)
	BrutusBattle.of(me6).unload_fp = 8 * StatMath.ONE
	A._run(ctx6, 1.05)
	t.eq(A._cur(ctx6), 8, "两件同时自主：只在首件实付后回一次，20 − 10 + 8 − 10 = 8")
	t.eq(BrutusBattle.of(me6).unload_fp, 0, "两件也只消耗一次")


static func run_card(t: TestCase) -> void:
	_test_compile(t)
	_test_runtime(t)

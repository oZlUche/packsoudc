extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")

static func _cards() -> Dictionary:
	return {"shift": 0, "pressure": 0, "resonance": 0, "pawl": 0,
		"repeat": 0, "timing": 0, "recycle": 0, "clutch": 0,
		"relay": 0, "charge": 0}

static func _dmg_hit() -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = BattleStats.DAMAGE
	e.amount = 1.0
	return e

static func _dmg_callee(costs: Array = [], cd: float = 5.0) -> ItemDef:
	var def := ItemDef.new()
	def.id = A.CALLEE
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var typed: Array[AbilityRule] = [A._rule(OnSchedule.new(), cd, [_dmg_hit()], costs)]
	prof.rules = typed
	prof.base_stats[BattleStats.DAMAGE] = 1.0
	def.combat = prof
	return def

static func run_card(t: TestCase) -> void:
	_relay(t)
	_charge_and_preload(t)
	_own_pay(t)

static func _relay(t: TestCase) -> void:
	t.begin("05M02 接续：全成功缩短下一拍，失败恢复，不累乘")
	var row1 := A._row([A._callee([], 5.0), _driver([], 0.6)])
	var ctx1 := A._ctx(row1["board"])
	var owner1: CombatantRuntime = ctx1.sides[0]
	MechanistBattle.of(owner1).cards = _cards()
	MechanistBattle.of(owner1).cards["relay"] = 1
	MechanistBattle.of(owner1).drives[row1["uids"][1]] = [row1["uids"][0]]
	A._run(ctx1, 0.61)
	t.eq(ctx1.calls.size(), 1, "全成功第一拍调用成功")
	var rt1 := A._rt_of(ctx1, row1["uids"][1])
	t.eq(int(rt1.state.get(CooldownCadence.READY_AT, -1)), StatMath.from_float(1.14), "匕首 0.6→0.54 下一次 1.14")

	var row2 := A._row([A._callee([A._stamina(20.0)], 5.0), _driver([], 0.6)])
	var ctx2 := A._ctx(row2["board"])
	var owner2: CombatantRuntime = ctx2.sides[0]
	MechanistBattle.of(owner2).cards = _cards()
	MechanistBattle.of(owner2).cards["relay"] = 1
	MechanistBattle.of(owner2).drives[row2["uids"][1]] = [row2["uids"][0]]
	A._put(ctx2, BattleStats.RES_STAMINA, 5.0)
	A._run(ctx2, 0.61)
	t.eq(ctx2.calls.size(), 1, "失败第一拍也尝试调用")
	var rt2 := A._rt_of(ctx2, row2["uids"][1])
	t.eq(int(rt2.state.get(CooldownCadence.READY_AT, -1)), StatMath.from_float(1.2), "失败不缩短")

	var row3 := A._row([A._callee([A._stamina(10.0)], 5.0), _driver([], 0.6)])
	var ctx3 := A._ctx(row3["board"])
	var owner3: CombatantRuntime = ctx3.sides[0]
	MechanistBattle.of(owner3).cards = _cards()
	MechanistBattle.of(owner3).cards["relay"] = 1
	MechanistBattle.of(owner3).drives[row3["uids"][1]] = [row3["uids"][0]]
	A._put(ctx3, BattleStats.RES_STAMINA, 15.0)
	A._run(ctx3, 1.15)
	t.eq(ctx3.calls.size(), 2, "成功后再失败：两拍都调用")
	var rt3 := A._rt_of(ctx3, row3["uids"][1])
	t.eq(int(rt3.state.get(CooldownCadence.READY_AT, -1)), StatMath.from_float(1.74), "第二拍失败恢复原间隔")

	var row4 := A._row([A._callee([], 5.0), _driver([], 1.0)])
	var ctx4 := A._ctx(row4["board"])
	var owner4: CombatantRuntime = ctx4.sides[0]
	MechanistBattle.of(owner4).cards = _cards()
	MechanistBattle.of(owner4).cards["relay"] = 1
	MechanistBattle.of(owner4).drives[row4["uids"][1]] = [row4["uids"][0]]
	A._run(ctx4, 2.0)
	t.eq(ctx4.calls.size(), 2, "连续两次完整轮")
	var rt4 := A._rt_of(ctx4, row4["uids"][1])
	t.eq(int(rt4.state.get(CooldownCadence.READY_AT, -1)), StatMath.from_float(2.8), "每次只缩当前一拍，不累乘")

static func _charge_and_preload(t: TestCase) -> void:
	t.begin("05M04 蓄力 + 05M10 预紧")
	var left := _dmg_callee([], 5.0)
	var row := A._row([left, _driver([], 1.8)])
	var ctx := _preloaded(row)
	var owner: CombatantRuntime = ctx.sides[0]
	MechanistBattle.of(owner).cards = _cards()
	MechanistBattle.of(owner).cards["charge"] = 1
	MechanistBattle.of(owner).preload_first = true
	MechanistBattle.of(owner).periods[row["uids"][1]] = 1.0
	MechanistBattle.of(owner).drives[row["uids"][1]] = [row["uids"][0]]
	A._run(ctx, 0.95)
	t.eq(ctx.calls.size(), 1, "预紧首拍 1.8→0.9")
	var foe: CombatantRuntime = ctx.sides[1]
	t.eq(roundi(1000.0 - StatMath.to_float(foe.resources.current(BattleStats.RES_HP))), 2, "蓄力按完整计划间隔 1.8s→2x 实伤")

	var left06 := _dmg_callee([], 5.0)
	var row06 := A._row([left06, _driver([], 0.6)])
	var ctx06 := A._ctx(row06["board"])
	var owner06: CombatantRuntime = ctx06.sides[0]
	MechanistBattle.of(owner06).cards = _cards()
	MechanistBattle.of(owner06).cards["charge"] = 1
	MechanistBattle.of(owner06).cards["pressure"] = 1
	MechanistBattle.of(owner06).drives[row06["uids"][1]] = [row06["uids"][0]]
	A._run(ctx06, 0.61)
	t.eq(ctx06.calls.size(), 1, "0.6s 轮次调用一次")
	var foe06: CombatantRuntime = ctx06.sides[1]
	t.eq(roundi(1000.0 - StatMath.to_float(foe06.resources.current(BattleStats.RES_HP))), 1, "0.6s 蓄力 1x 且压力 1.15x 实伤 1")

	var left_sh := _dmg_callee([], 5.0)
	var row_sh := A._row([left_sh, _driver([], 0.6)])
	var ctx_sh := A._ctx(row_sh["board"])
	var owner_sh: CombatantRuntime = ctx_sh.sides[0]
	MechanistBattle.of(owner_sh).cards = _cards()
	MechanistBattle.of(owner_sh).cards["shift"] = 1
	MechanistBattle.of(owner_sh).cards["charge"] = 1
	MechanistBattle.of(owner_sh).drives[row_sh["uids"][1]] = [row_sh["uids"][0]]
	A._run(ctx_sh, 1.21)
	t.eq(ctx_sh.calls.size(), 1, "换挡第一拍跳过，第二拍调用")
	var expected_sh: float = 1.6 * pow(2.0, (1.2 - 0.6) / 1.2)
	var foe_sh: CombatantRuntime = ctx_sh.sides[1]
	t.eq(roundi(1000.0 - StatMath.to_float(foe_sh.resources.current(BattleStats.RES_HP))), roundi(expected_sh), "换挡合计实际排程两拍并与 1.6x 相乘")

	var rt := A._rt_of(ctx06, row06["uids"][1])
	var rc_non := RuleContext.create(ctx06, owner06, rt)
	rc_non.kind = RuleEngine.KIND_CHAIN
	var lone := MechanistBattle.new()
	lone.cards = _cards()
	lone.cards["charge"] = 1
	t.eq(roundi(lone.charge_factor(rc_non, 0) * 1000.0), 1000, "非主动来源按 1 倍")

	var left_rel := _dmg_callee([], 8.0)
	var row_rel := A._row([left_rel, _driver([], 3.0)])
	var ctx_rel := A._ctx(row_rel["board"])
	var owner_rel: CombatantRuntime = ctx_rel.sides[0]
	MechanistBattle.of(owner_rel).cards = _cards()
	MechanistBattle.of(owner_rel).cards["relay"] = 1
	MechanistBattle.of(owner_rel).cards["charge"] = 1
	MechanistBattle.of(owner_rel).drives[row_rel["uids"][1]] = [row_rel["uids"][0]]
	A._run(ctx_rel, 5.8)
	t.eq(ctx_rel.calls.size(), 2, "接续后第二个有效轮也调用")
	var foe_rel: CombatantRuntime = ctx_rel.sides[1]
	var dmg1 := roundi(pow(2.0, (3.0 - 0.6) / 1.5))
	var dmg2 := roundi(pow(2.0, maxf(0.0, 2.7 - 0.6) / 1.5))
	t.eq(roundi(1000.0 - StatMath.to_float(foe_rel.resources.current(BattleStats.RES_HP))), dmg1 + dmg2, "蓄力第二拍按接续后 2.7s 实伤，不与 3.0s 计算")

static func _own_pay(t: TestCase) -> void:
	t.begin("双向传动：从动件自己出手只付三成耐力；被带动时照原价")
	var row := A._row([_dmg_callee([A._stamina(10.0)], 2.0), _driver([], 3.0)])
	var left: Array[int] = []
	for driven: bool in [false, true]:
		for pay: int in [100, 30]:
			var ctx := A._ctx(row["board"])
			var gear := MechanistBattle.of(ctx.sides[0])
			gear.cards = _cards()
			gear.own_pay[row["uids"][0]] = pay
			if driven:
				gear.drives[row["uids"][1]] = [row["uids"][0]]
			A._put(ctx, BattleStats.RES_STAMINA, 20.0)
			A._run(ctx, 3.05 if driven else 2.05)
			t.eq(ctx.calls.size(), int(driven), "被带动几次")
			left.append(A._cur(ctx))
	t.eq(left[1] - left[0], 7, "自己出一手：少付 7 点")
	t.eq(left[3] - left[2], 7, "自己出一手、被带动一次：只有自己那手少付")

static func _driver(costs: Array = [], cd: float = 1.0) -> ItemDef:
	return A._def(A.DRIVER, [A._rule(OnSchedule.new(), cd, [A._hit(0.0)], costs)])

static func _preloaded(row: Dictionary) -> BattleContext:
	var inp := CompileInput.new()
	inp.baseline = A._baseline()
	var me := BattleCompiler.compile(row.board, inp)
	MechanistBattle.of(me).preload_first = true
	MechanistBattle.of(me).periods[row.uids[1]] = 1.0
	MechanistBattle.of(me).drives[row.uids[1]] = [row.uids[0]]
	var foe := BattleCompiler.compile(GridInventory.new(Vector2i.ONE, 0, false), inp)
	# 只比较计划倍率，排除默认暴击加成。
	me.item_of(row.uids[0]).stats.ensure(BattleStats.CRIT_CHANCE).base = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	return ctx

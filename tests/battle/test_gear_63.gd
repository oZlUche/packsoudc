extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")


static func run_clutch(t: TestCase) -> void:
	t.begin("同轮缺耐只回收一次，离合不重复挂起")
	for rank in 4:
		var row := A._row([A._callee([A._stamina(8)]), A._callee([A._stamina(8)]), A._driver()])
		var ctx := A._ctx(row.board)
		var owner: CombatantRuntime = ctx.sides[0]
		MechanistBattle.of(owner).cards = {"shift": 0, "pressure": 0, "resonance": 0, "pawl": 0,
			"repeat": 0, "timing": 0, "recycle": rank, "clutch": int(rank > 0)}
		var rc := RuleContext.create(ctx, owner, RuleEngine._own_rule(owner, row.uids[2]))
		MechanistBattle.of(owner).driver_paid = 4 * StatMath.ONE
		A._put(ctx, BattleStats.RES_STAMINA, 0)
		var left := [row.uids[0], row.uids[1]]
		MechanistBattle.of(owner).drive(rc, left)
		t.eq(A._cur(ctx), rank, "两个缺耐只返一次")
		t.eq(MechanistBattle.of(owner).pending.size(), 2 if rank else 0, "每件一笔")
		if rank == 0:
			continue
		MechanistBattle.of(owner).drive(RuleContext.create(ctx, owner, rc.runtime), left)
		t.eq(ctx.calls.size(), 2, "挂起期间不再触发")
		A._put(ctx, BattleStats.RES_STAMINA, 8)
		MechanistBattle.of(owner).interject(ctx, owner)
		t.eq(MechanistBattle.of(owner).pending.size(), 1, "只够第一件")
		t.eq(A._cur(ctx), 0, "补发实扣")
		t.check(ctx.calls.back().ok, "补发成功")
		A._put(ctx, BattleStats.RES_STAMINA, 20)
		MechanistBattle.of(owner).interject(ctx, owner)
		MechanistBattle.of(owner).interject(ctx, owner)
		t.eq(ctx.calls.size(), 4, "不重复补发")
		t.eq(A._cur(ctx), 12, "第二件只扣一次")


static func run_paid(t: TestCase) -> void:
	t.begin("定时主动实付与返耐触发离合")
	var driver := A._def(A.DRIVER, [A._rule(OnSchedule.new(), 1.0, [A._hit()], [A._stamina(16)])])
	var row := A._row([A._callee([A._stamina(8)], 5.0), driver])
	var ctx := A._ctx(row.board)
	var actor: CombatantRuntime = ctx.sides[0]
	MechanistBattle.of(actor).cards = {"shift": 0, "pressure": 0, "resonance": 0, "pawl": 0,
		"repeat": 0, "timing": 0, "recycle": 1, "clutch": 1}
	MechanistBattle.of(actor).drives[row.uids[1]] = [row.uids[0]]
	BattleSim.run_context(ctx, 1.1)
	t.eq(ctx.calls.size(), 2, "首次缺耐，返还四点后同刻补发")
	t.eq(A._cur(ctx), 0, "20 - 16 + 4 - 8")
	t.check(MechanistBattle.of(actor).pending.is_empty(), "补发后重新接回")


static func run_regen(t: TestCase) -> void:
	t.begin("自然回耐达标时补发，复合缺费不挂起")
	for blocked in [false, true]:
		var driver := A._def(A.DRIVER, [A._rule(OnSchedule.new(), 1.0, [A._hit()], [A._stamina(18)])])
		var costs := [A._stamina(8)]
		if blocked:
			costs.append(A._stamina(25, BattleStats.RES_MANA))
		var row := A._row([A._callee(costs, 5.0), driver])
		var ctx := A._ctx(row.board)
		var actor: CombatantRuntime = ctx.sides[0]
		actor.base.set_base(BattleStats.REGEN_STAMINA, 10 * StatMath.ONE)
		actor.mark_dirty()
		MechanistBattle.of(actor).cards = {"shift": 0, "pressure": 0, "resonance": 0, "pawl": 0,
			"repeat": 0, "timing": 0, "recycle": 0, "clutch": 1}
		MechanistBattle.of(actor).drives[row.uids[1]] = [row.uids[0]]
		BattleSim.run_context(ctx, 1.9)
		t.eq(ctx.calls.size(), 1 if blocked else 2, "检查其他成本")
		t.check(MechanistBattle.of(actor).pending.is_empty(), "没有遗留挂起")
		if not blocked and ctx.calls.size() == 2:
			t.eq(ctx.calls.back().at, 16000, "恢复六点恰在 1.6 秒补发")
			t.check(ctx.calls.back().ok, "补发成功")

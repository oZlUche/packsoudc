extends RefCounted

static func _hit(amount: float = 1.0) -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = amount
	return e

static func _uses(n: int) -> UsesCost:
	var c := UsesCost.new()
	c.max_uses = n
	return c

static func _rule(trigger: Trigger, cd: float, effects: Array, costs: Array = []) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	if cd > 0.0:
		var c := CooldownCadence.new()
		c.seconds = cd
		r.cadence = c
	else:
		r.cadence = Always.new()
	var te: Array[CombatEffect] = []
	for e in effects:
		te.append(e)
	r.effects = te
	var tc: Array[Cost] = []
	for c in costs:
		tc.append(c)
	r.costs = tc
	return r

static func _weapon(id: StringName, costs: Array = [], cd: float = 99.0, hit_amount: float = 1.0) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var tc: Array[Cost] = []
	for c in costs:
		tc.append(c as Cost)
	var rules: Array[AbilityRule] = [_rule(OnSchedule.new(), cd, [_hit(hit_amount)], tc)]
	prof.rules = rules
	def.combat = prof
	return def

static func _weapon_two_rules(id: StringName, first_cd: float, second_cd: float, first_amount: float = 1.0, second_amount: float = 5.0) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var rules: Array[AbilityRule] = [
		_rule(OnSchedule.new(), first_cd, [_hit(first_amount)]),
		_rule(OnSchedule.new(), second_cd, [_hit(second_amount)]),
	]
	prof.rules = rules
	def.combat = prof
	return def

static func _baseline(max_stamina: float = 200.0) -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": 1000.0, "max_stamina": max_stamina, "regen_stamina": 0.0, "max_mana": 20.0}
	return b

static func _row(defs: Array) -> Dictionary:
	var board := GridInventory.new(Vector2i(maxi(1, defs.size()), 1), 0, false)
	var uids: Array[int] = []
	for i in defs.size():
		var inst := ItemInstance.create(defs[i] as ItemDef)
		board.place(inst, Vector2i(i, 0), 0)
		uids.append(inst.uid)
	return {"board": board, "uids": uids}

static func _ctx(board: GridInventory, team: Dictionary = {}, max_stamina: float = 200.0, cycle_uid: int = 0) -> BattleContext:
	var inp := CompileInput.new()
	inp.baseline = _baseline(max_stamina)
	var me := BattleCompiler.compile(board, inp)
	if cycle_uid != 0:
		me.item_of(cycle_uid).stats.ensure(BattleStats.LOAD_STEPS).base = 2 * StatMath.ONE
	var foe_in := CompileInput.new()
	foe_in.baseline = _baseline(max_stamina)
	var foe := BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), foe_in)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var me_rt := CombatantRuntime.from_spec(me, 0)
	var foe_rt := CombatantRuntime.from_spec(foe, 1)
	MarcusBattle.of(me_rt).team = team.duplicate(true)
	var ctx := BattleContext.create(me_rt, foe_rt, rng)
	ctx.overtime = OvertimeRules.or_default(null)
	return ctx

static func _runtime_for(ctx: BattleContext, uid: int, index: int) -> RuleRuntime:
	var me := ctx.sides[0] as CombatantRuntime
	var found: Array = []
	for rt in me.rules:
		if rt.source_uid == uid:
			found.append(rt)
	if index >= 0 and index < found.size():
		return found[index] as RuleRuntime
	return null

static func _fire_runtime(ctx: BattleContext, rt: RuleRuntime) -> bool:
	if rt == null:
		return false
	var retained := []
	while not ctx.schedule.is_empty():
		var entry := ctx.schedule.pop()
		if entry[ScheduleHeap.RULE] != rt:
			retained.append(entry)
	for entry in retained:
		ctx.schedule.push(entry[ScheduleHeap.T], entry[ScheduleHeap.RULE])
	var me := ctx.sides[0] as CombatantRuntime
	rt.state[CooldownCadence.READY_AT] = ctx.now
	return RuleEngine.fire_scheduled(ctx, me, rt)


static func _fire(ctx: BattleContext, uid: int) -> bool:
	return _fire_runtime(ctx, RuleEngine._own_rule(ctx.sides[0], uid))


static func _heap_time_for(ctx: BattleContext, rt: RuleRuntime) -> int:
	for item in ctx.schedule._items:
		if item[2] == rt:
			return int(item[0])
	return -1

static func _heap_count_for(ctx: BattleContext, rt: RuleRuntime) -> int:
	var n := 0
	for item in ctx.schedule._items:
		if item[2] == rt:
			n += 1
	return n

static func _set_heap_time(ctx: BattleContext, rt: RuleRuntime, time: int) -> void:
	var old := _heap_time_for(ctx, rt)
	if old >= time:
		rt.state[CooldownCadence.READY_AT] = ctx.schedule.advance_time(rt, old - time, ctx.now)


static func _extra_count(ctx: BattleContext) -> int:
	var n := 0
	for e in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			if String(e.payload.get("kind", "")) == "extra":
				n += 1
	return n

static func _pop_and_fire(ctx: BattleContext) -> bool:
	if ctx.schedule.is_empty():
		return false
	var item = ctx.schedule.pop()
	ctx.now = int(item[ScheduleHeap.T])
	var rt := item[2] as RuleRuntime
	if rt == null:
		return false
	var me := ctx.sides[0] as CombatantRuntime
	return RuleEngine.fire_scheduled(ctx, me, rt)

static func run_scheduled_advance_rank2(t: TestCase) -> void:
	t.begin("轮番上阵 · 实际排程推进：第二下 2s、第三下 4s，rank 2 各自提前 0.72/1.44 秒")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "A 成功")
	t.check(_fire(ctx, ub), "B 成功")
	t.check(_fire(ctx, uc), "C 成功")
	var b_rt := _runtime_for(ctx, ub, 0)
	var c_rt := _runtime_for(ctx, uc, 0)
	t.eq(_heap_time_for(ctx, b_rt), StatMath.from_float(1.28), "B 堆时间 2s 被 rank2 提前 0.72s")
	t.eq(_heap_time_for(ctx, c_rt), StatMath.from_float(2.56), "C 堆时间 4s 被 rank2 提前 1.44s")
	t.eq(int(b_rt.state[CooldownCadence.READY_AT]), StatMath.from_float(1.28), "B READY_AT 同步提前")
	t.eq(int(c_rt.state[CooldownCadence.READY_AT]), StatMath.from_float(2.56), "C READY_AT 同步提前")

static func run_no_duplicate(t: TestCase) -> void:
	t.begin("轮番上阵 · 推进不产生重复排程")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "A 成功")
	t.check(_fire(ctx, ub), "B 成功")
	t.check(_fire(ctx, uc), "C 成功")
	var b_rt := _runtime_for(ctx, ub, 0)
	var c_rt := _runtime_for(ctx, uc, 0)
	t.eq(_heap_count_for(ctx, b_rt), 1, "B 只有一条排程")
	t.eq(_heap_count_for(ctx, c_rt), 1, "C 只有一条排程")

static func run_late_clamp(t: TestCase) -> void:
	t.begin("轮番上阵 · 提前量大于剩余时 bound 到 0")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "A 成功")
	t.check(_fire(ctx, ub), "B 成功")
	var b_rt := _runtime_for(ctx, ub, 0)
	ctx.now = StatMath.from_float(1.9)
	t.check(_fire(ctx, uc), "C 成功")
	t.eq(_heap_time_for(ctx, b_rt), ctx.now, "B 堆时间 bound 到 0")
	t.eq(int(b_rt.state[CooldownCadence.READY_AT]), ctx.now, "B READY_AT bound 到 0")

static func run_prior_candidate_removed(t: TestCase) -> void:
	t.begin("轮番上阵 · 已移除的第二下不复活、不新增排程")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "A 成功")
	t.check(_fire(ctx, ub), "B 成功")
	var b_rt := _runtime_for(ctx, ub, 0)
	var me := ctx.sides[0] as CombatantRuntime
	me.rules.erase(b_rt)
	var before := _heap_time_for(ctx, b_rt)
	t.check(_fire(ctx, uc), "C 成功")
	t.eq(_heap_time_for(ctx, b_rt), before, "B 的旧排程保持不变")
	t.eq(_heap_count_for(ctx, b_rt), 1, "B 没有新增排程")

static func run_two_rules_same_uid(t: TestCase) -> void:
	t.begin("轮番上阵 · 同 UID 两条规则推进存储的那条运行实例")
	var x := _weapon(&"rot_x", [], 99.0, 0.0)
	var a := _weapon_two_rules(&"rot_a", 99.0, 2.0)
	var y := _weapon(&"rot_y", [], 4.0, 0.0)
	var row := _row([x, a, y])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ux: int = int(row["uids"][0])
	var ua: int = int(row["uids"][1])
	var uy: int = int(row["uids"][2])
	t.check(_fire(ctx, ux), "X 成功")
	var a_second := _runtime_for(ctx, ua, 1)
	t.check(a_second != null, "找到 A 的第二条规则")
	t.check(_fire_runtime(ctx, a_second), "A 第二条规则成功")
	t.check(_fire(ctx, uy), "Y 成功")
	var a_second_now := _runtime_for(ctx, ua, 1)
	var y_rt := _runtime_for(ctx, uy, 0)
	t.eq(_heap_time_for(ctx, a_second_now), StatMath.from_float(1.28), "A 第二条 2s 提前 0.72s")
	t.eq(_heap_time_for(ctx, y_rt), StatMath.from_float(2.56), "Y 4s 提前 1.44s")

static func run_excluded_no_rank(t: TestCase) -> void:
	t.begin("轮番上阵 · 无 rotation_relay 时只保留 relay extra，不做推进")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "A 成功")
	t.check(_fire(ctx, ub), "B 成功")
	t.check(_fire(ctx, uc), "C 成功")
	var b_rt := _runtime_for(ctx, ub, 0)
	var c_rt := _runtime_for(ctx, uc, 0)
	t.eq(_heap_time_for(ctx, b_rt), StatMath.from_float(2.0), "无 rank 时 B 保持 2s")
	t.eq(_heap_time_for(ctx, c_rt), StatMath.from_float(4.0), "无 rank 时 C 保持 4s")
	t.eq(_extra_count(ctx), 1, "relay extra 仍触发")

static func run_stopped_candidate(t: TestCase) -> void:
	t.begin("轮番上阵 · 已停止的候选不推进，但序列完成仍推进另一候选")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	var me := ctx.sides[0] as CombatantRuntime
	t.check(_fire(ctx, ua), "A 成功")
	t.check(_fire(ctx, ub), "B 成功后停用")
	me.stopped_uids[ub] = true
	t.check(_fire(ctx, uc), "C 成功")
	var b_rt := _runtime_for(ctx, ub, 0)
	var c_rt := _runtime_for(ctx, uc, 0)
	t.eq(_heap_time_for(ctx, b_rt), StatMath.from_float(2.0), "B 保持 2s（停止不推进）")
	t.eq(_heap_time_for(ctx, c_rt), StatMath.from_float(2.56), "C 正常推进 1.44s")

static func run_unscheduled_third_does_not_suppress_second(t: TestCase) -> void:
	t.begin("轮番上阵 · 第三下未重新排定不抑制第二下已推进")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "A 成功")
	t.check(_fire(ctx, ub), "B 成功")
	var c_rt := _runtime_for(ctx, uc, 0)
	c_rt.rule.cadence = Always.new()
	t.check(_fire(ctx, uc), "C 成功但无下一次")
	var b_rt := _runtime_for(ctx, ub, 0)
	t.eq(_heap_time_for(ctx, b_rt), StatMath.from_float(1.28), "B 仍提前 0.72s")
	t.eq(_heap_count_for(ctx, b_rt), 1, "B 只有一条排程")

static func run_actual_pop_no_duplicate(t: TestCase) -> void:
	t.begin("轮番上阵 · 真实 pop 调度不产生重复堆条目")
	var a := _weapon(&"rot_a", [], 99.0, 0.0)
	var b := _weapon(&"rot_b", [], 2.0, 0.0)
	var c := _weapon(&"rot_c", [], 4.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "rotation_relay": 2, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	var a_rt := _runtime_for(ctx, ua, 0)
	var b_rt := _runtime_for(ctx, ub, 0)
	var c_rt := _runtime_for(ctx, uc, 0)
	_set_heap_time(ctx, a_rt, 0)
	_set_heap_time(ctx, b_rt, 0)
	_set_heap_time(ctx, c_rt, 0)
	t.check(_pop_and_fire(ctx), "pop A")
	t.check(_pop_and_fire(ctx), "pop B")
	t.check(_pop_and_fire(ctx), "pop C")
	t.eq(_heap_count_for(ctx, b_rt), 1, "B 只有一条排程")
	t.eq(_heap_count_for(ctx, c_rt), 1, "C 只有一条排程")
	t.eq(_heap_time_for(ctx, b_rt), StatMath.from_float(1.28), "B 时间正确")
	t.eq(_heap_time_for(ctx, c_rt), StatMath.from_float(2.56), "C 时间正确")


static func run_cycle_step_snapshot(t: TestCase) -> void:
	t.begin("轮番上阵按循环武器的当前单拍冷却计算")
	var first := _weapon(&"rotation_first", [], 99.0, 0.0)
	var cyclic := _weapon(&"rotation_cycle", [], 4.0, 0.0)
	var third := _weapon(&"rotation_third", [], 4.0, 0.0)
	var cycle := CycleCadence.new()
	cycle.seconds = 4.0
	cycle.step_seconds = 0.6
	cyclic.combat.rules[0].cadence = cycle
	var row := _row([first, cyclic, third])
	var uids: Array[int] = row.uids
	var ctx := _ctx(row.board, {"relay": true, "rotation_relay": 2}, 200.0, uids[1])
	t.check(_fire(ctx, uids[0]), "第一件成功")
	t.check(_fire(ctx, uids[1]), "循环武器首拍成功")
	var rt := _runtime_for(ctx, uids[1], 0)
	t.eq(_heap_time_for(ctx, rt), StatMath.from_float(0.6), "当前排程为单拍而非整轮")
	t.check(_fire(ctx, uids[2]), "第三件成功")
	t.eq(_heap_time_for(ctx, rt), StatMath.from_float(0.384), "仅推进单拍冷却的36%")


static func run_advances_when_extra_cannot_pay(t: TestCase) -> void:
	t.begin("轮番上阵不依赖第一件能否再支付次数")
	var exhausted := _weapon(&"rotation_exhausted", [_uses(1)], 99.0, 0.0)
	var second := _weapon(&"rotation_second", [], 2.0, 0.0)
	var third := _weapon(&"rotation_third", [], 4.0, 0.0)
	var row := _row([exhausted, second, third])
	var uids: Array[int] = row.uids
	var ctx := _ctx(row.board, {"relay": true, "rotation_relay": 2})
	t.check(_fire(ctx, uids[0]), "第一件用掉唯一次数")
	t.check(_fire(ctx, uids[1]), "第二件成功")
	t.check(_fire(ctx, uids[2]), "第三件成功")
	t.eq(_extra_count(ctx), 0, "第一件无次数，额外出手不能支付")
	t.eq(_heap_time_for(ctx, _runtime_for(ctx, uids[1], 0)), StatMath.from_float(1.28), "第二件仍推进")
	t.eq(_heap_time_for(ctx, _runtime_for(ctx, uids[2], 0)), StatMath.from_float(2.56), "第三件仍推进")

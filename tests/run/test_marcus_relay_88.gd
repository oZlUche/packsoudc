extends RefCounted

static func _hit(amount: float = 1.0) -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = amount
	return e

static func _stamina(amount: float) -> ResourceCost:
	var c := ResourceCost.new()
	c.resource_key = BattleStats.RES_STAMINA
	c.amount = amount
	return c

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

static func _weapon_two_rules(id: StringName, first_amount: float, second_amount: float, costs: Array = []) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var tc: Array[Cost] = []
	for c in costs:
		tc.append(c as Cost)
	var rules: Array[AbilityRule] = [_rule(OnSchedule.new(), 99.0, [_hit(first_amount)], tc), _rule(OnSchedule.new(), 99.0, [_hit(second_amount)], tc)]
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

static func _ctx(board: GridInventory, team: Dictionary = {}, max_stamina: float = 200.0) -> BattleContext:
	var inp := CompileInput.new()
	inp.baseline = _baseline(max_stamina)
	var me := BattleCompiler.compile(board, inp)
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

static func _put(ctx: BattleContext, amount: float) -> void:
	var me := ctx.sides[0] as CombatantRuntime
	me.resources.change(BattleStats.RES_STAMINA, StatMath.from_float(amount) - me.resources.current(BattleStats.RES_STAMINA), &"test")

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
	var me := ctx.sides[0] as CombatantRuntime
	rt.state[CooldownCadence.READY_AT] = 0
	return RuleEngine.fire_scheduled(ctx, me, rt)

static func _fire(ctx: BattleContext, uid: int) -> bool:
	var me := ctx.sides[0] as CombatantRuntime
	var rt := RuleEngine._own_rule(me, uid)
	if rt == null:
		return false
	rt.state[CooldownCadence.READY_AT] = 0
	return RuleEngine.fire_scheduled(ctx, me, rt)

static func _fires(ctx: BattleContext) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			out.append({"uid": e.get_int(&"uid"), "kind": String(e.payload.get("kind", "")), "seq": e.seq})
	return out

static func _count(fires: Array[Dictionary], uid: int, kind: String = "") -> int:
	var n := 0
	for x in fires:
		if int(x["uid"]) == uid and (kind == "" or String(x["kind"]) == kind):
			n += 1
	return n

static func _extra_count(fires: Array[Dictionary], uid: int = -1) -> int:
	var n := 0
	for x in fires:
		if String(x["kind"]) == "extra" and (uid < 0 or int(x["uid"]) == uid):
			n += 1
	return n

static func _cur(ctx: BattleContext) -> int:
	return StatMath.to_int((ctx.sides[0] as CombatantRuntime).resources.current(BattleStats.RES_STAMINA))

static func _foe_hp(ctx: BattleContext) -> float:
	return StatMath.to_float((ctx.sides[1] as CombatantRuntime).resources.current(BattleStats.RES_HP))

static func run_formation_additive(t: TestCase) -> void:
	t.begin("02P1 整队 · 相邻不同 UID 的第二次成功自主武器使用返还 25% 实际支付耐力，并与磨合合并一次发放")
	var a := _weapon(&"marcus_a", [_stamina(100.0)])
	var b := _weapon(&"marcus_b", [_stamina(100.0)])
	var row := _row([a, b])
	var ctx := _ctx(row["board"], {"formation": true, "fit": 3, "combined": 0, "rotation": 0, "relay": false}, 300.0)
	_put(ctx, 220.0)
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	t.check(_fire(ctx, ua), "A 成功")
	t.eq(_cur(ctx), 120, "A 支付 100 后没有返还")
	t.check(_fire(ctx, ub), "B 成功")
	t.eq(_cur(ctx), 60, "B 支付 100 后返还 25 + 15 = 40")

	var row2 := _row([a])
	var ctx2 := _ctx(row2["board"], {"formation": true, "fit": 3, "combined": 0, "rotation": 0, "relay": false}, 300.0)
	_put(ctx2, 220.0)
	var ua2: int = int(row2["uids"][0])
	t.check(_fire(ctx2, ua2), "same uid 第一下成功")
	t.check(_fire(ctx2, ua2), "same uid 第二下成功")
	t.eq(_cur(ctx2), 20, "同 uid 相邻不发 formation/fit 返还")

static func run_formation_failure_break(t: TestCase) -> void:
	t.begin("02P1 整队 · 失败尝试不打断成功序列，之后成功仍按最近一次成功 UID 返还")
	var a := _weapon(&"marcus_a", [_stamina(20.0)])
	var b := _weapon(&"marcus_b", [_stamina(20.0)])
	var c := _weapon(&"marcus_c", [_stamina(20.0)])
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"formation": true, "fit": 0, "combined": 0, "rotation": 0, "relay": false})
	_put(ctx, 60.0)
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "A 成功")
	t.eq(_cur(ctx), 40, "A 支付 20")
	_put(ctx, 10.0)
	t.check(not _fire(ctx, ub), "B 耐力不足失败")
	t.eq(_cur(ctx), 10, "失败不扣耐")
	_put(ctx, 20.0)
	t.check(_fire(ctx, uc), "C 成功")
	t.eq(_cur(ctx), 5, "失败不打断相邻，C 相对 A 返还 25% = 5")

static func run_relay_positive_no_reset(t: TestCase) -> void:
	t.begin("02P7 接力 · A,B,A,C 触发 B 额外行动；额外不动 B 的冷却，不重复递归")
	var a := _weapon(&"marcus_a", [])
	var b := _weapon(&"marcus_b", [])
	var c := _weapon(&"marcus_c", [])
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	var me := ctx.sides[0] as CombatantRuntime
	t.check(_fire(ctx, ua), "A #1")
	t.check(_fire(ctx, ub), "B")
	t.check(_fire(ctx, ua), "A #2")
	var b_state_before := (RuleEngine._own_rule(me, ub).state as Dictionary).duplicate(true)
	t.check(_fire(ctx, uc), "C 触发 relay")
	var f := _fires(ctx)
	t.eq(_count(f, ua, "auto"), 2, "A 自主两次")
	t.eq(_count(f, ub, "auto"), 1, "B 自主一次")
	t.eq(_count(f, uc, "auto"), 1, "C 自主一次")
	t.eq(_extra_count(f, ub), 1, "B 作为 extra 出手一次")
	t.eq(_extra_count(f), 1, "只触发一次 extra")
	var b_state_after := (RuleEngine._own_rule(me, ub).state as Dictionary).duplicate(true)
	t.eq(b_state_after, b_state_before, "extra 没有改动 B 的规则状态（冷却不重置）")
	var before_extra := _extra_count(_fires(ctx))
	t.check(_fire(ctx, ua), "A #3")
	t.eq(_extra_count(_fires(ctx)), before_extra, "extra 不递归，也不重复触发 B")

static func run_relay_duplicate_single(t: TestCase) -> void:
	t.begin("02P7 接力 · 同一 UID 连续成功不凑三个 distinct；两个 distinct 也不触发")
	var a := _weapon(&"marcus_a", [])
	var row := _row([a])
	var ctx := _ctx(row["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	t.check(_fire(ctx, ua), "模型用例第 229 行")
	t.check(_fire(ctx, ua), "模型用例第 230 行")
	t.check(_fire(ctx, ua), "模型用例第 231 行")
	t.eq(_extra_count(_fires(ctx)), 0, "同一 UID 三次不触发 extra")

	var b := _weapon(&"marcus_b", [])
	var row2 := _row([a, b])
	var ctx2 := _ctx(row2["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua2: int = int(row2["uids"][0])
	var ub2: int = int(row2["uids"][1])
	t.check(_fire(ctx2, ua2), "模型用例第 239 行")
	t.check(_fire(ctx2, ub2), "模型用例第 240 行")
	t.check(_fire(ctx2, ua2), "模型用例第 241 行")
	t.eq(_extra_count(_fires(ctx2)), 0, "只有两个 distinct 不触发 extra")

static func run_relay_uses_declined(t: TestCase) -> void:
	t.begin("02P7 接力 · 额外行动照付非耐力消耗；次数耗尽则额外行动被拒绝")
	var a := _weapon(&"marcus_a", [])
	var b := _weapon(&"marcus_b", [_uses(1)])
	var c := _weapon(&"marcus_c", [])
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	var me := ctx.sides[0] as CombatantRuntime
	t.check(_fire(ctx, ua), "模型用例第 255 行")
	t.check(_fire(ctx, ub), "B 自主用掉唯一一次")
	t.check(_fire(ctx, ua), "模型用例第 257 行")
	var b_rt := RuleEngine._own_rule(me, ub)
	t.eq(int(b_rt.state.get(UsesCost.KEY, 0)), 1, "B 已用掉唯一一次")
	t.check(_fire(ctx, uc), "C 成功")
	t.eq(_extra_count(_fires(ctx)), 0, "B 的 extra 因 uses 耗尽被拒绝")

static func run_same_tick_order(t: TestCase) -> void:
	t.begin("02P7 接力 · 同一 tick 内的成功顺序 A,B,C 触发 A，extra 紧随 C 之后")
	var a := _weapon(&"marcus_a", [])
	var b := _weapon(&"marcus_b", [])
	var c := _weapon(&"marcus_c", [])
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	t.check(_fire(ctx, ua), "模型用例第 273 行")
	t.check(_fire(ctx, ub), "模型用例第 274 行")
	t.check(_fire(ctx, uc), "模型用例第 275 行")
	var f := _fires(ctx)
	t.eq(f.size(), 4, "三段成功 + 一个 extra")
	t.eq(int(f[0]["uid"]), ua, "模型用例第 278 行")
	t.eq(String(f[0]["kind"]), "auto", "模型用例第 279 行")
	t.eq(int(f[1]["uid"]), ub, "模型用例第 280 行")
	t.eq(String(f[1]["kind"]), "auto", "模型用例第 281 行")
	t.eq(int(f[2]["uid"]), uc, "模型用例第 282 行")
	t.eq(String(f[2]["kind"]), "auto", "模型用例第 283 行")
	t.eq(int(f[3]["uid"]), ua, "模型用例第 284 行")
	t.eq(String(f[3]["kind"]), "extra", "模型用例第 285 行")

static func run_relay_failure_break(t: TestCase) -> void:
	t.begin("02P7 接力 · 失败尝试不清空成功后缀，之后仍按成功 UID 序列触发")
	var a := _weapon(&"marcus_a", [_stamina(20.0)])
	var b := _weapon(&"marcus_b", [_stamina(20.0)])
	var c := _weapon(&"marcus_c", [_stamina(20.0)])
	var d := _weapon(&"marcus_d", [_stamina(20.0)])
	var row := _row([a, b, c, d])
	var ctx := _ctx(row["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	_put(ctx, 80.0)
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	var ud: int = int(row["uids"][3])
	t.check(_fire(ctx, ua), "A 成功")
	_put(ctx, 10.0)
	t.check(not _fire(ctx, ub), "B 失败")
	_put(ctx, 40.0)
	t.check(_fire(ctx, uc), "C 成功")
	t.check(_fire(ctx, ud), "D 成功")
	t.eq(_extra_count(_fires(ctx), ua), 1, "失败不清空后缀，A,C,D 触发 A extra")

static func run_relay_exact_runtime(t: TestCase) -> void:
	t.begin("02P7 接力 · 同一 UID 有两个独立规则时，extra 使用记录的那次精确 RuleRuntime")
	var a := _weapon_two_rules(&"marcus_a", 1.0, 5.0)
	var b := _weapon(&"marcus_b", [], 99.0, 0.0)
	var c := _weapon(&"marcus_c", [], 99.0, 0.0)
	var row := _row([a, b, c])
	var ctx := _ctx(row["board"], {"relay": true, "formation": false, "fit": 0, "combined": 0, "rotation": 0})
	var ua: int = int(row["uids"][0])
	var ub: int = int(row["uids"][1])
	var uc: int = int(row["uids"][2])
	var a_second := _runtime_for(ctx, ua, 1)
	t.check(a_second != null, "找到 A 的第二个规则运行时")
	t.check(_fire_runtime(ctx, a_second), "A 第二规则成功")
	t.check(_fire(ctx, ub), "B 成功")
	t.check(_fire(ctx, uc), "C 成功")
	var f := _fires(ctx)
	t.eq(_extra_count(f, ua), 1, "A 作为 extra 出手一次")
	t.eq(_foe_hp(ctx), 990.0, "extra 复用第二规则（5+5），而非 _own_rule 返回的第一规则（5+1）")

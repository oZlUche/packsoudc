## MOD-246：蓄力、限次和资源不足时的实际扣费（真规则引擎：可控推进 + 真实整场；挂不挂账逐事件对照）。
extends RefCounted

const Q := preload("res://core/run/mod_246/mod246_pay_ledger.gd")
const H := preload("res://tests/battle/test_effect_system.gd")


static func fp(v: float) -> int:
	return StatMath.from_float(v)


static func stamina(n: float) -> ResourceCost:
	var c := ResourceCost.new()
	c.resource_key = BattleStats.RES_STAMINA
	c.amount = n
	return c


static func charge(n: int) -> ChargeCost:
	var c := ChargeCost.new()
	c.n = n
	return c


static func uses(n: int) -> UsesCost:
	var c := UsesCost.new()
	c.max_uses = n
	return c


## 蓄 3 次、每次放要 10 耐力、1 秒一轮，耐力上限 15
static func charged_spec() -> CombatantSpec:
	return H._spec(100.0, [H._compiled(1, "tri", {"damage": 5.0, "max_stamina": 15.0},
		[H._rule(OnSchedule.new(), H._cooldown(1.0), [H._damage()], [charge(3), stamina(10.0)])])])


## 每场限 2 次、1 秒一轮
static func uses_spec() -> CombatantSpec:
	return H._spec(100.0, [H._compiled(7, "once", {"damage": 4.0},
		[H._rule(OnSchedule.new(), H._cooldown(1.0), [H._damage()], [uses(2)])])])


## 同名两件：两件共用同一条规则资源（蓄 2 次）
static func twin_spec() -> CombatantSpec:
	var r := H._rule(OnSchedule.new(), H._cooldown(1.0), [H._damage()], [charge(2)])
	return H._spec(100.0, [H._compiled(3, "twin", {"damage": 2.0}, [r]), H._compiled(4, "twin", {"damage": 2.0}, [r])])


static func st(ctx: BattleContext) -> int:
	return ctx.sides[0].resources.current(BattleStats.RES_STAMINA)


static func pick(rows: Array, keys: Array) -> Array:
	return rows.map(func(r): return keys.map(func(k): return r[k]))


static func run_charge_short(t: TestCase) -> void:
	t.begin("MOD-246 · 蓄满时耐力不足：整单不扣、蓄力不清；补满后再轮到只扣一次、蓄力清零；时刻 = 实际调度")
	var ctx := H._battle(charged_spec(), H._spec(100.0, []))
	var l := Q.attach(ctx)
	t.check(l != null and ctx.trace == l, "挂上")
	H._advance_to(ctx, 3.0)
	t.eq(pick(l.rows, ["t", "result", "charges_before", "charges_after"]),
		[[fp(1.0), Q.REFUSED, 0, 1], [fp(2.0), Q.REFUSED, 1, 2], [fp(3.0), Q.FIRED, 2, 0]], "前两次只攒、第三次放，蓄力 3 → 0")
	t.eq([l.rows[2]["charges_at_pay"], l.rows[2]["spent"], st(ctx)], [3, {"stamina": fp(10.0)}, fp(5.0)], "第三次：攒到 3 才付，扣 10 耐力")
	t.eq(l.rows[0]["short"].get("cost", ""), "ChargeCost", "前两次缺的是蓄力")
	H._advance_to(ctx, 7.0)
	var late := l.rows.slice(3)
	t.eq(pick(late, ["result", "charges_before", "charges_after"]),
		[[Q.REFUSED, 0, 1], [Q.REFUSED, 1, 2], [Q.REFUSED, 2, 3], [Q.REFUSED, 3, 4]], "蓄满后耐力 5 不够：照攒，不清")
	t.eq([late[2]["short"].get("cost", ""), late[2]["short"].get("resource", "")], ["ResourceCost", "stamina"], "蓄满那次缺的是耐力")
	t.check(late.all(func(r): return (r["spent"] as Dictionary).is_empty() and int(r["have"]["stamina"]) == fp(5.0)), "付不起：没扣一点耐力")
	ctx.sides[0].resources.change(BattleStats.RES_STAMINA, fp(10.0), BattleEvent.REASON_REGEN)
	var before := st(ctx)
	H._advance_to(ctx, 8.0)
	var back: Dictionary = l.rows.back()
	t.eq([back["t"], back["result"], back["charges_before"], back["charges_at_pay"], back["charges_after"]], [fp(8.0), Q.FIRED, 4, 5, 0],
		"补满后第 8 秒放：攒到 5 一次付清，蓄力清零")
	t.eq([before - st(ctx), back["spent"]], [fp(10.0), {"stamina": fp(10.0)}], "只扣一次 10")
	t.eq(back["paid_costs"], ["ChargeCost", "ResourceCost"], "实付：蓄力 + 耐力")
	t.check(l.rows.all(func(r): return int(r["uid"]) == 1 and int(r["side"]) == 0), "都记在这一件上")
	var fired_ev: Array = []
	for e in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == 1:
			fired_ev.append(e.time)
	t.eq(fired_ev, l.fired_times(0, 1), "放了的时刻 = 原日志的出手事件时刻")
	var tot := l.totals(0, 1)
	t.eq([tot["rows"], tot[Q.FIRED], tot[Q.REFUSED], tot["spent"]], [8, 2, 6, {"stamina": fp(20.0)}], "合计：轮到 8、放 2、拒 6、实扣 20")
	l.detach()
	t.eq(ctx.trace, null, "摘下：日志口还原")


static func run_uses_and_next(t: TestCase) -> void:
	t.begin("MOD-246 · 次数用尽：拒绝不加次、冷却照走；下一场重新算")
	var ctx := H._battle(uses_spec(), H._spec(100.0, []))
	var l := Q.attach(ctx)
	H._advance_to(ctx, 4.0)
	t.eq(pick(l.rows, ["t", "result", "uses_before", "uses_after"]),
		[[fp(1.0), Q.FIRED, 0, 1], [fp(2.0), Q.FIRED, 1, 2], [fp(3.0), Q.REFUSED, 2, 2], [fp(4.0), Q.REFUSED, 2, 2]], "两次放完、后面拒，次数停在 2")
	t.eq(l.rows[2]["short"].get("cost", ""), "UsesCost", "缺的是次数")
	t.eq(l.rows.map(func(r): return int(r["ready_at"])), [fp(2.0), fp(3.0), fp(4.0), fp(5.0)], "拒了冷却也照走：下一次就绪逐秒后推")
	var hp := ctx.sides[1].resources.current(BattleStats.RES_HP)
	t.eq(hp, fp(92.0), "只打了两下")
	l.detach()
	var ctx2 := H._battle(uses_spec(), H._spec(100.0, []))
	var l2 := Q.attach(ctx2)
	H._advance_to(ctx2, 1.0)
	t.eq(pick(l2.rows, ["result", "uses_before", "uses_after"]), [[Q.FIRED, 0, 1]], "下一场：次数从 0 起，第一下照放")
	l2.detach()


static func run_twins(t: TestCase) -> void:
	t.begin("MOD-246 · 同名两件共用一条规则：蓄力各算各的，放的时刻各自对上")
	var ctx := H._battle(twin_spec(), H._spec(100.0, []))
	var l := Q.attach(ctx)
	H._advance_to(ctx, 4.0)
	var a := l.of_item(0, 3)
	var b := l.of_item(0, 4)
	t.eq([a.size(), b.size()], [4, 4], "两件各轮到 4 次")
	t.check(int(a[0]["order"]) != int(b[0]["order"]), "两条实例不同")
	t.eq(pick(a, ["result", "charges_after"]), [[Q.REFUSED, 1], [Q.FIRED, 0], [Q.REFUSED, 1], [Q.FIRED, 0]], "甲件：攒 1、放、攒 1、放")
	t.eq(pick(b, ["result", "charges_after"]), pick(a, ["result", "charges_after"]), "乙件同样，不被甲件清掉")
	t.eq(l.fired_times(0, 3), [fp(2.0), fp(4.0)], "甲件第 2、4 秒放")
	t.eq(l.fired_times(0, 4), [fp(2.0), fp(4.0)], "乙件也是")
	t.eq(ctx.sides[1].resources.current(BattleStats.RES_HP), fp(92.0), "共 4 下 × 2")
	l.detach()


static func _events(r: BattleResult) -> Array:
	return r.log.map(func(e): return JSON.stringify((e as BattleEvent).to_dict()))


static func run_switch_same(t: TestCase) -> void:
	t.begin("MOD-246 · 真实整场：挂不挂账逐事件一样；开关关不挂；原日志口照转")
	var a := H._spec(200.0, [charged_spec().items[0], uses_spec().items[0]])
	for s in [3, 11]:
		var ra := RandomNumberGenerator.new()
		ra.seed = s
		var plain := BattleSim.run(a, H._spec(60.0, []), ra, 30.0)
		var rb := RandomNumberGenerator.new()
		rb.seed = s
		var got := Q.run(a, H._spec(60.0, []), rb, {}, 30.0)
		var r: BattleResult = got["result"]
		var l: Mod246PayLedger = got["ledger"]
		t.eq(_events(r), _events(plain), "种子 %d：逐事件一样（%d 条）" % [s, plain.log.size()])
		t.eq([r.winner, r.duration], [plain.winner, plain.duration], "种子 %d：胜负、时长一样" % s)
		var fired: Array[int] = []
		for e in r.log:
			if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == 7:
				fired.append(e.time)
		t.eq(fired, l.fired_times(0, 7), "种子 %d：限次件放的时刻 = 出手事件" % s)
		t.eq(l.totals(0, 7)[Q.FIRED], 2, "种子 %d：限次件整场只放 2 次" % s)
	var off := Q.run(a, H._spec(60.0, []), RandomNumberGenerator.new(), {"battle.pay_ledger": false}, 5.0)
	t.eq(off["ledger"], null, "开关关：不挂")
	var ctx := H._battle(charged_spec(), H._spec(100.0, []))
	var base := BattleTrace.new()
	ctx.trace = base
	var l2 := Q.attach(ctx)
	H._advance_to(ctx, 3.0)
	t.eq(l2.inner, base, "原日志口留着")
	t.eq([base.entries.filter(func(e): return e["kind"] == BattleTrace.RULE_SKIP).size(),
		base.entries.filter(func(e): return e["kind"] == BattleTrace.RULE_FIRE).size()], [2, 1], "原日志照转：拒 2、放 1")
	l2.detach()
	t.eq(ctx.trace, base, "摘下后还原成原日志口")

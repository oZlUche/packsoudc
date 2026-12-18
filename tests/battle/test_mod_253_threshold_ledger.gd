## MOD-253：资源阈值与实际响应（真规则引擎：构造条件 + 真实规则求援号角 + 真实整场；挂不挂账逐事件对照）。
extends RefCounted

const Q := preload("res://core/run/mod_253/mod253_threshold_ledger.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const C := preload("res://tests/battle/test_components_batch_2.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


static func fp(v: float) -> int:
	return StatMath.from_float(v)


static func trig(percent: int, absolute: float = 0.0, above: bool = false, full: bool = false, key: StringName = &"hp") -> OnResourceBelow:
	var tg := OnResourceBelow.new()
	tg.resource_key = key
	tg.percent = percent
	tg.absolute = absolute
	tg.direction = OnResourceBelow.Direction.ABOVE if above else OnResourceBelow.Direction.BELOW
	tg.full = full
	return tg


## 我方一件（uid 1）只带这条阈值规则，效果是给自己挂一层标记（不动资源）
static func one(tg: OnResourceBelow, cadence: Cadence = null, effects: Array = []) -> BattleContext:
	var eff := effects if not effects.is_empty() else [C._mark()]
	return C._ctx([H._rule(tg, cadence if cadence != null else Always.new(), eff)])


static func hit(ctx: BattleContext, amount: float, side: int = 0) -> void:
	ctx.sides[side].resources.change(BattleStats.RES_HP, fp(amount), &"test")


static func step(ctx: BattleContext, amount: float) -> void:
	hit(ctx, amount)
	ctx.drain()


static func mine(l: Mod253ThresholdLedger) -> Array:
	return l.of_rule(0, 1).filter(func(r): return r["result"] != Q.OTHER_SIDE)


static func run_absolute(t: TestCase) -> void:
	t.begin("MOD-253 · 绝对值 50 以下：等于阈值匹配、留在同侧再变照样匹配、涨回去不匹配；事件、匹配、实发分开数")
	var ctx := one(trig(0, 50.0))
	var l := Q.attach(ctx)
	t.check(l != null and ctx.trace == l, "挂上")
	t.check(ctx.sides[0].rules[0].rule.trigger is Mod253ThresholdProbe, "规则换成旁听件")
	for d in [-40.0, -10.0, -5.0, 25.0]:
		step(ctx, d)
	var rs := mine(l)
	t.eq(rs.map(func(r): return [r["eval_current"], r["threshold"], r["matched"], r["result"]]),
		[[fp(60.0), fp(50.0), false, Q.NO_MATCH], [fp(50.0), fp(50.0), true, Q.FIRED], [fp(45.0), fp(50.0), true, Q.FIRED], [fp(70.0), fp(50.0), false, Q.NO_MATCH]],
		"60 不、50 中、45 还中、70 不")
	t.eq(rs.map(func(r): return r["delta"]), [fp(-40.0), fp(-10.0), fp(-5.0), fp(25.0)], "变化量照原事件")
	t.eq(C._marks(ctx), 2, "实发 2 次 = 标记 2 层")
	var n := l.counts(0, 1)
	t.eq([n["events"], n["evals"], n["matched"], n[Q.FIRED]], [4, 4, 2, 2], "我方血变 4 次、求值 4、匹配 2、实发 2")
	l.detach()
	t.check(not (ctx.sides[0].rules[0].rule.trigger is Mod253ThresholdProbe), "摘下：规则还原")
	step(ctx, -30.0)
	t.eq(C._marks(ctx), 3, "摘下后原规则照常（40 中）")
	t.eq(l.rows.size(), 4, "摘下后不再记")


static func run_same_instant(t: TestCase) -> void:
	t.begin("MOD-253 · 同一刻两次变化：先掉到 40 再回到 70，两条事件求值时都读到 70，都不匹配（不拿事件里的值推）")
	var ctx := one(trig(0, 50.0))
	var l := Q.attach(ctx)
	hit(ctx, -60.0)
	hit(ctx, 30.0)
	ctx.drain()
	var rs := mine(l)
	t.eq(rs.map(func(r): return [r["event_current"], r["eval_current"], r["matched"]]),
		[[fp(40.0), fp(70.0), false], [fp(70.0), fp(70.0), false]], "事件里 40 / 70，求值都是 70")
	t.eq(C._marks(ctx), 0, "没发")
	l.detach()


static func run_percent_full(t: TestCase) -> void:
	t.begin("MOD-253 · 百分比 80% 以上（含）与回满：下降不中、涨到 80 中、90 中、回满两条都中")
	var ctx := C._ctx([H._rule(trig(80, 0.0, true), Always.new(), [C._mark()]),
		H._rule(trig(0, 0.0, true, true), Always.new(), [C._apply(C._buff("full"), 1, CombatEffect.Target.SELF)])])
	var l := Q.attach(ctx)
	for d in [-60.0, 40.0, 10.0, 10.0]:
		step(ctx, d)
	var a := l.of_rule(0, 1, ctx.sides[0].rules[0].order).filter(func(r): return r["result"] != Q.OTHER_SIDE)
	var b := l.of_rule(0, 1, ctx.sides[0].rules[1].order).filter(func(r): return r["result"] != Q.OTHER_SIDE)
	t.eq(a.map(func(r): return [r["mode"], r["eval_current"], r["threshold"], r["matched"]]),
		[["above", fp(40.0), fp(80.0), false], ["above", fp(80.0), fp(80.0), true], ["above", fp(90.0), fp(80.0), true], ["above", fp(100.0), fp(80.0), true]], "80% 以上")
	t.eq(b.map(func(r): return [r["mode"], r["threshold"], r["matched"]]),
		[["full", fp(100.0), false], ["full", fp(100.0), false], ["full", fp(100.0), false], ["full", fp(100.0), true]], "回满只在 100")
	t.eq([C._marks(ctx), ctx.sides[0].stacks_of(&"full")], [3, 1], "实发 3 + 1")
	l.detach()


static func run_cooldown(t: TestCase) -> void:
	t.begin("MOD-253 · 冷却阻挡：开场冷却在走，匹配了也挡；第 5 秒好了再变才发，同秒再变又挡")
	var ctx := one(trig(0, 50.0), H._cooldown(5.0))
	var l := Q.attach(ctx)
	step(ctx, -60.0)
	step(ctx, -5.0)
	H._advance_to(ctx, 5.0)
	step(ctx, -5.0)
	step(ctx, -5.0)
	var rs := mine(l)
	t.eq(rs.map(func(r): return [r["t"], r["matched"], r["result"]]),
		[[0, true, Q.CADENCE], [0, true, Q.CADENCE], [fp(5.0), true, Q.FIRED], [fp(5.0), true, Q.CADENCE]], "第 0 秒两次都挡、第 5 秒发、同秒再变又挡")
	var n := l.counts(0, 1)
	t.eq([n["matched"], n[Q.FIRED], n[Q.CADENCE]], [4, 1, 3], "匹配 4、实发 1、冷却挡 3")
	t.eq(C._marks(ctx), 1, "只发了 1 次")
	l.detach()


static func horn_spec(hp: float) -> CombatantSpec:
	var horn: RunBuffDef = load("res://data/run_buffs/guard_horn.tres")
	var s := H._spec(hp, [])
	for r in horn.rules:
		s.set_rules.append(r)
	return s


static func run_real_horn(t: TestCase) -> void:
	t.begin("MOD-253 · 真实规则求援号角（半血以下回 108，限 1 次）：同刻连带回复求值读回过的血；次数用完后匹配也付不起")
	var ctx := H._battle(H._spec(100.0, []), horn_spec(200.0))
	var l := Q.attach(ctx)
	var rt := ctx.sides[1].rules[0]
	for d in [-90.0, -10.0, -150.0]:
		hit(ctx, d, 1)
		ctx.drain()
	var rs := l.of_rule(1, 0, rt.order).filter(func(r): return r["result"] != Q.OTHER_SIDE)
	t.eq(rs.map(func(r): return [r["eval_current"], r["threshold"], r["matched"], r["result"]]),
		[[fp(110.0), fp(100.0), false, Q.NO_MATCH], [fp(100.0), fp(100.0), true, Q.FIRED],
		[fp(200.0), fp(100.0), false, Q.NO_MATCH], [fp(50.0), fp(100.0), true, Q.REFUSED]],
		"110 不；100 中、回 108 到顶；回血那条读 200 不中；50 中但次数没了")
	t.eq(rs[2]["reason"] != "test", true, "第三行是回血那条连带事件")
	t.eq(String((rs[3]["short"] as Dictionary).get("cost", "")), "UsesCost", "付不起的是次数")
	t.eq(ctx.sides[1].resources.current(BattleStats.RES_HP), fp(50.0), "只回过一次")
	l.detach()


static func _events(r: BattleResult) -> Array:
	return r.log.map(func(e): return JSON.stringify((e as BattleEvent).to_dict()))


static func run_switch_same(t: TestCase) -> void:
	t.begin("MOD-253 · 真实整场（核心守卫带求援号角）：挂不挂账逐事件一样；开关关不挂；原日志口照转、类名写回原扳机")
	var c = NodeScreens._content()
	var pool: EnemyPool = load(ContentPaths.asset_file("enemy_pools", "standard_ruins"))
	for s in [12, 31]:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var content: Dictionary = EnemyPlacer.build_content(c.enemies.enemy(&"core_guardian"), pool, c.items, 3, rng).get("content", {})
		var plain_spec := EnemyKit.spec_of(content, c.enemies, pool, c.items)
		var boosted := content.duplicate(true)
		boosted[EnemyKit.REINFORCE_KEY] = {"guard": 9, "buff": "guard_horn", "link": ""}
		var horn := EnemyKit.spec_of(boosted, c.enemies, pool, c.items)
		var ra := RandomNumberGenerator.new()
		ra.seed = s
		var plain := BattleSim.run(plain_spec, horn, ra, 60.0)
		var rb := RandomNumberGenerator.new()
		rb.seed = s
		var got := Q.run(plain_spec, horn, rb, {}, 60.0)
		var r: BattleResult = got["result"]
		var l: Mod253ThresholdLedger = got["ledger"]
		t.eq(_events(r), _events(plain), "种子 %d：逐事件一样（%d 条）" % [s, plain.log.size()])
		var horn_rows := l.rows.filter(func(x): return int(x["side"]) == 1 and int(x["uid"]) == 0 and x["result"] != Q.OTHER_SIDE)
		var fired := horn_rows.filter(func(x): return x["result"] == Q.FIRED).size()
		var heals := r.log.filter(func(e): return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 1 and e.get_name(&"key") == BattleStats.RES_HP and e.get_int(&"delta") >= fp(108.0)).size()
		t.eq(fired, heals, "种子 %d：号角实发 %d = 回血事件 %d" % [s, fired, heals])
		t.check(horn_rows.all(func(x): return bool(x["matched"]) == (int(x["eval_current"]) <= int(x["threshold"]))), "种子 %d：每行判定 = 求值时的值对阈值" % s)
	var off := Q.run(H._spec(10.0, []), horn_spec(10.0), RandomNumberGenerator.new(), {"battle.threshold_ledger": false}, 1.0)
	t.eq(off["ledger"], null, "开关关：不挂")
	var ctx := one(trig(0, 50.0))
	var base := BattleTrace.new()
	ctx.trace = base
	var l2 := Q.attach(ctx)
	step(ctx, -60.0)
	t.eq(l2.inner, base, "原日志口留着")
	var fires := base.of_kind(BattleTrace.RULE_FIRE)
	t.eq([fires.size(), String(fires[0]["data"].get("trigger", "")) if fires.size() > 0 else ""], [1, "OnResourceBelow"], "原日志照转，扳机类名写回原类")
	l2.detach()
	t.eq(ctx.trace, base, "摘下后还原")

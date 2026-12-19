extends RefCounted
## MOD-439：出手所需的绝对值与百分比交集。四个界独立复算（定点门槛），对照 ResourceCondition.can_pay 与实战结算。

const K := preload("res://core/run/mod_439/mod439_keys.gd")
const B := preload("res://core/run/mod_439/mod439_bounds.gd")
const P := preload("res://core/run/mod_439/mod439_probe.gd")


#region 构造
static func _cond(min_pct: int = -1, max_pct: int = -1, amin: float = -1.0, amax: float = -1.0, negate: bool = false, on_self: bool = true, key: StringName = &"m439") -> ResourceCondition:
	var c := ResourceCondition.new()
	c.resource_key = key
	c.min_percent = min_pct
	c.max_percent = max_pct
	c.absolute_min = amin
	c.absolute_max = amax
	c.negate = negate
	c.on_self = on_self
	return c


static func _ctx() -> BattleContext:
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(100.0)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(100.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	return BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)


## 我方（或对手）的 m439 资源：上限 [param mx]、当前 [param cur]（定点）
static func _rc(cur: int, mx: int, opp_side: bool = false) -> RuleContext:
	var ctx := _ctx()
	var who: CombatantRuntime = ctx.sides[1 if opp_side else 0]
	who.resources.define(&"m439", mx)
	who.resources.change(&"m439", cur - mx, &"damage")
	var rt := RuleRuntime.create(AbilityRule.new(), 0, null, 0)
	return RuleContext.create(ctx, ctx.sides[0], rt)


static func _final(cur: int, mx: int, c: ResourceCondition) -> Array:
	var x := B.check(_rc(cur, mx, not c.on_self), c)
	return [x["final"], x["host"], x["untouched"]]


static func _oks(x: Dictionary) -> Array:
	return (x["bounds"] as Array).map(func(b: Dictionary) -> Variant: return b["ok"])
#endregion


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-439 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(B.detail(_rc(5, 10), _cond(50), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(B.detail(_rc(5, 10), _cond(50))["final"], true, "缺键：照常出明细")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-439 · 上限不能整除、边界前后一个定点单位")
	t.eq([_final(35000, 70001, _cond(50)), _final(35001, 70001, _cond(50))], [[false, false, true], [true, true, true]], "上限 70001、至少 50%：门槛 35000.5 向上取 35001")
	t.eq(B.judge(true, 35001, 70001, _cond(50))["bounds"][0]["limit"], 35001, "门槛记 35001")
	t.eq([_final(23100, 70000, _cond(-1, 33)), _final(23101, 70000, _cond(-1, 33))], [[true, true, true], [false, false, true]], "上限 70000、至多 33%：23100 放、23101 挡")
	t.eq([_final(23100, 70001, _cond(-1, 33)), _final(23101, 70001, _cond(-1, 33))], [[true, true, true], [false, false, true]], "上限 70001、至多 33%：门槛 23100.33 向下取 23100")
	t.eq([_final(29999, 99999, _cond(-1, -1, 3.0)), _final(30000, 99999, _cond(-1, -1, 3.0))], [[false, false, true], [true, true, true]], "至少 3 点：差一单位挡、恰好放")
	t.eq([_final(30000, 99999, _cond(-1, -1, -1.0, 3.0)), _final(30001, 99999, _cond(-1, -1, -1.0, 3.0))], [[true, true, true], [false, false, true]], "至多 3 点：恰好放、多一单位挡")
	var bad: Array = []
	for c in [_cond(50), _cond(-1, 33), _cond(25, 75), _cond(33, -1, 2.5), _cond(-1, 66, -1.0, 6.0), _cond(10, 90, 1.0, 9.0, true), _cond(0), _cond(-1, 0), _cond(-1, -1, 0.0, 0.0)]:
		for mx in [70000, 70001, 99999, 33333]:
			for cur in [0, 1, 9999, 10000, 23100, 23101, 24999, 25000, 25001, 30000, 33332, 33333, 35000, 35001, 49999, 50000, 52500, 60000, 63000, 66666, 69999, 70000, mx]:
				if cur > mx:
					continue
				var f := _final(cur, mx, c)
				if f[0] != f[1] or not f[2]:
					bad.append([cur, mx, f])
	t.eq(bad, [], "9 组条件 × 4 种上限 × 边界附近当前值：独立判定与宿主全部一致，且都不改资源")


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-439 · 上下界冲突、取反、零界与未设界、缺资源、对手")
	var clash := _cond(60, 40)
	t.eq([_final(0, 100000, clash), _final(50000, 100000, clash), _final(100000, 100000, clash)], [[false, false, true], [false, false, true], [false, false, true]], "至少 60% 且至多 40%：永远挡")
	var clash_not := _cond(60, 40, -1.0, -1.0, true)
	t.eq([_final(0, 100000, clash_not)[0], _final(100000, 100000, clash_not)[0]], [true, true], "取反后永远放")
	var x := B.judge(true, 50000, 100000, _cond(60, 40, 4.0, 6.0))
	t.eq([_oks(x), x["inter"]], [[false, false, true, true], false], "各界分列：两个百分比界都不满足、两个点数界都满足，交集不过")
	t.eq(_oks(B.judge(true, 0, 100000, _cond(0, -1))), [true, null, null, null], "至少 0%：0 也满足；未设的界记 null，不算满足也不算不满足")
	t.eq([_final(0, 100000, _cond(-1, 0)), _final(1, 100000, _cond(-1, 0))], [[true, true, true], [false, false, true]], "至多 0%：只有 0 放")
	t.eq([_final(0, 100000, _cond(-1, -1, -1.0, 0.0)), _final(1, 100000, _cond(-1, -1, -1.0, 0.0))], [[true, true, true], [false, false, true]], "至多 0 点：只有 0 放")
	t.eq([_final(1, 100000, _cond()), B.judge(true, 1, 100000, _cond())["inter"]], [[true, true, true], true], "四界都未设：交集为真，放")
	var gone := B.check(_rc(5, 10), _cond(50, -1, -1.0, -1.0, false, true, &"m439_none"))
	var gone_not := B.check(_rc(5, 10), _cond(50, -1, -1.0, -1.0, true, true, &"m439_none"))
	t.eq([gone["has"], gone["final"], gone["host"], gone["inter"], gone_not["final"], gone_not["host"]], [false, false, false, null, true, true], "缺资源：不判各界，放行 = 取反")
	t.eq([_final(20000, 100000, _cond(-1, 25, -1.0, -1.0, false, false)), _final(30000, 100000, _cond(-1, 25, -1.0, -1.0, false, false))], [[true, true, true], [false, false, true]], "看对手：读对手的资源")


#region 实战
static func _gain() -> ChangeResource:
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_HP
	g.amount = 0.0
	return g


static func _hit(n: float) -> DealDamage:
	var d := DealDamage.new()
	d.amount = n
	d.damage_stat = &""
	return d


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m439_%d" % uid)
	it.stats = StatSet.new()
	it.stats.set_base(BattleStats.MAX_STAMINA, StatMath.from_float(10.0))
	it.rules.assign(rules)
	return it


## 我方 1 号每秒检查条件，之后付 [param stamina] 点耐力，打对手 1 点；对手每秒打我方 150（我方生命 1000）
static func _battle(book: Array, c: Mod439Probe, stamina: float) -> BattleContext:
	c.book = book
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	r.cadence = cd
	var pay := ResourceCost.new()
	pay.resource_key = BattleStats.RES_STAMINA
	pay.amount = stamina
	r.costs.assign([c, pay])
	r.effects.assign([_hit(1.0)])
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	a.add(_item(1, [r]))
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	var r2 := AbilityRule.new()
	r2.trigger = OnSchedule.new()
	var cd2 := CooldownCadence.new()
	cd2.seconds = 1.0
	r2.cadence = cd2
	r2.effects.assign([_hit(150.0)])
	b.add(_item(11, [r2]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 5.05)
	return ctx


static func _probe(min_pct: int = -1, max_pct: int = -1, amin: float = -1.0, amax: float = -1.0, negate: bool = false, on_self: bool = true) -> Mod439Probe:
	var p := P.new()
	p.resource_key = BattleStats.RES_HP
	p.min_percent = min_pct
	p.max_percent = max_pct
	p.absolute_min = amin
	p.absolute_max = amax
	p.negate = negate
	p.on_self = on_self
	return p


## 每行 [秒, 当前点数, 放行, 结果, 实扣]
static func _brief(tb: Dictionary) -> Array:
	return (tb["rows"] as Array).map(func(r: Dictionary) -> Array: return [StatMath.to_float(int(r["t"])), StatMath.to_float(int(r["cur"])), r["host"], r["outcome"], r["spent"]])
#endregion


static func _real(c: Mod439Probe, stamina: float = 2.0) -> Dictionary:
	var book: Array = []
	var ctx := _battle(book, c, stamina)
	return B.ledger(ctx.trace, book)


static func run_real(t: TestCase) -> void:
	t.begin("MOD-439 · 实战：条件只读不扣，放行后另有实付；拒付时本次不扣")
	var s2 := {"stamina": StatMath.from_float(2.0)}
	var half := _real(_probe(50))
	t.eq(half["bad"], [], "至少 50%：独立判定 = 宿主，资源未被条件改动，挡下时没有发动")
	t.eq(_brief(half), [[1.0, 1000.0, true, "fire", s2], [2.0, 850.0, true, "fire", s2], [3.0, 700.0, true, "fire", s2], [4.0, 550.0, true, "fire", s2], [5.0, 400.0, false, "cost", {}]],
		"生命 1000→550 都放，每次只扣 2 耐力、生命不因条件变动；降到 400 挡在消耗层")
	t.eq((half["rows"] as Array).back()["by"], "Mod439Probe", "挡下的是条件本身（日志记的是探针子类名）")
	var neg := _real(_probe(50, -1, -1.0, -1.0, true))
	t.eq(_brief(neg).map(func(r: Array) -> Variant: return r[2]), [false, false, false, false, true], "取反：只有 400 那次放")
	t.eq(neg["bad"], [], "取反：一致")
	var pts := _real(_probe(-1, -1, 700.0))
	t.eq(_brief(pts).map(func(r: Array) -> Array: return [r[1], r[2]]), [[1000.0, true], [850.0, true], [700.0, true], [550.0, false], [400.0, false]], "至少 700 点：恰好 700 放")
	var opp := _real(_probe(50, -1, -1.0, -1.0, false, false))
	t.eq(_brief(opp).map(func(r: Array) -> Array: return [r[1], r[2]]), [[1000.0, true], [999.0, true], [998.0, true], [997.0, true], [996.0, true]], "看对手：读对手生命（每次被打 1）")
	var poor := _real(_probe(50), 50.0)
	t.eq(_brief(poor).map(func(r: Array) -> Array: return [r[2], r[3]]), [[true, "cost"], [true, "cost"], [true, "cost"], [true, "cost"], [false, "cost"]], "条件过、耐力不够：照样挡在消耗层，不扣")
	t.eq((poor["rows"] as Array).map(func(r: Dictionary) -> String: return r["by"]), ["ResourceCost", "ResourceCost", "ResourceCost", "ResourceCost", "Mod439Probe"],
		"前四次挡的是耐力，最后一次条件先挡（耐力没轮到）")
	t.eq(poor["bad"], [], "一致")

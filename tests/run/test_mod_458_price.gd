extends RefCounted
## MOD-458：固定耐力费用与按属性计价的折扣来源。每笔用这件的规则上下文读价、判付、真实付款，对照独立模型；不碰【竭力】代付。

const K := preload("res://core/run/mod_458/mod458_keys.gd")
const PR := preload("res://core/run/mod_458/mod458_price.gd")

const ST := BattleStats.RES_STAMINA


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _cost(amount: float, stat: StringName = &"", key: StringName = ST) -> ResourceCost:
	var c := ResourceCost.new()
	c.resource_key = key
	c.amount = amount
	c.amount_stat = stat
	return c


## 一件：uid、共用的规则消耗、这件的耗耐属性 {base, pct（百分数）}（空 = 不写这一键）
static func _item(uid: int, cost: ResourceCost, stat: Dictionary = {}) -> CompiledItem:
	var r := AbilityRule.new()
	r.trigger = OnBattleStart.new()
	r.cadence = Always.new()
	r.costs.assign([cost])
	r.effects.assign([ChangeResource.new()])
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = &"m458_item"
	it.stats = StatSet.new()
	if not stat.is_empty():
		var v := it.stats.ensure(BattleStats.STAMINA_COST)
		v.base = _fp(float(stat.get("base", 0.0)))
		v.add_percent(float(stat.get("pct", 0.0)))
	it.rules.assign([r])
	return it


static func _ctx(items: Array) -> BattleContext:
	var a := CombatantSpec.new()
	a.max_hp = _fp(100.0)
	a.baseline = StatSet.new()
	a.baseline.ensure(BattleStats.MAX_STAMINA).base = _fp(50.0)
	a.baseline.ensure(BattleStats.MAX_MANA).base = _fp(50.0)
	for it in items:
		a.add(it)
	var b := CombatantSpec.new()
	b.max_hp = _fp(100.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)


static func _numb_def() -> BuffDef:
	var d := BuffDef.new()
	d.id = &"m458_numb"
	d.is_debuff = true
	d.decay_halve_on = BuffDef.HALVE_STAMINA_PAID
	d.per_stack_percent = 10.0
	return d


static func _pay(b: BattleContext, uid: int, cost: ResourceCost) -> Dictionary:
	return PR.actual(PR.context(b, 0, uid), cost)


static func _rt(b: BattleContext) -> CombatantRuntime:
	return b.sides[0]


## 模型输入：这件的写法 + 单位当前的轴、麻痹
static func _c(b: BattleContext, cost: ResourceCost, stat: Dictionary) -> Dictionary:
	var rt := _rt(b)
	return {"key": String(cost.resource_key), "amount": _fp(cost.amount), "by_stat": cost.amount_stat != &"",
		"stat": _fp(float(stat["base"])) if stat.has("base") else (0 if stat.has("pct") else -1),
		"pct": StatMath.from_float(float(stat.get("pct", 0.0)) / 100.0), "axis": rt.axis_total(StatAxes.STAMINA_COST),
		"numb": rt.percent_on(BuffDef.HALVE_STAMINA_PAID)}


## 一笔：模型 vs 实际（读价 + 付款）
static func _one(t: TestCase, label: String, b: BattleContext, uid: int, cost: ResourceCost, stat: Dictionary = {}) -> Dictionary:
	var m := PR.model(_c(b, cost, stat))
	var got := _pay(b, uid, cost)
	t.eq([got["need"], got["paid"] if got["can_pay"] else -1], [m["need"], m["need"] if got["can_pay"] else -1], label + "：读到的价与实扣都 = 模型（%s，%.4f）" % [m["source"], StatMath.to_float(int(m["need"]))])
	got["m"] = m
	return got


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-458 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var cost := _cost(10.0)
	var b := _ctx([_item(1, cost)])
	var got := _pay(b, 1, cost)
	t.eq(PR.detail(_c(b, cost, {}), got, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(PR.detail({"amount": _fp(10.0)}, got)["same"], true, "缺键：照常出明细")


static func run_same_def(t: TestCase) -> void:
	t.begin("MOD-458 · 同一份消耗定义、不同 UID：按件打折")
	var cost := _cost(10.0)
	var b := _ctx([_item(1, cost), _item(2, cost, {"pct": -20.0}), _item(3, cost, {"pct": -150.0})])
	var a := _one(t, "第 1 件（无折扣）", b, 1, cost)
	var c := _one(t, "第 2 件（-20%）", b, 2, cost, {"pct": -20.0})
	var d := _one(t, "第 3 件（-150%）", b, 3, cost, {"pct": -150.0})
	t.eq([a["need"], c["need"], d["need"]], [_fp(10.0), _fp(8.0), 0], "同一份定义：10、8；折扣超过 100% 钳到 0（免费）")
	t.eq([cost.amount, cost.amount_stat], [10.0, &""], "共用的定义没被改")


static func run_stat(t: TestCase) -> void:
	t.begin("MOD-458 · 按属性计价：有属性、属性为 0、缺属性回退")
	var by := BattleStats.STAMINA_COST
	var b := _ctx([_item(3, _cost(10.0, by), {"base": 6.0, "pct": -50.0}), _item(4, _cost(10.0, by)), _item(5, _cost(10.0, by), {"pct": -20.0})])
	_rt(b).shift_axis(StatAxes.STAMINA_COST, 2)
	var s := _one(t, "有属性", b, 3, PR.context(b, 0, 3).runtime.rule.costs[0], {"base": 6.0, "pct": -50.0})
	var miss := _one(t, "缺属性", b, 4, PR.context(b, 0, 4).runtime.rule.costs[0])
	var zero := _one(t, "属性为 0", b, 5, PR.context(b, 0, 5).runtime.rule.costs[0], {"pct": -20.0})
	t.eq([s["m"]["source"], s["need"]], ["stat", StatMath.mul(_fp(3.0), StatAxes.factor(StatAxes.STAMINA_COST, 2))], "属性 6 × 50% = 3，再吃灵巧 2 层")
	t.eq([miss["m"]["source"], miss["need"]], ["fallback", _fp(10.0)], "缺属性：回退到写死的 10，不吃灵巧轴（与写死值走的打折路不同）")
	t.eq([zero["m"]["source"], zero["need"], zero["paid"], zero["can_pay"]], ["stat", 0, 0, true], "只写了乘算、基础为 0：价 0，免费出手")


static func run_axis(t: TestCase) -> void:
	t.begin("MOD-458 · 折扣与灵巧 / 笨拙轴同开")
	var cost := _cost(10.0)
	var b := _ctx([_item(2, cost, {"pct": -20.0})])
	_rt(b).shift_axis(StatAxes.STAMINA_COST, 2)
	var nimble := _one(t, "折扣 + 灵巧 2", b, 2, cost, {"pct": -20.0})
	_rt(b).shift_axis(StatAxes.STAMINA_COST, -4)
	var clumsy := _one(t, "折扣 + 笨拙 2", b, 2, cost, {"pct": -20.0})
	t.eq([nimble["need"] < _fp(8.0), clumsy["need"] > _fp(8.0)], [true, true], "灵巧在 8 的基础上再便宜，笨拙更贵（两者连乘，不相加）")
	var est := cost.stamina_per_use(_item(9, cost, {"pct": -20.0}).stats)
	t.eq([est, StatMath.to_float(int(nimble["need"])) != est], [8.0, true], "面板估算只算件上的 -20%（8），不含轴：不能当实扣")


static func run_numb(t: TestCase) -> void:
	t.begin("MOD-458 · 连续两次付款之间麻痹减层")
	var cost := _cost(10.0)
	var b := _ctx([_item(1, cost)])
	_rt(b).apply_buff(_numb_def(), 3)
	var first := _one(t, "第一笔（麻痹 3 层 30%）", b, 1, cost)
	var second := _one(t, "第二笔（减半后 1 层 10%）", b, 1, cost)
	var third := _one(t, "第三笔（再减半 0 层）", b, 1, cost)
	t.eq([first["need"], second["need"], third["need"]], [_fp(13.0), _fp(11.0), _fp(10.0)], "13 → 11 → 10")
	t.eq([first["numb_after"], second["numb_after"]], [10.0, 0.0], "每付一次耐力层数减半（3 → 1 → 0）")
	var free := _ctx([_item(5, _cost(10.0, BattleStats.STAMINA_COST), {"pct": -20.0})])
	_rt(free).apply_buff(_numb_def(), 2)
	var z := _one(t, "价 0 的一笔", free, 5, PR.context(free, 0, 5).runtime.rule.costs[0], {"pct": -20.0})
	t.eq([z["need"], z["numb_after"]], [0, 10.0], "价 0 不乘麻痹，但照样算付了一次耐力，麻痹 2 → 1 层")


static func run_edge(t: TestCase) -> void:
	t.begin("MOD-458 · 恰够与差一个定点单位")
	var cost := _cost(10.0)
	var b := _ctx([_item(2, cost, {"pct": -20.0})])
	var rt := _rt(b)
	var need := cost.need(PR.context(b, 0, 2))
	rt.resources.change(ST, need - rt.resources.current(ST), BattleEvent.REASON_COST)
	var ok := _pay(b, 2, cost)
	t.eq([ok["can_pay"], ok["paid"], rt.resources.current(ST)], [true, need, 0], "耐力恰 = 价：付得起，扣到 0")
	rt.resources.change(ST, need - 1, BattleEvent.REASON_HEAL)
	var short := _pay(b, 2, cost)
	t.eq([short["can_pay"], short["paid"], rt.resources.current(ST)], [false, 0, need - 1], "差一个定点单位：付不起，不扣（没有竭力，不走生命代付）")


static func run_mana(t: TestCase) -> void:
	t.begin("MOD-458 · 非耐力对照：不打折、不吃轴、不吃麻痹")
	var cost := _cost(10.0, &"", BattleStats.RES_MANA)
	var b := _ctx([_item(2, cost, {"pct": -20.0})])
	_rt(b).shift_axis(StatAxes.STAMINA_COST, 2)
	_rt(b).apply_buff(_numb_def(), 3)
	var m := _one(t, "法力", b, 2, cost, {"pct": -20.0})
	t.eq([m["m"]["source"], m["need"], m["numb_after"]], ["plain", _fp(10.0), 30.0], "法力 10 照原价，麻痹层数不变")

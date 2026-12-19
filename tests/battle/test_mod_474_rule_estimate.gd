## MOD-474：单条规则的频率上限和条件折扣（[Mod474RuleEstimate]）。
## 逐项拆开 AbilityRule.estimated_value_per_sec：频率（自发 / 事件 / 冷却封顶）、显式与隐含消耗、条件折扣、按层、效果上限与无估值项；
## 和原实现比合计与频率，估两遍一样，前后规则与上下文不变；再拿内容库里全部状态自带的规则跑一遍。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const M := preload("res://core/run/mod_474/mod474_rule_estimate.gd")


static func _ctx() -> PowerContext:
	var w := PowerWeights.load_from()
	var c := PowerContext.new()
	c.weights = w
	c.stats = StatSet.new()
	c.own_dps = 10.0
	c.own_hz = 1.0
	return c


static func _hit(amount: float) -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = amount
	return e


static func _stamina(n: float) -> ResourceCost:
	var c := ResourceCost.new()
	c.resource_key = BattleStats.RES_STAMINA
	c.amount = n
	return c


static func _cond() -> StatusCondition:
	var c := StatusCondition.new()
	c.buff_id = &"bleed"
	return c


static func _taken() -> OnDamage:
	var t := OnDamage.new()
	t.direction = DamageTrigger.Direction.TAKEN
	return t


static func run_zero(t: TestCase) -> void:
	t.begin("MOD-474 · 无扳机、零频率：合计 0，不进消耗和效果")
	var ctx := _ctx()
	var r := H._rule(OnSchedule.new(), H._cooldown(1.0), [_hit(5.0)])
	r.trigger = null
	var b := M.check(r, ctx)
	t.eq([b["why_zero"], b["rate"], b["engine"], b["ok"]], ["no_trigger", 0.0, 0.0, true], "没扳机")
	var z := H._rule(OnSchedule.new(), H._cooldown(0.0), [_hit(5.0)])
	b = M.check(z, ctx)
	t.eq([b["self_driven"], b["hz"], b["why_zero"], b["engine"], b["ok"]], [true, 0.0, "zero_rate", 0.0, true], "冷却 0 秒：频率 0")
	var al := H._rule(OnSchedule.new(), Always.new(), [_hit(5.0)])
	t.eq(M.check(al, ctx)["engine"], 0.0, "自发 + 无冷却：估不出频率，0")


static func run_cap(t: TestCase) -> void:
	t.begin("MOD-474 · 事件频率与冷却上限：受击 1 次 / 秒，冷却 4 秒封顶到 0.25；冷却 0.5 秒（上限 2）不封")
	var ctx := _ctx()
	var hi := H._rule(_taken(), H._cooldown(4.0), [_hit(4.0)])
	var b := M.check(hi, ctx)
	t.eq([b["trigger_rate"], b["hz"], b["capped"], b["rate"]], [ctx.weights.hit_rate, 0.25, true, 0.25], "被冷却封顶")
	t.check(bool(b["ok"]), "合计对上")
	var lo := H._rule(_taken(), H._cooldown(0.5), [_hit(4.0)])
	b = M.check(lo, ctx)
	t.eq([b["capped"], b["rate"], b["ok"]], [false, ctx.weights.hit_rate, true], "低于上限：按事件频率")
	t.check(b["stand_ins"].has("trigger_rate"), "事件频率来自系数表假定（替身）")
	var free := H._rule(_taken(), Always.new(), [_hit(4.0)])
	b = M.check(free, ctx)
	t.eq([b["hz"], b["rate"], b["ok"]], [0.0, ctx.weights.hit_rate, true], "无冷却：不封顶")


static func run_cost_and_cond(t: TestCase) -> void:
	t.begin("MOD-474 · 条件与消耗同时在：消耗按耐力撑得住几成、条件按系数表 0.6；装载免消耗时只剩条件")
	var ctx := _ctx()
	var r := H._rule(OnSchedule.new(), H._cooldown(0.5), [_hit(6.0)], [_stamina(30.0), _cond()])
	var b := M.check(r, ctx)
	var cost_row: Dictionary = b["costs"][0]
	var cond_row: Dictionary = b["costs"][1]
	t.eq([cost_row["condition"], cond_row["condition"], cond_row["factor"]], [false, true, ctx.weights.condition_factor], "一消耗一条件")
	t.check(float(cost_row["factor"]) < 1.0, "耐力撑不满：消耗折扣 < 1")
	t.eq(b["ok"], true, "合计 = 6 × 2 × 消耗 × 条件")
	r.free_when_loaded = true
	b = M.check(r, ctx)
	t.eq([b["costs"][0]["skipped"], b["cost_factor"], b["cond_factor"], b["ok"]], [true, 1.0, ctx.weights.condition_factor, true], "装载免消耗：耐力跳过，条件照算")


static func run_stacks(t: TestCase) -> void:
	t.begin("MOD-474 · 按层：到了 4 层的门槛扳机把上下文换成 4 层；勾了吃层就多一条隐含消耗")
	var ctx := _ctx()
	var tr_ := OnStacksAtLeast.new()
	tr_.buff_id = &"bleed"
	tr_.stacks = 4
	tr_.consume = true
	var r := H._rule(tr_, H._cooldown(1.0), [_hit(3.0)], [_stamina(5.0)])
	var b := M.check(r, ctx)
	t.eq(b["stacks"], 4.0, "按 4 层估")
	var sources: Array = b["costs"].map(func(x): return [x["source"], x["cost"]])
	t.eq(sources, [["explicit", "ResourceCost"], ["implied", "StatusStackCost"]], "显式耐力 + 隐含吃层")
	t.eq(b["ok"], true, "对上")
	t.eq(r.costs.size(), 1, "隐含消耗没写回规则")


static func run_effects(t: TestCase) -> void:
	t.begin("MOD-474 · 多效果含无估值项：无估值的不计、其余逐项乘上限后相加")
	var ctx := _ctx()
	var r := H._rule(OnSchedule.new(), H._cooldown(1.0), [_hit(4.0), GuardStatus.new(), _hit(2.0)])
	var b := M.check(r, ctx)
	var nan_flags: Array = b["effects"].map(func(x): return x["no_estimate"])
	t.eq(nan_flags, [false, true, false], "中间那项无估值")
	t.eq([b["effects"][1]["part"], b["ok"]], [0.0, true], "无估值记 0，合计对上")


static func run_pure(t: TestCase) -> void:
	t.begin("MOD-474 · 估值不动规则和上下文：前后形状一样，估两遍一样")
	var ctx := _ctx()
	var r := H._rule(_taken(), H._cooldown(2.0), [_hit(5.0)], [_stamina(10.0), _cond()])
	var before := M.shape_of(r, ctx)
	var b := M.check(r, ctx)
	t.eq(M.shape_of(r, ctx), before, "没变")
	t.check(not b["problems"].has("repeat") and not b["problems"].has("mutated"), "两遍一样、无改动")


static func run_real_buffs(t: TestCase) -> void:
	t.begin("MOD-474 · 内容库全部状态自带的规则：受益方固定为挂着它的一边，逐条合计与原实现一致")
	var buffs := M.buff_defs()
	var ctx := M.carrier_ctx(PowerWeights.load_from(), buffs)
	var n := 0
	var bad := []
	for def in buffs:
		for r in def.rules:
			n += 1
			var b := M.check(r as AbilityRule, ctx)
			if not bool(b["ok"]):
				bad.append([String(def.id), b["problems"]])
	t.check(n > 0, "有带规则的状态（%d 条）" % n)
	t.eq(bad, [], "全部对上")

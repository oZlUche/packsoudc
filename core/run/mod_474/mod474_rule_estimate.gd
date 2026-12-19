## MOD-474：单条规则的频率上限和条件折扣（只读核对，不改 [AbilityRule] 与各构件）。
##
## 把 [method AbilityRule.estimated_value_per_sec] 拆成逐项来源独立重算一遍：
##   频率：没扳机或没频率层 → 0；自发型 = 频率层每秒几次；事件型 = 扳机估的次数，有冷却时被冷却封顶（记下是否被封）
##   按层：扳机给了门槛层数就把上下文换成那么多层
##   消耗：显式（rule.costs）与扳机隐含（implied_costs）分开列；每项是条件还是消耗、原始折扣、夹到 0～1 后、装载免消耗时跳过
##   效果：每项估值（NaN = 无估值，不计）× 上限折扣（夹到 0～1）
##   合计 = 效果和 × 频率 × 消耗折扣积 × 条件折扣积
## 受益方固定为传入上下文的主人（不做换边估值）。另列「替身」：估值里用系数表假定值而非规则本身数据的那几项
class_name Mod474RuleEstimate
extends RefCounted

const EPS := 1e-9


## 规则与上下文的样子（核估值前后不变）
static func shape_of(rule: AbilityRule, ctx: PowerContext) -> Array:
	return [rule.costs.size(), rule.effects.size(), rule.trigger, rule.cadence, rule.free_when_loaded,
		ctx.stacks, ctx.is_owner, ctx.depth, ctx.incoming, ctx.applied_rate.duplicate(), ctx.own_dps, ctx.own_hz]


static func _cost_row(c: Cost, ctx: PowerContext, rate: float, source: String, skip: bool) -> Dictionary:
	var raw := c.estimated_factor(ctx, rate)
	return {"cost": RegistryLookup.class_of(c), "source": source, "condition": c.is_condition(),
		"raw": raw, "factor": 1.0 if skip else clampf(raw, 0.0, 1.0), "skipped": skip}


## 逐项拆开
static func breakdown(rule: AbilityRule, ctx: PowerContext) -> Dictionary:
	var before := shape_of(rule, ctx)
	var out := {"trigger": RegistryLookup.class_of(rule.trigger) if rule.trigger != null else "",
		"cadence": RegistryLookup.class_of(rule.cadence) if rule.cadence != null else "",
		"stacks": 0.0, "hz": 0.0, "self_driven": false, "trigger_rate": 0.0, "capped": false, "rate": 0.0,
		"costs": [], "effects": [], "cost_factor": 1.0, "cond_factor": 1.0, "sum": 0.0, "mine": 0.0, "stand_ins": []}
	var c := ctx
	if rule.trigger != null and rule.trigger.estimated_stacks() > 0.0:
		c = ctx.with_stacks(rule.trigger.estimated_stacks())
		out["stacks"] = rule.trigger.estimated_stacks()
	var stand: Array[String] = []
	var rate := 0.0
	if rule.trigger == null or rule.cadence == null:
		out["why_zero"] = "no_trigger" if rule.trigger == null else "no_cadence"
	else:
		var hz := rule.cadence.estimated_hz(c.stats if c.stats != null else StatSet.new())
		out["hz"] = hz
		if rule.trigger.is_self_driven():
			out["self_driven"] = true
			rate = hz
		else:
			var t := rule.trigger.estimated_rate(c, hz)
			out["trigger_rate"] = t
			stand.append("trigger_rate")
			if hz > 0.0 and t > hz:
				out["capped"] = true
			rate = minf(t, hz) if hz > 0.0 else t
		if rate <= 0.0:
			out["why_zero"] = "zero_rate"
	out["rate"] = rate
	var costs: Array = []
	var implied: Array[Cost] = rule.trigger.implied_costs() if rule.trigger != null else ([] as Array[Cost])
	var cf := 1.0
	var qf := 1.0
	for pair in [[rule.costs, "explicit"], [implied, "implied"]]:
		for x in pair[0]:
			var cost := x as Cost
			var skip := rule.free_when_loaded and not cost.is_condition()
			var row := _cost_row(cost, c, rate, String(pair[1]), skip)
			costs.append(row)
			if cost.is_condition():
				qf *= float(row["factor"])
				stand.append("condition:%s" % row["cost"])
			elif not skip:
				cf *= float(row["factor"])
	out["costs"] = costs
	out["cost_factor"] = cf
	out["cond_factor"] = qf
	var effs: Array = []
	var sum := 0.0
	for e in rule.effects:
		var fx := e as CombatEffect
		var v := fx.estimated_value(c)
		var cap_raw := fx.estimated_cap(c, rate) if rate > 0.0 else 1.0
		var cap := clampf(cap_raw, 0.0, 1.0)
		var counted := not is_nan(v) and rate > 0.0
		effs.append({"effect": RegistryLookup.class_of(fx), "value": v, "no_estimate": is_nan(v), "cap_raw": cap_raw, "cap": cap,
			"part": v * cap if counted else 0.0})
		if counted:
			sum += v * cap
	out["effects"] = effs
	out["sum"] = sum
	if c.stacks <= 0.0:
		stand.append("assumed_stacks")
	out["stand_ins"] = stand
	out["mine"] = sum * rate * cf * qf if rate > 0.0 else 0.0
	out["shape_ok"] = shape_of(rule, ctx) == before
	return out


## 核一条：独立拆算 vs 原实现；原实现跑两遍一样；前后规则 / 上下文没变
static func check(rule: AbilityRule, ctx: PowerContext) -> Dictionary:
	var b := breakdown(rule, ctx)
	var before := shape_of(rule, ctx)
	var engine := rule.estimated_value_per_sec(ctx)
	var again := rule.estimated_value_per_sec(ctx)
	var eng_rate := rule.estimated_rate(ctx if float(b["stacks"]) <= 0.0 else ctx.with_stacks(float(b["stacks"])))
	var probs: Array[String] = []
	if absf(engine - float(b["mine"])) > EPS * maxf(1.0, absf(engine)):
		probs.append("total")
	if absf(eng_rate - float(b["rate"])) > EPS:
		probs.append("rate")
	if engine != again:
		probs.append("repeat")
	if shape_of(rule, ctx) != before or not bool(b["shape_ok"]):
		probs.append("mutated")
	b["engine"] = engine
	b["engine_rate"] = eng_rate
	b["problems"] = probs
	b["ok"] = probs.is_empty()
	return b


## 内容库里每个状态自带的规则（data/buffs/*.tres，按 id 排）
static func buff_defs() -> Array[BuffDef]:
	var out: Array[BuffDef] = []
	var dir := DirAccess.open("res://data/buffs")
	if dir == null:
		return out
	var names := dir.get_files()
	names.sort()
	for n in names:
		var f := String(n).trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var b := load("res://data/buffs/" + f) as BuffDef
		if b != null:
			out.append(b)
	return out


## 估状态规则用的上下文：系数表 + 全部状态定义，主人 = 挂着它的那一边（固定受益方），每层 1 层
static func carrier_ctx(weights: PowerWeights, buffs: Array[BuffDef], own_dps: float = 10.0, own_hz: float = 1.0) -> PowerContext:
	var base := PowerContext.new()
	base.weights = weights
	base.stats = StatSet.new()
	base.own_dps = own_dps
	base.own_hz = own_hz
	for b in buffs:
		base.buffs[b.id] = b
	return base.for_carrier(true)

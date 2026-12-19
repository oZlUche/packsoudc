extends RefCounted
## MOD-430：状态携带的属性轴随层数增减。百分比轴（强攻）与复合轴（灵巧）各一组，在真实运行时上挂、扣、净化、到期、重挂，
## 逐步核：合计分解与 axis_total 一致、因子与 StatAxes.factor 一致、道具最终属性一致；移除一项只撤销该项，定义与直接层不变。

const K := preload("res://core/run/mod_430/mod430_keys.gd")
const S := preload("res://core/run/mod_430/mod430_share.gd")


static func _buff(id: String, axis: StringName, per: int, stackable: bool = true, dur: float = 0.0) -> BuffDef:
	var d := BuffDef.new()
	d.id = StringName(id)
	d.stackable = stackable
	d.duration_sec = dur
	d.axes.append(BuffAxis.make(axis, per))
	return d


## 一件道具：伤害 10、耐力消耗 5
static func _rt() -> CombatantRuntime:
	var item := CompiledItem.new()
	item.source_uid = 7
	item.def_id = &"m430_item"
	item.stats = StatSet.new()
	item.stats.ensure(BattleStats.DAMAGE).base = StatMath.from_float(10.0)
	item.stats.ensure(&"stamina_cost").base = StatMath.from_float(5.0)
	var spec := CombatantSpec.new()
	spec.baseline = StatSet.new()
	spec.add(item)
	return CombatantRuntime.from_spec(spec, 0)


static func _parts(s: Dictionary) -> Array:
	return (s["carried"] as Array).map(func(c: Dictionary) -> Array: return [c["buff"], c["stacks"], c["part"]])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-430 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(S.detail(_rt(), StatAxes.DAMAGE_DEALT, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(S.detail(_rt(), StatAxes.DAMAGE_DEALT)["total"], 0, "缺键：照常出表")


static func run_factor(t: TestCase) -> void:
	t.begin("MOD-430 · 因子：独立算与 StatAxes.factor 一致（百分比、复合，正负层，含归零钳制）")
	var bad: Array = []
	for axis in [StatAxes.DAMAGE_DEALT, StatAxes.STAMINA_COST]:
		for n in [-40, -5, -1, 0, 1, 3, 10]:
			var c := S.factor_check(axis, n)
			if not c["ok"]:
				bad.append([axis, n, c])
	t.eq(bad, [], "2 条轴 × 7 个层数：定点逐层复刻与宿主逐位相等（不设容差）")
	var clamp_row := S.factor_check(StatAxes.DAMAGE_DEALT, -40)
	t.eq([clamp_row["host"], clamp_row["clamped"], S.factor_fixed(StatAxes.DAMAGE_DEALT, -40)["raw"] < 0, S.factor_check(StatAxes.DAMAGE_DEALT, -5)["clamped"]], [0.0, true, true, false],
		"百分比轴 −40 层（−120%）是钳位到 0，单列；−5 层未钳")
	var gaps: Array = []
	for n in [-10, -5, -1, 1, 3, 10]:
		gaps.append([n, S.factor_check(StatAxes.STAMINA_COST, n)["round_gap"], S.factor_check(StatAxes.STAMINA_COST, n)["clamped"]])
	t.eq(gaps.filter(func(g: Array) -> bool: return g[2]), [], "复合轴从不钳位：与浮点理论值的差全部来自逐层取整")
	t.eq([gaps[2][1], gaps[3][1]], [0, 0], "复合轴 ±1 层：一次取整，与浮点理论值无差")
	t.eq(S.factor_check(StatAxes.DAMAGE_DEALT, 3)["round_gap"], 0, "百分比轴不逐层取整，未钳位时与浮点理论值无差")


static func run_percent(t: TestCase) -> void:
	t.begin("MOD-430 · 百分比轴（强攻）：异号抵消、部分吃层、净化、到期与重挂")
	var rt := _rt()
	var up := _buff("m430_up", StatAxes.DAMAGE_DEALT, 2)
	var down := _buff("m430_down", StatAxes.DAMAGE_DEALT, -1)
	var brief := _buff("m430_brief", StatAxes.DAMAGE_DEALT, 3, false, 1.0)
	var defs_before := S.def_snapshot([up, down, brief])
	rt.shift_axis(StatAxes.DAMAGE_DEALT, 1)
	rt.shift_axis(StatAxes.DAMAGE_DEALT, 2, true)
	rt.apply_buff(up, 3, 0)
	rt.apply_buff(down, 4, 0)
	var s := S.split(rt, StatAxes.DAMAGE_DEALT)
	t.eq([s["direct"], s["system"], _parts(s), s["total"], s["same"]], [1, 2, [["m430_up", 3, 6], ["m430_down", 4, -4]], 5, true],
		"直接 1 + 系统 2 + 上 3×2 + 下 4×(−1) = 5，与 axis_total 一致")
	t.check(S.final_check(rt, 7, BattleStats.DAMAGE, StatAxes.DAMAGE_DEALT, 10.0)["ok"], "伤害 = 10 × (1 + 5×3%%)（%s）" % str(S.final_check(rt, 7, BattleStats.DAMAGE, StatAxes.DAMAGE_DEALT, 10.0)))
	rt.remove_buff_stacks(&"m430_up", 2)
	s = S.split(rt, StatAxes.DAMAGE_DEALT)
	t.eq([_parts(s), s["total"], s["same"]], [[["m430_up", 1, 2], ["m430_down", 4, -4]], 1, true], "部分吃掉 2 层：上只剩 1×2，合计 1")
	rt.remove_buff_stacks(&"m430_down", 99)
	s = S.split(rt, StatAxes.DAMAGE_DEALT)
	t.eq([s["direct"], s["system"], _parts(s), s["total"]], [1, 2, [["m430_up", 1, 2]]
		, 5], "净化下：只撤掉它那 −4，直接层与系统层不动")
	rt.apply_buff(brief, 1, 0)
	s = S.split(rt, StatAxes.DAMAGE_DEALT)
	t.eq([s["total"], s["same"]], [8, true], "挂上 1 秒的短状态 +3：合计 8")
	t.check(S.final_check(rt, 7, BattleStats.DAMAGE, StatAxes.DAMAGE_DEALT, 10.0)["ok"], "伤害跟着合计 8")
	rt.expire_buffs(StatMath.from_float(1.0))
	s = S.split(rt, StatAxes.DAMAGE_DEALT)
	t.eq([_parts(s), s["total"], s["same"]], [[["m430_up", 1, 2]], 5, true], "到期：只撤短状态那 3")
	rt.apply_buff(brief, 1, StatMath.from_float(1.0))
	t.eq(S.split(rt, StatAxes.DAMAGE_DEALT)["total"], 8, "同刻重挂：贡献回来")
	t.check(S.final_check(rt, 7, BattleStats.DAMAGE, StatAxes.DAMAGE_DEALT, 10.0)["ok"], "重挂后伤害一致")
	t.eq(S.def_snapshot([up, down, brief]), defs_before, "三个状态定义的轴没被改写")
	t.eq(rt.axes[StatAxes.DAMAGE_DEALT], [1, 2], "直接层与系统层原样")


static func run_compound(t: TestCase) -> void:
	t.begin("MOD-430 · 复合轴（灵巧，每层 ×0.97）：异号抵消、部分吃层、净化")
	var rt := _rt()
	var nimble := _buff("m430_nimble", StatAxes.STAMINA_COST, 2)
	var clumsy := _buff("m430_clumsy", StatAxes.STAMINA_COST, -1)
	var defs_before := S.def_snapshot([nimble, clumsy])
	rt.shift_axis(StatAxes.STAMINA_COST, -1)
	rt.apply_buff(nimble, 2, 0)
	rt.apply_buff(clumsy, 3, 0)
	var s := S.split(rt, StatAxes.STAMINA_COST)
	t.eq([s["direct"], _parts(s), s["total"], s["same"]], [-1, [["m430_nimble", 2, 4], ["m430_clumsy", 3, -3]], 0, true], "直接 −1 + 4 − 3 = 0：完全抵消")
	t.eq(S.final_check(rt, 7, &"stamina_cost", StatAxes.STAMINA_COST, 5.0)["got"], 5.0, "合计 0：消耗 5 不变")
	rt.remove_buff_stacks(&"m430_clumsy", 1)
	var c := S.final_check(rt, 7, &"stamina_cost", StatAxes.STAMINA_COST, 5.0)
	t.check(c["total"] == 1 and c["ok"], "吃掉 1 层笨拙：合计 1，消耗 = 5 × 0.97（%s）" % str(c))
	rt.remove_buff_stacks(&"m430_nimble", 99)
	c = S.final_check(rt, 7, &"stamina_cost", StatAxes.STAMINA_COST, 5.0)
	t.check(c["total"] == -3 and c["ok"], "净化灵巧：只剩直接 −1 与笨拙 −2，消耗 = 5 ÷ 0.97³（%s）" % str(c))
	t.eq([c["got_fp"] == c["want_fp"], c["clamped"]], [true, false], "最终消耗与定点复刻逐位相等；浮点理论值的定点差 %d 只记，不作容差" % int(c["float_gap"]))
	t.eq([S.def_snapshot([nimble, clumsy]), rt.axes[StatAxes.STAMINA_COST]], [defs_before, [-1, 0]], "定义与直接层不变")


static func run_battle(t: TestCase) -> void:
	t.begin("MOD-430 · 实战：每秒给自己挂 1 层带强攻的状态，开战后逐秒分解与宿主一致")
	var up := _buff("m430_fight", StatAxes.DAMAGE_DEALT, 1)
	var give := ApplyStatus.new()
	give.buff = up
	give.target = CombatEffect.Target.SELF
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	r.cadence = cd
	r.effects.assign([give])
	var item := CompiledItem.new()
	item.source_uid = 7
	item.def_id = &"m430_item"
	item.stats = StatSet.new()
	item.stats.ensure(BattleStats.DAMAGE).base = StatMath.from_float(10.0)
	item.rules.assign([r])
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	a.add(item)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	var rows: Array = []
	for sec in [1.05, 2.05, 3.05]:
		BattleSim.run_context(ctx, sec)
		var me := ctx.sides[0] as CombatantRuntime
		var s := S.split(me, StatAxes.DAMAGE_DEALT)
		rows.append([s["total"], s["same"], S.final_check(me, 7, BattleStats.DAMAGE, StatAxes.DAMAGE_DEALT, 10.0)["ok"]])
	t.eq(rows, [[1, true, true], [2, true, true], [3, true, true]], "1、2、3 秒：合计 1、2、3，与宿主及最终伤害一致")

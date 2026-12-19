## MOD-419：通用武器组合的实测边际贡献（[Mod419SetContribution]）。同一批种子逐场重跑整套 / 去掉一件 / 单件，
## 复算贡献与联动，对 PowerBench.set_table 和 set_text；一件不成组、跨标签、无输出、负贡献、交换输入顺序、去掉后编号前移与随机消费。不调权重。
extends RefCounted

const M := preload("res://core/authoring/mod_419/mod419_set_contribution.gd")
const SEEDS := 3


static func _weapon(id: String, damage: float, cd: float, tags: Array, crit: float = 0.0, cost: float = 0.0) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	var tt: Array[StringName] = [&"weapon"]
	for x in tags:
		tt.append(StringName(x))
	def.tags = tt
	def.shape = ItemShape.from_bits("1111")
	def.combat = CombatProfile.new()
	def.combat.base_stats = {"damage": damage, "crit_chance": crit}
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = cd
	r.cadence = c
	r.effects.append(DealDamage.new())
	if cost > 0.0:
		var k := ResourceCost.new()
		k.amount = cost
		r.costs.append(k)
	def.combat.rules.append(r)
	return def


static func _row(rb: Dictionary, tag: String, id: String) -> Dictionary:
	for r in rb["rows"]:
		if r["tag"] == tag and r["id"] == id:
			return r
	return {}


static func run_raw(t: TestCase) -> void:
	t.begin("MOD-419 · 原始场次：每场 = 伤害 ÷ 时长，平均 = 和 ÷ 种子数；和 PowerBench.measure 完全相等")
	var w := PowerWeights.new()
	var a := _weapon("m419_a", 10.0, 2.0, ["x"], 0.3)
	var r := M.raw([a] as Array[ItemDef], SEEDS, w)
	t.eq((r["runs"] as Array).size(), SEEDS, "三场")
	t.check((r["runs"] as Array).all(func(x): return is_equal_approx(float(x["dps"]), float(x["dealt_f"]) / maxf(0.01, float(x["duration"])))), "每场 dps = 伤害 ÷ 时长")
	t.eq(r["mean"], float(r["sum"]) / SEEDS, "平均 = 和 ÷ 3")
	t.eq(r["mean"], PowerBench.measure([a] as Array[ItemDef], w.opponent_dps, w.horizon_sec, SEEDS, w), "和 measure 一致")


static func run_table(t: TestCase) -> void:
	t.begin("MOD-419 · 组合表：重算的单独 / 贡献 / 联动和 set_table 逐字段相等；set_text 显示舍入对上")
	var w := PowerWeights.new()
	var defs: Array[ItemDef] = [_weapon("m419_a", 10.0, 2.0, ["x"], 0.3), _weapon("m419_b", 6.0, 1.0, ["x"], 0.3), _weapon("m419_c", 4.0, 0.7, ["x"])]
	var rb := M.rebuild(defs, [&"x"] as Array[StringName], w, SEEDS)
	var table := PowerBench.set_table(defs, [&"x"] as Array[StringName], w, SEEDS)
	var cmp := M.compare(rb, table)
	t.check(bool(cmp["ok"]), "逐字段相等（%s）" % [cmp["rows"]])
	t.check(bool(M.text_check(rb, PowerBench.set_text(table))["ok"]), "set_text 每行对上")
	var a := _row(rb, "x", "m419_a")
	t.eq(a["contribution"], float(a["full"]["mean"]) - float(a["rest"]["mean"]), "贡献 = 整套 − 去掉它")
	t.eq(a["synergy"], float(a["contribution"]) - float(a["alone"]["mean"]), "联动 = 贡献 − 单独")
	t.eq([a["shifted"], _row(rb, "x", "m419_c")["shifted"]], [true, false], "去掉第一件后面的会前移；去掉最后一件不挪")


static func run_groups(t: TestCase) -> void:
	t.begin("MOD-419 · 一件不成组跳过；跨标签的那件在两组各算一行")
	var w := PowerWeights.new()
	var defs: Array[ItemDef] = [_weapon("m419_a", 10.0, 2.0, ["x"]), _weapon("m419_b", 6.0, 1.0, ["x", "y"]), _weapon("m419_d", 5.0, 1.5, ["y"]),
		_weapon("m419_z", 5.0, 1.5, ["z"])]
	var rb := M.rebuild(defs, [&"x", &"y", &"z"] as Array[StringName], w, 1)
	t.eq(rb["skipped"], [{"tag": "z", "size": 1}], "z 只有一件：跳过")
	t.eq(rb["cross"], {"m419_b": ["x", "y"]}, "b 跨 x、y")
	t.check(not _row(rb, "x", "m419_b").is_empty() and not _row(rb, "y", "m419_b").is_empty(), "b 在两组各一行")
	t.check(bool(M.compare(rb, PowerBench.set_table(defs, [&"x", &"y", &"z"] as Array[StringName], w, 1))["ok"]), "和 set_table 一致")


static func run_no_output(t: TestCase) -> void:
	t.begin("MOD-419 · 无输出的一件：单独 0；留空位去掉它，整套不变（贡献 0）；照 set_table 前移去掉，差多少单列")
	var w := PowerWeights.new()
	var mute := ItemDef.new()
	mute.id = &"m419_mute"
	mute.tags = [&"weapon", &"x"] as Array[StringName]
	mute.shape = ItemShape.from_bits("1")
	mute.combat = CombatProfile.new()
	var defs: Array[ItemDef] = [mute, _weapon("m419_a", 10.0, 2.0, ["x"], 0.5), _weapon("m419_b", 6.0, 1.0, ["x"], 0.5)]
	var rb := M.rebuild(defs, [&"x"] as Array[StringName], w, SEEDS)
	var m := _row(rb, "x", "m419_mute")
	t.eq(float(m["alone"]["mean"]), 0.0, "单独 0")
	t.eq(m["contribution_hold"], 0.0, "留空位：贡献 0")
	t.check(bool(m["shifted"]), "它在第一格：去掉后另两件前移（贡献 %.3f，随机源终态不同 %d 场）" % [m["contribution"], m["rng_moved"]])
	t.check(bool(M.compare(rb, PowerBench.set_table(defs, [&"x"] as Array[StringName], w, SEEDS))["ok"]), "和 set_table 一致")


static func run_negative(t: TestCase) -> void:
	t.begin("MOD-419 · 负贡献：抢耐力的弱武器加进来，整套反而少打；贡献 < 0，联动更低")
	var w := PowerWeights.new()
	var defs: Array[ItemDef] = [_weapon("m419_big", 30.0, 1.0, ["x"], 0.0, 30.0), _weapon("m419_thief", 1.0, 0.5, ["x"], 0.0, 30.0)]
	var rb := M.rebuild(defs, [&"x"] as Array[StringName], w, SEEDS)
	var thief := _row(rb, "x", "m419_thief")
	t.check(float(thief["contribution"]) < 0.0, "贡献 %.2f < 0" % float(thief["contribution"]))
	t.check(float(thief["synergy"]) < float(thief["contribution"]), "联动 %.2f 更低（单独 %.2f）" % [thief["synergy"], thief["alone"]["mean"]])
	t.check(bool(M.compare(rb, PowerBench.set_table(defs, [&"x"] as Array[StringName], w, SEEDS))["ok"]), "和 set_table 一致")


static func run_order(t: TestCase) -> void:
	t.begin("MOD-419 · 交换输入顺序：没有随机（不暴击）时贡献不变；整套的值两种顺序记下来")
	var w := PowerWeights.new()
	var plain: Array[ItemDef] = [_weapon("m419_a", 10.0, 2.0, ["x"]), _weapon("m419_b", 6.0, 1.0, ["x"]), _weapon("m419_c", 4.0, 0.7, ["x"])]
	var o := M.order_swap(plain, &"x", w, SEEDS)
	t.check(o.values().all(func(v): return is_equal_approx(float(v["diff"]), 0.0)), "不暴击：顺序不影响（%s）" % [o])
	var crit: Array[ItemDef] = [_weapon("m419_a", 10.0, 2.0, ["x"], 0.5), _weapon("m419_b", 6.0, 1.0, ["x"], 0.5), _weapon("m419_c", 4.0, 0.7, ["x"], 0.5)]
	var oc := M.order_swap(crit, &"x", w, SEEDS)
	t.eq(oc.size(), 3, "带暴击：三件都有正反两次（差 %s）" % [oc.values().map(func(v): return snappedf(float(v["diff"]), 0.01))])

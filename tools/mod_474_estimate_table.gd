## MOD-474：单条规则估值逐项来源表（[Mod474RuleEstimate]）。内容库里每个状态自带的每条规则（受益方 = 挂着它的一边，每层 1 层，
## 主人 DPS 10、一秒 1 下），列：扳机 / 频率层、自发与否、事件频率、冷却上限、是否被封、最终频率、按层、消耗（来源·类·条件?·折扣）、
## 消耗折扣积、条件折扣积、效果（类·估值×上限）、拆算合计、原实现、替身、对上。另附测试里的通用样例。
##
##     godot --headless --path . --script res://tools/mod_474_estimate_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/battle/test_mod_474_rule_estimate.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-474 单条规则估值：逐项来源 vs 原实现", "",
		"| 来源 | 规则 | 扳机 / 频率层 | 自发 | 事件频率 | 冷却上限 | 封顶 | 频率 | 按层 | 消耗与条件 | 消耗积 | 条件积 | 效果 | 拆算 | 原实现 | 替身 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var n := 0
	var buffs := Mod474RuleEstimate.buff_defs()
	var ctx := Mod474RuleEstimate.carrier_ctx(PowerWeights.load_from(), buffs)
	for def in buffs:
		for i in def.rules.size():
			n += 1
			bad += _row(lines, "状态 %s" % def.id, i, def.rules[i] as AbilityRule, ctx)
	var base := T._ctx()
	for cs in _samples():
		n += 1
		bad += _row(lines, "样例 %s" % cs[0], 0, cs[1], base)
	lines.insert(2, "共 %d 条规则；对不上 %d 条。数值保留 4 位。" % [n, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 条，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)


func _row(lines: Array[String], src: String, i: int, r: AbilityRule, ctx: PowerContext) -> int:
	var b := Mod474RuleEstimate.check(r, ctx)
	var costs := []
	for c in b["costs"]:
		costs.append("%s·%s%s·%s%s" % ["显" if c["source"] == "explicit" else "隐", c["cost"], "（条件）" if c["condition"] else "", _n(c["factor"]), "（免）" if c["skipped"] else ""])
	var effs := []
	for e in b["effects"]:
		effs.append("%s·%s" % [e["effect"], "无估值" if e["no_estimate"] else "%s×%s" % [_n(e["value"]), _n(e["cap"])]])
	lines.append("| %s | %d | %s / %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [src, i, b["trigger"], b["cadence"],
		"是" if b["self_driven"] else "", "" if b["self_driven"] else _n(b["trigger_rate"]), _n(b["hz"]), "是" if b["capped"] else "", _n(b["rate"]),
		_n(b["stacks"]) if float(b["stacks"]) > 0.0 else "", "；".join(costs) if not costs.is_empty() else "—", _n(b["cost_factor"]), _n(b["cond_factor"]),
		"；".join(effs), _n(b["mine"]), _n(b["engine"]), ",".join(b["stand_ins"]), "是" if b["ok"] else "否：%s" % ",".join(b["problems"])])
	return 0 if b["ok"] else 1


func _n(v: Variant) -> String:
	return "%.4f" % float(v)


func _samples() -> Array:
	var out: Array = []
	var cap := T.H._rule(T._taken(), T.H._cooldown(4.0), [T._hit(4.0)])
	out.append(["受击 + 冷却 4 秒", cap])
	var mix := T.H._rule(OnSchedule.new(), T.H._cooldown(0.5), [T._hit(6.0)], [T._stamina(30.0), T._cond()])
	out.append(["耐力 30 + 条件", mix])
	var loaded := T.H._rule(OnSchedule.new(), T.H._cooldown(0.5), [T._hit(6.0)], [T._stamina(30.0), T._cond()])
	loaded.free_when_loaded = true
	out.append(["装载免消耗", loaded])
	var tr_ := OnStacksAtLeast.new()
	tr_.buff_id = &"bleed"
	tr_.stacks = 4
	tr_.consume = true
	out.append(["到 4 层吃层", T.H._rule(tr_, T.H._cooldown(1.0), [T._hit(3.0)], [T._stamina(5.0)])])
	out.append(["多效果含无估值", T.H._rule(OnSchedule.new(), T.H._cooldown(1.0), [T._hit(4.0), GuardStatus.new(), T._hit(2.0)])])
	return out

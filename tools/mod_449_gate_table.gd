## MOD-449：状态条件逐次尝试对照表（[Mod449StatusGate]）。复用测试里的小战斗搭法（[code]tests/battle/test_mod_449_status_gate.gd[/code]），
## 每次尝试列：时刻、持有方、条件（状态 / 看哪侧 / 门槛 / 取反）、当时双方层数、独立复算、原实现、日志结局（出手 / 卡在哪条 / 冷却就绪）、
## 说明文字与字面判断、条件付款前后层数、对不对得上。
##
##     godot --headless --path . --script res://tools/mod_449_gate_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/battle/test_mod_449_status_gate.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-449 状态条件：独立复算 vs 原实现 vs 日志 vs 说明", "",
		"| 样例 | 秒 | 持有 | 条件 | 自己层 | 对手层 | 门槛 | 复算 | 原实现 | 结局 | 卡在 | 冷却就绪 | 说明 | 字面 | 付款前→后 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var text_bad := 0
	var n := 0
	var counts := {}
	for cs in _cases():
		var ctx: BattleContext = cs[1]
		for p in cs[2]:
			var c := Mod449StatusGate.check_all(p, ctx.trace)
			bad += int(c["bad"])
			text_bad += int(c["text_bad"])
			for r in c["rows"]:
				n += 1
				counts[r["class"]] = int(counts.get(r["class"], 0)) + 1
				var o: Dictionary = r["outcome"]
				var j: Dictionary = r["judge"]
				lines.append("| %s | %s | %s | %s%s%s | %d | %d | %d%s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [cs[0], _f(r["t"]),
					"我方" if int(r["side"]) == 0 else "敌方", "取反 " if r["negate"] else "", "自己" if r["on_self"] else "对手",
					" %s ≥%d" % [r["buff"] if r["buff"] != "" else "（空）", r["stacks"]],
					r["self_stacks"], r["opp_stacks"], j["need"], "（零门槛）" if j["zero_need"] else "",
					"%s/%s" % [_yn(j["pass"]), j["why"]], _yn(r["actual"]) if r["reached"] else "没问到",
					r["class"], o.get("by", ""), _f(o.get("ready_at", -1)) if int(o.get("ready_at", -1)) >= 0 else "",
					r["text"], _yn(r["text_says"]) + ("" if r["text_ok"] else "（不符）"),
					"%s→%s" % [r["before"], r["after"]] if r["paid"] else "", "是" if r["ok"] else "否：%s" % ",".join(r["problems"])])
	lines.insert(2, "共 %d 次尝试；对不上 %d 次；说明文字与实际不符 %d 次。分类 %s。" % [n, bad, text_bad, counts])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 次，对不上 %d，说明不符 %d）" % [out, n, bad, text_bad])
	else:
		print(md)
	finish(0)


func _f(v: Variant) -> String:
	return TextTemplate.num(StatMath.to_float(int(v)))


func _yn(v: Variant) -> String:
	return "过" if bool(v) else "不过"


func _go(ctx: BattleContext, t: float) -> BattleContext:
	T.H._advance_to(ctx, t)
	return ctx


func _cases() -> Array:
	var out: Array = []
	var bleed := T._buff("bleed")
	var a := T._probe("bleed")
	var b := T._probe("bleed", 1, false, true)
	out.append(["缺失", _go(T._ctx([T._weapon([a]), T._weapon([b])]), 1.0), [a, b]])
	a = T._probe("", 1, false, true)
	b = T._probe("")
	out.append(["空 ID", _go(T._ctx([T._weapon([a]), T._weapon([b])]), 1.0), [a, b]])
	a = T._probe("bleed")
	b = T._probe("bleed", 3, true)
	var e := T._probe("bleed", 3)
	out.append(["同名不同侧", _go(T._ctx([T._opener([T._apply(bleed, 3, CombatEffect.Target.SELF)]), T._weapon([a]), T._weapon([b])], [T._weapon([e])]), 1.0), [a, b, e]])
	a = T._probe("bleed", 0)
	b = T._probe("bleed", 0, false, true)
	out.append(["零门槛 1 层", _go(T._ctx([T._opener([T._apply(bleed, 1)]), T._weapon([a]), T._weapon([b])]), 1.0), [a, b]])
	for have in [2, 3]:
		a = T._probe("bleed", 3)
		b = T._probe("bleed", 3, false, true)
		out.append(["恰好 %d 层" % have, _go(T._ctx([T._opener([T._apply(bleed, have)]), T._weapon([a]), T._weapon([b])]), 1.0), [a, b]])
	a = T._probe("bleed", 2)
	b = T._probe("bleed", 1, false, true)
	out.append(["0.9 秒清空", _go(T._ctx([T._opener([T._apply(bleed, 2)]), T.H._rule(OnSchedule.new(), T.H._cooldown(0.9), [T._clear("bleed")]), T._weapon([a]), T._weapon([b])]), 1.0), [a, b]])
	a = T._probe("bleed")
	b = T._probe("bleed")
	e = T._probe("bleed", 5)
	out.append(["另有耐力 999", _go(T._ctx([T._opener([T._apply(bleed, 1)]), T._weapon([a, T._stamina(999.0)]), T._weapon([T._stamina(999.0), b]), T._weapon([e, T._stamina(999.0)])]), 1.0), [a, b, e]])
	a = T._probe("bleed", 2)
	out.append(["先扣 2 层", _go(T._ctx([T._opener([T._apply(bleed, 2)]), T._weapon([T._take("bleed", 2), a])]), 1.0), [a]])
	a = T._probe("bleed", 2)
	out.append(["每 1.5 秒加 1 层", _go(T._ctx([T._opener([T._apply(bleed, 1)]), T.H._rule(OnSchedule.new(), T.H._cooldown(1.5), [T._apply(bleed, 1)]), T._weapon([a])]), 4.0), [a]])
	return out

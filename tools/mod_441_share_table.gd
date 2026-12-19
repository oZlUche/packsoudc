## MOD-441：按实伤比例返还 / 扣减资源逐次对照表（[Mod441HitShare]）。复用测试里的小战斗搭法（[code]tests/battle/test_mod_441_hit_share.gd[/code]），
## 每个样例列：触发事件、事件实扣 / 护甲吸收、请求拆分（固定或属性、按层、比例项）、每个目标施加前后与实得、是否封顶、对不对得上。定点值换成小数印。
##
##     godot --headless --path . --script res://tools/mod_441_share_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/battle/test_mod_441_hit_share.gd")
const ST := BattleStats.RES_STAMINA
const MN := BattleStats.RES_MANA


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-441 按实伤比例返还 / 扣减：请求 vs 实得", "",
		"| 样例 | 第几次 | 事件 | 实扣 | 护甲吸收 | 固定/属性 | 按层后 | 比例 | 比例项 | 请求 | 目标 | 资源 | 前 | 上限 | 后 | 实得 | 封顶 | 走向 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var calls := 0
	for cs in _cases():
		var c := Mod441HitShare.check_all(cs[1])
		bad += int(c["bad"])
		calls += int(c["calls"])
		if (c["rows"] as Array).is_empty():
			lines.append("| %s | — | （没有触发） | | | | | | | | | | | | | | | | |" % cs[0])
		for r in c["rows"]:
			var sp: Dictionary = r["split"]
			for tg in r["targets"]:
				lines.append("| %s | %d | %s | %s | %s | %s%s | %s | %d%% | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [cs[0], r["i"], r["event"], _f(r["event_amount"]),
					_f(r["event_absorbed"]), _f(sp["fixed"]), "（属性）" if sp["from_stat"] else "", _f(sp["stacked"]), sp["pct"], _f(sp["part"]), _f(sp["request"]),
					"自己" if int(tg["side"]) == 0 else "对手", tg["key"], _f(tg["before"]), _f(tg["max"]), _f(tg["after"]), _f(tg["got"]), "是" if tg["capped"] else "",
					tg["route"], "是" if tg["ok"] else "否"])
	lines.insert(2, "共施加 %d 次；目标行对不上 %d 行。" % [calls, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 次，对不上 %d）" % [out, calls, bad])
	else:
		print(md)
	finish(0)


func _f(v: Variant) -> String:
	return TextTemplate.num(StatMath.to_float(int(v)))


func _run(side0: Array, side1: Array = [], stats0: Dictionary = {}, base1: Dictionary = {}) -> void:
	T._run(T._ctx(side0, side1, stats0, base1))


func _cases() -> Array:
	var out: Array = []
	var p := T._probe(ST, 0.0, 50)
	_run([T._opener([T._spend(ST, 60.0), T._flat(20.0)]), T._dealt([p])])
	out.append(["无护甲 50%", p])
	p = T._probe(ST, 0.0, 50)
	_run([T._opener([T._spend(ST, 60.0), T._flat(20.0)]), T._dealt([p])], [], {}, {"max_armor": 30.0})
	out.append(["护甲全吸收", p])
	p = T._probe(ST, 0.0, 50)
	_run([T._opener([T._spend(ST, 60.0), T._flat(25.0)]), T._dealt([p])], [], {}, {"max_armor": 10.0})
	out.append(["护甲部分吸收", p])
	p = T._probe(ST, 0.0, 50, CombatEffect.Target.OPPONENT)
	_run([T._opener([T._spend(ST, 60.0, CombatEffect.Target.OPPONENT), T._flat(20.0)]), T._dealt([p])])
	out.append(["零基值给对手", p])
	p = T._probe(ST, -1.0, 50, CombatEffect.Target.OPPONENT)
	_run([T._opener([T._flat(20.0)]), T._dealt([p])])
	out.append(["负基值扣对手", p])
	p = T._probe(MN, -1.0, 50, CombatEffect.Target.OPPONENT)
	_run([T._opener([T._flat(20.0)]), T._dealt([p])])
	out.append(["法力：负基值扣对手", p])
	p = T._probe(ST, 0.0, 33)
	_run([T._opener([T._spend(ST, 60.0), T._flat(10.0003)]), T._dealt([p])])
	out.append(["取整 33%", p])
	for cs in [[{"m441_amt": 4.0}, -1.0, "属性有"], [{}, -3.0, "属性缺"], [{"m441_amt": -2.0}, 5.0, "属性为负"]]:
		p = T._probe(ST, cs[1], 0, CombatEffect.Target.OPPONENT)
		p.amount_stat = &"m441_amt"
		_run([T._opener([T._spend(ST, 50.0, CombatEffect.Target.OPPONENT), p])], [], cs[0])
		out.append([cs[2], p])
	p = T._probe(ST, 0.0, 150)
	_run([T._opener([T._spend(ST, 60.0), T._flat(20.0)]), T._dealt([p])])
	out.append(["比例 150", p])
	p = T._probe(ST, 1.0, -20)
	_run([T._opener([T._spend(ST, 60.0), T._flat(20.0)]), T._dealt([p])])
	out.append(["比例 -20", p])
	p = T._probe(ST, 30.0, 0, CombatEffect.Target.BOTH)
	_run([T._opener([T._spend(ST, 10.0), p])])
	out.append(["双侧 +30", p])
	p = T._probe(ST, -150.0, 0, CombatEffect.Target.OPPONENT)
	_run([T._opener([p])])
	out.append(["扣 150 到底", p])
	p = T._probe(ST, 2.0, 50)
	_run([T._opener([T._spend(ST, 60.0), p])])
	out.append(["开战时（非伤害）", p])
	p = T._probe(ST, 1.0, 50)
	p.per_stack = true
	var buff := BuffDef.new()
	buff.id = &"m441_leech"
	buff.display_name = "m441"
	buff.rules.append(T._dealt([p]))
	var give := ApplyStatus.new()
	give.buff = buff
	give.stacks = 3
	give.target = CombatEffect.Target.SELF
	_run([T._opener([T._spend(ST, 60.0), give, T._flat(20.0)])])
	out.append(["3 层状态", p])
	p = T._probe(BattleStats.RES_HP, 0.0, 50)
	_run([T._opener([T._spend(BattleStats.RES_HP, 30.0), T._flat(20.0)]), T._dealt([p])])
	out.append(["吸血（生命）", p])
	return out

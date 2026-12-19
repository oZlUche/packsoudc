## MOD-455：火焰附魔逐次对照表（[Mod455EnchantCheck]）。复用测试里的小战斗搭法（[code]tests/battle/test_mod_455_enchant_raw.gd[/code]），
## 每次施加列：出手件伤害属性、固定 / 比例 / 原量与胜出项、途径（复算 / 原实现 / 日志）、火伤轴后、格挡、庇护、最终、护甲吸收、扣血（日志 / 生命差）、对不对得上。
##
##     godot --headless --path . --script res://tools/mod_455_enchant_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/battle/test_mod_455_enchant_raw.gd")
const ROUTES := ["攻击", "持续", "反应", "效果"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-455 火焰附魔：原量与途径 vs 伤害管线", "",
		"| 样例 | 秒 | 件 | 伤害属性 | 固定 | 比例 | 比例项 | 原量 | 胜出 | 强制 | 途径 | 火伤轴后 | 格挡 | 庇护 | 最终 | 护甲吸收 | 扣血 | 生命差 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var n := 0
	for cs in _cases():
		var ctx: BattleContext = cs[1]
		for p in cs[2]:
			var c := Mod455EnchantCheck.check_all(p, ctx)
			bad += int(c["bad"])
			for a in c["applies"]:
				n += 1
				var sp: Dictionary = a["split"]
				var head := "| %s | %s | %d | %s | %s | %d%% | %s | %s | %s | %d | %s" % [cs[0], _f(a["t"]), a["uid"], _f(a["item_dmg"]), _f(sp["fixed"]), a["percent"],
					_f(sp["by_pct"]), _f(sp["raw"]), sp["winner"], a["override"], ROUTES[int(a["route_want"])] + ("" if a["route_want"] == a["route_got"] else "（原实现 %s）" % ROUTES[int(a["route_got"])])]
				if (a["rows"] as Array).is_empty():
					lines.append(head + " | — | — | — | — | — | （不出包） | | %s |" % _ok(a))
				for r in a["rows"]:
					lines.append(head + " | %s | %s | %s | %s | %s | %s | %s | %s |" % [_f(r["axis_raw"]), _f(r["block"]), _f(r["aegis"]), _f(r["final"]),
						_f(r["absorbed"]), _f(r["hp_lost"]), _f(r["real_lost"]), _ok(a)])
	lines.insert(2, "共施加 %d 次；对不上 %d 次。受击方都带一面格挡 5 的盾（只减物理）。" % [n, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 次，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)


func _f(v: Variant) -> String:
	return TextTemplate.num(StatMath.to_float(int(v)))


func _ok(a: Dictionary) -> String:
	return "是" if a["ok"] else "否：%s" % ",".join(a["problems"])


func _go(ctx: BattleContext, t: float) -> BattleContext:
	T.H._advance_to(ctx, t)
	return ctx


func _cases() -> Array:
	var out: Array = []
	for d in [5.0, 10.0, 20.0]:
		var p := T._probe(3.0, 30)
		out.append(["伤害 %s" % d, _go(T._ctx([T._weapon(1, d, p)]), 1.0), [p]])
	var m := T._probe(3.0, 30)
	out.append(["缺属性（单位 50）", _go(T._ctx([T._weapon(1, -1.0, m)], null, {"damage": 50.0}), 1.0), [m]])
	var z := T._probe(0.0, 0)
	out.append(["0 / 0%", _go(T._ctx([T._weapon(1, 20.0, z)]), 1.0), [z]])
	var neg := T._probe(-2.0, -10)
	out.append(["-2 / -10%", _go(T._ctx([T._weapon(1, 20.0, neg)]), 1.0), [neg]])
	var a := T._probe(3.0, 30)
	var b := T._probe(3.0, 30)
	out.append(["两件交替", _go(T._ctx([T._weapon(1, 5.0, a, 1.0), T._weapon(2, 20.0, b, 1.5)]), 3.0), [a, b]])
	for o in [-1, 0, 1]:
		var p := T._probe(3.0, 30, o)
		out.append(["庇护 4，强制 %d" % o, _go(T._ctx([T._weapon(1, 20.0, p)], T._foe(4.0)), 1.0), [p]])
	var x := T._probe(3.0, 30)
	out.append(["火伤轴 2 层 + 护甲 20", _go(T._ctx([T._weapon(1, 20.0, x)], T._foe(0.0, 20.0), {}, 2), 1.0), [x]])
	var r := T._probe(0.0, 33)
	out.append(["取整 33%", _go(T._ctx([T._weapon(1, 10.0003, r)]), 1.0), [r]])
	return out

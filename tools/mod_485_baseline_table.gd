## MOD-485：通用战斗基线逐例对照表（[Mod485BaselineOverlay]）。每例列：角色基线、增益（属性·加/乘·数）、是否共用对象、
## 每个属性的复算字典值 / 实际字典值 / 编译后属性集值、编译生命上限、对上。只用通用局内增益，棋盘空。
##
##     godot --headless --path . --script res://tools/mod_485_baseline_table.gd -- [--out=路径.md]
extends CliTool

const M := preload("res://core/run/mod_485/mod485_baseline_overlay.gd")
const BASE := {"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-485 通用战斗基线：缺键、倍率与固定加成", "",
		"| 样例 | 角色基线 | 增益 | 共用对象 | 属性 | 复算 | 字典 | 编译 | 生命上限 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var n := 0
	for cs in _cases():
		var base: CombatantBaseline = cs[1]
		var c := M.check(base, cs[2])
		n += 1
		if not bool(c["ok"]):
			bad += 1
		var bufs := []
		for b in cs[2]:
			for e in (b as RunBuffDef).effects:
				var sb := e as StatBonus
				bufs.append("%s·%s·%s" % [sb.stat, "乘" if sb.mode == StatBonus.Mode.MULT else "加", _g(sb.amount)])
		var first := true
		for r in c["rows"]:
			var k := String(r["stat"])
			lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [cs[0] if first else "", _base(base) if first else "", "；".join(bufs) if first else "",
				("是" if c["shared_got"] else "否") if first else "", k, _g(r["want"]), _g(r["got"]),
				"%.4f" % StatMath.to_float(int(c["compiled"][k])) if c["compiled"].has(k) else "", "%.4f" % StatMath.to_float(int(c["max_hp"])) if first else "",
				("是" if c["ok"] else "否：%s" % ",".join(c["problems"])) if first else ""])
			first = false
		if (c["rows"] as Array).is_empty():
			lines.append("| %s | %s | — | %s | （null，编译走默认） | | | | %.4f | %s |" % [cs[0], _base(base), "是" if c["shared_got"] else "否", StatMath.to_float(int(c["max_hp"])), "是" if c["ok"] else "否"])
	lines.insert(2, "共 %d 例；对不上 %d 例。" % [n, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 例，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)


func _g(v: Variant) -> String:
	return "—" if v == null else str(snappedf(float(v), 0.0001))


func _base(b: CombatantBaseline) -> String:
	if b == null:
		return "null"
	var parts := []
	for k in b.base_stats:
		parts.append("%s %s" % [k, _g(b.base_stats[k])])
	return "，".join(parts)


func _b(d: Dictionary) -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = d.duplicate()
	return b


func _cases() -> Array:
	var with_haste := BASE.duplicate()
	with_haste["haste"] = 0.0
	return [
		["无增益", _b(BASE), []],
		["空基线无增益", null, []],
		["只有加值", _b(BASE), [M.buff("a", [["max_hp", "add", 10.0], ["regen_stamina", "add", 2.0], ["regen_hp", "add", 1.5]])]],
		["只有倍率", _b(BASE), [M.buff("m", [["max_hp", "mult", 50.0], ["haste", "mult", 20.0], ["damage", "mult", 30.0]])]],
		["先乘后加", _b(BASE), [M.buff("a", [["max_hp", "add", 10.0], ["max_hp", "mult", 30.0]]), M.buff("b", [["max_hp", "mult", 20.0]])]],
		["正负加成", _b(BASE), [M.buff("p", [["max_stamina", "add", 15.0], ["max_stamina", "mult", 40.0]]), M.buff("n", [["max_stamina", "add", -5.0], ["max_stamina", "mult", -60.0], ["max_stamina", "add", 0.5]])]],
		["倍率 −150%", _b(BASE), [M.buff("x", [["max_hp", "mult", -150.0]])]],
		["暴击率缺键 · 乘", _b(BASE), [M.buff("m", [["crit_chance", "mult", 50.0]])]],
		["暴击率缺键 · 加", _b(BASE), [M.buff("a", [["crit_chance", "add", 0.05]])]],
		["显式 0 的速度 · 乘", _b(with_haste), [M.buff("h", [["haste", "mult", 50.0]])]],
		["空基线 · 加", null, [M.buff("e", [["max_hp", "add", 5.0]])]],
	]

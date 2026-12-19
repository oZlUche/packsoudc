## MOD-410：胜率矩阵提示与变体差值的离线核对表（[Mod410MatrixCheck]）。不跑战斗：造好每格胜 / 场 → 真跑 BalanceMatrix.markdown → 逐条对。
## 一、几组构造样例：原始分数、真实输出的提示行、逐条结论；二、所有「恰好 5 个百分点」的相邻对（每格 20 / 50 / 100 / 300 场），浮点报没报；
## 三、表五恰好半个百分点的舍入。
##
##     godot --headless --path . --script res://tools/mod_410_alert_table.gd -- [--out=路径.md]
extends CliTool

const CASES := [
	["正反两向", ["a"], [0, 5], [1, 2, 3], {"a/0": {1: [50, 100], 2: [60, 100], 3: [40, 100]}, "a/5": {1: [30, 100], 2: [70, 100], 3: [45, 100]}}, {}],
	["5 个百分点两侧", ["a"], [0], [1, 2, 3, 4, 5], {"a/0": {1: [500, 1000], 2: [551, 1000], 3: [500, 1000], 4: [549, 1000], 5: [599, 1000]}}, {}],
	["恰好 5（50→55 / 45→50）", ["a"], [0], [1, 2, 3, 4], {"a/0": {1: [50, 100], 2: [55, 100], 3: [45, 100], 4: [50, 100]}}, {}],
	["显示舍入", ["a"], [0], [1, 2], {"a/0": {1: [502, 1000], 2: [553, 1000]}}, {}],
	["缺中间格", ["a"], [0], [1, 2, 3], {"a/0": {1: [40, 100], 3: [60, 100]}}, {}],
	["变体：无基准 / 零胜 / 2.5", ["blade", "v", "w"], [0], [1, 2, 3], {"blade/0": {1: [50, 100], 2: [10, 100], 3: [20, 80]},
		"v/0": {1: [53, 100], 2: [0, 100], 3: [22, 80]}, "w/0": {1: [60, 100], 2: [60, 100], 3: [60, 100]}}, {"v": "blade", "w": "ghost"}],
	["全零胜", ["a"], [0, 5], [1, 2], {"a/0": {1: [0, 50], 2: [0, 50]}, "a/5": {1: [0, 50], 2: [0, 50]}}, {}],
]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-410 胜率矩阵：提示行与变体差值离线核对", "", "### 一 构造样例", ""]
	for cs in CASES:
		var r := Mod410MatrixCheck.build(cs[1], cs[2], cs[3], cs[4], cs[5])
		var md := BalanceMatrix.markdown(r, "MOD-410", [] as Array[String])
		var c := Mod410MatrixCheck.check_alerts(r, md)
		lines.append("#### %s" % cs[0])
		lines.append("")
		lines.append("原始分数（胜/场）：`%s`" % JSON.stringify(cs[4]))
		lines.append("")
		var alerts := Mod410MatrixCheck.parse_alerts(md)
		lines.append("真实输出：" + ("；".join(alerts.map(func(a): return "`" + String(a["line"]).trim_prefix("- ") + "`")) if not alerts.is_empty() else "（没有提示）"))
		lines.append("")
		lines.append("命中 %d、漏报 %d、误报 %d、浮点误差 %d、方向写反 %d；相邻对 %d；跨缺格也反了 %d；提示百分比对得上：%s" % [c["hits"], c["misses"], c["false_alarms"],
			c["floats"], c["directions"], c["all_pairs"], (c["gaps"] as Array).size(), "是" if c["shown_ok"] else "否"])
		for row in c["rows"]:
			var p: Dictionary = row["pair"]
			lines.append("- %s `%s`：精确 %s、浮点 %s" % [row["verdict"], row["key"], "%.4f" % float(p["exact"]) if not p.is_empty() else "—",
				"%.17f" % float(p["float"]) if not p.is_empty() else "—"])
		for g in c["gaps"]:
			lines.append("- gap `%s|%s|%d|%d→%d`：精确 %.4f（源头不比）" % [g["kind"], g["a"], g["fixed"], g["from"], g["to"], float(g["exact"])])
		var v := Mod410MatrixCheck.check_variants(r, md)
		if bool(v["table"]):
			lines.append("")
			lines.append("| 变体 | 基准 | 档 | 印 | 精确 | 照精确印 | 结论 |")
			lines.append("|---|---|---|---|---|---|---|")
			for row in v["rows"]:
				lines.append("| %s | %s | %d | %s | %s | %s | %s |" % [row["a"], row["base"], row["tier"], row["shown"],
					"%.4f" % float(row["exact"]) if row["exact"] != null else "—", row["want"], row["verdict"]])
		lines.append("")
	lines.append_array(["### 二 恰好 5 个百分点的相邻对：源头浮点报没报", "", "| 每格场数 | 恰好 5 的对数 | 浮点报了 | 报了的前一格胜数（前几个） |", "|---|---|---|---|"])
	var float_total := 0
	for n in [20, 50, 100, 300]:
		var hit: Array = []
		var total := 0
		for w0 in range(0, n + 1):
			var num: int = int(w0) * 100 + 5 * int(n)
			if num % 100 != 0 or w1_over(num, n):
				continue
			var w1: int = int(num / 100.0)
			total += 1
			var p := Mod410MatrixCheck.pair(Mod410MatrixCheck.cell_of(w0, n), Mod410MatrixCheck.cell_of(w1, n), 1)
			if bool(p["float_hit"]):
				hit.append(w0)
		float_total += hit.size()
		lines.append("| %d | %d | %d | %s |" % [n, total, hit.size(), ", ".join(hit.slice(0, 12).map(func(x): return str(x)))])
	lines.insert(2, "恰好 5 个百分点被浮点误报的相邻对：%d（见第二节）。" % float_total)
	lines.insert(3, "")
	var md_out := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md_out):
			return
		print("写好了 %s（浮点误报 %d）" % [out, float_total])
	else:
		print(md_out)
	finish(0)


func w1_over(num: int, n: int) -> bool:
	return num > n * 100

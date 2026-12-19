## MOD-529：格阵逐层选点表（[Mod529LatticeRows]）。塔与沙漏样例、自造形状，每层列：允许列、填充率、目标、全填原因、
## 强制列、初选、补位（下层列→补到哪，等距标 =）、最终、超目标原因；每份末尾写结局、build_note 与对上。
## 最后是塔 / 沙漏 1～50 号种子整图的阶段统计（补点失败 / 类型失败 / 校验不过 / 通过）。
##
##     godot --headless --path . --script res://tools/mod_529_rows_table.gd -- [--out=路径.md]
extends CliTool

const L := preload("res://core/run/mod_529/mod529_lattice_rows.gd")
const T := preload("res://tests/map/test_mod_529_lattice_rows.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-529 格阵稀疏层选点与跨层补位", ""]
	var n := 0
	var bad := 0
	var items: Array = []
	for p_seed in [1, 2, 3]:
		var tg := TowerMapGenerator.new()
		items.append(["塔样例", tg, tg.shape(TowerMapConfig.sample()), p_seed])
		var hg := HourglassMapGenerator.new()
		items.append(["沙漏样例", hg, hg.shape(HourglassMapConfig.sample()), p_seed])
	for c in T.shapes():
		for p_seed in [1, 2]:
			items.append([c[0], T.gen_for(c[1]), c[1], p_seed])
	for it in items:
		var s: LatticeShape = it[2]
		if s.rules == null:
			s.rules = LatticeTypeRules.new()
		var res := L.check(it[1], s, it[3])
		n += 1
		var ok := (res["diffs"] as Array).is_empty()
		if not ok:
			bad += 1
		var w: Dictionary = res["want"]
		lines.append_array(["### %s · 种子 %d · 斜度 %d" % [it[0], it[3], s.forward_reach], "",
			"| 层 | 允许列 | 填充 | 目标 | 全填 | 强制 | 初选 | 补位 | 最终 | 超目标 |", "|---|---|---|---|---|---|---|---|---|---|"])
		for row in w["rows"]:
			var fx: Array = []
			for f in row["fixes"]:
				fx.append("%d→%d%s" % [f["below"], f["at"], "=" if f["tie"] else ""])
			lines.append("| %d | %s | %s | %d | %s | %s | %s | %s | %s | %s |" % [row["r"], _c(row["allowed"]), str(row["fill"]), row["want"], row["full"],
				_c(row["forced"]), _c(row["initial"]), " ".join(fx), _c(row["picked"]), "；".join(row["over"])])
		var fail: Dictionary = w["fail"]
		lines.append("")
		lines.append("结局：%s%s；真实：%s「%s」；对上：%s" % ["造得出" if w["ok"] else String(fail.get("stage", "")),
			"" if w["ok"] else "（第 %d 层 %d 列，%s）" % [fail["row"], fail["col"], w["note"]],
			"成" if res["got"]["ok"] else "败", res["got"]["note"], "是" if ok else "否：" + "；".join(res["diffs"])])
		lines.append("")
	lines.append_array(["### 整图阶段（种子 1～50）", "", "| 形 | 通过 | 校验不过 | 补点失败 | 类型失败 | 形状拒绝 | 首个非通过 |", "|---|---|---|---|---|---|---|"])
	for g in [["塔", TowerMapGenerator.new(), TowerMapConfig.sample()], ["沙漏", HourglassMapGenerator.new(), HourglassMapConfig.sample()]]:
		var tally := {"通过": 0, "校验不过": 0, "补点失败": 0, "类型失败": 0, "形状拒绝": 0}
		var first := ""
		for p_seed in range(1, 51):
			var fb := L.full_build(g[1], g[2], p_seed)
			tally[fb["stage"]] = int(tally[fb["stage"]]) + 1
			if first == "" and fb["stage"] != "通过":
				first = "种子 %d %s：%s" % [p_seed, fb["stage"], String(fb["note"]) if fb["note"] != "" else String(fb.get("validation", "")).split("\n")[0]]
		lines.append("| %s | %d | %d | %d | %d | %d | %s |" % [g[0], tally["通过"], tally["校验不过"], tally["补点失败"], tally["类型失败"], tally["形状拒绝"], first])
	lines.insert(2, "共 %d 份；对不上 %d 份。补位「=」表示有等距的另一列（取列号小的）。" % [n, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 份，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)


func _c(a: Array) -> String:
	var s: Array = []
	for v in a:
		s.append(str(v))
	return ",".join(s)

## MOD-493：局终计分逐例对照表（[Mod493ScoreComponents]）。每例列：四项、合计、系数、整数复算、实际分、
## 裸浮点差、容差差、逐项取整差、对上；再列表内各档系数在合计 1～2000 里裸浮点少 1 的次数；最后是真入口三局。
##
##     godot --headless --path . --script res://tools/mod_493_score_table.gd -- [--out=路径.md]
extends CliTool

const S := preload("res://core/run/mod_493/mod493_score_components.gd")
const T := preload("res://tests/run/test_mod_493_score_components.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-493 局终计分：四项与取整", "",
		"| 样例 | 战利 | 战绩 | 探索 | 成长 | 合计 | 系数 | 复算 | 实际 | 裸浮点差 | 容差差 | 逐项取整差 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var n := 0
	var bad := 0
	var known := 0
	for c in T.cases():
		var row := S.check(c[1], c[2], c[3])
		var w: Dictionary = row["want"]
		n += 1
		var ok := (row["diffs"] as Array).is_empty()
		var mark := "是"
		if not ok:
			if c[4]:
				known += 1
				mark = "已知差异：" + "；".join(row["diffs"])
			else:
				bad += 1
				mark = "否：" + "；".join(row["diffs"])
		lines.append("| %s | %d | %d | %d | %d | %d | %s | %d | %d | %d | %d | %d | %s |" % [c[0], w["loot"], w["battle"], w["explore"], w["growth"],
			w["sum"], str(w["mult"]), w["score"], row["got"], row["raw_gap"], row["eps_gap"], row["item_gap"], mark])
	lines.insert(2, "共 %d 例；对不上 %d 例；只记录的已知差异 %d 例。差 = 该写法 − 整数复算。" % [n, bad, known])
	lines.insert(3, "")
	lines.append_array(["", "### 表内系数：合计 1～2000 的取整对照", "",
		"| 档 | 系数 | 百万分比恰好 | 裸浮点少 1 | 加容差后差 | 逐项（战利+探索各半）差 |", "|---|---|---|---|---|---|"])
	var rules := ScoreRules.load_rules()
	for lv in range(rules.difficulty_mults.size()):
		var m := S.mult_of(rules, lv)
		var num: int = S.ratio(m)["num"]
		var raw := 0
		var eps := 0
		var item := 0
		for sum in range(1, 2001):
			var exact := S.floor_div(sum * num, S.DEN)
			if floori(float(sum) * m) != exact:
				raw += 1
			if rules.total(sum, 0, 0, lv) != exact:
				eps += 1
			@warning_ignore("integer_division")
			var half := sum / 2
			if S.floor_div(half * num, S.DEN) + S.floor_div((sum - half) * num, S.DEN) != exact:
				item += 1
		lines.append("| %d | %s | %s | %d | %d | %d |" % [lv, str(m), "是" if S.ratio(m)["exact"] else "否", raw, eps, item])
	lines.append_array(["", "### 真入口（settle 初算 → MetaState.absorb 补图鉴点亮重算）", "",
		"| 种子 | 结局 | 等级 | 初算 | 新点亮 | 重算 | 复算 | 历史行 | 四项 | 对上 |", "|---|---|---|---|---|---|---|---|---|---|"])
	for spec in [[21, true, false], [21, false, false], [33, true, true]]:
		var a := T.real_row(spec[0], spec[1], spec[2])
		var ok2: bool = (a["first"]["diffs"] as Array).is_empty() and a["after"] == a["after_want"] and a["parts"] == a["parts_want"] \
			and a["hist_score"] == a["after"] and a["hist_parts"] == a["parts"]
		if not ok2:
			bad += 1
		lines.append("| %d | %s | %d | %d | %d | %d | %d | %d | %s | %s |" % [spec[0], a["outcome"], a["level"], a["first"]["got"], a["lit"],
			a["after"], a["after_want"], a["hist_score"], str(a["parts"]), "是" if ok2 else "否"])
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 例，对不上 %d，已知 %d）" % [out, n, bad, known])
	else:
		print(md)
	finish(0)

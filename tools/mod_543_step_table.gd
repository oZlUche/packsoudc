## MOD-543：单步移动预检 / 提交两次解析的对照表（[Mod543StepRequote]）。每个样例 × 两个种子列：起点→目标、预检价与码、
## 提交价与码、信号次序、实扣、位置、地面件数前后、按点暂存前后、「处理过的点」前后、对上。
##
##     godot --headless --path . --script res://tools/mod_543_step_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/run/test_mod_543_step_requote.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-543 单步移动：预检与离点后的重新报价", "",
		"| 样例 | 种子 | 起→终 | 预检价 | 预检码 | 提交价 | 提交码 | 次序 | 扣 | 到 | 地面 | 暂存 | 处理过 | 结局 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var n := 0
	var bad := 0
	for c in T.cases():
		for p_seed in [21, 33]:
			var r := T.run_case(c, p_seed)
			n += 1
			var ok: bool = (r["diffs"] as Array).is_empty() and r["outcome"] == c[4]
			if not ok:
				bad += 1
			lines.append("| %s | %d | %d→%d | %s | %s | %s | %s | %s | %d | %d | %d→%d | %d→%d | %d→%d | %s | %s |" % [c[0], p_seed, r["here"], r["to"],
				("—" if int(r["pre_cost"]) == -999 else str(r["pre_cost"])), r["pre_code"] if r["pre_code"] != "" else "过", ("—" if not r.has("sub_cost") or int(r["sub_cost"]) == -999 else str(r["sub_cost"])),
				("过" if String(r.get("sub_code", "")) == "" else r["sub_code"]) if r.has("sub_code") else "—",
				" → ".join(r["log"]), r["charged"], r["at"], r["ground0"], r["ground1"], r["stored0"], r["stored1"], r["handled0"], r["handled1"],
				r["outcome"], "是" if ok else "否：" + "；".join(r["diffs"])])
	lines.insert(2, "共 %d 行；对不上 %d 行。「暂存」= 起点在按点暂存里的件数；「处理过」= events.last_handled_id。" % [n, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)

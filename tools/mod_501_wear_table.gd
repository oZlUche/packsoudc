## MOD-501：背包免损逐件对照表（[Mod501WearSave]）。每局每场列：实例号、所在包、一掷、概率、判定、战前 / 战后余次、对上；
## 末尾是阈值两侧与暂停 / 关闭 / 秒杀 / 名单外 / 离盘的汇总。用通用火晶石与刻符布袋、小包、符文囊，余次充足。
##
##     godot --headless --path . --script res://tools/mod_501_wear_table.gd -- [--out=路径.md]
extends CliTool

const W := preload("res://core/run/mod_501/mod501_wear_save.gd")
const T := preload("res://tests/run/test_mod_501_wear_save.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-501 背包免损：独立重放与战后扣次", "",
		"| 局种 | 步数 | 场 | uid | 包 | 一掷 | 概率 | 判定 | 战前 | 战后 | worn 清单 | 对上 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var fights := 0
	var bad := 0
	var saved := 0
	var spent := 0
	for p_seed in [0, 777, 4242]:
		var e := T.setup(p_seed)
		if e.is_empty():
			continue
		var s: RunState = e["s"]
		for round_i in 3:
			if round_i > 0:
				s.travel.clock.total += 2
			var res := W.check(s, e["node"], T._all(e), T._all(e))
			fights += 1
			var ok := (res["diffs"] as Array).is_empty()
			if not ok:
				bad += 1
			for r in res["rows"]:
				saved += 1 if r["why"] == "saved" else 0
				spent += 1 if r["why"] == "spent" else 0
				var listed := (res["list"] as Dictionary).has(int(r["uid"]))
				lines.append("| %d | %d | %d | %d | %s | %s | %s | %s | %d | %d | %s | %s |" % [s.run_seed, W.steps_of(s), round_i + 1, r["uid"], r["bag"],
					"%.4f" % r["roll"] if float(r["roll"]) >= 0.0 else "—", str(r["chance"]), r["why"], r["before"], r["after"],
					"有" if listed else "", "是" if ok else "否：" + "；".join(res["diffs"])])
	lines.insert(2, "共 %d 场；对不上 %d 场；概率免 %d 次、扣 %d 次。" % [fights, bad, saved, spent])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 场，对不上 %d，免 %d / 扣 %d）" % [out, fights, bad, saved, spent])
	else:
		print(md)
	finish(0)

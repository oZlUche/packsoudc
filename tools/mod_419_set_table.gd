## MOD-419：通用武器组合的实测边际贡献重算表（[Mod419SetContribution]）。真实武器（不带神明加护、有战斗档）按 bench_battle 的四个流派标签分组，
## 同一批种子逐场重跑：整套 / 去掉一件（前移，set_table 的做法）/ 去掉一件留空位 / 单件；和 PowerBench.set_table、set_text 对照。
## 原始场次另存 JSON（每场伤害定点值、时长、dps、随机源终态）。不调权重，不接战力估算或胜率。
##
##     godot --headless --path . --script res://tools/mod_419_set_table.gd -- [--out=路径.md] [--raw=路径.json] [--seeds=3]
extends CliTool

const SET_TAGS: Array[StringName] = [&"bleed", &"poison", &"rapid", &"burst"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var seeds := int(opts.get("seeds", "3"))
	var items := ItemDatabase.new()
	items.load_dir()
	var weapons: Array[ItemDef] = []
	var ids := items.all_ids()
	ids.sort_custom(func(a, b): return String(a) < String(b))
	for id in ids:
		var def := items.get_def(id)
		if def.tags.has(&"weapon") and def.combat != null and def.blessed_of == &"":
			weapons.append(def)
	var w := PowerWeights.load_from()
	var rb := Mod419SetContribution.rebuild(weapons, SET_TAGS, w, seeds)
	var table := PowerBench.set_table(weapons, SET_TAGS, w, seeds)
	var cmp := Mod419SetContribution.compare(rb, table)
	var txt := Mod419SetContribution.text_check(rb, PowerBench.set_text(table))
	var rows: Array = rb["rows"]
	var neg := rows.filter(func(r): return float(r["contribution"]) < 0.0)
	var moved := rows.filter(func(r): return not is_equal_approx(float(r["contribution"]), float(r["contribution_hold"])))
	var lines: Array[String] = ["## MOD-419 武器组合实测边际贡献：重算 vs PowerBench", "",
		"武器 %d 件、种子 %d 个（151 起）、对手每秒 %.1f、%.0f 秒；%d 行。和 set_table 逐字段相等：%s；set_text 显示对上：%s。" % [weapons.size(), seeds, w.opponent_dps,
			w.horizon_sec, rows.size(), "是" if cmp["ok"] else "否（%d 处）" % (cmp["rows"] as Array).size(), "是" if txt["ok"] else "否"],
		"负贡献 %d 行；去掉后前移与留空位结果不同 %d 行。一件不成组跳过：%s；跨标签：%s。" % [neg.size(), moved.size(), JSON.stringify(rb["skipped"]),
			JSON.stringify(rb["cross"])], "",
		"| 流派 | id | 位/件数 | 单独 | 整套 | 去掉（前移） | 去掉（留空位） | 贡献 | 贡献（留空位） | 前移造成的差 | 联动 | 随机源终态变了的场 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for r in rows:
		lines.append("| %s | %s | %d/%d | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %+.3f | %+.3f | %d/%d |" % [r["tag"], r["id"], r["index"], r["size"],
			float(r["alone"]["mean"]), float(r["full"]["mean"]), float(r["rest"]["mean"]), float(r["rest_hold"]["mean"]), r["contribution"],
			r["contribution_hold"], float(r["contribution"]) - float(r["contribution_hold"]), r["synergy"], r["rng_moved"], seeds])
	lines.append("")
	lines.append("### 交换输入顺序（bleed 一组倒过来）")
	lines.append("")
	lines.append("| id | 整套（正序） | 整套（倒序） | 贡献（正序） | 贡献（倒序） | 差 |")
	lines.append("|---|---|---|---|---|---|")
	var sw := Mod419SetContribution.order_swap(weapons, &"bleed", w, seeds)
	for id in sw:
		var v: Dictionary = sw[id]
		lines.append("| %s | %.3f | %.3f | %.3f | %.3f | %+.3f |" % [id, v["full_forward"], v.get("full_reversed", 0.0), v["forward"], v.get("reversed", 0.0), v.get("diff", 0.0)])
	var raw_out := String(opts.get("raw", ""))
	if raw_out != "":
		var dump: Array = []
		for r in rows:
			var one := {"tag": r["tag"], "id": r["id"]}
			for k in ["alone", "full", "rest", "rest_hold"]:
				one[k] = (r[k]["runs"] as Array).map(func(x): return [x["dealt"], snappedf(float(x["duration"]), 0.001), snappedf(float(x["dps"]), 0.0001), x["rng_end"]])
			dump.append(one)
		DirAccess.make_dir_recursive_absolute(raw_out.get_base_dir())
		write_text(raw_out, "{\"format\": \"每场 [伤害定点值, 时长秒, dps, 随机源终态]\", \"seeds\": %d, \"rows\": %s}\n" % [seeds, JSON.stringify(dump)])
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，负 %d，前移差 %d）" % [out, rows.size(), neg.size(), moved.size()])
	else:
		print(md)
	finish(0)

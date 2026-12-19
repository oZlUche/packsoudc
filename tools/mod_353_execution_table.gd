## MOD-353：处决武器的生命门槛与追加出手逐次表（[Mod353ExecutionCheck]）。只读，不改数。
##
##     godot --headless --path . --script res://tools/mod_353_execution_table.gd -- [--fights=3] [--seed=1] [--targets=4] [--rows=1] [--out=路径.md]
extends CliTool

const PHASES: Array[float] = [1.0, 0.6, 0.30, 0.29, 0.28]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var fights := int(opts.get("fights", "3"))
	var seed_ := int(opts.get("seed", "1"))
	var max_targets := int(opts.get("targets", "4"))
	var show_rows := String(opts.get("rows", "1")) != "0"
	var items := ItemDatabase.new()
	items.load_dir()
	var ctx := Mod353ExecutionCheck.context(items)
	var limit := float(ctx["time_limit"])
	var targets: Array = BalanceExperiment.coverage_targets(ctx["pool"], ctx["enemies"]).slice(0, max_targets)
	var lines: Array[String] = ["## MOD-353 处决门槛核对", "",
		"`%s` 单独一件；时限 %.0f 秒；种子 %d；敌人 %d 种 × 每档 %d 场。同一对手、种子、随机状态各打有处决 / 去掉处决一遍。" % [
			ExecutionPhase.WEAPON, limit, seed_, targets.size(), fights], "",
		"| 档 | 开场 | 开关 | 场 | 打死 | 用时中位 | 对上 _fight | 一下没出手的场 | 普通出手 | 处决过 | 其中打死后才判 | 没过 | 没判 | 门槛不符 | 普通打死 | 追加打死 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	var total := {"cases": 0, "agree": 0, "mismatch": 0}
	for tier in (ctx["pool"] as EnemyPool).strengths():
		for phase in PHASES:
			var agg := {"on": _blank(), "off": _blank()}
			var shown := false
			for target in targets:
				for i in fights:
					var c := Mod353ExecutionCheck.case_of(ctx, seed_, tier, i, target)
					if c.is_empty():
						continue
					var pr := Mod353ExecutionCheck.pair(items, c["content"], ctx, phase, c["state"], c["s"], limit, ctx["overtime"])
					for side in ["on", "off"]:
						var r: Dictionary = pr[side]
						var a: Dictionary = agg[side]
						a["n"] += 1
						a["win"] += int(r["win"])
						if r["win"] > 0.0:
							a["dur"].append(r["duration"])
						a["agree"] += 1 if r["agrees"] else 0
						a["silent"] += 1 if (r["rows"] as Array).is_empty() else 0
						for k in r["counts"]:
							a[k] = int(a.get(k, 0)) + int(r["counts"][k])
					var on_rows: Array = pr["on"]["rows"]
					var interesting := on_rows.any(func(x): return x["killed_by"] != Mod353ExecutionCheck.MAIN)
					if show_rows and interesting and not shown:
						shown = true
						detail.append_array(_detail(tier, target, i, phase, on_rows))
			for side in ["on", "off"]:
				var a: Dictionary = agg[side]
				total["cases"] += int(a["n"])
				total["agree"] += int(a["agree"])
				total["mismatch"] += int(a.get("mismatch", 0))
				var q: Variant = BalanceStatistics.quantiles(a["dur"]).get("p50")
				lines.append("| %d | %d%% | %s | %d | %d | %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [tier, roundi(phase * 100.0), side,
					a["n"], a["win"], "—" if q == null else "%.2f" % float(q), a["agree"], a["silent"], a.get("main", 0), a.get("fired", 0),
					a.get("fired_dead", 0), a.get("skipped", 0), a.get("none", 0), a.get("mismatch", 0), a.get("kill_main", 0),
					a.get("kill_extra", 0)])
	var dps := ExecutionPhase.dummy_dps(items)
	var me := ExecutionPhase.player(items, true)
	var w := PowerWeights.load_from()
	var dummy := Mod353ExecutionCheck.run_spec(me, PowerBench._dummy(w.opponent_dps, 1.0), 1.0, 0, 1, w.horizon_sec, null)
	lines.append("")
	lines.append("合计 %d 场次，对上 _fight %d，门槛不符 %d。" % [total["cases"], total["agree"], total["mismatch"]])
	lines.append("")
	lines.append("不死木桩：DPS 有处决 %.2f / 去掉 %.2f；挂日志打 %.0f 秒：普通出手 %d，处决过 %d，没过 %d。" % [dps[0], dps[1], w.horizon_sec,
		dummy["counts"]["main"], dummy["counts"]["fired"], dummy["counts"]["skipped"]])
	lines.append("")
	lines.append_array(detail)
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 " + out)
	else:
		print(md)
	finish(0)


static func _blank() -> Dictionary:
	return {"n": 0, "win": 0, "dur": [], "agree": 0, "silent": 0}


static func _detail(tier: int, target: StringName, i: int, phase: float, rows: Array) -> Array[String]:
	var out: Array[String] = ["### 档 %d `%s` 第 %d 场，开场 %d%%（有处决，逐次）" % [tier, target, i, roundi(phase * 100.0)], "",
		"| 秒 | 出手前 | 普通伤害 | 判定时 | 比例 | 门槛 | 处决 | 追加伤害 | 打死 |", "|---|---|---|---|---|---|---|---|---|"]
	for row in rows:
		var jh: Array = row["judge_hp"]
		out.append("| %.2f | %s | %s | %s | %s | %s | %s | %s | %s |" % [row["t"], _hp(row["hp_before"]), _n(row["main_damage"]),
			_hp(jh) if not jh.is_empty() else "—", "—" if row["judge_ratio"] == null else "%.3f" % float(row["judge_ratio"]),
			"过" if row["gate"] else "不过", row["chain"], _n(row["extra_damage"]), row["killed_by"]])
	out.append("")
	return out


static func _hp(v: Array) -> String:
	return "%s/%s" % [_n(v[0]), _n(v[1])]


static func _n(v: Variant) -> String:
	return "%.1f" % StatMath.to_float(int(v))

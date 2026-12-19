## MOD-613：环图配额补不齐的四类原因 —— 各配置各种子的结论、依据、误报反例与耗时。
##
##     godot --headless --path . --script res://tools/mod_613_quota_table.gd -- [--out=路径.md]
##
## 配置：自由模式 medium / large（原配置，另与原生成器逐次对照）；五环样例每环精英下限 2、3；多类型抢位（精英 2、休息 2、商店 1）；
## 下限大于上限（配置矛盾）。小图：抢末位 60 个种子；随机小问题 300 个全列举对照。
extends CliTool

const Q := preload("res://core/run/mod_613/mod613_quota_bounds.gd")
const T := preload("res://tests/map/test_mod_613_quota_bounds.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var md: Array[String] = ["## MOD-613 环图配额补不齐：原因分类、依据与误报边界", ""]
	md.append("命令：`godot --headless --path . --script res://tools/mod_613_quota_table.gd -- %s`" % " ".join(OS.get_cmdline_user_args()))
	md.append("")
	var cases: Array = [
		["原配置 medium", Q.real(&"medium"), [1, 2, 3, 4, 5, 6], true],
		["原配置 large", Q.real(&"large"), [1, 2, 3, 4, 5, 6], true],
		["精英下限 2", Q.uniform({"elite": [2, 2], "rest": [0, 1], "shop": [0, 1]}), [1, 2, 3, 4, 5, 6], false],
		["精英下限 3", Q.uniform({"elite": [3, 3], "rest": [0, 1], "shop": [0, 1]}), [1, 2, 3, 4], false],
		["多类型抢位", Q.uniform({"elite": [2, 2], "rest": [2, 2], "shop": [1, 1]}), [1, 2, 3], false],
		["下限大于上限", Q.uniform({"elite": [3, 2], "rest": [0, 1], "shop": [0, 1]}), [1], false],
	]
	md.append("### 各配置结论")
	md.append("")
	md.append("| 配置 | 结论 | 出图种子 | 用尽 32 次 | 每种子尝试 | 拓扑 有解 / 无解 / 未知 | 缺口分类 | 求解平均 / 最长 ms | 总耗时 ms |")
	md.append("|---|---|---|---|---|---|---|---|---|")
	var fp := {"gap_then_pass": 0, "stall_order": 0, "empty_order": 0, "stall_all": 0, "empty_all": 0, "exhaust_other_pass": 0}
	var host_md: Array[String] = []
	var basis_md: Array[String] = []
	for c in cases:
		var t0 := Time.get_ticks_msec()
		var sv := Q.survey(c[1], c[2])
		var ms := Time.get_ticks_msec() - t0
		var v: Dictionary = sv["verdict"]
		var per: Array[String] = []
		var su := 0
		var su_max := 0
		var n := 0
		for r: Dictionary in sv["runs"]:
			per.append("%d:%s%d" % [int(r["seed"]), "✓" if bool(r["ok"]) else "✗", int(r["attempts"])])
			var gapped := false
			for a: Dictionary in r["tries"]:
				if a.has("solve_usec"):
					su += int(a["solve_usec"])
					su_max = maxi(su_max, int(a["solve_usec"]))
					n += 1
				for g: Dictionary in a["gaps"]:
					gapped = true
					var why := String(g["why"])
					if why == "只剩原类型":
						fp["stall_all"] += 1
						if String(g["kind"]) == Q.ORDER:
							fp["stall_order"] += 1
					elif why == "候选为空":
						fp["empty_all"] += 1
						if String(g["kind"]) == Q.ORDER:
							fp["empty_order"] += 1
					if basis_md.size() < 12 and String(g["kind"]) == Q.CAPACITY:
						basis_md.append(_basis(c[0], r, a, g))
			if bool(r["ok"]) and gapped:
				fp["gap_then_pass"] += 1
			if not bool(r["ok"]) and int(v["passed"]) > 0:
				fp["exhaust_other_pass"] += 1
		var topo: Dictionary = v["topo"]
		var kinds: Array[String] = []
		for k in v["kinds"]:
			kinds.append("%s %d" % [k, int(v["kinds"][k])])
		md.append("| %s | %s | %d | %d | %s | %d / %d / %d | %s | %.1f / %.1f | %d |" % [c[0], v["head"], int(v["passed"]), int(v["exhausted"]), " ".join(per),
			int(topo["ok"]), int(topo["none"]), int(topo["unknown"]), "；".join(kinds) if not kinds.is_empty() else "无", float(su) / maxf(1.0, n) / 1000.0,
			float(su_max) / 1000.0, ms])
		if bool(c[3]):
			for s in c[2]:
				var h := Q.host_compare(c[1], int(s))
				host_md.append("| %s | %d | %d | %d | %s | %s |" % [c[0], int(s), int(h["host_attempts"]), int(h["attempts"]), str(h["attempts_same"]), str(h["types_same"])])
		if not (sv["contra"] as Array).is_empty():
			basis_md.append("- %s：%s" % [c[0], "；".join((sv["contra"] as Array).map(func(x): return String(x["text"])))])
	md.append("")
	md.append("「出图」按原生成器的规则：类型分配后整图校验（不看传送点，与原校验一样）全过。缺口 = 补下限结束时某环某类型没到下限。")
	md.append("")
	md.append("### 原配置：副本与原生成器逐次对照")
	md.append("")
	md.append("| 配置 | 种子 | 原生成器尝试 | 副本尝试 | 次数一致 | 各点类型一致 |")
	md.append("|---|---|---|---|---|---|")
	md.append_array(host_md)
	md.append("")
	md.append("### 容量不足的依据（每类最多列 12 条）")
	md.append("")
	md.append_array(basis_md)
	md.append("")
	md.append("### 误报反例")
	md.append("")
	md.append("| 朴素提示 | 反例个数 | 说明 |")
	md.append("|---|---|---|")
	md.append("| 某次尝试有配额缺口 → 配置无解 | %d 个种子 | 有缺口之后，换派生种子出了图 |" % int(fp["gap_then_pass"]))
	md.append("| 补缺停在「只剩原类型」→ 这张拓扑放不下 | %d / %d 个缺口 | 同一张拓扑放宽后有解（有见证填法），是抽取先后的问题 |" % [int(fp["stall_order"]), int(fp["stall_all"])])
	md.append("| 补缺候选为空 → 这张拓扑放不下 | %d / %d 个缺口 | 候选空是前面抽的点把位置占了，换个填法可行 |" % [int(fp["empty_order"]), int(fp["empty_all"])])
	md.append("| 一个种子 32 次用尽 → 配置无解 | %d 个种子 | 同一配置别的种子出了图 |" % int(fp["exhaust_other_pass"]))
	md.append("| 抽到的拓扑全部容量不足 → 配置无解 | 不判 | 只能说抽到的拓扑；拓扑生成不看配额，没抽到的拓扑可能有解，结论记为「不推出整份配置无解」 |")
	md.append("")
	md.append_array(_small())
	md.append_array(_isolation())
	var out := String(opts.get("out", ""))
	if out != "":
		write_text(out, "\n".join(md) + "\n")
	print("\n".join(md))
	finish(0)


func _basis(name: String, r: Dictionary, a: Dictionary, g: Dictionary) -> String:
	for b: Dictionary in a["basis"]:
		if int(b["ring"]) != int(g["ring"]):
			continue
		var rows: Array[String] = []
		for row: Dictionary in b["rows"]:
			if int(row["need"]) <= 0 and int(row["fixed"]) <= int(row["max"]):
				continue
			rows.append("%s 下限 %d 上限 %d 固定已有 %d 还差 %d 可当 %d、单放最多 %d" % [row["type"], int(row["min"]), int(row["max"]), int(row["fixed"]), int(row["need"]),
				int(row["cand"]), int(row["alone"])])
		var sh: Array[String] = []
		for x: Dictionary in b["shared"]:
			sh.append("%s/%s 共用 %d、合计可当 %d、合计还差 %d%s" % [x["a"], x["b"], int(x["both"]), int(x["union"]), int(x["need"]), "（不够分）" if bool(x["short"]) else ""])
		return "- %s 种子 %d 第 %d 次，第 %d 环 %s %d/%d（%s）：非固定点 %d；%s%s" % [name, int(r["seed"]), int(a["i"]) + 1, int(g["ring"]), g["type"], int(g["final"]),
			int(g["need"]), g["why"], int(b["free"]), "；".join(rows), ("；" + "；".join(sh)) if not sh.is_empty() else ""]
	return ""


func _small() -> Array[String]:
	var md: Array[String] = ["### 小图", ""]
	var conflicts := 0
	for s in range(1, 61):
		var pair := T.last_slot()
		var ty := Q.Typer.new()
		var r1 := RandomNumberGenerator.new()
		r1.seed = s
		ty.quota_only(pair[0], pair[1], r1, {})
		for f: Dictionary in ty.fills:
			if String(f["type"]) == "shop" and int(f["end"]) < int(f["need"]):
				conflicts += 1
	var p := Q.problem_of(T.last_slot()[0], T.last_slot()[1], {})
	md.append("- 抢末位（一环三点一条线，精英与商店不许相邻，各要 1；按类型名先补精英）：60 个种子里 %d 个精英先抽到中间点、商店没处放；放宽后 %s，全列举 %s → 选点先后冲突。" % [
		conflicts, str(Q.solve(p)["witness"]), str(Q.brute(p))])
	var rng := RandomNumberGenerator.new()
	rng.seed = 613
	var agree := 0
	var yes := 0
	var t0 := Time.get_ticks_usec()
	var tb := 0
	for k in 300:
		var q := T.random_problem(rng)
		var b0 := Time.get_ticks_usec()
		var b := Q.brute(q)
		tb += Time.get_ticks_usec() - b0
		var sol := Q.solve(q)
		if (String(sol["verdict"]) == "ok") == bool(b["feasible"]):
			agree += 1
		if bool(b["feasible"]):
			yes += 1
	var all_us := Time.get_ticks_usec() - t0
	md.append("- 随机小问题 300 个（1～2 环、每环 2～4 点、随机边 / 固定点 / 危险度 / 被吸收 / 配额 / 禁邻）：逐点试填与全列举一致 %d 个，其中有解 %d、无解 %d；全列举共 %.1f ms，逐点试填共 %.1f ms。" % [
		agree, yes, 300 - yes, float(tb) / 1000.0, float(all_us - tb) / 1000.0])
	md.append("")
	return md


func _isolation() -> Array[String]:
	var md: Array[String] = ["### 开关与隔离", ""]
	var before := RingMapGenerator.new().generate(Q.real(&"medium"), 7)
	var off := Q.look({Q.KEY: false}, Q.real(&"medium"), [1])
	var on := Q.look({}, Q.uniform({"elite": [3, 3], "rest": [0, 1], "shop": [0, 1]}), [1], 8)
	var after := RingMapGenerator.new().generate(Q.real(&"medium"), 7)
	md.append("- 关闭：%s，无诊断明细 %s；开着：有诊断明细 %s。" % [off["why"], str(not off.has("survey")), str(on.has("survey"))])
	md.append("- 原配置 medium 种子 7 正式生成：诊断（精英下限 3，8 次尝试）前 hash %d，后 hash %d，一致 %s。" % [str(before.to_dict()).hash(), str(after.to_dict()).hash(),
		str(str(before.to_dict()) == str(after.to_dict()))])
	md.append("")
	return md

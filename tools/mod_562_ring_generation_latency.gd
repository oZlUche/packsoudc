## MOD-562 证据：godot --headless --path . --script res://tools/mod_562_ring_generation_latency.gd -- --out <md> [--count N]
extends SceneTree

const X := preload("res://core/run/mod_562/mod562_latency.gd")


static func _ms(x: float) -> String:
	return "%.1f" % x


static func _st(s: Dictionary) -> String:
	return "%s / %s / %s（%d）" % [_ms(s["median"]), _ms(s["p95"]), _ms(s["max"]), int(s["max_seed"])]


func _initialize() -> void:
	var out := ""
	var count := X.COUNT
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--count" and i + 1 < args.size():
			count = int(args[i + 1])
	var e0 := X.env()
	var t0 := Time.get_ticks_msec()
	X.warm()
	var warm_ms := Time.get_ticks_msec() - t0
	var t1 := Time.get_ticks_msec()
	var rows := X.measure(X.FIRST, count)
	var run_ms := Time.get_ticks_msec() - t1
	var e1 := X.env()
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-562 大型环图重试实际耗时与主要开销（工具 tools/mod_562_ring_generation_latency.gd 生成）")
	L.append("")
	L.append("同一进程、章节原配置套 large / medium 规模，根种子 %d～%d。预热：两档各 %s 三种跑法各一遍（%d ms，不计）。之后按根交替两档（偶数根 large 先），三种跑法的先后按根轮换：原版 = 原 generate 整次调用；计时版 = 记录用生成器（每次 build、validate 各计时）的 generate；重放 = 自己按 derive_seed 逐次设种子直接调原 build 与 validate。单位毫秒；计时只包住生成调用，不含输出、进程启动与证据整理。" % [X.FIRST, X.FIRST + count - 1, str(X.WARM), warm_ms])
	L.append("")
	L.append("环境：%s，%s，CPU %s，%d 核，调试构建 %s；开始时 loadavg %s，结束时 %s；正式计时段共 %d ms。" % [e0["engine"], e0["os"], e0["cpu"], int(e0["cores"]), str(e0["debug"]), e0["loadavg"], e1["loadavg"], run_ms])
	L.append("")
	for sc: String in X.SCALES:
		var rs: Array = rows[sc]
		for r: Dictionary in rs:
			if not (r["bad"] as Array).is_empty():
				bad += 1
		L.append("## %s" % sc)
		L.append("")
		L.append("| 分组 | 根数 | 尝试合计 | 原版 中位 / P95 / 最大（根） | 计时版总 | build 合计 | validate 合计 | 重放总 | 重放 build | 重放 validate |")
		L.append("|---|---|---|---|---|---|---|---|---|---|")
		for gname: String in ["全部", "首轮通过", "覆盖重试", "其他拒因"]:
			var gs: Array = rs if gname == "全部" else rs.filter(func(r: Dictionary) -> bool: return String(r["group"]) == gname)
			if gs.is_empty():
				L.append("| %s | 0 |||||||||" % gname)
				continue
			var att := 0
			for r: Dictionary in gs:
				att += int(r["attempts"])
			L.append("| %s | %d | %d | %s | %s | %s | %s | %s | %s | %s |" % [gname, gs.size(), att, _st(X.stats(gs, "o_us")), _st(X.stats(gs, "m_us")), _st(X.stats(gs, "build_us")),
				_st(X.stats(gs, "validate_us")), _st(X.stats(gs, "r_us")), _st(X.stats(gs, "r_build_us")), _st(X.stats(gs, "r_validate_us"))])
		var tb := 0.0
		var tv := 0.0
		var tn := 0
		var to := 0.0
		var tm := 0.0
		for r: Dictionary in rs:
			tb += float(r["build_us"])
			tv += float(r["validate_us"])
			to += float(r["o_us"])
			tm += float(r["m_us"])
			tn += int(r["attempts"])
		L.append("")
		L.append("合计：原版 %s ms，计时版 %s ms（build %s + validate %s，其余 %s），每次尝试平均 build %s ms、validate %s ms；计时版比原版 %+.1f%%（含记录开销与抖动）。" % [_ms(to / 1000.0), _ms(tm / 1000.0),
			_ms(tb / 1000.0), _ms(tv / 1000.0), _ms((tm - tb - tv) / 1000.0), _ms(tb / 1000.0 / maxf(1.0, tn)), _ms(tv / 1000.0 / maxf(1.0, tn)), (tm - to) / maxf(1.0, to) * 100.0])
		var fp: Array = rs.filter(func(r: Dictionary) -> bool: return String(r["group"]) == "首轮通过")
		var fmed := X.median(fp.map(func(r: Dictionary) -> float: return float(r["o_us"]) / 1000.0))
		for r: Dictionary in rs:
			if int(r["seed"]) == 5377:
				L.append("")
				L.append("5377 对照：%d 次尝试（%s），原版 %s ms，是本档首轮通过中位数 %s ms 的 %.1f 倍。" % [int(r["attempts"]), r["group"], _ms(float(r["o_us"]) / 1000.0), _ms(fmed), float(r["o_us"]) / 1000.0 / maxf(0.001, fmed)])
		var outl := X.outliers(rs)
		L.append("")
		L.append("偏高根（原版超过本档中位数 3 倍）：%s。" % (", ".join(outl.map(func(r: Dictionary) -> String: return "%d（%d 次，%s ms，%s）" % [int(r["seed"]), int(r["attempts"]), _ms(float(r["o_us"]) / 1000.0), r["group"]])) if not outl.is_empty() else "无"))
		L.append("")
		L.append("<details><summary>逐根（%s）</summary>" % sc)
		L.append("")
		L.append("| 根 | 分组 | 次数 | 原版 | 计时版 | build | validate | 重放 | 每次 build/validate | 对齐 |")
		L.append("|---|---|---|---|---|---|---|---|---|---|")
		for r: Dictionary in rs:
			var per: Array = (r["per_try"] as Array).map(func(p: Array) -> String: return "%s/%s" % [_ms(float(p[0]) / 1000.0), _ms(float(p[1]) / 1000.0)])
			L.append("| %d | %s | %d | %s | %s | %s | %s | %s | %s | %s |" % [int(r["seed"]), r["group"], int(r["attempts"]), _ms(float(r["o_us"]) / 1000.0), _ms(float(r["m_us"]) / 1000.0),
				_ms(float(r["build_us"]) / 1000.0), _ms(float(r["validate_us"]) / 1000.0), _ms(float(r["r_us"]) / 1000.0), " ".join(per), "一致" if (r["bad"] as Array).is_empty() else "**不一致** %s" % [r["bad"]]])
		L.append("")
		L.append("</details>")
		L.append("")
	L.append("对齐不一致 %d 根。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

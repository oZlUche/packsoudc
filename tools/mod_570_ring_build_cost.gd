## MOD-570 证据：godot --headless --path . --script res://tools/mod_570_ring_build_cost.gd -- --out <md> [--first N] [--count N] [--round 名]
extends SceneTree

const X := preload("res://core/run/mod_570/mod570_cost.gd")
const G := preload("res://core/run/mod_570/mod570_gen.gd")


static func _ms(us: int) -> String:
	return "%.1f" % (float(us) / 1000.0)


func _initialize() -> void:
	var out := ""
	var first := X.FIRST
	var count := X.COUNT
	var round_name := "一"
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--first" and i + 1 < args.size():
			first = int(args[i + 1])
		if args[i] == "--count" and i + 1 < args.size():
			count = int(args[i + 1])
		if args[i] == "--round" and i + 1 < args.size():
			round_name = args[i + 1]
	var env := X.env()
	var tw := Time.get_ticks_msec()
	X.warm()
	var warm_ms := Time.get_ticks_msec() - tw
	var tm := Time.get_ticks_msec()
	var rows := X.measure(first, count)
	var run_ms := Time.get_ticks_msec() - tm
	var env2 := X.env()
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-570 大型环图重建各阶段耗时（第%s轮，工具 tools/mod_570_ring_build_cost.gd 生成）" % round_name)
	L.append("")
	L.append("环境：%s，%s，%s %d 核，调试构建 %s；负载 前 %s / 后 %s。预热 %d ms（根 %s 两档三种跑法各一遍，不计），正式 %d ms。根种子 %d～%d。" % [
		env["engine"], env["os"], env["cpu"], int(env["cores"]), str(env["debug"]), env["loadavg"], env2["loadavg"], warm_ms, str(X.WARM), run_ms, first, first + count - 1])
	for sc: String in X.SCALES:
		var rs: Array = rows[sc]
		for r: Dictionary in rs:
			if not (r["bad"] as Array).is_empty():
				bad += 1
		L.append("")
		L.append("## %s" % sc)
		L.append("")
		var o := rs.map(func(r: Dictionary) -> float: return float(r["o_us"]) / 1000.0)
		var m := rs.map(func(r: Dictionary) -> float: return float(r["m_us"]) / 1000.0)
		var nested := 0
		var tries_n := 0
		for r: Dictionary in rs:
			nested += int(r["nested"])
			tries_n += (r["tries"] as Array).size()
		L.append("整根（ms）：原版中位 %.1f / P95 %.1f；分阶段版中位 %.1f / P95 %.1f；测量开销（中位差 / 原版中位）%+.1f%%；尝试 %d 次；嵌套阶段调用 %d。" % [
			X.median(o), X.pct(o, 0.95), X.median(m), X.pct(m, 0.95), (X.median(m) - X.median(o)) / maxf(X.median(o), 0.001) * 100.0, tries_n, nested])
		L.append("")
		L.append("| 分组 | 根 | 尝试 | build 合计 ms | 其中失败尝试 ms | validate 合计 ms | " + " | ".join(G.PHASES.map(func(p: String) -> String: return p + " 占比")) + " |")
		L.append("|---|---|---|---|---|---|" + "---|".repeat(G.PHASES.size()))
		for grp in ["全部", "首轮通过", "覆盖重试", "其他拒因"]:
			var sub: Array = rs if grp == "全部" else rs.filter(func(r: Dictionary) -> bool: return r["group"] == grp)
			if sub.is_empty():
				continue
			var s := X.phase_sum(sub)
			var n := 0
			for r: Dictionary in sub:
				n += (r["tries"] as Array).size()
			L.append("| %s | %d | %d | %s | %s | %s | %s |" % [grp, sub.size(), n, _ms(int(s["build"])), _ms(int(s["build_failed"])), _ms(int(s["validate"])),
				" | ".join(G.PHASES.map(func(p: String) -> String: return "%.1f%%" % (float(s["all"].get(p, 0)) / maxf(float(s["build"]), 1.0) * 100.0)))])
		L.append("")
		L.append("每次尝试各阶段中位数（ms）：" + "，".join(G.PHASES.map(func(p: String) -> String: return "%s %.2f" % [p, X.phase_median(rs, p)])) + "。")
		var retry: Array = rs.filter(func(r: Dictionary) -> bool: return (r["tries"] as Array).size() > 1)
		if not retry.is_empty():
			var s2 := X.phase_sum(retry)
			L.append("")
			L.append("重试根的重复工作：失败尝试 build 合计 %s ms（占这些根 build 的 %.1f%%），各阶段在失败尝试 / 最后一次的合计 ms：%s。" % [_ms(int(s2["build_failed"])),
				float(s2["build_failed"]) / maxf(float(s2["build"]), 1.0) * 100.0,
				"，".join(G.PHASES.map(func(p: String) -> String: return "%s %s / %s" % [p, _ms(int(s2["failed"].get(p, 0))), _ms(int(s2["last"].get(p, 0)))]))])
		for r: Dictionary in rs:
			if int(r["seed"]) == 5377:
				L.append("")
				L.append("### %s 根 5377（%d 次尝试，原版 %s ms，分阶段版 %s ms）" % [sc, (r["tries"] as Array).size(), _ms(int(r["o_us"])), _ms(int(r["m_us"]))])
				L.append("")
				L.append("| 次 | 出图 | 拒因 | build ms | validate ms | " + " | ".join(G.PHASES) + " |")
				L.append("|---|---|---|---|---|" + "---|".repeat(G.PHASES.size()))
				var i := 0
				for t: Dictionary in r["tries"]:
					var rules := X.sorted(X.rules_of(t["fails"])) if bool(t["built"]) else [String(t["note"]).substr(0, 30)]
					L.append("| %d | %s | %s | %s | %s | %s |" % [i, "是" if bool(t["built"]) else "否", " ".join(rules) if not rules.is_empty() else "过",
						_ms(int(t["build_us"])), _ms(int(t["validate_us"])), " | ".join(G.PHASES.map(func(p: String) -> String: return _ms(int(t["phases"].get(p, 0)))))])
					i += 1
		var fails := rs.filter(func(r: Dictionary) -> bool: return not (r["bad"] as Array).is_empty())
		L.append("")
		L.append("对齐（原版 / 分阶段版 / 重放：最终图、尝试次数、失败规则；分阶段版 / 重放逐次随机状态、出图与拒因）：不一致 %d 根%s。" % [fails.size(), "" if fails.is_empty() else "：" + str(fails.map(func(r: Dictionary) -> String: return "%d %s" % [int(r["seed"]), str(r["bad"])]))])
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

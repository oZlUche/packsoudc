## MOD-575 证据：godot --headless --path . --script res://tools/mod_575_ring_link_profile.gd -- --out <md> [--first N] [--count N] [--round 名]
extends SceneTree

const X := preload("res://core/run/mod_575/mod575_profile.gd")
const G := preload("res://core/run/mod_575/mod575_gen.gd")

const RING_COLS := ["nodes", "want", "got", "scan_slots", "links", "cross_calls", "cross_main", "cross_quad", "cross_reroute", "edges_scanned", "edges_kind", "edges_rings",
	"hits", "joins", "arcs", "radials", "repeat_cross", "repeat_reach", "limit_calls", "offset_calls", "idx_rebuild", "idx_edges"]
const RING_NAMES := ["点", "想连", "候选", "扫槽位", "连边请求", "交叉查询", "其中首问", "四岔问", "借道问", "扫边", "其中向内边", "其中同对环（算几何）",
	"命中阻挡", "加边调用", "新同环弧", "新向内边", "重复交叉查询", "重复候选查询", "长度上限调用", "槽位偏移调用", "邻接索引重建", "重建时扫边"]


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
	L.append("# MOD-575 环图候选连边的搜索与交叉判断开销（第%s次进程，工具 tools/mod_575_ring_link_profile.gd 生成）" % round_name)
	L.append("")
	L.append("环境：%s，%s，%s %d 核，调试构建 %s；负载 前 %s / 后 %s。预热 %d ms（根 %s 两档四种跑法各一遍，不计），正式 %d ms。根种子 %d～%d；每根两轮：第一轮原版先、第二轮采样版先。" % [
		env["engine"], env["os"], env["cpu"], int(env["cores"]), str(env["debug"]), env["loadavg"], env2["loadavg"], warm_ms, str(X.WARM), run_ms, first, first + count - 1])
	L.append("计时只来自采样版（O(1) 记账）；计数来自计数版（多扫一遍边、记重复查询，不计时）。调试构建下的绝对毫秒不代表发布表现，只看占比与相对关系。")
	for sc: String in X.SCALES:
		var rs: Array = rows[sc]
		for r: Dictionary in rs:
			if not (r["bad"] as Array).is_empty():
				bad += 1
		L.append("")
		L.append("## %s" % sc)
		L.append("")
		var o: Array = []
		var m: Array = []
		var diff: Array = []
		for r: Dictionary in rs:
			for i in 2:
				o.append(float(r["o_us"][i]) / 1000.0)
				m.append(float(r["m_us"][i]) / 1000.0)
			diff.append((float(r["m_us"][0]) + float(r["m_us"][1]) - float(r["o_us"][0]) - float(r["o_us"][1])) / 2000.0)
		L.append("整根 generate（ms，两轮共 %d 次）：原版中位 %.1f / P95 %.1f；采样版中位 %.1f / P95 %.1f；同根配对差（采样 − 原版）中位 %+.2f ms（原版中位的 %+.1f%%），P95 %+.2f ms。" % [
			o.size(), X.median(o), X.pct(o, 0.95), X.median(m), X.pct(m, 0.95), X.median(diff), X.median(diff) / maxf(X.median(o), 0.001) * 100.0, X.pct(diff, 0.95)])
		var s := X.block_sum(rs)
		L.append("")
		L.append("候选连边在采样版 build 合计中占 %.1f%%（%s / %s ms，%d 次尝试 × 两轮）。下表是候选连边内部的互斥时间（各块减去子块）：" % [
			float(s["lc"]) / maxf(float(s["build"]), 1.0) * 100.0, _ms(int(s["lc"])), _ms(int(s["build"])), int(s["tries"])])
		L.append("")
		L.append("| 块 | 合计 ms | 占候选连边 | 每次尝试中位 ms | P95 ms |")
		L.append("|---|---|---|---|---|")
		for b: String in G.BLOCKS:
			var xs: Array = []
			for r: Dictionary in rs:
				for rnd: Array in r["tries"]:
					for t: Dictionary in rnd:
						if bool(t["reached_lc"]):
							xs.append(float(t["time"].get(b, 0)) / 1000.0)
			L.append("| %s | %s | %.1f%% | %.3f | %.3f |" % [b, _ms(int(s["blocks"].get(b, 0))), float(s["blocks"].get(b, 0)) / maxf(float(s["lc"]), 1.0) * 100.0, X.median(xs), X.pct(xs, 0.95)])
		L.append("| 余项（栈外记账） | %s | %.1f%% | — | — |" % [_ms(int(s["rest"])), float(s["rest"]) / maxf(float(s["lc"]), 1.0) * 100.0])
		var lcs: Array = []
		for r: Dictionary in rs:
			for t: Dictionary in r["tries"][0]:
				if bool(t["reached_lc"]):
					lcs.append(float(t["lc_us"]) / 1000.0)
		L.append("")
		L.append("每次尝试的候选连边（第一轮）：中位 %.2f ms，P95 %.2f ms。" % [X.median(lcs), X.pct(lcs, 0.95)])
		var p := X.pairs(rs)
		var sum_us := 0
		var sum_scan := 0
		var sum_geom := 0
		for i in (p["us"] as Array).size():
			sum_us += int(p["us"][i])
			sum_scan += int(p["scanned"][i])
			sum_geom += int(p["geom"][i])
		L.append("")
		L.append("计数与耗时（每次尝试一对，交叉判断互斥时间取两轮小者，%d 对）：与扫边数 r = %.3f，与算几何的边数 r = %.3f，与交叉查询次数 r = %.3f；候选连边总时与扫边数 r = %.3f。平均每扫一条边 %.1f ns，每算一次几何 %.1f ns（含筛选，非单独量得）。" % [
			(p["us"] as Array).size(), X.pearson(p["scanned"], p["us"]), X.pearson(p["geom"], p["us"]), X.pearson(p["calls"], p["us"]), X.pearson(p["scanned"], p["lc"]),
			float(sum_us) * 1000.0 / maxf(float(sum_scan), 1.0), float(sum_us) * 1000.0 / maxf(float(sum_geom), 1.0)])
		var rsum := X.ring_sum(rs)
		var ks: Array = rsum.keys()
		ks.sort()
		L.append("")
		L.append("### 按环（计数版，全部尝试合计；环 = 外端所在环）")
		L.append("")
		L.append("| 环 | " + " | ".join(RING_NAMES) + " | " + " | ".join(G.OUTCOMES) + " |")
		L.append("|---|" + "---|".repeat(RING_NAMES.size() + G.OUTCOMES.size()))
		var total := Mod575Gen._blank_ring()
		for k in ks:
			var x: Dictionary = rsum[k]
			for c in x:
				total[c] = int(total[c]) + int(x[c])
			L.append("| %d | %s | %s |" % [k, " | ".join(RING_COLS.map(func(c: String) -> String: return str(int(x[c])))), " | ".join(G.OUTCOMES.map(func(c: String) -> String: return str(int(x["o:" + c]))))])
		L.append("| 合计 | %s | %s |" % [" | ".join(RING_COLS.map(func(c: String) -> String: return str(int(total[c])))), " | ".join(G.OUTCOMES.map(func(c: String) -> String: return str(int(total["o:" + c]))))])
		L.append("")
		L.append("同一次 build 里内容相同的交叉查询（同一对点、同一忽略集合、同一边数）%d 次，占交叉查询 %.1f%%；同一点同一环的候选查询重复 %d 次。每次交叉查询平均扫 %.1f 条边，其中 %.1f%% 被「只看向内边」筛掉、再 %.1f%% 被环号筛掉，%.1f%% 去算几何；命中阻挡 %d 次（每次查询 %.3f）。" % [
			int(total["repeat_cross"]), float(total["repeat_cross"]) / maxf(float(total["cross_calls"]), 1.0) * 100.0, int(total["repeat_reach"]),
			float(total["edges_scanned"]) / maxf(float(total["cross_calls"]), 1.0),
			(1.0 - float(total["edges_kind"]) / maxf(float(total["edges_scanned"]), 1.0)) * 100.0,
			(float(total["edges_kind"]) - float(total["edges_rings"])) / maxf(float(total["edges_scanned"]), 1.0) * 100.0,
			float(total["edges_rings"]) / maxf(float(total["edges_scanned"]), 1.0) * 100.0, int(total["hits"]), float(total["hits"]) / maxf(float(total["cross_calls"]), 1.0)])
		var g := RingMapGenerator.new().generate(X.config(sc), X.FOCUS)
		var rc := X.rebuild_cost(g)
		var est := float(total["idx_edges"]) * float(rc["per_edge_ns"]) / 1000.0
		var lc_one := 0
		for r: Dictionary in rs:
			for t: Dictionary in r["tries"][0]:
				lc_one += int(t["lc_us"])
		L.append("")
		L.append("不能直接量的一块：查已有边（edge_between → edges_of）在加过边后整张重建邻接索引。计数版在紧挨着它的两处看索引是否失效：重建 %d 次，重建时合计扫边 %d 条（每次平均 %.1f 条）。在根 %d 的最终图（%d 条边）上直接量一次重建 %.1f 微秒（每条边 %.1f ns），推算这块约 %s ms，约占第一轮候选连边合计（%s ms）的 %.1f%%；它分摊在「环循环与同环弧」（同环弧前的查边）与「连边判断」（_link 开头的查边）两块里，不单列。" % [
			int(total["idx_rebuild"]), int(total["idx_edges"]), float(total["idx_edges"]) / maxf(float(total["idx_rebuild"]), 1.0), X.FOCUS, int(rc["edges"]), float(rc["per_us"]), float(rc["per_edge_ns"]),
			_ms(int(est)), _ms(lc_one), est / maxf(float(lc_one), 1.0) * 100.0])
		var single := -1
		for r: Dictionary in rs:
			if int(r["attempts"]) == 1:
				single = int(r["seed"])
				break
		for r: Dictionary in rs:
			if int(r["seed"]) == X.FOCUS or int(r["seed"]) == single:
				L.append("")
				L.append("### %s 根 %d（%d 次尝试%s；原版 %s / %s ms，采样版 %s / %s ms）" % [sc, int(r["seed"]), int(r["attempts"]), "，首轮成功对照" if int(r["seed"]) == single else "",
					_ms(int(r["o_us"][0])), _ms(int(r["o_us"][1])), _ms(int(r["m_us"][0])), _ms(int(r["m_us"][1]))])
				L.append("")
				L.append("| 次 | 出图 | 拒因 | build ms | 候选连边 ms | " + " | ".join(G.BLOCKS) + " | 连边请求 | 交叉查询 | 扫边 | 算几何 | 命中 | 重复交叉 | 新向内边 | 放弃 + 改道失败 | 索引重建 | 重建扫边 |")
				L.append("|---|---|---|---|---|" + "---|".repeat(G.BLOCKS.size() + 10))
				var tr0: Array = r["tries"][0]
				for i in tr0.size():
					var t: Dictionary = tr0[i]
					var dt: Dictionary = r["detail"][i]
					var tot := X.ring_total(dt)
					var rules := X.sorted(X.rules_of(t["fails"])) if bool(t["built"]) else [String(t["note"]).substr(0, 30)]
					L.append("| %d | %s | %s | %s | %s | %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [i, "是" if bool(t["built"]) else "否", " ".join(rules) if not rules.is_empty() else "过",
						_ms(int(t["build_us"])), _ms(int(t["lc_us"])), " | ".join(G.BLOCKS.map(func(b: String) -> String: return "%.2f" % (float(t["time"].get(b, 0)) / 1000.0))),
						int(tot["links"]), int(tot["cross_calls"]), int(tot["edges_scanned"]), int(tot["edges_rings"]), int(tot["hits"]), int(tot["repeat_cross"]), int(tot["radials"]),
						int(tot["o:多处阻挡放弃"]) + int(tot["o:改道失败"]), int(tot["idx_rebuild"]), int(tot["idx_edges"])])
		var fails := rs.filter(func(r: Dictionary) -> bool: return not (r["bad"] as Array).is_empty())
		L.append("")
		L.append("对齐（原版 / 采样版 / 计数版：最终图、尝试次数、失败规则；采样版、计数版 对 重放：逐次随机状态、出图、拒因、最终边序；采样版 对 计数版：候选连边后的边序；两轮相同）：不一致 %d 根%s。" % [
			fails.size(), "" if fails.is_empty() else "：" + str(fails.map(func(r: Dictionary) -> String: return "%d %s" % [int(r["seed"]), str(r["bad"])]))])
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

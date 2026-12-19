## MOD-536：环图向内推进的落槽与合流表（[Mod536InwardConvergence]）。先按配置汇总（种子 1～15）：落子环数、直达 / 绕行 / 两侧等长、
## 被截断的绕行边、单候选相撞、间距退让、挤不开、重试、合流（阈值前 / 后）、抵达核心、入口不通、对不上、首个失败；
## 再给 5 环样例两个种子的逐环明细（每条路线：落槽方式、候选数、横挪步数、池、退让、尝试次序、落点）。
##
##     godot --headless --path . --script res://tools/mod_536_convergence_table.gd -- [--out=路径.md]
extends CliTool

const C := preload("res://core/run/mod_536/mod536_inward_convergence.gd")
const T := preload("res://tests/map/test_mod_536_inward_convergence.gd")
const KEYS := ["直达", "绕行", "两侧等长绕行", "无落槽", "截断", "单候选相撞", "退让", "挤不开", "重试", "合流前合流", "合流后合流", "到核心", "入口不通"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-536 多条路线向内推进：绕行与合流", "",
		"| 配置 | 图 | 造出 | 落子环 | " + " | ".join(KEYS) + " | 对不上 | 首个失败 |",
		"|---|---|---|---|" + "---|".repeat(KEYS.size()) + "---|---|"]
	var bad := 0
	for c in T.configs():
		var res: Array = []
		var first := ""
		for p_seed in range(1, 16):
			var r := C.run(c[1], p_seed)
			res.append(r)
			if first == "" and String(r["first_fail"]) != "":
				first = "种子 %d %s" % [p_seed, r["first_fail"]]
			if first == "" and not r["built"]:
				first = "种子 %d 落子后失败：%s" % [p_seed, r["note"]]
		var tl := T.tally(res)
		bad += int(tl["diffs"])
		var cells: Array = []
		for k in KEYS:
			cells.append(str(tl[k]))
		lines.append("| %s | %d | %d | %d | %s | %d | %s |" % [c[0], tl["maps"], tl["built"], tl["rings"], " | ".join(cells), tl["diffs"], first])
	for p_seed in [1, 2]:
		var r := C.run(RingMapConfig.sample(5), p_seed)
		lines.append_array(["", "### 5 环 · 种子 %d（%s）" % [p_seed, "造出" if r["built"] else "失败：" + String(r["note"])], "",
			"| 环 | 合流前 | 间距 | 次序 | 路线 | 方式 | 候选 | 横挪 | 池 | 退让 | 尝试 | 落点 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"])
		for rg in r["rings"]:
			var rec: Dictionary = rg["rec"]
			if int(rec["r"]) == 0:
				lines.append("| 0 | | | | %s | 抵达核心 | | | | | | 0 |" % str(rec["active"]))
				continue
			var first_row := true
			for row in rg["judge"]["rows"]:
				lines.append("| %s | %s | %s | %s | %d | %s | %d | %d | %d | %s | %s | %d |" % [str(rec["r"]) if first_row else "", ("是" if rec["exclusive"] else "否") if first_row else "",
					str(rec["need"]) if first_row else "", str(rec["order"]) if first_row else "", row["route"], row["kind"], row["cands"], row["walk"], row["pool"],
					"是" if row["fallback"] else "", str(row["tries"]), row["landed"]])
				first_row = false
			for m in rg["judge"]["merged"]:
				lines.append("| | | | | | 合流：路线 %d 与 %d 于点 %d（%s） | | | | | | |" % [m[0], m[1], m[2], m[3]])
		var reach: Array = []
		for e in r["reach"]:
			reach.append("%d:%s" % [e, "通" if r["reach"][e] else "不通"])
		lines.append("")
		lines.append("入口到核心：%s" % "，".join(reach))
	lines.append_array(["", "### 小图绕行（5 环种子 1～8 造好的图，再加 0 / 2 / 4 点高危区，逐点比 _approach）", "",
		"| 加高危 | 点数 | 方式 | 截断 | 对不上 |", "|---|---|---|---|---|"])
	for extra in [0, 2, 4]:
		var kinds := {}
		var stops := {}
		var n := 0
		var dn := 0
		for p_seed in range(1, 9):
			var g := C.Probe.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = p_seed
			if g.build(RingMapConfig.sample(5), rng) == null:
				continue
			var res := C.detour_scan(g, extra, p_seed * 10 + extra)
			n += int(res["n"])
			dn += (res["diffs"] as Array).size()
			for k in res["kinds"]:
				kinds[k] = int(kinds.get(k, 0)) + int(res["kinds"][k])
			for k in res["stops"]:
				stops[k] = int(stops.get(k, 0)) + int(res["stops"][k])
		bad += dn
		lines.append("| %d | %d | %s | %s | %d |" % [extra, n, str(kinds), str(stops), dn])
	lines.insert(2, "六种配置各 15 个种子；对不上 %d。「截断」= 绕行时某一侧被高危区或别的路线挡住；「退让」= 间距要求退到 1。" % bad)
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（对不上 %d）" % [out, bad])
	else:
		print(md)
	finish(0)

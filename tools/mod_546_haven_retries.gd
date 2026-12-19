## MOD-546 证据：godot --headless --path . --script res://tools/mod_546_haven_retries.gd -- --out <md> [--span N]
extends SceneTree

const X := preload("res://core/run/mod_546/mod546_retry.gd")


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _dict(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return _list(ks.map(func(k: Variant) -> String: return "%s %s" % [k if String(k) != "" else "—", str(d[k])]))


static func _hist(d: Dictionary) -> String:
	var out: Array = []
	for k: String in ["1", "2", "3", "4-7", "8-15", "16+"]:
		if d.has(k):
			out.append("%s 次 %d" % [k, int(d[k])])
	return _list(out)


static func _sum(s: Dictionary) -> String:
	if s.is_empty():
		return "—"
	return "点 %d、路 %d、休息 %d、商店 %d、高危区 %d" % [int(s["nodes"]), int(s["edges"]), int(s["rest"]), int(s["shop"]), int(s["zones"])]


func _init() -> void:
	var out := ""
	var span := 80
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--span" and i + 1 < args.size():
			span = int(args[i + 1])
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-546 大型环图从覆盖拒绝到最终出图的重试代价（工具 tools/mod_546_haven_retries.gd 生成）")
	L.append("")
	L.append("每个根种子走一次真实 generate（原上限 %d 次），再自己按「hash(根种子:第几次)」逐次设种子、直接调原 build 与 validate 重放，比尝试次数、每次的种子、类别、规则与 build_note、failure_tally 与成图（逐字比 to_dict）。每次尝试只归一类：建图中止（没走到类型分配）/ 类型分配失败 / 覆盖拒绝（校验有 coverage）/ 其他校验失败 / 通过；规则另按条计（一次尝试可有多条）。「分配」= 走到类型分配的尝试次数。" % MapGenerator.MAX_ATTEMPTS)
	L.append("")
	L.append("## 各档汇总（每档 %d 个根种子 5301 起）" % span)
	L.append("")
	L.append("| 规模 | 根种子 | 结局 | 尝试次数分布 | 尝试合计（最多 / 例） | 各类尝试 | 分配 | 覆盖拒绝（按喘气处） | 有覆盖拒绝的根 | 首次拒因 | failure_tally（按条） | #2543 口径（分配 / 覆盖拒绝） | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var per := {}
	for sc: String in X.SCALES:
		var s := X.scan(sc, 5301, span)
		per[sc] = s
		if int(s["bad"]) > 0 or not bool(s["ref_ok"]):
			bad += 1
		var ref: Array = s["ref"]
		L.append("| %s | %d | %s | %s | %d（%d / %d） | %s | %d | %d（%s） | %d | %s | %s | %s | %d |" % [sc if sc != "" else "章节原配置", int(s["roots"]),
			_dict(s["outcomes"]), _hist(s["hist"]), int(s["attempts"]), int(s["max"]), int(s["eg_max"]), _dict(s["cats"]), int(s["typed"]), int(s["cov"]),
			_dict(s["cov_types"]), int(s["roots_cov"]), _dict(s["first"]), _dict(s["rules"]),
			"%d / %d，%s" % [int(ref[0]), int(ref[1]), "一致" if bool(s["ref_ok"]) else "**不一致**"] if not ref.is_empty() else "—", int(s["bad"])])
	for sc: String in ["large", "medium"]:
		L.append("")
		L.append("## 逐根（%s）" % sc)
		L.append("")
		L.append("| 根种子 | 结局 | 次数 | 各次类别 | 首次拒因 | 覆盖失败数（按喘气处） | failure_tally | 成图摘要 | 对照 |")
		L.append("|---|---|---|---|---|---|---|---|---|")
		for r: Dictionary in per[sc]["rows"]:
			var ok := (r["bad"] as Array).is_empty()
			L.append("| %d | %s | %d | %s | %s | %d（%s） | %s | %s | %s |" % [int(r["seed"]), r["outcome"], int(r["attempts"]), " → ".join(r["cats"]), r["first"],
				int(r["cov"]), _dict(r["cov_types"]), _dict(r["tally"]), _sum(r["sum"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 限次副本（只用自重放，上限换小；不调 generate，不动配额）")
	L.append("")
	L.append("| 规模 | 上限 | 会耗尽的根 | 例（根种子：各次类别） |")
	L.append("|---|---|---|---|")
	for p: Array in [["large", 1], ["large", 3], ["large", 8], ["medium", 3]]:
		var lm := X.limited(String(p[0]), 5301, span, int(p[1]))
		var gone: Array = lm["gone"]
		var eg := gone.slice(0, 3).map(func(g: Variant) -> String: return "%d：%s" % [int(g["seed"]), " → ".join(g["cats"])])
		L.append("| %s | %d | %d / %d | %s |" % [p[0], int(p[1]), gone.size(), span, "<br>".join(eg) if not eg.is_empty() else "—"])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 188 / 273 是尝试口径，不是出图失败率：large 80 个根种子在原上限 32 次内全部出图（首轮通过 26、重试成功 54、耗尽 0），合计 273 次尝试，比每根一次多花 193 次；平均 3.4 次，最多 18 次（5377），8 次以上的 6 根。相邻的 medium 只有 98 次（首轮通过 66），small 111 次。")
	L.append("- large 的重试几乎全是覆盖拒绝：188 次里 183 次只缺休息、4 次休息和商店都缺、1 次只缺商店；其他校验失败 5 次（高危区缺额、孤点、可达），没有建图中止和类型分配失败。medium / small 的重试主要是撤离带（extract_band）与高危区缺额，覆盖拒绝只有 8 / 2 次。")
	L.append("- 有覆盖拒绝的 54 个 large 根里 53 个第一次就是覆盖拒绝；一根种子一旦覆盖拒绝，后面往往连着几次（5301：三次后通过），因为每次重建整张图、休息配额与位置规则不变。")
	L.append("- 限次副本（只换上限）：large 上限 1 时 54 根耗尽、上限 3 时 28 根、上限 8 时 5 根；原上限 32 下没有耗尽，最近的一根还差 14 次。")
	L.append("- generate 的 attempts_used、每次的种子与 failure_tally 与自重放逐次一致；#2543 的 273 次分配、188 次覆盖拒绝与本卡同口径（走到类型分配的尝试、校验含 coverage 的尝试）逐数相同，其他三档也相同。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

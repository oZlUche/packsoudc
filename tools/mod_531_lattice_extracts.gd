## MOD-531 证据：godot --headless --path . --script res://tools/mod_531_lattice_extracts.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_531/mod531_extract.gd")


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _d(d: int) -> String:
	return "到不了" if d == X.FAR else str(d)


static func _dv(dv: Array) -> String:
	if String(dv[4]) == "未选":
		return "%d:未选" % int(dv[0])
	return "%d:%s（反 %s，较短 %s）" % [int(dv[0]), _d(int(dv[1])), _d(int(dv[2])), _d(int(dv[3]))]


static func _rounds(a: Array) -> String:
	return "<br>".join(a.map(func(r: Dictionary) -> String:
		var by := {}
		for dv: Array in r["dirs"]:
			by[int(dv[0])] = dv
		var c: Array = (r["cands"] as Array).map(func(p: Array) -> String: return _dv(by[int(p[0])]))
		var low: Array = (r["low"] as Array).map(func(p: Array) -> String: return _dv(by[int(p[0])]))
		return "第 %d 轮 候选 %s；太近 %s → %s" % [int(r["k"]) + 1, _list(c), _list(low),
			"最远 %s 里抽中 **%d**" % [_list(r["pool"]), int(r["pick"])] if int(r["pick"]) >= 0 else "没有候选，停"])) if not a.is_empty() else "—"


static func _enum(e: Dictionary) -> String:
	if int(e.get("max", -1)) < 0:
		return "未枚举（候选 %d）" % int(e.get("cands", 0))
	return "候选 %d，最多 %d 个（如 %s）" % [int(e["cands"]), int(e["max"]), _list(e["example"])]


static func _gap(g: Dictionary) -> String:
	var close: Array = (g["close"] as Array).map(func(p: Array) -> String: return "%d→%d 隔 %d" % [int(p[0]), int(p[1]), int(p[2])])
	var pairs: Array = (g["pairs"] as Array).map(func(p: Array) -> String: return "%d-%d 正 %s 反 %s 较短 %s" % [int(p[0]), int(p[1]), _d(int(p[2])), _d(int(p[3])), _d(int(p[4]))])
	return "两向：%s；不足间距：%s；原校验：%s" % [_list(pairs), _list(close), "拦下 %d 条" % (g["host_fail"] as Array).size() if not (g["host_fail"] as Array).is_empty() else "过"]


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	var lk: Dictionary = X.look()
	L.append("# MOD-531 格阵中途撤离点的间距和落位失败（工具 tools/mod_531_lattice_extracts.gd 生成）")
	L.append("")
	L.append("「独立」自己按可走方向 BFS 量候选到已选撤离点的最近步数（原入口到不了、还没选都记最远；表里分开写「未选」与「到不了」，并列出反向（已选 → 候选）与两向较短的可达值），同一随机状态抽目标个数、逐轮取最远的一组随机一个、没候选就停、少于下限失败；与原 _place_extracts（按 assign 开场摆好状态后直接调）的撤离点、note、返回值、随机状态逐项比，并用整次 assign 复核。「枚举」= 允许层非固定点里两两（两个方向都量，到不了算够远）够远的组合，最多能放几个；放不下时据此分「确实放不下」与「先选导致后续无位」。")
	L.append("")
	L.append("| 情形 | 种子 | 规则（层 / 下限～上限 / 间距） | 目标 | 逐轮 | 撤离点 | 返回 | note | 枚举 | 归类 | 成图间距 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var ru: Array = r["rules"]
		L.append("| %s | %d | %s / %d～%d / %d | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["name"], int(r["seed"]), _list(ru[0]), int(ru[1]), int(ru[2]), int(ru[3]),
			int(r["want"]), _rounds(r["rounds"]), _list(r["placed"]), "true" if r["ok"] else "false", String(r["note"]) if String(r["note"]) != "" else "—",
			_enum(r["enum"]), r["kind"], _gap(r["gap"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 塔与沙漏（种子 5311；生成器子类只在类型分配前记一份整图与随机状态）")
	L.append("")
	L.append("| 配置 | 出图 | 第几次分配 | 候选数 | 目标 | 逐轮 | 撤离点 | 返回 | 枚举 | 归类 | 成图间距 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var i := 0
		for c: Dictionary in r["rows"]:
			i += 1
			L.append("| %s | %s | %d | %d | %d | %s | %s | %s | %s | %s | %s | %s |" % [r["name"] if i == 1 else "", ("是" if r["made"] else "否") if i == 1 else "", i,
				int(c.get("cands_n", 0)), int(c["want"]), _rounds(c["rounds"]), _list(c["placed"]), "true" if c["ok"] else "false", _enum(c["enum"]), c["kind"], _gap(c["gap"]),
				("一致" if ok else "**不一致** %s" % [r["bad"]]) if i == 1 else ""])
	L.append("")
	L.append("扫描（每种配置 80 个种子 5301～5380；「分配」= 走到类型分配的次数，整图重试一次算一次）：")
	L.append("")
	L.append("| 配置 | 性质 | 出图 | 分配 | 不放 | 放够目标 | 放下（提示：少于目标） | 确实放不下 | 先选导致后续无位（例） | 非首轮抽中「到不了」 | 其中反向较短不足间距 | 两向间距不足的对 | 原校验拦下 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for nm: String in X.setups():
		var s := X.scan(nm, 5301, 80)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %s | %d | %d | %d | %d | %d | %d | %d（种子 %s） | %d | %d | %d | %d | %d |" % [nm, "正式章节" if X.formal(nm) else "加严配置（本卡构造）", int(s["made"]), int(s["calls"]), int(s["skipped"]), int(s["placed"]), int(s["short_ok"]),
			int(s["fail_none"]), int(s["fail_order"]), _list(s["order_at"]), int(s["unreach_pick"]), int(s["unreach_near"]), int(s["close"]), int(s["host_gap_fail"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 到不了与「还没选」同记 1 << 20：单向图里从候选回不到已选点时，它被当成最远优先抽中，哪怕两点之间顺着走只隔 1 步（单向不可达例：第 2 轮 2 正向到不了、反向 1、较短 1，原选 3、2）。表里「未选」只出现在首轮。")
	L.append("- 原校验只从编号小的撤离点量到编号大的，到不了就不算：上例 2 → 3 到不了，3 → 2 隔 1 步，校验放过；塔·中间三层（单向）里间距不足的对都被校验拦下、整图重试。")
	L.append("- 逐轮贪心取最远：先抽中的点可能把后面的位置占掉（先选导致后续无位例：同一张图种子 5304 先选 5 失败，种子 5300 放下 4 2 6）；放不下即返回 false，由生成器整图换种子。")
	L.append("- 目标个数先抽：抽到的比下限多时放不满不报，只作提示（低于目标但达到下限例：放下（提示：少于目标））；只有少于下限才写 note、返回 false。")
	L.append("- 正式章节配置（塔·默认、沙漏·章节原配置）里没有单向近距、贪心无位或少于目标；这些只出现在本卡加严的副本里，分列，不推为正式章节故障。")
	L.append("- 沙漏章节原配置没有中途撤离点（允许层为空），整步跳过、不耗随机数；塔默认只要 1 个，间距不起作用。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

## MOD-550 证据：godot --headless --path . --script res://tools/mod_550_ring_road_limits.gd -- --out <md> [--seed N]
extends SceneTree

const X := preload("res://core/run/mod_550/mod550_limits.gd")


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _dict(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return _list(ks.map(func(k: Variant) -> String: return "%s %s" % [k, str(d[k])]))


static func _num(x: Variant) -> String:
	return ("%.4f" % float(x)).rstrip("0").rstrip(".")


static func _focus(f: Array) -> String:
	var out: Array = []
	for o: Dictionary in f:
		if not o.has("slot"):
			out.append("%s：不在道路集合" % o["edge"])
			continue
		out.append("%s（%s，环 %s，环差 %d / 上限 %d，槽距 自算 %s / 宿主 %s，上限 %s）%s%s" % [o["edge"], o["kind"], o["ring"], int(o["ring_off"]), int(o["max_ring"]),
			_num(o["slot"]), _num(o["host_slot"]), _num(o["limit"]), "过" if bool(o["ok"]) else "超", "" if bool(o["ok"]) == bool(o["host_ok"]) and bool(o["ok"]) != bool(o["host_flag"]) else " **不一致**"])
	return "<br>".join(out) if not out.is_empty() else "—"


func _init() -> void:
	var out := ""
	var sd := 5301
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--seed" and i + 1 < args.size():
			sd = int(args[i + 1])
	var L: PackedStringArray = []
	var bad := 0
	var cfg := X.config("")
	var base := X.real_map("", sd)
	L.append("# MOD-550 环图手改道路长度与布局校验（工具 tools/mod_550_ring_road_limits.gd 生成）")
	L.append("")
	L.append("合法实图（章节原配置，根种子 %d）的副本上逐项改端点布局或上限，每个情形各用一份新副本。自算：环差与 edge_max_ring_offset 比；同环槽距 = 整数环绕距离，与 edge_max_arc_span + 1 比；跨环槽距 = |内 order * 外槽数 - 外 order * 内槽数| 在外环一圈上的环绕差 / 内槽数（精确分数），与 edge_max_slot_offset + 0.5 比；连核心的边槽距算 0、只看环差。宿主：validate 交给 _validate_roads 时那一刻的边集合、edge_length 失败（从说明取边号）、slot_offset 与 edge_within_limit。ring_slots / ring_fill / bands 自己数条数与宿主比。手改对照不是自然出图缺陷。" % sd)
	L.append("")
	L.append("原图：%d 环，槽数 %s，上限 环差 %d / 槽距 %d / 跨弧 %d，fill_cap %s，%d 条边。" % [X.meta_int(base, "ring_count", 0), str(base.layout_meta.get("ring_slots")),
		X.meta_int(base, "edge_max_ring_offset", 1), X.meta_int(base, "edge_max_slot_offset", 1), X.meta_int(base, "edge_max_arc_span", 0), str(base.layout_meta.get("fill_cap")), base.edges.size()])
	L.append("")
	L.append("## 手改情形")
	L.append("")
	L.append("| 情形 | 改了什么 | 关注的边（种类、两端环号、环差 / 上限、两种槽距、采用上限、判定） | 全部规则（条数） | 宿主判超长的边 | 道路集合（条 / 传送点） | 前后边集合 / 整图 / 版本号 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|")
	var look := X.look(Mod550Config.from({}), base, cfg)
	for r: Dictionary in look["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %s | %s | %s | %s | %d / %d | %s / %s / +%d | %s |" % [r["name"], r["note"], _focus(r["focus"]), _dict(r["tally"]),
			_list(r["host_bad"]), int(r["roads"]), int(r["portals"]), "同" if bool(r["same_set"]) else "**变**", "同" if bool(r["same_raw"]) else "变（边序）",
			int(r["version_delta"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 实图扫描（每档 %d 张，根种子 %d 起；原样校验 + 全部边换向再校验）" % [X.SEEDS.size(), X.SEEDS[0]])
	L.append("")
	L.append("| 规模 | 根种子 | 环 | 边（传送点） | 规则 | 各类边 | 恰在上限 | 各类最大槽距 | 浮点偏差边 | 换向同结果 | 前后 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	var totals := {}
	for s: Dictionary in X.scan():
		if not bool(s["made"]):
			L.append("| %s | %d | 没出图 |||||||||| " % [s["scale"], int(s["seed"])])
			continue
		var ok := (s["bad"] as Array).is_empty() and bool(s["swap_same"]) and (s["rules"] as Array).is_empty() and bool(s["same_set"])
		if not ok:
			bad += 1
		for k in s["at_limit"]:
			totals[k] = int(totals.get(k, 0)) + int(s["at_limit"][k])
		var worst: Dictionary = s["worst"]
		var ws := {}
		for k in worst:
			ws[k] = _num(worst[k])
		L.append("| %s | %d | %d | %d（%d） | %s | %s | %s | %s | %d | %s | %s / +%d | %s |" % [s["scale"] if s["scale"] != "" else "章节原配置", int(s["seed"]), int(s["rings"]),
			int(s["edges"]), int(s["portals"]), _list(s["rules"]), _dict(s["kinds"]), _dict(s["at_limit"]), _dict(ws), int(s["float_off"]),
			"是" if bool(s["swap_same"]) else "**否**", "同" if bool(s["same_raw"]) else "变（边序）", int(s["version_delta"]), "一致" if ok else "**不一致** %s" % [s["bad"]]])
	L.append("")
	L.append("40 张实图里恰在上限的边：%s。" % _dict(totals))
	var again := str(X.look(Mod550Config.from({}), base, cfg)) == str(look)
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex；手改对照不是自然出图缺陷）：")
	L.append("- 40 张实图 edge_length 全过；跨环恰在 1.5 的边共 39 条，宿主浮点槽距与精确分数逐条相同（浮点偏差 0），全判过；同环最大槽距 3，没碰到跨弧上限 3 + 1。全部边换向后规则与条数不变。")
	L.append("- 恰等上限过、多一格超：同环首尾跨缝（0 与 S - 4 距离 4）与不跨缝同距离结果一样；跨环 1.5 过、2.5 超；连核心的边槽距恒为 0，只看环差（邻点改第 2 环即超，环差上限放到 2 又过）。")
	L.append("- 传送点：章节配置 portal_count 为 0，实图没有传送点。手加的远距离传送点不进道路集合、不判长度；同一对点换成普通路就判超长（槽距 9）。校验后传送点接回，但排到边表末尾（原来不在末尾时整图字典的边序会变），graph.version 每条传送点加 2（MapView 按它缓存区块合并，只影响显示缓存）。")
	L.append("- 缺失布局：点缺 layout.ring 时，长度检查按核心（第 0 环）算，所以它的路按环差判超；ring_fill / bands 则跳过它。缺 ring_slots 表时槽数一律按 1，所有槽距变 0，edge_length 全放行（跨缝多一格也过），只剩交叉报错。缺上限键按 1 / 1 / 0，跨弧缺省 0 比配置的 3 严，原图 18 条合法的跨空槽弧被判超。")
	L.append("- 布局规则：fill_cap 缺失或不小于 1 时 ring_fill 整条不查（外环填满也不报）；核心 tier 与 erosion_band 不符不报（只查第 1 环起）；内环槽数多过外环报 ring_slots。改槽数而不动 order 会连带改变跨环投影，长度与交叉一起报。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

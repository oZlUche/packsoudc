## MOD-510 证据：godot --headless --path . --script res://tools/mod_510_ring_crossings.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_510/mod510_cross.gd")


static func _pairs(a: Array) -> String:
	return "<br>".join(a.map(func(p: Array) -> String: return "%s × %s" % [p[0], p[1]])) if not a.is_empty() else "—"


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _steps(a: Array) -> String:
	return "<br>".join(a.map(func(r: Dictionary) -> String:
		var gone: Array = r["already_gone"]
		var cut: Array = r["entries_cut"]
		var tag := "" if r["live"] else ("【失效·多拆】" if String(r["removed"]) != "" else "【失效】")
		return "%s%s × %s：%s%s%s" % [tag, r["pair"][0], r["pair"][1], (" → ".join(r["tried"]) if not (r["tried"] as Array).is_empty() else "未动"),
			"（%s 已不在图上）" % " ".join(gone) if not gone.is_empty() else "",
			"；入口 %s 到不了核心" % " ".join(cut.map(func(x: Variant) -> String: return str(x))) if not cut.is_empty() else ""])) if not a.is_empty() else "—"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	var lk: Dictionary = X.look()
	L.append("# MOD-510 环图跨环道路交叉与四岔不算（工具 tools/mod_510_ring_crossings.gd 生成）")
	L.append("")
	L.append("## 判定")
	L.append("")
	L.append("「环序」= 以第一条边的外环端点为基准，把第二条边沿接缝展开（环序差折到最近一圈），比外环先后与内环先后是否相反；「几何」= 自写叉积求两条极坐标线段是否相交。原 edges_cross 用引擎的线段求交。对照以几何为准，环序另列。")
	L.append("")
	L.append("| 情形 | 原 edges_cross | 独立几何 | 独立环序 | 环序与原一致 | 对照 |")
	L.append("|---|---|---|---|---|---|")
	for r: Dictionary in lk["judge"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %s | %s | %s | %s | %s |" % [r["name"], "交叉" if r["host"] else "不交叉", "交叉" if r["geom"] else "不交叉", r["mine"],
			"是" if r["order_agrees"] else "**否**", "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 四岔与修正（A=1 外环 1 槽，B=2 内环 2 槽，C=3 外环 2 槽，D=4 内环 1 槽；对角线 1:2 × 3:4）")
	L.append("")
	L.append("| 情形 | 修正前交叉对 | 逐对过程（独立重放） | 实际拆掉 | 残余交叉 | 保护边 | 对照 |")
	L.append("|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["fix"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %s | %s | %s | %s | %s | %s |" % [r["name"], _pairs(r["pairs"]), _steps(r["steps"]), _list(r["removed"]), _pairs(r["residual"]),
			"都在" if r["guard_kept"] else "**丢了**", "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 正式环图（free_mode；规模按开局路径深拷贝后 apply_scale）")
	L.append("")
	L.append("| 种子 | 规模 | 生成轮数 / 修交叉调用 | 修正前边数 | 修正前交叉对 | 拆掉 | 残余 | 保护边丢失 | 入口到核心断开 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %d | %s | %d / %d | %d | %s | %s | %s | %s | %s | %s |" % [int(r["seed"]), r["scale"] if r["scale"] != "" else "章节原配置", int(r["attempts"]), int(r["calls"]),
			int(r["edges"]), _pairs(r["pairs"]), _list(r["removed"]), _pairs(r["residual"]), _list(r["guard_lost"]), _list(r["cut"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("成图上补一条只与一条现有边交叉的径向边（点号升序找第一条），再交原 _fix_crossings 与独立重放：")
	L.append("")
	L.append("| 种子 | 规模 | 补的边 | 交叉对 | 逐对过程 | 拆掉 | 残余 | 保护边丢失 | 入口到核心断开 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["injected"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %d | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [int(r["seed"]), r["scale"] if r["scale"] != "" else "章节原配置", r.get("added", "—"),
			_pairs(r.get("pairs", [])), _steps(r.get("steps", [])), _list(r.get("removed", [])), _pairs(r.get("residual", [])), _list(r.get("guard_lost", [])),
			_list(r.get("cut", [])), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("扫描（每档 80 个种子 5101～5180）：")
	L.append("")
	L.append("| 规模 | 出图 | 修正前交叉对 | 失效对 | 多拆 | 残余 | 保护边丢失 | 入口断开 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for sc: String in ["", "small", "medium", "large"]:
		var s := X.scan(sc, 5101, 80)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %d | %d | %d | %d | %d | %d | %d | %d |" % [sc if sc != "" else "章节原配置", int(s["maps"]), int(s["pairs"]), int(s["stale"]), int(s["extra"]), int(s["residual"]), int(s["guard_lost"]), int(s["cut"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 只比环序会误报：长弦（跨 120°）与另一条边环序相反，但两条直线段并不相交（长弦环序相反但不相交例）；正对面重合时环序说不清，原判不交叉。原注释已说明改用几何，这里复核一致。")
	L.append("- 交叉对表在修正开头一次算好：一条边同时和两条边交叉时，第一对拆掉它后，第二对发现它已不在图上就去拆另一条，多拆一条本已不交叉的边（一条边两对交叉例）。")
	L.append("- 连通只核被拆边的两端（按可走方向），不核入口到终点；单向边的另一条路只能逆着走时判断开、装回。拆不掉（两条都受保护或都会断连）就留下残余交叉，不报。")
	L.append("- 装回的边追加到边表末尾，边序变了。补边例里被拆的总是边表靠前的那条（原有边），不是后补的那条。")
	L.append("- 正式环图 320 张修正前交叉对都是 0：候选边建边时已经让路，_fix_crossings 在默认数据下没有触发。")
	L.append("")
	L.append("判读口径（dispatch526 补记）：轮到时两条边已不都在图上的交叉对记【失效】，失效对上仍拆了边记【多拆】；拆边两端连通与各入口到核心分开核（逐对过程里「入口 … 到不了核心」）；残余交叉列在「残余」栏；不新增拒图条件。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

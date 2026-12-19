## MOD-503 证据：godot --headless --path . --script res://tools/mod_503_lattice_adjacency.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_503/mod503_adjacency.gd")


static func _types(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return " ".join(ks.map(func(k: Variant) -> String: return "%d %s" % [int(k), d[k]]))


static func _edges(a: Array) -> String:
	return " ".join(a.map(func(e: Array) -> String: return "%d-%d" % [int(e[0]), int(e[1])])) if not a.is_empty() else "—"


static func _q(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return " ".join(ks.map(func(k: Variant) -> String: return "%s×%d" % [k, int(d[k])])) if not ks.is_empty() else "—"


static func _steps(a: Array) -> String:
	return "；".join(a.map(func(s: Dictionary) -> String:
		if int(s["pick"]) < 0:
			return "轮%d %d-%d 两端固定跳过" % [s["round"], s["edge"][0], s["edge"][1]]
		return "轮%d %d-%d 改 %d 试 %s → %s%s" % [s["round"], s["edge"][0], s["edge"][1], s["pick"], "/".join(s["tried"]), s["to"], "" if s["ok"] else "（仍冲突）"])) if not a.is_empty() else "—"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-503 格阵节点禁邻规则与实际改型（工具 tools/mod_503_lattice_adjacency.gd 生成）")
	L.append("")
	L.append("「独立」自己按无序类型对扫边表、自己洗牌同种子重放改型；「原入口」直接跑 LatticeTypeAssigner._enforce_adjacency（固定点、配额、覆盖作为输入，不重跑）。最后交 LatticeTypeRules.validate。")
	L.append("")
	L.append("| 情形 | 禁邻对 | 改前 | 冲突边 | 改型过程（独立重放） | 改后 | 已解决 | 残留 | 配额前 → 后 | 最终校验 | 存读 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	var lk: Dictionary = X.look()
	for r: Dictionary in lk["rows"]:
		var s := X.scene(String(r["name"]))
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s → %s | %s | %s | %s |" % [r["name"], str(s["pairs"]), _types(r["before"]), _edges(r["conflicts"]), _steps(r["steps"]),
			_types(r["after"]), _edges(r["resolved"]), _edges(r["residual"]), _q(r["quota_before"]), _q(r["quota_after"]),
			"通过" if r["valid"] else "<br>".join(r["fails"]), "一致" if r["reload_same"] else "不同", "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 正式沙漏图")
	L.append("")
	L.append("| 种子 | 固定点 | 生成后禁邻残留 / 校验 | 注入同型精英的点 | 改型过程 | 已解决 | 残留 | 配额前 → 后 | 改后校验 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %d | %d 个，类型都对 | %s / %s | %s | %s | %s | %s | %s → %s | %s | %s |" % [int(r["seed"]), int(r.get("fixed_count", 0)), _edges(r.get("gen_residual", [])), "通过" if r.get("gen_valid", false) else "未过",
			str(r.get("injected", [])), _steps(r.get("steps", [])), _edges(r.get("resolved", [])), _edges(r.get("residual", [])), _q(r.get("quota_before", {})), _q(r.get("quota_after", {})),
			"通过" if r.get("valid", false) else "<br>".join(r.get("fails", [])), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 所有候选都冲突时，点停在最后试的那个候选上（不还原原类型），冲突边仍残留，类型分配照常返回成功，只有最终校验能发现。")
	L.append("- 候选合法性只看这个点顺向能到的邻居：单向边终点端的点被改成仍与起点冲突的类型也算合法，三轮每轮都「改了」同一点，残留到校验。")
	L.append("- 改型不查配额：精英改成自由类型后这一层的精英可能低于配额下限（改型后配额不足例），同样只在最终校验报出。")
	L.append("- 禁邻对按无序比，反写的对照样生效。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

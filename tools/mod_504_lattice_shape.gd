## MOD-504 证据：godot --headless --path . --script res://tools/mod_504_lattice_shape.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_504/mod504_shape.gd")


static func _rcs(a: Array) -> String:
	return " ".join(a.map(func(rc: Array) -> String: return "(%d,%d)" % [int(rc[0]), int(rc[1])])) if not a.is_empty() else "—"


static func _probs(a: Array) -> String:
	return "<br>".join(a.map(func(p: Array) -> String: return "%s：%s" % [p[0], p[1]])) if not a.is_empty() else "—"


static func _extras(a: Array) -> String:
	return "<br>".join(a.map(func(x: Array) -> String: return "(%d,%d) %s %s" % [int(x[0]), int(x[1]), x[2], x[3]])) if not a.is_empty() else "—"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-504 格阵形状预检与双端目标落位（工具 tools/mod_504_lattice_shape.gd 生成）")
	L.append("")
	L.append("隔离形状：5 层 × 5 列全填，规则表配额 / 覆盖 / 撤离层都空；各情形只改一处。「独立全部问题」按原预检的先后自己列全；「预检没查的」是原预检放过、到铺点或校验才露出（或一直不露）的问题。预检过了的用隔离生成器（形状直接给，种子 5041）单轮 build，再自己推入口 / 终点 / 额外点对照，并同种子复跑一次。")
	L.append("")
	L.append("| 情形 | 原预检（第一条） | 独立全部问题 | 预检没查的 | 铺点说明 | 入口 (层,列) | 终点 (层,列) / 类型 | 额外点 | 最终校验 | 复跑 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|")
	var lk: Dictionary = X.look()
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var built := r.has("entries")
		L.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["name"], r["pre"] if r["pre"] != "" else "过", _probs(r["mine"]), _probs(r["late"]),
			r["build_note"] if r["build_note"] != "" else ("铺好" if built else "—"),
			_rcs(r.get("entries", [])), "%s / %s" % [_rcs(r.get("goals", [])), " ".join(r.get("goal_types", []))] if built else "—",
			_extras(r.get("extras", [])), ("通过" if (r["fails"] as Array).is_empty() else "<br>".join(r["fails"])) if built else "—",
			("一致" if r.get("rerun_same", false) else "不同") if built else "—", "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 正式沙漏图（形状由原生成器按章节配置算，不重推层宽与规模）")
	L.append("")
	L.append("| 种子 | 双端 | 层数 | 预检没查的 | 入口 (层,列) | 终点 (层,列) | 额外点 | 生成轮数 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %d | %s | %d | %s | %s | %s | %s | %d | %s |" % [int(r["seed"]), "是" if r.get("two_sided", false) else "否", int(r.get("rows", 0)), _probs(r.get("late", [])),
			_rcs(r.get("entries", [])), _rcs(r.get("goals", [])), _extras(r.get("extras", [])), int(r.get("attempts", 0)), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 原预检只回第一条问题，同一形状有多处毛病时要改一处跑一次才看到下一处（多处问题例）。")
	L.append("- 双端时末行全是目标、没有出生位，预检不查（预检只查首行余位），到铺点才以「第 N 层除了终点没地方放出生点」失败。")
	L.append("- 首行目标的类型预检不查：写成认不得的类型（dragon）照样铺成该类型的点，最终校验也通过。")
	L.append("- 首末行同一列写了不同类型时，首行那个点的类型按列取末行的（层元数据按列记一次，同列首行不再记），首行写的类型丢掉且不报。")
	L.append("- 额外点的列预检不查：在网格宽之外照样铺下并连边；格子已占时静默跳过，不报。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

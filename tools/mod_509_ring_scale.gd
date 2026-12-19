## MOD-509 证据：godot --headless --path . --script res://tools/mod_509_ring_scale.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_509/mod509_switch.gd")


static func _st(d: Dictionary) -> String:
	return "环 %d · 出发 %d · 片数 %d · 软上限 %d · 撤离间距 %d%s" % [int(d["rings"]), int(d["entry"]), int(d["zone"]), int(d["soft"]), int(d["gap"]), "" if d["spec"] else " · 无 zone_spec"]


static func _rd(d: Dictionary) -> String:
	return "%s · 出发 %d · 片数 %d~%d · 软上限 %d · 间距 %d" % [d["scale"] if d["scale"] != "" else "无规模", int(d["entries"]), int(d["zone_range"][0]), int(d["zone_range"][1]), int(d["soft_cap"]), int(d["gap"])]


static func _gen(g: Dictionary) -> String:
	var r: Dictionary = g["reads"]
	var keys := ["entries", "zone_range", "soft_cap", "gap"]
	var parts: Array = []
	for k: String in keys:
		parts.append("%s %s" % [k, str(r[k]) if r.has(k) else "未读"])
	var tail := "出图：出发 %d、高危区 %d" % [int(g["entries"]), int(g["zones"])] if g["built"] else "未出图（%s）" % g["note"]
	return " · ".join(parts) + "<br>" + tail


static func _kinds(k: Dictionary) -> String:
	return " · ".join(["entry", "zone", "soft"].map(func(f: String) -> String: return "%s %s" % [f, k[f]]))


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-509 环图规模切换与出发点、高危区约束（工具 tools/mod_509_ring_scale.gd 生成）")
	L.append("")
	L.append("底子：free_mode 章节环图配置的深拷贝（6 环，规模表 小型 4~5 / 中型 6~8 / 大型 9~12），按情形改初值与规模表；每一步在上一步结果的深拷贝上 apply_scale，原配置逐项核不变。「写回」= apply_scale 之后配置里的字段；「读数」= effective_* / zone_count_range 按 scale()（当前环数第一个覆盖的规模）再夹的值；「生成器读到」= 隔离记录配置交原 RingMapGenerator.build（种子 5091）时第一次读到的值。各环节点数不重算（MOD-499）。")
	L.append("")
	L.append("字段状态：保留 = 等于初值；本轮夹取 = 初值在这一步规模范围外、被夹到边上；历史截断 = 初值在这一步范围内、但已被前面某一步夹走；自动 = -1 不写回。读时夹取 = 读数与写回值不同。")
	L.append("")
	L.append("| 情形 | 步 | 换到 (编号, 环数) | 写回 | 改了的字段 | 字段状态 | 读数（规模按环数） | 读时夹取 | 生成器读到 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	var lk: Dictionary = X.look()
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var i := 0
		for x: Dictionary in r["rows"]:
			i += 1
			var to := "不换" if x["id"] == "" else ("%s, %d%s" % [x["id"], int(x["rc"]), "" if x["found"] else "（编号找不到，不动）"])
			L.append("| %s | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["name"] if i == 1 else "", i, to, _st(x["state"]),
				" ".join(x["changed"]) if not (x["changed"] as Array).is_empty() else "—", _kinds(x["kinds"]), _rd(x["read"]),
				" ".join(x["read_clamp"]) if not (x["read_clamp"] as Array).is_empty() else "—", _gen(x["gen"]),
				("一致" if ok else "**不一致** %s" % [r["bad"]]) if i == 1 else ""])
	L.append("")
	L.append("## 正式开局路径（MapSource.resolve(种子, 规模)：深拷章节配置，apply_scale(编号, 规模最小环数)）")
	L.append("")
	L.append("| 规模 | 种子 | 独立推算 | 图：环数 / 出发点 / 高危区（跳过） | 章节资产 | 对照 |")
	L.append("|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %d | %s | %s | 不变 | %s |" % [r["id"], int(r["seed"]), _rd(r["mine"]),
			"%d / %d / %d（%d）" % [int(r["rings"]), int(r["entries"]), int(r["zones"]), int(r["skipped"])] if r["made"] else "未出图：%s" % r["error"],
			"一致" if ok else "**不一致** %s" % [r["bad"]]])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 换规模按编号，读数按环数取第一个覆盖的规模：规模环数重叠时（小型 4~5 与 宽 5~8 都含 5 环），换到「宽」5 环后写回的出发点 5、片数 3、软上限 7 读出来变成小型的 3、1~1、4，撤离间距也取小型的 3，生成器实际按小型出图。")
	L.append("- 编号找不到时 apply_scale 静默不动，不报。")
	L.append("- 出发点数总会被写回夹取，片数和软上限只在显式（≥0）时写回夹取；来回切换后被夹走的显式值回不来（中小来回、小大来回、大中小大的「历史截断」），自动值（-1）不受影响。")
	L.append("- 显式撤离间距 extract_min_distance 换规模不夹、读数也不夹（显式覆盖越界例 10 照用）。")
	L.append("- 没有 zone_spec 时片数范围是 0~0，但软上限读数照给规模值（缺 zone_spec 例 5），只是生成器不读。")
	L.append("- 没有匹配规模时出发点读原值、片数 0、软上限 0、撤离间距 0；显式片数与软上限保留在配置里但读不出来。")
	L.append("- 开局路径只用规模最小环数（中型永远 6 环、大型 9 环）；章节资产因深拷贝不变。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

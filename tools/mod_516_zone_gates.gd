## MOD-516 证据：godot --headless --path . --script res://tools/mod_516_zone_gates.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_516/mod516_gates.gd")


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _rounds(a: Array) -> String:
	return "<br>".join(a.map(func(r: Dictionary) -> String:
		var parts: Array = []
		for i in (r["cands"] as Array).size():
			var d := int(r["dists"][i])
			parts.append("%d:%s" % [int(r["cands"][i]), ("—" if bool(r["first"]) else "走不到") if d == X.FAR else str(d)])
		var note := ""
		if bool(r["first"]):
			note = "（首口取小号）"
		elif bool(r["pick_unreach"]):
			note = "（区内走不到，单列）"
		elif (r["tied"] as Array).size() > 1:
			note = "（并列 %s 取小号）" % _list(r["tied"])
		return "%s → %d%s" % [" ".join(parts), int(r["pick"]), note])) if not a.is_empty() else "—"


static func _why(d: Dictionary) -> String:
	var ks: Array = d.keys()
	return " ".join(ks.map(func(k: Variant) -> String: return "%d %s" % [int(k), d[k]])) if not ks.is_empty() else "—"


static func _lanes(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return " ".join(ks.map(func(k: Variant) -> String: return "%d×%d" % [int(k), int(d[k])])) if not ks.is_empty() else "—"


static func _zone_row(prefix: String, z: Dictionary) -> String:
	return "%s | %d | %d / %d / %d | %s | %s | %s | %s | %s | %s | %s |" % [prefix, int(z["zone"]), int(z["size"]), int(z["cap"]), int(z["want"]), _lanes(z["lanes"]),
		_list(z["forced"]), _rounds(z["rounds"]), _why(z["why"]), _list(z["removed"]), _list(z["cut_between"]), _list(z["gates"])]


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	var lk: Dictionary = X.look()
	L.append("# MOD-516 高危区隔离时保留哪些道路（工具 tools/mod_516_zone_gates.gd 生成）")
	L.append("")
	L.append("「独立」在隔离前路网的副本上自己做一遍：两区之间不受保护的边先删；按区内端点归口（口×跨界边数）；带保护边的口必留；同一随机状态抽目标口数；逐轮按只走区内的路离已留口最近几步挑最远的（— = 还没有口；走不到 = 已有口但只走区内的路到不了，单列，不算「更远」）。与原 _isolate_zones 的路网、保护边、口表、随机状态逐项比。")
	L.append("")
	L.append("| 情形 | 区 | 点数 / 口数上限 / 抽到目标 | 候选口×跨界边 | 必留（保护边） | 逐轮候选:距离 → 选中 | 保留原因 | 删掉的跨界边 | 两区间直接删 | 本步口表 | 随机状态 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var i := 0
		for z: Dictionary in r["rows"]:
			i += 1
			L.append("| " + _zone_row(String(r["name"]) if i == 1 else "", z) + " %s | %s |" % ["一致" if r["rng_same"] else "不同", ("一致" if ok else "**不一致** %s" % [r["bad"]]) if i == 1 else ""])
	L.append("")
	L.append("## 正式环图（free_mode；规模按开局路径深拷贝后 apply_scale）")
	L.append("")
	L.append("| 种子 · 规模 | 区 | 点数 / 口数上限 / 抽到目标 | 候选口×跨界边 | 必留（保护边） | 逐轮候选:距离 → 选中 | 保留原因 | 删掉的跨界边 | 两区间直接删 | 本步口表 | 后续补边改了口表 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var i := 0
		for z: Dictionary in r["rows"]:
			i += 1
			var later: Dictionary = r["later"]
			var lt := "—"
			if later.has(int(z["zone"])):
				lt = "成图 %s" % _list(later[int(z["zone"])]["final"])
			L.append("| " + _zone_row("%d · %s" % [int(r["seed"]), r["scale"] if r["scale"] != "" else "章节原配置"] if i == 1 else "", z) + " %s | %s |" % [lt, ("一致" if ok else "**不一致** %s" % [r["bad"]]) if i == 1 else ""])
	L.append("")
	L.append("扫描（每档 80 个种子 5101～5180）：")
	L.append("")
	L.append("| 规模 | 出图 | 区 | 必留超过目标 | 非首轮等距并列（可达） | 有走不到候选的轮 | 因走不到而留的口 | 两区间直接删 | 后续补边改了口表的区 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for sc: String in ["", "small", "medium", "large"]:
		var s := X.scan(sc, 5101, 80)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [sc if sc != "" else "章节原配置", int(s["maps"]), int(s["zones"]), int(s["forced_over"]), int(s["ties"]), int(s["unreach_rounds"]), int(s["unreach_kept"]), int(s["cut_between"]), int(s["later"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 目标口数每区都抽一次随机数，空保留集或保护口已超目标时也照抽；保护口多于目标时全留（强制口超过目标例），口数可超过抽到的目标。")
	L.append("- 第一个备用口一律取号最小的（还没有口时都记大数）；之后等距并列也取号小的。")
	L.append("- 距离只沿区内的路量：区内走不到已留口的点原实现记大数并优先留下（区内走不到例）；按 dispatch526 口径单列为「区内走不到」，不据此判为分布更好；区外绕得过去不算（内部绕行例）。")
	L.append("- 一个口身上的跨界边全留或全删（一口多路例）；两区之间不受保护的边在先处理的那区里直接删，受保护的则两区各算一个必留口。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

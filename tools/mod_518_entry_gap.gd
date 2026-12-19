## MOD-518 证据：godot --headless --path . --script res://tools/mod_518_entry_gap.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_518/mod518_entries.gd")


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _tries(a: Array) -> String:
	return "<br>".join(a.map(func(r: Dictionary) -> String:
		return "%d → %s" % [int(r["start"]), _list(r["picked"]) if not (r["picked"] as Array).is_empty() else "失败"])) if not a.is_empty() else "—"


static func _gap(g: int) -> String:
	return "—" if g < 0 else str(g)


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	var lk: Dictionary = X.look()
	L.append("# MOD-518 外环空槽下出生点间距能否满足（工具 tools/mod_518_entry_gap.gd 生成）")
	L.append("")
	L.append("「独立」按同一随机状态自己做一遍：要几个 = 有效数夹进 [1, 已占槽数]；间距 = max(1, entry_min_gap)（只要 1 个为 0）；个数 × 间距 > 槽数直接放弃；抽起点下标，从它起轮流换起点；每个理想位置（起点 + round(槽数 / 个数 × i)）离已选都够远的已占槽里，jitter 之内随机挑，没有就挑最近的（并列取槽号小的）。与原 _choose_entries / _place_entries 的入口编号、build_note、随机状态逐项比。「全列」= 已占槽里两两环形距离 ≥ 间距的全部组合。合成槽表上槽号 s 的节点编号是 100 + s。")
	L.append("")
	L.append("| 情形 | 槽数 | 已占槽 | 配置数 → 要几个 | 间距 | 随机起点下标 | 各起点 → 所选 | 所选槽 | 入口编号 | 最小间距 | build_note | 全列解数（首组） | 有解却失败 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %d | %s | %d → %d | %d | %s | %s | %s | %s | %s | %s | %d（%s） | %s | %s |" % [r["name"], int(r["slots"]), _list(r["filled"]),
			int(r["count"]), int(r["want"]), int(r["gap"]), "—" if int(r["first"]) < 0 else str(r["first"]), _tries(r["tries"]), _list(r["picked"]),
			_list(r["ids"]), _gap(int(r["min_gap"])), String(r["note"]) if String(r["note"]) != "" else "—", int(r["solutions"]), _list(r["example"]),
			"**是**" if r["missed"] else "否", "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("最小槽表与种子（有解却失败）：8 槽，已占 0 1 7，要 2 个、间距 2，种子 4。唯一解 1 7；三个起点 0 / 1 / 7 的第一个理想位置附近（jitter 1）都随机挑到了 0，0 与 1、7 都只隔 1，第二个排不下。种子 1～199 里失败的：4 18 71 104 106 114 115 118 131 148 157 158 167 193。")
	L.append("")
	L.append("## 成图校验 _validate_entry_gap")
	L.append("")
	L.append("| 槽数 | 出生点槽 | 要求间距 | 独立最小间距 | 原校验 | 独立 | 对照 |")
	L.append("|---|---|---|---|---|---|---|")
	for v: Dictionary in lk["validate"]:
		var ok := (v["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %d | %s | %d | %s | %s | %s | %s |" % [int(v["slots"]), _list(v["orders"]), int(v["need"]), _gap(int(v["min_gap"])),
			"过" if v["host_ok"] else "entry_gap", "过" if v["my_ok"] else "不过", "一致" if ok else "**不一致**"])
	L.append("")
	L.append("## 小环全列（全部已占槽组合 × 个数 2～4 × 间距 1～4，个数 × 间距不超槽数；种子 1～8）")
	L.append("")
	L.append("| 槽数 | 槽表 | 有解 | 至少一个种子失败的有解槽表 | 8 个种子全失败 | 失败次数 / 运行次数 | 首个例子 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.sweep(4, 10, 8):
		if int(r["bad"]) > 0:
			bad += 1
		var ex := "—"
		if not (r["first"] as Array).is_empty():
			var f: Dictionary = r["first"][0]
			ex = "已占 %s，要 %d 间距 %d，种子 %d，解 %s" % [_list(f["filled"]), int(f["want"]), int(f["gap"]), int(f["seed"]), _list(f["example"])]
		L.append("| %d | %d | %d | %d | %d | %d / %d | %s | %d |" % [int(r["slots"]), int(r["tables"]), int(r["solvable"]), int(r["missed"]), int(r["always"]),
			int(r["missed_runs"]), int(r["runs"]), ex, int(r["bad"])])
	L.append("")
	L.append("## 正式环图（free_mode；规模按开局路径深拷贝后 apply_scale）")
	L.append("")
	L.append("| 种子 · 规模 | 第几次 | 槽数 | 已占槽 | 配置数 / 有效数 / 要几个 | 间距 | 随机起点下标 | 试了几个起点 | 所选槽 | 入口编号 | 最小间距 | build_note | 全列解数 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var i := 0
		for c: Dictionary in r["rows"]:
			i += 1
			L.append("| %s | %d | %d | %s | %d / %d / %d | %d | %d | %d | %s | %s | %s | %s | %d | %s |" % [
				"%d · %s" % [int(r["seed"]), r["scale"] if r["scale"] != "" else "章节原配置"] if i == 1 else "", i, int(c["slots"]), _list(c["filled"]),
				int(c["count"]), int(c["effective"]), int(c["want"]), int(c["gap"]), int(c["first"]), int(c["starts"]), _list(c["picked"]), _list(c["ids"]),
				_gap(int(c["min_gap"])), String(c["note"]) if String(c["note"]) != "" else "—", int(c["solutions"]),
				("一致" if ok else "**不一致** %s" % [r["bad"]]) if i == 1 else ""])
		L.append("| -> 成图入口 | | | %s | | | | | | | | | | |" % " ".join((r["mapping"] as Array).map(func(m: Dictionary) -> String:
			return "%d=第 %d 环第 %d 槽" % [int(m["id"]), int(m["ring"]), int(m["order"])])))
	L.append("")
	L.append("扫描（每档 80 个种子 5101～5180；「次」= _choose_entries 调用次数，整图重试一次调一次）：")
	L.append("")
	L.append("| 规模 | 图 | 出图 | 调用次数 | 换过起点 | 选不出 | 有解却失败 | 个数×间距超槽数 | 碎片凑不出 | 配置数被规模夹 | 已占槽少于有效数 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sc: String in ["", "small", "medium", "large"]:
		var s := X.scan(sc, 5101, 80)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [sc if sc != "" else "章节原配置", int(s["maps"]), int(s["made"]), int(s["calls"]),
			int(s["hopped"]), int(s["failed"]), int(s["missed"]), int(s["note_over"]), int(s["note_split"]), int(s["clamped"]), int(s["short"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 换起点只换「从哪个槽开始」，每个理想位置附近的随机挑选不回头重来：起点附近随机挑中一个把唯一解堵死的槽，就算这一轮失败（有解却失败例）。小环全列里 7 槽及以下没有这种情形，8 槽起出现，但没有一张有解槽表 8 个种子全失败。")
	L.append("- 已占槽少于有效数时，要几个直接夹到已占槽数，不记 build_note，成图校验也不查个数（请求多于实点例）。")
	L.append("- 只要 1 个时间距为 0，entry_min_gap 不起作用；_validate_entry_gap 少于 2 个入口直接跳过。")
	L.append("- 正式环图最外环已占槽隔一两个就有，扫描里出生点都在随机抽到的第一个起点排下（换过起点 0），没有选不出；整图重试（大型常见）时每次重新抽起点、重新挑。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

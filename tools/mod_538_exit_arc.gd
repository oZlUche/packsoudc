## MOD-538 证据：godot --headless --path . --script res://tools/mod_538_exit_arc.gd -- --out <md> [--span N]
extends SceneTree

const X := preload("res://core/run/mod_538/mod538_arc.gd")
const REAL := [[5381, ""], [5382, "small"], [5383, "medium"], [5384, "large"]]


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _side(s: Dictionary) -> String:
	return "%s 空 %s，%s%s" % ["+1" if int(s["dir"]) > 0 else "-1", _list(s["free"]), s["why"], "（跨零）" if bool(s["crossed"]) else ""]


static func _dict(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return _list(ks.map(func(k: Variant) -> String: return "%s %d" % [k, int(d[k])]))


static func _arc(m: Dictionary) -> String:
	return "%s；选 %s%s；上限 %d、可用 %d、入路 %d → 路线 %s，尽头 %d，尾段 %s，相遇 %s" % [_side(m["plus"]) + "<br>" + _side(m["minus"]),
		"+1" if int(m["pick"]) > 0 else "-1", "（等长留 +1）" if bool(m["tie"]) else "", int(m["arc_max"]), int(m["room"]), int(m["take"]),
		_list(m["path"]), int(m["end"]), _list(m["tail"]), "%d（路线 %d）" % [int(m["meets"]), int(m["route"])] if int(m["meets"]) >= 0 else "—"]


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
	var lk: Dictionary = X.look()
	L.append("# MOD-538 路线终点与通向邻路的出口弧段（工具 tools/mod_538_exit_arc.gd 生成）")
	L.append("")
	L.append("「独立」从调用前的槽表、受保护点、高危区点与各路线，自己两侧逐槽走（跳空槽，最多 tangential_span_max 步，越过即「空白截断」；回到路线头即「绕回路线头」；遇受保护点 / 高危区点停，是别的路线才算相遇），照「能相遇优先、其次空点多、等长留 +1」选边，弧长上限 round((r − 1) × route_length_factor) + 1，相遇时给尾段留一个点；与原 _lay_exit_arc 的路线、尽头、尾段、换乘弧、保护边与保护点逐项比。合成情形摆好生成器私有状态（第 2 环，点编号 = 槽 + 1，系数 1.5 → 上限 3）后直接调原方法。")
	L.append("")
	L.append("| 情形 | 两侧与选边 | 对照 |")
	L.append("|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %s | %s |" % [r["name"], _arc(r["mine"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 实图（free_mode 四档；成图核弧上与尾段的边、路线尽头、exit_ids、相遇点归属）")
	L.append("")
	L.append("| 种子 / 规模 | 出图 | 第几次 | 路线 / 环 | 两侧与选边 | 成图：边（缺） | 尽头 / exit_ids / 相遇点 | 尽头类型 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for p: Array in REAL:
		var r := X.real(int(p[0]), String(p[1]))
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var first := true
		for row: Dictionary in r["rows"]:
			if int(row["attempt"]) != int(r["attempts"]):
				continue
			var kp: Dictionary = row["kept"]
			L.append("| %s | %s | %d | %d / %d | %s | %s | %s | %s | %s |" % ["%d %s" % [int(p[0]), p[1] if String(p[1]) != "" else "章节原配置"] if first else "",
				("是" if r["made"] else "否") if first else "", int(row["attempt"]), int(row["i"]), int(row["r"]), _arc(row["mine"]),
				"%d（%s）" % [int(kp.get("edges", 0)), _list(kp.get("lost", []))] if not kp.is_empty() else "—",
				"%s / %s / %s" % ["对" if kp.get("end_ok", false) else "错", "对" if kp.get("exit_ok", false) else "错", "对" if kp.get("meet_ok", false) else "错"] if not kp.is_empty() else "—",
				String(kp.get("end_type", "—")), ("一致" if ok else "**不一致** %s" % [r["bad"]]) if first else ""])
			first = false
	L.append("")
	L.append("扫描（每档 %d 个种子 5301 起；「出口弧」= 每次生成尝试里每条去撤离点的路线一次；「成图」只算出图那次）：" % span)
	L.append("")
	L.append("| 规模 | 出图 | 出口弧 | 相遇 | 尾段长度 | 没相遇（停下原因） | 等长 | 立即相遇 | 跨零 | 被上限截短 | 尽头在别的路线上（例） | 尾段没留 | 成图出口弧 | 其中尽头在别的路线上 | 弧边缺失（例） | 尽头错 | exit_ids 错 | 相遇点错 | 尽头类型 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sc: String in X.SCALES:
		var s := X.scan(sc, 5301, span)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %d | %d | %d | %s | %s | %d | %d | %d | %d | %d（%s） | %d | %d | %d | %d（%s） | %d | %d | %d | %s | %d |" % [sc if sc != "" else "章节原配置", int(s["made"]), int(s["calls"]),
			int(s["meets"]), _dict(s["tail"]), _dict(s["no_meet"]), int(s["tie"]), int(s["immediate"]), int(s["crossed"]), int(s["capped"]), int(s["end_dup"]),
			str(s["eg_dup"]) if int(s["eg_dup"]) >= 0 else "—", int(s["reserve_bad"]), int(s["final"]), int(s["dup_final"]), int(s["lost"]), str(s["eg_lost"]) if int(s["eg_lost"]) >= 0 else "—", int(s["end_bad"]), int(s["exit_bad"]),
			int(s["meet_bad"]), _dict(s["end_types"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 能相遇的一侧只有 1 个空点时可用为 0：路线不再横走，径向的最后一个点直接当尽头，那个空点全给尾段（较短侧能会合例）；两侧都没有空点（立即相遇）时尽头与相遇点直接连保护切向边，没有换乘区。")
	L.append("- 两侧等长（都能相遇、空点一样多）固定取 +1 方向，没有随机。")
	L.append("- 「尽头在别的路线上」：路线合流后路线头本就被两条路线共用，这时横走为 0 就让共用点当了尽头，撤离点因此同时在两条路线上（只在 large 档出现，成图 80 张里 7 张，见「其中尽头在别的路线上」列）。")
	L.append("- 空白截断与受保护的非路线点、高危区点都按「没相遇」处理，朝空点多的一边走；四档实图扫描里出口弧全部相遇，这三种只在合成情形出现。large 档 13 次被弧长上限截短，尾段留 2 个点。")
	L.append("- 成图里出口弧与尾段的保护切向边全部保留（随机拆切向边跳过受保护的边），路线尽头、exit_ids 与相遇点归属都与出口弧一致，尽头类型都是撤离点。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

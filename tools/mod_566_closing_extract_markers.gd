## MOD-566 证据：godot --headless --path . --script res://tools/mod_566_closing_extract_markers.gd -- --out <md> [--seed N] [--other N]
extends SceneTree

const X := preload("res://core/run/mod_566/mod566_exits.gd")


static func _list(a: Array) -> String:
	return "；".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _yn(b: bool) -> String:
	return "是" if b else "否"


func _initialize() -> void:
	var out := ""
	var sd := 7
	var other := 11
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--seed" and i + 1 < args.size():
			sd = int(args[i + 1])
		if args[i] == "--other" and i + 1 < args.size():
			other = int(args[i + 1])
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-566 倒计时撤离标记与实际可用出口（工具 tools/mod_566_closing_extract_markers.gd 生成）")
	L.append("")
	L.append("每步：真实开局（GameFlow.begin_direct，挑第一个入口，钱包 +%d），拨行动点到指定倒计时；逐点记自算、模块 extract_closed、钩子、浮窗、站上去能否重开撤离窗、按同样步骤另开一局站上去 try_extract；标记 = 地图屏 _refresh_countdown 同一算式。" % X.RICH)
	for sc: Dictionary in X.scenes(sd, other):
		var r: Dictionary = X.run_scene(sc)
		L.append("")
		L.append("## %s（%s）" % [r["name"], r["kind"]])
		L.append("")
		L.append(String(r["note"]) + "。")
		L.append("")
		L.append("| 步 | 操作 | 倒计时 剩/总 | 暂停 | 标记（id / 关 / 距关 / at） | 提示 | 点：类型 费用 at → 自算 / 模块 / 钩子 / 浮窗 / 标记 / 重开 / 真撤 | 不一致 | 单一标记偏差 |")
		L.append("|---|---|---|---|---|---|---|---|---|")
		for k in (r["steps"] as Array).size():
			var s: Dictionary = r["steps"][k]
			var ob: Dictionary = s["ob"]
			var mk: Dictionary = ob["marker"]
			var cells: Array = []
			for row: Dictionary in ob["rows"]:
				var ex: Dictionary = row["extract"]
				cells.append("%d：%s %d %d → %s / %s / %s / %s / %s / %s / %s" % [int(row["id"]), row["type"], int(row["fee"]), int(row["at"]),
					"关" if bool(row["expect"]) else "开", "关" if bool(row["cd"]) else "开", "关" if bool(row["hook"]) else "开", row["tip"],
					_yn(bool(row["marked"])), _yn(bool(row["reopen"])), ("撤成（付 %d）" % int(ex["paid"])) if bool(ex["ok"]) else ("拒" if ex.get("why", "") != "not_extract" else "—")])
			if not (s["bad"] as Array).is_empty():
				bad += 1
			L.append("| %d | %s | %d/%d | %s | %s | %s | %s | %s | %s |" % [k, " → ".join(s["ops"]) if not (s["ops"] as Array).is_empty() else "—", int(ob["left"]), int(ob["limit"]), _yn(bool(ob["paused"])),
				("%d / %s / %d / %d" % [int(mk["id"]), _yn(bool(mk["closed"])), int(mk["left"]), int(mk["at"])]) if not mk.is_empty() else "无",
				_list(ob["heard"]), "<br>".join(cells), _list(s["bad"]), _list(s["gaps"])])
		L.append("")
		L.append("首个单一标记偏差：%s。" % ("第 %d 步" % int(r["first_gap"]) if int(r["first_gap"]) >= 0 else "无"))
	L.append("")
	L.append("逐点判断与模块 / 钩子 / 浮窗 / 重开 / 真撤不一致的步：%d。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

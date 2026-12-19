## MOD-459 证据：godot --headless --path . --script res://tools/mod_459_quantity_fit.gd -- --out <md>
## 隔离进程：-- --probe with|without <limit>（打印一行 JSON）
extends SceneTree


static func _pl(a: Array) -> String:
	return " ".join(a.map(func(x: Array) -> String: return "(%d,%d)r%d" % [x[0].x, x[0].y, int(x[1])])) if not a.is_empty() else "—"


func _child(with_trial: bool, limit: int) -> Dictionary:
	var out: Array = []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/mod_459_quantity_fit.gd", "--",
		"--probe", "with" if with_trial else "without", str(limit)]
	OS.execute(OS.get_executable_path(), args, out, true)
	for line: String in String("\n".join(out)).split("\n"):
		if line.begins_with("MOD459 "):
			return JSON.parse_string(line.substr(7))
	return {}


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--probe" and i + 2 < args.size():
			print("MOD459 " + JSON.stringify(Mod459Fit.probe(args[i + 1] == "with", int(args[i + 2]))))
			quit(0)
			return
	var res := Mod459Fit.look(Mod459Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-459 批量购入前的容量试算与实放件数（工具 tools/mod_459_quantity_fit.gd 生成）")
	L.append("")
	L.append("原 room_for 的件数、独立逐件扫描（行优先、每格先 rot0）、原 try_add 在另一块同样棋盘上的实放；落点写作 (列,行)r朝向。正式号推进 = 本进程试算前后的差，应为 0。")
	L.append("")
	L.append("| 情形 | 上限 | room_for | 扫描件数 / 落点 | try_add 实放 | 第一个放不下 扫描 / 实放 | 正式号推进 / 试放次数 | 原容器不变 | 信号 | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in res["rows"]:
		L.append("| %s | %d | %d | %d / %s | %s | %d / %d | %d / %d | %s | %s | %s |" % [r["name"], int(r["limit"]), int(r["room_for"]), int(r["mine"]["n"]), _pl(r["mine"]["placed"]),
			_pl(r["host"]["placed"]), int(r["mine"]["first_miss"]), int(r["host"]["first_miss"]), int(r["advanced"]), int(r["mine"]["tries"]),
			"是" if r["same_board"] and not r["temp_leak"] else "否", "placed %d / changed %d" % [int(r["signals"]["placed"]), int(r["signals"]["changed"])], "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("## 隔离进程成对比（各起一个新进程：先试不试算，再取一个正式号）")
	L.append("")
	L.append("| 对 | 不试算的下一个正式号 | 试算（上限）件数 | 试算后的下一个正式号 | 差 | 推算差 | 一致 |")
	L.append("|---|---|---|---|---|---|---|")
	for lim in [3, 10]:
		var a := _child(false, lim)
		var b := _child(true, lim)
		var want: int = 0     # QA MOD-459 修复后：试算不取正式号，前后两进程的下一个正式号相同
		var ok: bool = not a.is_empty() and not b.is_empty() and int(b["next_uid"]) - int(a["next_uid"]) == want
		L.append("| 上限 %d | %s | %s | %s | %s | %d | %s |" % [lim, a.get("next_uid", "?"), b.get("room_for", "?"), b.get("next_uid", "?"),
			str(int(b.get("next_uid", 0)) - int(a.get("next_uid", 0))), want, "✓" if ok else "✗"])
		if not ok:
			bad += 1
	L.append("")
	var pc := Mod459Fit.preview_clash()
	L.append("## 观察：预览号与试算号同段")
	L.append("")
	L.append("- 预览号 %d、试算号起点 %d：4×3 空盘右下角先摆一件预览号的单格，room_for(横两格, 10) = %d；同一格换成普通小号的件 = %d（原 place 对撞号告警并拒收，试算提前停）" % [int(pc["preview_uid"]), int(pc["room_base"]), int(pc["with_preview"]), int(pc["with_plain_uid"])])
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)

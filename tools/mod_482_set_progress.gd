## MOD-482 证据：godot --headless --path . --script res://tools/mod_482_set_progress.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_482/mod482_sets.gd")


static func _p(d: Dictionary) -> String:
	var parts: Array = []
	for k: String in ["m482_a", "m482_b", "m482_none"]:
		var v: Array = d[k]
		if int(v[0]) == 0 and k != "m482_a":
			continue
		parts.append("%s %d/%s%s" % [k.trim_prefix("m482_"), int(v[0]), "—" if int(v[1]) < 0 else str(v[1]), "✓" if bool(v[2]) else ""])
	return " ".join(parts)


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-482 换盘时套装进度与刷新通知（工具 tools/mod_482_set_progress.gd 生成）")
	L.append("")
	L.append("A = 要包的 6×4 盘（4×4 无套装的包 + 2×2 属于套装 a 的包），B = 不要包的 4×4 盘，地上 = ItemStash。套装 a：不同定义计件、档位 [4, 2]；套装 b：按实例计件、档位 [2, 3]；none：没注册定义。")
	L.append("进度写作「套装 件数/下一档（— = 没有）✓=激活」。「通知」= 这一步里每次 activation_changed 时读到的 progress_of；「读数」= 这一步之后的 progress_of；「盘上实况」= 按当前绑定盘的实际内容独立算（批量中途与读数可能不同）。")
	L.append("")
	L.append("| 情形 | 操作 | 预期通知 | 实际通知 | 读数 | 盘上实况 | 批量中途 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.look()["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var first := true
		for st: Dictionary in r["rows"]:
			L.append("| %s | %s | %s | %s | %s | %s | %s | %s |" % [r["name"] if first else "", st["op"],
				" / ".join((st["want"] as Array).map(func(x: Dictionary) -> String: return _p(x))) if not (st["want"] as Array).is_empty() else "—",
				" / ".join((st["got"] as Array).map(func(x: Dictionary) -> String: return _p(x))) if not (st["got"] as Array).is_empty() else "—",
				_p(st["now"]), _p(st["truth"]), "是" if bool(st["mid"]) else "", ("一致" if ok else "**不一致** %s" % [r["bad"]]) if first else ""])
			first = false
		L.append("| | 结束时连接 | | | | A %s、B %s | | |" % ["连" if bool(r["conn"]["A"]) else "断", "连" if bool(r["conn"]["B"]) else "断"])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 换到件数相同的另一块盘不发通知：两块盘内容不同（实例、位置都不同），但界面靠 activation_changed 刷新时不会重画。")
	L.append("- 批量操作中途 progress_of 读到的是批量前的件数，末尾才一次性更新并通知。")
	L.append("- 没注册定义的套装照样计件、出现在 tracked_ids 里，下一档 −1、不激活。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

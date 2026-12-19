## MOD-401：属性表引用逐项表（[Mod401StatRefs]）。中英各走一遍整页（带计数回调），逐行逐引用列：原引用、类、源头名、显示名、落在第几格；
## 再列回调次数 / 次序、同名不同引用、英文页里残留的中文。只读：不改属性表、术语表和翻译。
##
##     godot --headless --path . --script res://tools/mod_401_refs_table.gd -- [--out=路径.md]
extends CliTool


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-401 属性表：引用 → 识别 → 显示名 → 页面位置", ""]
	var cjk := RegEx.new()
	cjk.compile("[\\x{4e00}-\\x{9fff}]")
	for lang in ["zh", "en"]:
		var r := Mod401StatRefs.walk_in(lang, func(n): return "<" + n + ">", func(n): return n)
		lines.append("### %s" % lang)
		lines.append("")
		lines.append("名字回调 %d 次（期望 %d）、说明回调 %d 次，次序对上：%s；每格对上：%s；分隔符对：%s；共 %d 格。同名不同引用：%s" % [
			(r["whole_calls"] as Array).size(), (r["want_whole"] as Array).size(), (r["body_calls"] as Array).size(), _yes(r["order_ok"]),
			_yes(r["cells_ok"]), _yes(r["sep_ok"]), r["cell_count"], JSON.stringify(Mod401StatRefs.same_name(r["rows"]), "", false)])
		lines.append("")
		lines.append("| 行 | 行名（来源） | 名字格 | 一侧 | 引用 | 类 | 源头有 | 源头名 | 显示名 | 省略 | 错误替换 | 所在格 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		var leak: Array[String] = []
		for v in r["rows"]:
			var head := "| %d | %s（%s） | %d" % [v["index"], v["name"], v["name_from"], v["at"]["name"]]
			if lang == "en" and cjk.search(String(v["cells"]["name"]) + String(v["cells"]["good"]) + String(v["cells"]["bad"])) != null:
				leak.append(String(v["name"]))
			var any := false
			for side in ["good", "bad"]:
				for p in v["refs"][side]:
					any = true
					lines.append("%s | %s | `%s` | %s | %s | %s | %s | %s | %s | %d |" % [head, "正" if side == "good" else "负", p["ref"], p["kind"],
						_yes(p["found"]), p["source"], p["shown"], "是" if p["omitted"] else "", "是" if p["wrong"] else "", v["at"][side]])
			if not any:
				lines.append("%s | — | — | — | — | — | — | — | — | %d/%d（—） |" % [head, v["at"]["good"], v["at"]["bad"]])
		if lang == "en":
			lines.append("")
			lines.append("英文页里名字 / 状态格还带中文的行：%s" % ("、".join(leak) if not leak.is_empty() else "无"))
		lines.append("")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s" % out)
	else:
		print(md)
	finish(0)


func _yes(v: Variant) -> String:
	return "是" if bool(v) else "否"

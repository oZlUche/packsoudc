## MOD-386：按键配置逐项去向表（[Mod386BindingCheck]）。只读引擎键名表；读写只用临时路径，不碰默认设置文件和 InputMap。
## 每组原值：逐个键的类型 → 键码 → 去向 / 首项下标 / 是否截断 / 引擎认不认；再写临时文件读回两轮，看稳定、文件逐字、和重建是否一致。
##
##     godot --headless --path . --script res://tools/mod_386_binding_table.gd -- [--out=路径.md]
extends CliTool

const TMP := "user://mod386_bindings_tool.json"

const CASES := [
	["同键混写", {"confirm": ["Enter", 4194309, "enter", 65.9, "A", 0.5, 0, -3, "Nope", "65", true, null, [1], 32]}],
	["动作层", {"": ["A"], "left": "A", "up": [], "down": [0, "Nope"], "map_zoom": ["F", "Space"], "skip": ["Space"], "n": {"a": 1}}],
	["引擎边界", {"a": ["Shift+A", "Ctrl+Enter", 999999999, "Kp 1", "F12", 65]}],
	["浮点", {"skip": ["Space", 32.0, 32.5, 1e3]}],
	["超大整数", {"big": [1152921504606846977, 9007199254740993]}],
	["空表", {}],
	["不是字典", [1, 2]],
]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-386 按键配置：逐项去向 + 临时文件两轮读回", "",
		"「去向」照 read_bindings：kept 留下 / dup 同动作重复（括号里是首项下标）/ zero / nonpositive / unknown_name / bad_type。「引擎」：ok / modifier（带修饰位）/ out_of_range / nameless。", ""]
	var bad := 0
	for c in CASES:
		var raw: Variant = c[1]
		var tc := Mod386BindingCheck.trace(raw)
		lines.append("### %s" % c[0])
		lines.append("")
		lines.append("| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |")
		lines.append("|---|---|---|---|---|---|---|---|")
		for row in tc["actions"]:
			if (row["keys"] as Array).is_empty():
				lines.append("| `%s` | %s | — | %s | — | — | — | — |" % [row["action"], row["fate"], row["raw_type"]])
			for e in row["keys"]:
				var fate := String(e["fate"])
				if fate == Mod386BindingCheck.DUP:
					fate += "（%d）" % int(e["first"])
				lines.append("| `%s` | %s | `%s` | %s | %d | %s | %s | %s |" % [row["action"], row["fate"], JSON.stringify(e["raw"]), e["type"],
					int(e["code"]), fate, "是" if e["cast"] else "", e["engine"] if e["engine"] != "" else "—"])
		var r := Mod386BindingCheck.roundtrip(raw, TMP)
		if r.has("error"):
			lines.append("")
			lines.append("读写失败：%s" % r["error"])
			bad += 1
		else:
			var direct_same := Mod386BindingCheck.same(r["direct"], r["r0"])
			lines.append("")
			lines.append("两轮读回一样：%s；文件逐字一样：%s；第 0 轮 = 重建：%s；直接读 = 过 JSON 读：%s；跨动作同键：%s" % [
				_yes(r["stable"]), _yes(r["file_same"]), _yes(r["matches_trace"]), _yes(direct_same),
				JSON.stringify(tc["reuse"]) if not (tc["reuse"] as Dictionary).is_empty() else "无"])
			bad += 0 if bool(r["stable"]) and bool(r["file_same"]) and bool(r["matches_trace"]) else 1
		lines.append("")
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	lines.insert(4, "共 %d 组，两轮不稳 / 和重建不一致 %d 组。" % [CASES.size(), bad])
	lines.insert(5, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 组，不稳 %d）" % [out, CASES.size(), bad])
	else:
		print(md)
	finish(0)


func _yes(v: Variant) -> String:
	return "是" if bool(v) else "否"

## MOD-498 证据：godot --headless --path . --script res://tools/mod_498_generation_retries.gd -- --out <md>
## 会用尽的情形（原入口 push_error）放进独立子进程：本工具以 --child <情形> 重新启动自己，收子进程的输出，
## 取报错里的累计表与「最后一次」说明与独立推算对照。
extends SceneTree

const X := preload("res://core/run/mod_498/mod498_retry.gd")
const TAG := "MOD498="


func _child(name: String) -> void:
	var s := X.scene(name)
	var out := {}
	if s.is_empty():
		for r: Dictionary in X.repeats():
			if String(r["name"]) == name:
				var gen := Mod498Stub.new()
				var h1 := X.host(gen, X.scene(String(r["first"])))
				out = {"first": h1, "host": X.host(gen, r["then"])}
	else:
		out = {"host": X.host(Mod498Stub.new(), s)}
	print(TAG + JSON.stringify(out))
	quit(0)


## JSON 回来的整数都成了浮点：轮数、种子、累计表按整数还原
static func _norm(h: Variant) -> Dictionary:
	if not (h is Dictionary) or (h as Dictionary).is_empty():
		return {}
	var d: Dictionary = (h as Dictionary).duplicate(true)
	for k in ["used", "builds"]:
		d[k] = int(d.get(k, 0))
	for k in ["seeds", "derive"]:
		d[k] = (d.get(k, []) as Array).map(func(x: Variant) -> int: return int(x))
	var t := {}
	for k in (d.get("tally", {}) as Dictionary):
		t[String(k)] = int(d["tally"][k])
	d["tally"] = t
	return d


static func _err_parts(text: String) -> Dictionary:
	var at := text.find("各条规则失败次数：")
	var parts: Array = []
	if at >= 0:
		var line := text.substr(at + "各条规则失败次数：".length()).split("\n")[0]
		parts = Array(line.split("，"))
		parts.sort()
	var last := ""
	var lt := text.find("最后一次：\n")
	if lt >= 0:
		var rest := text.substr(lt + "最后一次：\n".length())
		var stop := rest.find("\n   at:")
		last = rest.substr(0, stop) if stop >= 0 else rest.strip_edges()
	var head := text.find("连试 ")
	var tries := int(text.substr(head + 3).split(" ")[0]) if head >= 0 else -1
	return {"parts": parts, "last": last, "tries": tries, "errors": text.count("ERROR: MapGenerator")}


func _run_child(name: String) -> Dictionary:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/mod_498_generation_retries.gd", "--", "--child", name], output, true)
	var text := "\n".join(output)
	var data := {}
	for line in text.split("\n"):
		if line.begins_with(TAG):
			data = JSON.parse_string(line.substr(TAG.length()))
	return {"code": code, "data": data, "err": _err_parts(text)}


static func _t(d: Dictionary) -> String:
	return "、".join(d.keys().map(func(k: Variant) -> String: return "%s %d" % [k, int(d[k])])) if not d.is_empty() else "—"


static func _plan(p: Array) -> String:
	return " → ".join(p.map(func(st: Variant) -> String:
		if st is Dictionary and (st as Dictionary).has("null"):
			return "空图「%s」" % st["null"]
		if st is Dictionary:
			return "校验失败（%s）" % "、".join((st["fails"] as Array).map(func(f: Array) -> String: return "%s×%d" % [f[0], f[1]]))
		return "成功"))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ""
	for i in args.size():
		if args[i] == "--child" and i + 1 < args.size():
			_child(args[i + 1])
			return
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-498 地图生成失败重试与重放定位（工具 tools/mod_498_generation_retries.gd 生成）")
	L.append("")
	L.append("隔离生成器按计划逐轮给出：成功 / 空图（带或不带说明）/ 同一规则多条校验失败。「独立」按计划自己推算；「原入口」走 MapGenerator.generate。会用尽的情形在子进程里跑，报错只出现在子进程输出里。")
	L.append("")
	L.append("| 情形 | 计划 | 基础种子 / 次数 | 轮数（独立 / 原） | 失败轮数 | 累计表（按条数） | build_note | 最后一次说明 | 进程 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.run_all(false):
		var s := X.scene(String(r["name"]))
		var m: Dictionary = r["mine"]
		var h: Dictionary = r["host"]
		var where := "本进程"
		var b: Array = r["bad"]
		if bool(r["skipped"]):
			where = "子进程"
			var c := _run_child(String(r["name"]))
			h = _norm(c["data"].get("host", {}))
			b = X.compare(m, h) if not h.is_empty() else ["子进程没给结果"]
			var e: Dictionary = c["err"]
			if int(e["errors"]) != 1:
				b.append("报错 %d 条" % e["errors"])
			if str(e["parts"]) != str(m["tally_parts"]):
				b.append("报错里的累计表：%s" % [e["parts"]])
			if String(e["last"]) != String(m["last_text"]):
				b.append("报错里的最后一次说明不同：%s" % e["last"])
			if int(e["tries"]) != int(m["used"]):
				b.append("报错里的轮数 %d" % e["tries"])
			h["last_text"] = e["last"]
		if not b.is_empty():
			bad += 1
		L.append("| %s | %s | %d / %d | %d / %s | %d | %s | %s | %s | %s | %s |" % [r["name"], _plan(s["plan"]), int(s["base"]), int(s["attempts"]),
			int(m["used"]), str(h.get("used", "—")), int(m["failed_rounds"]), _t(m["tally"]), String(m["note"]) if String(m["note"]) != "" else "（空）",
			String(h.get("last_text", m["last_text"])).replace("\n", "<br>"), where, "一致" if b.is_empty() else "**不一致** %s" % [b]])
	L.append("")
	L.append("## 同一生成器再次调用")
	L.append("")
	L.append("| 情形 | 第一次 | 第二次计划 | 第二次轮数 / 累计表 / build_note | 进程 | 对照 |")
	L.append("|---|---|---|---|---|---|")
	for r: Dictionary in X.run_repeats(false):
		var rep: Dictionary = {}
		for x: Dictionary in X.repeats():
			if x["name"] == r["name"]:
				rep = x
		var m2 := X.expect(rep["then"])
		var h2: Dictionary = r.get("host", {})
		var b: Array = r["bad"]
		var where := "本进程"
		if bool(r["skipped"]):
			where = "子进程"
			var c := _run_child(String(r["name"]))
			h2 = _norm(c["data"].get("host", {}))
			var h1 := _norm(c["data"].get("first", {}))
			b = (X.compare(X.expect(X.scene(String(rep["first"]))), h1) if not h1.is_empty() else ["子进程没给第一次"]) + (X.compare(m2, h2) if not h2.is_empty() else ["子进程没给第二次"])
			if int(c["err"]["errors"]) != 1:
				b.append("报错 %d 条（应只有第一次 1 条）" % c["err"]["errors"])
		if not b.is_empty():
			bad += 1
		L.append("| %s | %s | %s | %s / %s / %s | %s | %s |" % [r["name"], rep["first"], _plan(rep["then"]["plan"]), str(h2.get("used", "—")), _t(h2.get("tally", {})),
			String(h2.get("note", "")) if String(h2.get("note", "")) != "" else "（空）", where, "一致" if b.is_empty() else "**不一致** %s" % [b]])
	L.append("")
	L.append("## 正式生成器重放命中轮")
	L.append("")
	L.append("| 章节 | 生成器 | 基础种子 | 原入口轮数 | 原累计表 | 逐轮重放（轮：结果） | 节点数 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|")
	var lk: Dictionary = X.look()
	for r: Dictionary in lk["real"]:
		if not (r["bad"] as Array).is_empty():
			bad += 1
		L.append("| %s | %s | %d | %d | %s | %s | %d | %s |" % [r["chapter"], r["generator"], int(r["base"]), int(r["used"]), _t(r["tally"]),
			"；".join((r["rounds"] as Array).map(func(x: Dictionary) -> String: return "%d：%s" % [x["round"], "通过" if x["ok"] else _t(x["tally"])])),
			int(r["nodes"]), "一致" if (r["bad"] as Array).is_empty() else "**不一致** %s" % [r["bad"]]])
	var again := str(X.run_all()) == str(X.run_all())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- failure_tally 按条数累计，不是按轮：同一轮 isolated 3 条记 3；要看失败了几轮，只能用 attempts_used − 1（成功时）或 attempts_used（用尽时）。")
	L.append("- 成功时累计表保留前面失败轮的总和，build_note 却是命中那轮的（通常为空），前面空图的说明不留。")
	L.append("- 次数 0 和负数都当 1 轮，不报配置错。")
	L.append("- 报错里的累计表按次数降序列出，次数相同的规则先后不保证（sort_custom 不稳定），对照按集合比。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

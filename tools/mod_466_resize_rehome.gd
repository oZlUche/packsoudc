## MOD-466 证据：godot --headless --path . --script res://tools/mod_466_resize_rehome.gd -- --out <md>
## 隔离进程：-- --probe <情形> <none|array|prefilled>（打印一行 JSON，告警留在本进程输出里由父进程截取）
extends SceneTree

const X := preload("res://core/run/mod_466/mod466_rehome.gd")
const MODES := ["none", "array", "prefilled"]
const MODE_TXT := {"none": "无数组", "array": "空数组", "prefilled": "已有 1 个元素"}


func _child(name: String, mode: String) -> Dictionary:
	var out: Array = []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/mod_466_resize_rehome.gd", "--",
		"--probe", name, mode]
	OS.execute(OS.get_executable_path(), args, out, true)
	var text := "\n".join(out)
	var res := {}
	for line: String in text.split("\n"):
		if line.begins_with("MOD466 "):
			res = JSON.parse_string(line.substr(7))
	res["warns"] = X.warn_lines(text)
	return res


static func _at(at: Dictionary) -> String:
	var keys := at.keys()
	keys.sort()
	var parts: Array = []
	for k: Variant in keys:
		var v: Array = at[k]
		parts.append("%d@(%d,%d)r%d" % [int(k), (v[0] as Vector2i).x, (v[0] as Vector2i).y, int(v[1])])
	return " ".join(parts)


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--probe" and i + 2 < args.size():
			var r: Dictionary = X.row(X.scene(args[i + 1]), args[i + 2])
			var a: Dictionary = r["actual"]
			print("MOD466 " + JSON.stringify({"bad": r["bad"], "size": [a["size"].x, a["size"].y], "handed": a["handed"],
				"at": _at(a["at"]), "pre": a["pre"], "dup": a["dup"]}))
			quit(0)
			return
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-466 存档尺寸覆盖后的原位恢复、改放和剩余件（工具 tools/mod_466_resize_rehome.gd 生成）")
	L.append("")
	L.append("每组在隔离进程里跑原 GridInventory.from_dict，截下它的告警；与独立重建（先包后物、原位、第一个空位、逐行加高至多 8 行）对照。落点写作 uid@(列,行)r朝向。")
	L.append("「对照」= 尺寸、真实占格、包覆盖、落点、剩余数组、序号与计数、已有元素保留、重存无重复且再读件数一致。")
	L.append("")
	L.append("| 情形 | 存档 → 覆盖 | 接收数组 | 推算步骤 | 最终尺寸 | 落点 | 交出 | 告警 推算 / 实截 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for s: Dictionary in X.scenes():
		for m: String in MODES:
			var e: Dictionary = X.expect(s, m)
			var c := _child(String(s["name"]), m)
			var ok: bool = (c.get("bad", ["无输出"]) as Array).is_empty() and e["warns"] == c["warns"]
			if not ok:
				bad += 1
			var sz: Vector2i = s["size"]
			var ov: Vector2i = s["over"]
			L.append("| %s | %d×%d → %d×%d | %s | %s | %s | %s | %s | %s / %s | %s |" % [s["name"], sz.x, sz.y, ov.x, ov.y, MODE_TXT[m],
				"；".join(e["steps"]), "%d×%d" % [int(c["size"][0]), int(c["size"][1])] if c.has("size") else "?",
				String(c.get("at", "")), str((c.get("handed", []) as Array).map(func(u: Variant) -> int: return int(u))), ",".join(e["warns"]) if not (e["warns"] as Array).is_empty() else "—",
				",".join(c["warns"]) if not (c["warns"] as Array).is_empty() else "—",
				"一致" if ok else "**不一致** %s" % [c.get("bad", [])]])
	L.append("")
	L.append("不一致 %d 组。" % bad)
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 缩宽时禁用格按存档的扁平下标落到新宽度上（存档 5 宽的 (1,1) = 下标 6，3 宽时成了 (0,2)），禁用位置随宽度漂移。")
	L.append("- 两向都过宽：加满 8 行仍放不下时，加出来的行不收回（3×3 读成 3×11），这块盘重存后带着空行。")
	L.append("- 待改放只在覆盖尺寸时发生；只给一轴时，原位放不下的件走「交出 / 告警丢弃」，不找空位。")
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

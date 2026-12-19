## MOD-440 证据：godot --headless --path . --script res://tools/mod_440_wild_profile.gd -- --out <md>
extends SceneTree


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod440Wild.look(Mod440Config.from({}))
	var L: PackedStringArray = []
	L.append("# MOD-440 普通与魔兽棋盘的定义选择（工具 tools/mod_440_wild_profile.gd 生成）")
	L.append("")
	L.append("同一块棋盘（左 giver → 中 dual → 右 no_wild，giver 给右边一格 +5 伤），同一组 UID，分别按普通 / 魔兽编译。")
	L.append("")
	L.append("| 件 | UID | 侧 | 选用 | 基础伤害 | 自身规则 | 附加来源 | 邻接连结 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for side in ["normal", "wild"]:
		var m: Dictionary = res[side]
		for id in m:
			var r: Dictionary = m[id]
			var rules: Array = []
			for x: Dictionary in r["rules"]:
				rules.append("%s 每 %ss" % [x["trigger"], x["cooldown"]])
			var att: Array = []
			for a: Dictionary in r["attached"]:
				att.append("%s：%s" % [a["origin"], JSON.stringify(a["rule"]["effects"])])
			L.append("| %s | %d | %s | %s | %d | %s | %s | %s |" % [id, r["uid"], side, r["face"], r["damage"], "；".join(rules), "；".join(att) if not att.is_empty() else "无", str(r["linked"])])
	L.append("")
	L.append("## 实战首次命中（种子 %d，2 秒）" % Mod440Wild.SEED)
	L.append("")
	L.append("- 普通：%s" % JSON.stringify(res["fight_normal"]))
	L.append("- 魔兽：%s" % JSON.stringify(res["fight_wild"]))
	L.append("")
	L.append("## 对照项")
	L.append("")
	var bad := 0
	for c: Dictionary in res["checks"]:
		var g := str(c["got"])
		var w := str(c["want"])
		if g.length() > 160 or w.length() > 160:
			g = "（见上表）"
			w = "同" if c["ok"] else w
		L.append("- %s %s：got %s / want %s" % ["✓" if c["ok"] else "✗", c["id"], g, w])
		if not c["ok"]:
			bad += 1
	L.append("")
	L.append("共 %d 项，不符 %d 项" % [(res["checks"] as Array).size(), bad])
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)

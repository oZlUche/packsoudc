## MOD-447 证据：godot --headless --path . --script res://tools/mod_447_immune_status.gd -- --out <md>
extends SceneTree


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod447Immune.look(Mod447Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-447 指定状态免疫与施加效果的阻断时点（工具 tools/mod_447_immune_status.gd 生成）")
	L.append("")
	L.append("同一配置只换 1 号（对手）的免疫名单。0 号开战一条规则依次：mark ×2 打双侧、mark_twin ×1（与 mark 同显示名「标记」、不同 id）、solo ×1 两次（不可叠层）、ice ×3、fire ×2（冰火反应「淬裂」）、hook ×1（on_apply 给对手 tag ×1）；1 号自己的道具开战给自己 mark ×1（同 ID 不同来源）。")
	L.append("「拦下」按原追踪 reason=immune 数，不按图标；可见事件按原 status_stacked（进可见日志）；status_applied 只给规则听、不进可见日志，按原追踪读。")
	L.append("")
	L.append("| 名单 | 链路 定义→编译→编码→实战 | 1 号终层（mark/twin/solo/ice/fire/hook/tag） | 拦下次数 | 反应 [已有, 新来, 层] | 可见 applied [id, 层, 施加方] | 0 号 mark | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for r: Dictionary in res["rows"]:
		var g: Dictionary = r["got"]
		var fin: Array = []
		var blk: Array = []
		for id in Mod447Immune.IDS:
			fin.append(int(g["final"][String(id)]))
			blk.append(int(r["blocked"][String(id)]))
		var ch: Dictionary = r["chain"]
		L.append("| %s | %s → %s → %s → %s %s | %s | %s | %s | %s | %d | %s |" % [r["name"], str(ch.get("def", [])), str(ch.get("spec", [])), str(ch.get("decoded", [])), str(ch.get("runtime", [])), "✓" if ch.get("ok", false) else "✗",
			str(fin), str(blk), str(g["reactions"]), str(g["applied"]), int(g["own"]["mod447_mark"]), "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
			L.append("| -> 预期 / 各项 | | %s | %s | %s | %s | | %s |" % [str(r["want"].get("final", {})), str(r["want"].get("blocked", {})), str(r["want"].get("reactions", [])), str(r["want"].get("applied", [])), str(r.get("checks", {}))])
	L.append("")
	L.append("## 逐次追踪（1 号：[id, 增层, 余层, 原因]）与 status_stacked")
	L.append("")
	for r: Dictionary in res["rows"]:
		L.append("- %s：追踪 %s；stacked %s" % [r["name"], str(r["got"]["trace"]), str(r["got"]["stacked"])])
	L.append("")
	var body: Dictionary = res["rows"][res["rows"].size() - 1]
	L.append("## 元素之躯对照")
	L.append("")
	L.append("- 火之躯：名单 %s，is_immune(fire) = %s，has_element_aura(fire) = %s，fire 追踪 %s" % [str(body["immune"]), str(body["got"]["is_immune"]["mod447_fire"]), str(body["got"]["aura_fire"]), str(body["got"]["trace"].filter(func(x): return String(x[0]) == "mod447_fire"))])
	L.append("- 同名异 ID：%s" % str(res["twin_same_name"]))
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)

## MOD-432 证据：godot --headless --path . --script res://tools/mod_432_quality.gd -- --out <md>
## 逐件数值表、对象边界表、实战量、全部对照项
extends SceneTree


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod432Quality.run_all()
	var L: PackedStringArray = []
	L.append("# MOD-432 品质对规则效果：逐件对照（工具 tools/mod_432_quality.gd 生成）")
	L.append("")
	L.append("定义：规则 0 每下（每秒，付 1 耐力）；规则 1 开战一次。零档 / 正档（品质 2）两件同一定义，经原 BattleCompiler.compile。")
	L.append("")
	L.append("## 数值（编译后）")
	L.append("")
	L.append("| 规则 | 效果 | 零档 | 正档 |")
	L.append("|---|---|---|---|")
	var r0: Array = res["rows"]["q0"]
	var r2: Array = res["rows"]["q2"]
	for i in r0.size():
		for j in (r0[i]["effects"] as Array).size():
			var a: Dictionary = r0[i]["effects"][j]
			var b: Dictionary = r2[i]["effects"][j]
			L.append("| %d %s | %s | %s | %s |" % [i, r0[i]["trigger"], a["kind"], _v(a), _v(b)])
		L.append("| %d %s | 耐力价 | %s | %s |" % [i, r0[i]["trigger"], str(r0[i]["costs"]), str(r2[i]["costs"])])
	L.append("")
	L.append("## 对象边界（true = 与定义同一对象）")
	L.append("")
	L.append("| 档 | 规则 | 规则 | 效果数组 | 各效果 | 消耗数组 | 消耗 | 扳机 | 频率 | 状态定义 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for q in ["q0", "q2"]:
		for i in (res["ids"][q] as Array).size():
			var d: Dictionary = res["ids"][q][i]
			L.append("| %s | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [q, i, d["rule"], d["effects_array"], str(d["effects"]), d["costs_array"], d["costs"], d["trigger"], d["cadence"], d["buff"]])
	L.append("")
	L.append("## 实战（种子 %d，%.1f 秒，单件）" % [Mod432Quality.SEED, Mod432Quality.SEC])
	L.append("")
	for f: Dictionary in res["fights"]:
		L.append("- 品质 %d：出手 每下 %d / 开战 %d；耗耐力 %s；对手印 %d 层；对手轴 %s；伤害属性 %s" % [f["q"], f["fires"][0], f["fires"][1], f["stamina_spent"], f["mark"], str(f["axes"]), f["damage_stat"]])
		L.append("  - 开战：%s" % str(f["once"]))
		for i in (f["hits"] as Array).size():
			L.append("  - 第 %d 下：%s；读属性 %s" % [i + 1, str(f["hits"][i]), str(f["stat_seen"][i])])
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
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)


func _v(e: Dictionary) -> String:
	match String(e["kind"]):
		"apply":
			return "%s ×%d" % [e["buff"], e["stacks"]]
		"shift":
			return "%s %+d" % [e["axis"], e["delta"]]
		"fixed", "prime":
			return str(e["amount"])
		"stat":
			return "读 %s（amount %s）" % [e["stat"], e["amount"]]
	return str(e)

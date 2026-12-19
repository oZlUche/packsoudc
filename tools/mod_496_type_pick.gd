## MOD-496 证据：godot --headless --path . --script res://tools/mod_496_type_pick.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_496/mod496_pick.gd")


static func _iv(rows: Array) -> String:
	return " ".join(rows.map(func(r: Array) -> String: return "%s[%s,%s)" % [r[0], str(r[1]), str(r[2])])) if not rows.is_empty() else "—"


static func _j(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return String(x) if String(x) != "" else "（空）"))


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-496 地图类型抽选的遍历顺序与排除列表（工具 tools/mod_496_type_pick.gd 生成）")
	L.append("")
	L.append("每情形用同一种子连抽 %d 次：「独立」自己列参与键与累计区间、用另一个同种子随机数掷点按区间落点；「原入口」走 MapRng.pick_weighted。区间写作 键[起,止)。" % X.DRAWS)
	L.append("")
	L.append("| 情形 | 权重 | 顺序 | 排除 | 回退 | 参与键与累计区间 | 首次掷点 | %d 次结果 | 下一随机值（独立 / 原） | 对照 |" % X.DRAWS)
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	var lk: Dictionary = X.look()
	for r: Dictionary in lk["rows"]:
		var s := X.scene(String(r["name"]))
		var ok := (r["bad"] as Array).is_empty() and float(r["mine_next"]) == float(r["got_next"])
		if not ok:
			bad += 1
		var m0: Dictionary = r["mine"][0]
		L.append("| %s | %s | %s | %s | %s | %s（总 %s） | %s | %s | %.6f / %.6f | %s |" % [r["name"], str(s["weights"]), str(s.get("order", [])), str(s.get("exclude", [])),
			String(s.get("fallback", &"")) if String(s.get("fallback", &"")) != "" else "（空）", _iv(m0["rows"]), str(m0["total"]),
			("%.4f" % float(m0["roll"])) if bool(m0["drew"]) else "不掷骰", _j(r["got"]), float(r["mine_next"]), float(r["got_next"]),
			"一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	for pair: Array in [["小表重放：插入序 a b c 对 c a b", lk["diff"]], ["小表重放：真实格阵权重对倒插入序", lk["diff_real"]]]:
		var d: Dictionary = pair[1]
		L.append("## %s" % pair[0])
		L.append("")
		if int(d["at"]) == 0:
			L.append("%d 次内无差异。" % X.DIFF_LIMIT)
		else:
			L.append("首个差异在第 %d 次。两边掷点 %.6f / %.6f，判为 **%s**。" % [int(d["at"]), float(d["roll"]), float(d["roll_b"]), d["kind"]])
			L.append("")
			L.append("| 顺序 | 累计区间 | 落点 |")
			L.append("|---|---|---|")
			L.append("| A | %s | %s |" % [_iv(d["a"]["rows"]), d["a"]["pick"]])
			L.append("| B | %s | %s |" % [_iv(d["b"]["rows"]), d["b"]["pick"]])
		if String(d["kind"]) == "随机漂移":
			bad += 1
		L.append("")
	L.append("## 真实类型分配路径")
	L.append("")
	L.append("| 路径 | 顺序来源 | 字典键序 | 排除 | 参与键与累计区间 | %d 次结果（原） | 下一随机值（独立 / 原） | 对照 |" % X.DRAWS)
	L.append("|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty() and float(r["mine_next"]) == float(r["got_next"])
		if not ok:
			bad += 1
		L.append("| %s | %s | %s | %s | %s（总 %s） | %s | %.6f / %.6f | %s |" % [r["name"], r["source"], _j(r["keys"]), str(r["exclude"]), _iv(r["rows"]), str(r["total"]),
			_j(r["got"]), float(r["mine_next"]), float(r["got_next"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("格阵权重来自 %s，环形权重来自 %s（ring_template）。两轮重放逐字一致：%s。" % [X.LATTICE_CHAPTER, X.RING_CHAPTER, "是" if again else "否"])
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 单一剩余键时结果已定，原入口仍掷一次骰；表空、零总和、排除全部都不掷骰。所以「排除后只剩一个」与「排除全部」对后续随机消耗不同。")
	L.append("- 负权重不跳过：计入总和、拉低其余键的区间起点，自己永远抽不到。")
	L.append("- 字符串键与 StringName 键在字典里视作同一键，排除列表按字符串比，两种写法结果相同。")
	L.append("- 格阵按字典插入序：章节资源里的键序一旦变动（例如重新保存时换序），同种子生成的类型会变；环形先排序键，不受影响。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

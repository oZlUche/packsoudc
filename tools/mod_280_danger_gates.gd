## MOD-280：真实生成图（free_mode 开局）逐区明细：区、危险、规模、口（按点去重）、每个口上的跨界边数、区外邻点、上限、连通、原 validate 挂了什么。
##
##     godot --headless --path . --script res://tools/mod_280_danger_gates.gd -- --out [out.md]
extends SceneTree


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var lines: PackedStringArray = ["# MOD-280 高危区逐区明细", "", "free_mode 开局图。口 = 区内连着区外的点（按点去重）；「口上边数」= 每个口身上的跨界边。工具：`tools/mod_280_danger_gates.gd`。", "",
		"| 种子 | 区 | 类 | 规模 | 口 | 口上边数 | 跨界边 | 区外邻点 | 上限 | 连通 | 本卡判 | 原 validate | 一致 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	for s in range(1, 7):
		var run := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
		var rep := Mod280Gates.report(run.map)
		for r in rep["rows"]:
			var orig: Array = (rep["orig"] as Dictionary).get(String(r["zone"]), [])
			lines.append("| %d | %s | %s | %d | %s | %s | %d | %s | %d | %s | %s | %s | %s |" % [s, String(r["zone"]), String(r["kind"]), int(r["size"]), str(r["gates"]), str(r["gate_edges"]),
				(r["crossing"] as Array).size(), str(r["outside"]), int(r["cap"]), "是" if bool(r["connected"]) else "否", ",".join(r["fails"]) if not (r["fails"] as Array).is_empty() else "—",
				",".join(orig) if not orig.is_empty() else "—", "是" if bool(rep["ok"]) else "否"])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)

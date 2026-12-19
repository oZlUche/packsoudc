## MOD-568：地图缩放锚点、边界与屏外回中逐行表（[Mod568ZoomCheck]）。每种视图尺寸：每一下滚轮的位置、缩放前后、
## 实际与预测平移的差、锚点误差、碰到的中心线、指针下的点前后、偏移原因；改尺寸后的不变量；屏外小棋子、回中落点与中断。
##
##     godot --headless --path . --script res://tools/mod_568_zoom_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/ui/test_mod_568_zoom_anchor.gd")

var _frames := 0


## 游戏场景进树跑过一帧才有 flow：第二帧再做
func run() -> void:
	pass


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_work()
	return _frames > 2     # _work 出错没走到 finish：第三帧交给兜底收尾


static func _v(p: Vector2) -> String:
	return "(%.1f, %.1f)" % [p.x, p.y]


func _work() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var r := T.collect(root)
	if not bool(r["ok"]):
		printerr("没进地图")
		finish(1)
		return
	var bad := 0
	var n := 0
	var body: Array[String] = []
	for sz in r["sizes"]:
		body.append("### %s %s" % [sz["name"], _v(T.SIZES[sz["name"]])])
		body.append("")
		body.append("| 操作 | 指针 | 缩放 | 实际平移 | 理想平移 | 平移差 | 锚点误差 | 碰边 | 指针下的点 | 原因 | 对上 |")
		body.append("|---|---|---|---|---|---|---|---|---|---|---|")
		for row in sz["rows"]:
			n += 1
			var ok: bool = (row["diffs"] as Array).is_empty()
			if not ok:
				bad += 1
			body.append("| %s | %s | %.3f→%.3f | %s | %s | %.3f | %.3f | %s | %d→%d | %s | %s |" % [row["tag"], _v(row["at"]), row["z0"], row["z1"], _v(row["pan"]), _v(row["ideal"]),
				row["err_pan"], row["err_anchor"], ",".join(row["hits"]) if not (row["hits"] as Array).is_empty() else "—", row["node0"], row["node1"], row["cause"],
				"是" if ok else "否：" + "；".join(row["diffs"])])
		body.append("")
		for ck in sz["checks"]:
			n += 1
			var ok: bool = (ck["diffs"] as Array).is_empty()
			if not ok:
				bad += 1
			body.append("- %s：视图 %s，缩放 %.3f（下限 %.3f），平移 %s，%s" % [ck["tag"], _v(ck["size"]), ck["z1"], ck["zmin"], _v(ck["pan"]), "在限位内。" if ok else "；".join(ck["diffs"])])
		body.append("- 缩放极限：缩到底 %.3f，放到顶 %.3f。" % [sz["zmin_hit"], sz["zmax_hit"]])
		if bool(sz["dragged_off"]):
			body.append("- 屏外小棋子：位置差 %.3f；点它回中，落点差 %.3f，人落在屏幕 %s，回中后小棋子%s。" % [sz["off_err"], sz["recenter_err"], _v(sz["recenter_at"]), "仍在" if sz["off_after"] else "收起"])
			if sz.has("tween_started"):
				body.append("- 中断回中：开动画点小棋子后在平移（%s），马上滚轮后不再跟（%s）。" % ["是" if sz["tween_started"] else "否", "仍在跟" if sz["interrupt_following"] else "作罢"])
		else:
			body.append("- 屏外小棋子：限位挡住，人拖不出屏（未测）。")
		body.append("")
	var lines: Array[String] = ["## MOD-568 地图缩放锚点、边界和屏外回中", "",
		"共 %d 行；对不上 %d 行。纸（画布）%s。整套操作发出的点击节点信号：%d 次；人的位置、时钟、已付步数前后：%s → %s。" % [n, bad, r["paper"], r["pressed"], r["before"], r["after"]],
		"「理想平移」= 缩放前指针下的画布点缩放后仍在指针下；「原因」：— 锚点没丢，限位 = 碰到中心线限位而偏，误差 = 没碰边也偏。", ""]
	lines.append_array(body)
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)

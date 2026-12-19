## MOD-572：侵蚀预警带逐步表（[Mod572ErosionBands]）。每一步：动作、行动时钟、侵蚀时钟、推算（已侵蚀档 / 下次推进点 / 剩几点 / 预警档）、
## 侵蚀场状态、视图的绘制输入（eroded / warn）、带内节点（已侵蚀几个、预警档有哪些点）、这一步里的真实推进与预警事件、判定。
##
##     godot --headless --path . --script res://tools/mod_572_erosion_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/ui/test_mod_572_erosion_bands.gd")

var _frames := 0


## 游戏场景进树跑过一帧才有 flow：第二帧再做
func run() -> void:
	pass


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_work()
	return _frames > 2     # _work 出错没走到 finish：第三帧交给兜底收尾


func _work() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var r := T.collect(root)
	if not bool(r["ok"]):
		printerr(r.get("why", "没进地图"))
		finish(1)
		return
	var bad := 0
	var lines: Array[String] = []
	for row in r["rows"]:
		var ok: bool = (row["diffs"] as Array).is_empty()
		if not ok:
			bad += 1
		var w: Dictionary = row["want"]
		var v: Dictionary = row["view"]
		var fd: Dictionary = row["field"]
		lines.append("| %s | %d | %d | %s | %s | %s | %s | %s | %s | %s |" % [row["tag"], row["clock"], row["eclock"],
			"—" if w.has("none") else "%d / %d / %d / %d" % [w["eroded"], w["next_at"], w["left"], w["warn"]],
			"—" if fd.is_empty() else "%d / %d" % [fd["eroded"], fd["next_at"]],
			"{}" if v.is_empty() else "%d / %d" % [int(v.get("eroded", -1)), int(v.get("warn", -1))],
			"%d / %s" % [row["ero_n"], row["warn_ids"]], "；".join(row["events"]) if not (row["events"] as Array).is_empty() else "—",
			row["status"], "是" if ok else "否：" + "；".join(row["diffs"])])
	var m: Dictionary = r["mech"]
	var head: Array[String] = ["## MOD-572 侵蚀预警带与实际扩散时点", "",
		"难度 %s（自然开出的侵蚀）：第 %d 点开始、每 %d 点推进一档、提前 %d 点预警、最内一档 %d。共 %d 行；对不上 %d 行。" % [m["difficulty"], m["first"], m["interval"], m["lead"], m["max"], (r["rows"] as Array).size(), bad],
		"「推算」= 已侵蚀档 / 下次推进点 / 剩几点 / 预警档（闭式，只看侵蚀时钟）；「场」= 已侵蚀档 / 下次推进点；「视图」= 交给 MapView._draw_erosion 的 eroded / warn；「带内」= 已侵蚀的点数 / 预警档的点。判定：对上（有预警）、无预警（该不预警也没预警）、停用、没刷新（场对、视图旧）、场不对。没取像素：比的是绘制输入。", "",
		"| 动作 | 行动时钟 | 侵蚀时钟 | 推算 | 场 | 视图 | 带内 | 真实事件 | 判定 | 对上 |", "|---|---|---|---|---|---|---|---|---|---|"]
	head.append_array(lines)
	var md := "\n".join(head) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，对不上 %d）" % [out, (r["rows"] as Array).size(), bad])
	else:
		print(md)
	finish(0)

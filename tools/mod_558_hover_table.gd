## MOD-558：地图悬停浮窗逐行表（[Mod558HoverSources] 独立状态表 × 真实悬停入口）。四组开关（节点浮窗 × 行动预览）× 九种场景，
## 加侵蚀回退（注入）；每行列来源各段有无、判定动作、出现的段、是否沿用旧窗、实显、对上；再列悬停前后快照与行动前后对照。
##
##     godot --headless --path . --script res://tools/mod_558_hover_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/ui/test_mod_558_hover_sources.gd")


var _frames := 0


## 游戏场景要进树跑过一帧才有 flow：等两帧再做
func run() -> void:
	pass


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_work()
	return false


func _work() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var r := T.collect(root)
	if not bool(r["ok"]):
		printerr("没进地图")
		finish(1)
		return
	var rows: Array = r["rows"]
	var bad := 0
	var body: Array[String] = ["| 开关 | 场景 | 点 | 类 | 路步 | 来源有字的段 | 判定 | 出现的段 | 沿用旧窗 | 实显 | 钉住 | 对上 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for row in rows:
		var ok: bool = (row["diffs"] as Array).is_empty()
		if not ok:
			bad += 1
		body.append("| %s | %s | %d | %s | %d | %s | %s | %s | %s | %s | %s | %s |" % [row["combo"], row["scene"], row["id"], row["kind"], row["path_n"],
			row["src"] if row["src"] != "" else "—", row["action"], ",".join(row["segs"]) if not (row["segs"] as Array).is_empty() else "—",
			"是" if row["reuse"] else "", "是" if row["visible"] else "否", "是" if row["pinned"] else "", "是" if ok else "否：" + "；".join(row["diffs"])])
	var st: Dictionary = r["step"]
	var same: bool = r["snap_before"] == r["snap_mid"] and r["snap_mid"] == r["snap_after"]
	var lines: Array[String] = ["## MOD-558 地图悬停提示与行动预览的独立开关", "",
		"共 %d 行；对不上 %d 行。「来源有字的段」= 各来源这一刻给不给得出字（不等于会出现）；「出现的段」= 独立状态表判的。base 普通说明、stash 地面、preview 行动预览、fallback 侵蚀预告（预览没字时的回退）、hunt 猎手。" % [rows.size(), bad], "",
		"悬停前后快照（时钟、已付步数、last_cost、位置、已知地点、路程、探索、钱、随机数各流）：%s。四组开关八场景后、全图每点再悬停 20 遍后都比过。" % ("全部相同" if same else "有变化：%s → %s → %s" % [r["snap_before"], r["snap_mid"], r["snap_after"]]), "",
		"行动前后对照：预览开时邻点 %d 报价 %d、cost_of %d；关掉预览后悬停（浮窗里有没有预览行：%s），真走一步 %s，时钟 +%d。" % [st["to"], st["preview"], st["quoted"], "有" if st["off_has_preview"] else "没有", "成功" if st["ok"] else "失败", st["spent"]], ""]
	lines.append_array(body)
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，对不上 %d）" % [out, rows.size(), bad])
	else:
		print(md)
	finish(0)

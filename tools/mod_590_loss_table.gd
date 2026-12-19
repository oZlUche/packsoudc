## MOD-590：侵蚀预告的可命中物品与到限损毁 —— 几种局面逐项对 ActionPreview，再换随机流种子真走看落点。
## 用法：godot --headless --path . --script res://tools/mod_590_loss_table.gd -- [--trials=50] [--out=路径.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_590_loss_range.gd")
const L := preload("res://core/run/mod_590/mod590_loss_range.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")

## [名字, 层数（-1 = 钉住）, 走两步?]
const ROWS := [
	["空池", [], false], ["全不合格（钉住）", [-1, -1], false], ["唯一差一层", [2], false],
	["混合余量", [0, 1, 2], false], ["同定义两件都没层", [0, 0], false], ["同定义两件都差一层", [2, 2], false],
	["走两步：差 1 和差 2", [2, 1], true], ["走两步：两件各差两层", [1, 1], true], ["走两步：差 1 和没层", [2, 0], true],
]


func _initialize() -> void:
	var trials := 50
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trials="):
			trials = int(a.substr(9))
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	var c = NodeScreens._content()
	var lines: Array[String] = []
	lines.append("## MOD-590 侵蚀预告：可命中物品与到限损毁")
	lines.append("")
	lines.append("配置：自由模式，进阶九（320 的旧数补回，同 test_ten_ascensions_320），种子 7；背包只留包，放同一定义的若干件，层数按表；全图侵蚀到底（每个点深 ≥ 起始层），相邻两点都够深。")
	lines.append("命令：`godot --headless --path . --script res://tools/mod_590_loss_table.gd -- --trials=%d`" % trials)
	lines.append("")
	lines.append("### 推导与预告")
	lines.append("")
	lines.append("| 局面 | 合格池（差几层） | 击数 必中 / 可能 | 落层 | 累层毁 | 层 | 毁 | 预告 层 / 毁 | 差异 |")
	lines.append("|---|---|---|---|---|---|---|---|---|")
	for row in ROWS:
		var d := T.make(c, row[1])
		if d.is_empty():
			lines.append("| %s | 没测成 |  |  |  |  |  |  |  |" % row[0])
			continue
		var run: RunState = d["run"]
		var path: Array[int] = d["back"] if row[2] else d["path"]
		var mine := L.of(run, path)
		var pv := ActionPreview.of(run, path)
		var p: Dictionary = mine["plan"]
		var lefts := L.lefts_of(mine["pool"])
		var diffs: Array = L.compare(mine, pv).map(func(x: Dictionary) -> String: return String(x["kind"]))
		lines.append("| %s | %s | %d / %d | %s | %s | %s | %s | %d / %d | %s |" % [row[0], str(lefts), int(p["layer_sure"]), int(p["layer_maybe"]),
			_r(mine["layer"]), _r(mine["cumulative"]), L.LABEL[mine["layer_class"]], L.LABEL[mine["loss_class"]],
			int(pv.get(ActionPreview.ITEM_LAYER, -1)), int(pv.get(ActionPreview.ITEM_LOSS, -1)), "一致" if diffs.is_empty() else "；".join(diffs)])
		run.dispose()
	lines.append("")
	lines.append("### 真实落点（换 %d 个随机流种子真走；只看在不在范围里，不用它推断必然）" % trials)
	lines.append("")
	lines.append("| 局面 | 推导累层毁 | 实际毁件分布 | 推导落层 | 实际落层 | 越界 |")
	lines.append("|---|---|---|---|---|---|")
	for row in ROWS:
		if (row[1] as Array).is_empty() or (row[1] as Array).has(-1):
			continue
		var r := T.real_landing(c, row[1], row[2], trials)
		if r.is_empty():
			lines.append("| %s | 没测成 |  |  |  |  |" % row[0])
			continue
		var keys: Array = (r["hist"] as Dictionary).keys()
		keys.sort()
		var hist: Array[String] = []
		for k in keys:
			hist.append("%d 件 ×%d" % [int(k), int(r["hist"][k])])
		lines.append("| %s | %s | %s | %s | %s | %d |" % [row[0], _r(r["range"]), "，".join(hist), _r(r["layer"]), str(r["lands"]), int(r["outside"])])
	var text := "\n".join(lines) + "\n"
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写好了 ", out_path)
	quit()


static func _r(a: Array) -> String:
	return str(a[0]) if int(a[0]) == int(a[1]) else "%d～%d" % [int(a[0]), int(a[1])]

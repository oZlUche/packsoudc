## MOD-563 证据：godot --headless --path . --script res://tools/mod_563_map_view_cache.gd -- --out <md> [--seed N] [--other N]
extends SceneTree

const X := preload("res://core/run/mod_563/mod563_cache.gd")
const EDITOR := "res://ui/map_editor/map_editor.tscn"
const VIEW := "res://ui/map/map_view.gd"


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := ""
	var sd := 7
	var other := 11
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--seed" and i + 1 < args.size():
			sd = int(args[i + 1])
		if args[i] == "--other" and i + 1 < args.size():
			other = int(args[i + 1])
	var ed = load(EDITOR).instantiate()
	root.add_child(ed)
	await process_frame
	var c := X.new()
	c.editor = ed
	var host := root
	c.factory = func() -> Object:
		var v: Control = load(VIEW).new()
		host.add_child(v)
		return v
	var L: PackedStringArray = []
	L.append("# MOD-563 地图校验后区块与岔路口显示是否刷新（工具 tools/mod_563_map_view_cache.gd 生成）")
	L.append("")
	L.append("基图：free_mode 章节 map_source 按根种子 %d 解析；换图用种子 %d。每步先做操作，再照 _draw 取 _zones / _junctions，与同尺寸同镜头新建视图独立重算对照。" % [sd, other])
	L.append("")
	L.append("状态：首次计算 = 显示时第一次取；命中 = 键没变、直接用旧结果且与参照一致；仅缓存重算 = 键变了（只因版本）、重算结果与上一步相同；镜头重算 / 换图重算 = 因镜头或图对象重算；拓扑改变 = 参照的成员或路口集合与上一步不同；旧图未刷新 = 显示结果与参照不同。")
	var stale_total := 0
	for sc: Dictionary in X.scenes(sd, other):
		var r: Dictionary = c.run_scene(sc)
		L.append("")
		L.append("## %s" % r["name"])
		L.append("")
		L.append("%s；宿主：%s。" % [r["note"], "编辑器视图" if r["host"] == "editor" else "独立视图"])
		L.append("")
		L.append("| 步 | 操作 | 图 | 版本 前→后 | 缩放 | 平移 | 区块键命中 | 路口键命中 | 区块 | 路口 | 区块数 显示/参照 | 四岔/三岔 | 落点在块内 显示/参照 | 外缘最大差 | 只在显示 / 只在参照 |")
		L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row: Dictionary in r["rows"]:
			var cmp: Dictionary = row["cmp"]
			L.append("| %d | %s | 图%d | %d→%d | %.3f | (%.1f, %.1f) | %s | %s | %s | %s | %d/%d | %d/%d | %d/%d | %s | %s / %s |" % [
				int(row["i"]), row["op"], int(row["graph"]), int(row["ver"][0]), int(row["ver"][1]), float(row["zoom"]),
				(row["pan"] as Vector2).x, (row["pan"] as Vector2).y,
				"是" if bool(row["hit"]["zone"]) else "否", "是" if bool(row["hit"]["junction"]) else "否",
				row["zone"], row["junction"], int(row["zones"]), int(row["fresh_zones"]),
				int(row["junctions"][0]), int(row["junctions"][1]), int(cmp["inside"][0]), int(cmp["inside"][1]),
				"%.3f" % float(cmp["gap"]) if float(cmp["gap"]) >= 0.0 else "形状不同",
				_list(cmp["only_cache"]), _list(cmp["only_fresh"])])
		L.append("")
		if int(r["first"]) >= 0:
			stale_total += 1
			L.append("首次偏差：第 %d 步；前后操作：%s。未刷新步：%s。" % [int(r["first"]), " → ".join(r["around"]), _list(r["stale"])])
		else:
			L.append("无偏差；两份缓存都命中的步：%s。" % _list(r["hits"]))
	L.append("")
	L.append("有旧图未刷新的情形 %d 个。" % stale_total)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	ed.queue_free()
	quit(0)

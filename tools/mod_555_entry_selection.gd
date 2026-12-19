## MOD-555 证据：godot --headless --path . --script res://tools/mod_555_entry_selection.gd -- --out <md> [--seed N]
extends SceneTree

const X := preload("res://core/run/mod_555/mod555_entry.gd")
const EDITOR := "res://ui/map_editor/map_editor.tscn"


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := ""
	var sd := 5301
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--seed" and i + 1 < args.size():
			sd = int(args[i + 1])
	var ed = load(EDITOR).instantiate()
	root.add_child(ed)
	await process_frame
	var c := X.content()
	var base := X.base_map(sd)
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-555 编辑器入口标记与实际可选出生点（工具 tools/mod_555_entry_selection.gd 生成）")
	L.append("")
	L.append("基图：章节原配置 small 规模（单侧环图），根种子 %d；入口 %s，路线 entry_id %s。" % [sd, str(base.entry_ids), str(X.route_entries(base))])
	L.append("")
	L.append("| 情形 | 改了什么 | 类型变化 | 入口 / spawn 类型 / 路线 entry_id | 阻断 | 建议 | 候选：选点返回、当前位置、降级、留下路线、加粗下标、可走邻点 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for sc: Dictionary in X.scenes(base):
		var r: Dictionary = c.run_scene(ed, base, sc, sd)
		var ok := (r["bad"] as Array).is_empty() and bool(r["same_graph"])
		if not ok:
			bad += 1
		var picks: Array = []
		for p: Dictionary in r["picks"]:
			var g: Dictionary = p["got"]
			picks.append("%d（%s）：%s" % [int(p["id"]), r["types"][p["id"]], ("选上（开局时类型 %s），站 %d，降级 %s，路线 %s，加粗 %d（选前悬停 %d），邻点 %d，点上内容 %s，待打 %s" % [g["type_at_start"], int(g["current"]), str(g["demoted"]), str(g["kept"]), int(g["bold"]), int(p["want"]["hover"]), int(g["moves"]), _list(g["content"]), "是" if bool(g["pending_battle"]) else "否"]) if bool(g.get("ok", false)) else "选不上（选前悬停 %d）" % int(p["want"]["hover"])])
		L.append("| %s | %s | %s | %s / %s / %s | %s | %s | %s | %s |" % [r["name"], r["note"], str(r["changed"]) if not (r["changed"] as Dictionary).is_empty() else "—", str(r["entries"]), str(r["spawn"]), str(r["routes"]),
			_list(r["blocking"]), _list(r["advisory"]), "<br>".join(picks) if r["started"] else "阻断，不开局", "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	ed.queue_free()
	quit(0 if bad == 0 else 1)

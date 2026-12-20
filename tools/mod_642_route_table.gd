## MOD-642 逐步表：五种情形 × 鼠标 / 键盘（中文）+ 鼠标英文一轮。
## godot --headless --path . --script res://tools/mod_642_route_table.gd -- --out <md> [--only <kind>]
extends SceneTree

const Run := preload("res://tools/mod_642_route_run.gd")

var out_path := ""
var only := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var md: Array[String] = ["# MOD-642 逐步表", "", "资源差 = 与上一步比；副本 = 只在看着科技时按开放状态给面板 / 说明板。", ""]
	for kind in Run.KINDS:
		if only != "" and kind != only:
			continue
		for pair in [["mouse", "zh"], ["keyboard", "zh"], ["mouse", "en"]]:
			var res: Dictionary = await Run.scenario(root, kind, pair[0], pair[1])
			md.append_array(table(res))
	var text := "\n".join(md)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
	quit()


static func table(res: Dictionary) -> Array[String]:
	var o: Array[String] = ["## %s · %s · %s" % [Run.ABOUT[res["kind"]], res["mode"], res["lang"]], ""]
	for n in res["notes"]:
		o.append("- " + n)
	o.append("")
	o.append("| 步 | 页 | 中列显示 | 开放 | 说明板（见/全） | 去办（见/全） | 焦点 | 副本一致 | meta.changed | 告示 | 资源差 |")
	o.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for r in res["rows"]:
		o.append("| %s | %s | %s | %s | %d/%d | %d/%d | %s | %s | %d | %s | %s |" % [r["step"], r["page"], r["shown"], "开" if r["open"] else "未开",
			r["papers"], r["papers_all"], r["go_keys"], r["go_all"], r["focus"], "是" if r["agree"] else "**否**", r["changed"], r["notice"], r["res"]])
	o.append("")
	return o

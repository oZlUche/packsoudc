## MOD-639 逐帧表：四种背包变化 × 中英，悬停局与不悬停对照局。
## godot --headless --path . --script res://tools/mod_639_hover_table.gd -- --out <md>
extends SceneTree

const Run := preload("res://tools/mod_639_hover_run.gd")

var out_path := ""
var only := ""
var shots := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var md: Array[String] = ["# MOD-639 逐帧表", ""]
	for kind in Run.KINDS:
		if only != "" and kind != only:
			continue
		for lang in ["zh", "en"]:
			var res: Dictionary = await Run.scenario(root, kind, lang, true, shots)
			md.append_array(table(res))
		var ref: Dictionary = await Run.scenario(root, kind, "zh", false)
		md.append("对照（不悬停不开包）：%s" % str(ref["walk"]))
		md.append("")
	var text := "\n".join(md)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
	quit()


static func table(res: Dictionary) -> Array[String]:
	var o: Array[String] = ["## %s · %s" % [Run.ABOUT.get(res["kind"], res["kind"]), res["lang"]], ""]
	for a in res["adjust"]:
		o.append("- " + a)
	for n in res["notes"]:
		o.append("- " + n)
	o.append("")
	o.append("| 时刻 | 遮罩 | 悬停点 | 路线 | 浮窗 | 浮窗道具行 | 原提示道具 | 合格件 | 副本道具/毁 | 原=副本 | 差异 |")
	o.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for row in res["rows"]:
		var l: Dictionary = row[1]
		o.append("| %s | %s | %d | %s | %s | %s | %d | %d | %d/%d | %s | %s |" % [row[0], "开" if l["bag"] else "-", l["hover"], l["trail"], "显示" if l["tip_on"] else "无",
			"有" if l["tip_item"] else "无", l["raw_item"], l["eligible"], l["bag_item"], l["bag_loss"], "是" if l["same"] else "否", l["diff"]])
	o.append("")
	o.append("悬停前后指纹相同：%s；包里变化后到移回指纹相同：%s" % [str(res.get("fp_hover_same", "-")), str(res.get("fp_look_same", "-"))])
	o.append("")
	o.append("实走：%s" % str(res["walk"]))
	o.append("")
	return o

## MOD-564：撤离确认面板逐样例表（[Mod564ExtractLedger]）。每个样例列布置、面板逐行文字、确定键灰不灰与提示、
## 背包与地上每件（uid、件数、破损、面板标价、结算价值、算不算带出）、确认结果与结算（带出件数、价值、余额）、对上。
##
##     godot --headless --path . --script res://tools/mod_564_extract_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/ui/test_mod_564_extract_ledger.gd")

var _frames := 0


## 游戏场景进树跑过一帧才有 flow：第二帧再做
func run() -> void:
	pass


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_work()
	return false


func _work() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var rows := T.collect(root)
	var bad := 0
	var body: Array[String] = []
	for r in rows:
		var ok: bool = (r["diffs"] as Array).is_empty()
		if not ok:
			bad += 1
		body.append("### %s" % r["name"])
		body.append("")
		body.append("撤离点 %d；布置：%s。%s" % [r["node"], r.get("setup", "—"), "对上。" if ok else "对不上：" + "；".join(r["diffs"])])
		body.append("")
		if r.has("first"):
			body.append("首开面板：" + " ／ ".join((r["first"] as Array).map(func(x: Array) -> String: return "%s：%s" % [x[0], x[1]])) + "；取消后面板关了：%s。" % ("是" if r["cancel_closed"] else "否"))
			body.append("")
		if not r.has("panel"):
			continue
		var p: Dictionary = r["panel"]
		body.append("面板：" + " ／ ".join((p["lines"] as Array).map(func(x: Array) -> String: return "%s：%s" % [x[0], x[1]])))
		body.append("")
		body.append("确定键：%s；提示：%s。按确定：%s。" % ["灰" if p["disabled"] else "可按", p["tip"] if String(p["tip"]) != "" else "无", "撤成" if r["confirmed"] else "没撤成"])
		body.append("")
		var e: Dictionary = r["expect"]
		body.append("| 位置 | 道具#uid（复算时） | 件数 | 破损 | 稀有(定义) | 面板标价 | 结算价值 | 算带出 |")
		body.append("|---|---|---|---|---|---|---|---|")
		for it in e["carried"]:
			body.append("| 背包 | %s#%d | %d | %s | %d | %d | %d | %s |" % [it["id"], it["uid"], it["stack"], "是" if it["broken"] else "", it["def_rarity"], it["label"], it["settle"], "是" if it["counts"] else "否"])
		for it in e["ground"]:
			body.append("| 地上 | %s#%d | %d | %s | %d | %d | — | 否 |" % [it["id"], it["uid"], it["stack"], "是" if it["broken"] else "", it["def_rarity"], it["label"]])
		body.append("")
		var res: Dictionary = r["result"]
		if res.is_empty():
			body.append("结算：无（没撤成，不报带出）。")
		else:
			body.append("结算：带出 %d 件，价值 %d（面板标价合计 %d），余额 %d（复算 %d）。" % [res["carried"], res["value"], e["carried_label"], res["balance"], e["coins"]])
		body.append("")
	var lines: Array[String] = ["## MOD-564 撤离确认面板的携带清单与地面余物", "",
		"共 %d 个样例；对不上 %d 个。站上撤离点、钱、背包与地上的实物是注入布置；面板、确认、结算走宿主原路。「面板标价」= 面板每件按定义的价（ItemValue.of）；「结算价值」= 结算按实例的价（堆叠、破损、袋子倍率）。uid 是复算时记下的，结算入库会重编，比对按同一个实例。" % [rows.size(), bad], ""]
	lines.append_array(body)
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 个样例，对不上 %d）" % [out, rows.size(), bad])
	else:
		print(md)
	finish(0)

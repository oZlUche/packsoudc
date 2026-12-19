## MOD-393：物品拿放的材质归类与音效键对照表（[Mod393MaterialCues]）。只读默认音效表和物品库，不播放、不改表和素材。
## 先列 6 个拿放键的查表 / 文件，再按归类原因和命中标签汇总全库，最后逐件列出两组都命中（后一组被挡住）的物品。
##
##     godot --headless --path . --script res://tools/mod_393_cue_table.gd -- [--out=路径.md]
extends CliTool


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var table := CueTable.load_default()
	var db := ItemDatabase.new()
	db.load_dir()
	var cat := Mod393MaterialCues.catalog(db, table)
	var lines: Array[String] = ["## MOD-393 拿放音效：材质归类 vs 音效表", "",
		"物品 %d 件；归类 %s；原因 %s；两组都命中 %d 件；对不上或缺声 %d 件。读表错误 %d 条。" % [db.all_ids().size(),
			JSON.stringify(cat["by_class"]), JSON.stringify(cat["by_reason"]), cat["shadowed"], (cat["bad"] as Array).size(), table.errors.size()], "",
		"### 6 个拿放键", "", "| 键 | 解到 | 别名 | 查表 | 文件 | 在不在 |", "|---|---|---|---|---|---|"]
	for g in Mod393MaterialCues.cue_grid(table):
		lines.append("| `%s` | `%s` | %s | %s | %s | %s |" % [g["cue"], g["resolved"], "是" if g["alias"] else "", g["lookup"],
			", ".join((g["files"] as Array).map(func(f): return f["file"])), "是" if g["all_exist"] else "否"])
	var by_tag := {}
	var shadow_rows: Array[String] = []
	for r in cat["rows"]:
		var tc: Dictionary = r["trace"]
		var key := "%s ← %s" % [tc["chosen"], tc["tag"] if tc["reason"] == Mod393MaterialCues.BY_GROUP else tc["reason"]]
		by_tag[key] = int(by_tag.get(key, 0)) + 1
		var groups := {}
		for h in tc["hits"]:
			groups[h["group"]] = true
		if groups.size() > 1:
			shadow_rows.append("| `%s` | %s | %s | %s | %s |" % [tc["id"], tc["material"] if tc["material"] != "" else "—", "、".join(tc["tags"]),
				"，".join((tc["hits"] as Array).map(func(h): return "%s/%s（%s）" % [h["group"], h["tag"], h["via"]])), tc["chosen"]])
	lines.append_array(["", "### 归类来源（类 ← 第一个命中的标签 / 原因）", "", "| 来源 | 件数 |", "|---|---|"])
	var keys := by_tag.keys()
	keys.sort()
	for k in keys:
		lines.append("| %s | %d |" % [k, by_tag[k]])
	lines.append_array(["", "### 两组都命中的物品（金属组在前，皮组被挡住）", "", "| 物品 | 材质 | 标签 | 命中 | 归类 |", "|---|---|---|---|---|"])
	lines.append_array(shadow_rows)
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 件，挡住 %d，坏 %d）" % [out, db.all_ids().size(), cat["shadowed"], (cat["bad"] as Array).size()])
	else:
		print(md)
	finish(0)

## MOD-408 证据表：真实物品五档分布、与原不一致 / 重复格 / 换向不稳的件，样例形状逐朝向，越界档与按下限称呼的对照。
## godot --headless --path . --script res://tools/mod_408_volume_bands.gd
extends SceneTree

const X := preload("res://core/run/mod_408/mod408_volume.gd")
const T := preload("res://tests/run/test_mod_408_volume.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-408 物品体积档与逐朝向占格", ""]
	var db := ItemDatabase.new()
	db.load_dir()
	var s := X.scan(db)
	out.append("## 真实物品表（%d 件）" % int(s["n"]))
	out.append("")
	out.append("| 档 | 中文 | 英文 | 件数 |")
	out.append("| --- | --- | --- | --- |")
	for g in 5:
		var nm: Dictionary = X._names(g)
		out.append("| %d | %s | %s | %d |" % [g, nm["zh"]["size"], nm["en"]["size"], int(s["bands"][g])])
	out.append("")
	out.append("与原不一致：%s；重复格：%s；换向不稳 / 源变：%s" % [_ids(s["differ"]), _ids(s["dup"]), _ids(s["unstable"])])
	out.append("")
	out.append("## 样例形状（逐朝向：独立格数 / 外框 / 原外框 / 原列出格数 / 同格）")
	out.append("")
	out.append("| 形状 | 列出 | 实占 | 原格数 | 档 | 原档 | 朝向 0 | 朝向 1 | 朝向 2 | 朝向 3 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	var dup := T._def(["1"], "dup")
	var cs: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 0), Vector2i(1, 0)]
	dup.shape.cells = cs
	var none := ItemDef.new()
	none.id = &"none"
	none.shape = null
	var samples := [["空心 3x3", T._def(["111", "101", "111"])], ["满 3x3", T._def(["111", "111", "111"])], ["一行 6", T._line(6)],
		["L 4", T._def(["10", "10", "11"])], ["一格", T._line(1)], ["重复格（0,0 列两次）", dup], ["无形状", none]]
	for sm in samples:
		var r := X.row(sm[1])
		var cells: Array[String] = []
		for o in r["rots"]:
			cells.append("%d / %dx%d / %dx%d / %d / %s" % [int(o["count"]), o["bbox"].x, o["bbox"].y, o["host_bbox"].x, o["host_bbox"].y, int(o["host_listed"]), "是" if o["same_cells"] else "否"])
		while cells.size() < 4:
			cells.append("—")
		out.append("| %s | %d | %d | %d | %d | %d | %s |" % [sm[0], int(r["listed"]), int(r["real"]), int(r["host_cells"]), int(r["grade"]), int(r["host_grade"]), " | ".join(cells)])
	out.append("")
	out.append("## 越界档：显示钳制与「恰好某档」的实际筛选（样本 1 / 3 / 13 格三件）")
	out.append("")
	out.append("| 档 | 显示 | 筛中 |")
	out.append("| --- | --- | --- |")
	var items := [T._line(1), T._line(3), T._line(13)]
	for g in [-1, 0, 1, 4, 5]:
		var c := X.clamp_case(g, items)
		out.append("| %d | %s | %d |" % [g, c["label"]["zh"]["grade"], int(c["hits"])])
	out.append("")
	out.append("## 按格数下限写的称呼（ItemTriggeredDeed / OfferingRule 用 grade_of_cells(min_cells) 取名）")
	out.append("")
	out.append("| 下限 | 称呼 | 该档起点 | 同档筛不进的格数 |")
	out.append("| --- | --- | --- | --- |")
	for m in [1, 2, 5, 7, 9, 11, 13]:
		var f := X.floor_label(m)
		out.append("| %d | %s | %d | %d |" % [m, f["label_zh"], int(f["band_lo"]), int(f["excluded_in_band"])])
	print("\n".join(out))
	quit(0)


func _ids(a: Array) -> String:
	return "无" if a.is_empty() else ", ".join(a)

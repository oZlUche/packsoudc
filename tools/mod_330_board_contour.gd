## MOD-330：合成缺格盘（单格、长条、内孔、凹口、两种对角相接、外沿缺格）与实盘（三名角色、两个探针），
## 原 BoardContour.pieces 与独立还原逐件对照，列件数、对角顶点、压格、外框、盘外取格、稳定性与缩放接缝。只做逻辑对照，不看实屏。
##
##     godot --headless --path . --script res://tools/mod_330_board_contour.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_330_contour.gd")


static func _row(name: String, size: Vector2i, r: Dictionary, seam: String) -> String:
	var b: Array = r["bounds"]
	var bs := "%s → %s" % [str(b[0]), str(b[1])] if b.size() == 2 else "—"
	var cn: Dictionary = r["counts"]
	return "| %s | %dx%d | %d | %d / %d / %d | %s | %d | %s | %d | %s | %s | %s |" % [name, size.x, size.y, int(r["cells"]), int(cn["edge"]), int(cn["inner"]),
		int(cn["outer"]), str(r["pinch"]) if not (r["pinch"] as Array).is_empty() else "—", (r["overlap"] as Array).size(), bs, (r["asked_out"] as Array).size(),
		"是" if r["stable"] else "否", seam, "无差" if r["same"] and r["pinch_same"] and r["order_ok"] else "差：" + String(r["first"])]


static func _seam(size: Vector2i, usable: Callable) -> String:
	var worst := 0.0
	var un := 0
	for k in [0.5, 0.75, 0.8, 4.0 / 3.0]:
		var s := Mod330Contour.seams(size, usable, k, Vector2(6, 6))
		worst = maxf(worst, float(s["worst"]))
		un += int(s["unmatched"])
	return "%.5f / %d" % [worst, un]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var head := "| 盘 | 尺寸 | 可用格 | 直边 / 凹角 / 凸角 | 对角顶点 | 压格件 | 外框 | 盘外取格 | 两次一样 | 缩放最大差 / 对不上 | 对照 |"
	var sep := "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"
	var lines: PackedStringArray = ["# MOD-330 缺格棋盘边框与对角接触校验", "", "工具：`tools/mod_330_board_contour.gd`。逻辑对照：原 BoardContour.pieces / pinch_points 与按外露边独立还原逐件比（名字 + 矩形多重集）；缩放取 k = 0.5 / 0.75 / 0.8 / 4/3、平移 (6,6)。实屏观察不在这里。", "",
		"## 合成盘", "", head, sep]
	var cases := T._cases()
	for name in cases:
		var size: Vector2i = cases[name][0]
		var u := T._usable(cases[name][1])
		lines.append(_row(name, size, Mod330Contour.check(size, u), _seam(size, u)))
	lines.append_array(["", "## 实盘（照 shape_board 挖格；导入器对角报错条数）", "",
		"| 角色 | 尺寸 | 缺格 | 框认格 | 能放格 | 导入器对角报错 | 对角顶点 | 对照 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"])
	var c := T.CS._content()
	var defs: Array = []
	defs.append_array(c.characters)
	var probe := (c.characters[0] as CharacterDef).duplicate(true) as CharacterDef
	probe.id = &"probe_330"
	probe.board_size = Vector2i(5, 4)
	probe.board_mask = [Vector2i(0, 0), Vector2i(4, 3), Vector2i(2, 1)] as Array[Vector2i]
	probe.fixed_items = [] as Array[FixedItem]
	defs.append(probe)
	var bad := probe.duplicate(true) as CharacterDef
	bad.id = &"probe_330_diag"
	bad.board_mask = [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 1), Vector2i(4, 0)] as Array[Vector2i]
	defs.append(bad)
	for d in defs:
		var r := Mod330Contour.board_cells(d, c.items)
		var ck: Dictionary = r["check"]
		lines.append("| %s | %dx%d | %d | %d | %d | %d | %s | %s |" % [r["id"], r["size"].x, r["size"].y, int(r["mask"]), int(r["frame_cells"]), int(r["placeable"]),
			int(r["pinch_errors"]), str(ck["pinch"]) if not (ck["pinch"] as Array).is_empty() else "—", "无差" if ck["same"] and ck["pinch_same"] else "差：" + String(ck["first"])])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()

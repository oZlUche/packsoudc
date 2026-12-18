## MOD-358 对照表：试玩清单逐开局入口、逐种子复走（与原 walk 集合是否相同、怎么停的、到过 / 没到的点、越界首处），
## 再列每个 id 的静态来源与沿途首处。godot --headless --path . --script res://tools/mod_358_slice_visibility.gd -- [--seeds=3] [--out <文件>]
extends SceneTree

const SA := preload("res://core/run/calibration/slice_audit.gd")
const S := preload("res://core/run/mod_358/mod358_slice.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ""
	var n := 3
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		elif String(args[i]).begins_with("--seeds="):
			n = int(String(args[i]).substr(8))
	var seeds: Array = []
	for i in n:
		seeds.append(i + 1)
	var d := S.db()
	var m := SA.load_manifest("slice_ruins")
	var ch := ContentPaths.load_asset("chapters", String(m["chapter"])) as ChapterDef
	var lines: Array[String] = ["# MOD-358 试玩清单与整局可见物品", "",
		"清单 slice_ruins（章节 %s，角色 %s，清单道具 %d 种）；种子 1～%d。「同」= 复走见过的 id 与原 walk 相同；「通过」= 无越界、无没到的点、开得了局。" % [m["chapter"], m["character"], (m["allowed_item_ids"] as Array).size(), n], "",
		"| 开局入口 | 种子 | 同 | 停因 | 撤出 | 到过 | 没到（有内容的） | 越界 | 通过 |", "|---|---|---|---|---|---|---|---|---|"]
	var first_table: Dictionary = {}
	var src_table: Dictionary = {}
	for e in SA.entries(ch):
		var kit: Array[StringName] = []
		kit.assign(e["items"])
		var a := S.audit(m, seeds, d, kit)
		if String(e["label"]) == "不带预设":
			first_table = a["rows"][0]["mine"]["first"]
			src_table = S.sources(m, kit)
			lines.insert(3, "原 check_static（不带预设）：%s" % ("无问题" if (a["problems"] as Array).is_empty() else str(a["problems"])))
			lines.insert(4, "")
		for r in a["rows"]:
			var mm: Dictionary = r["mine"]
			var un: Array = []
			for id in mm["unvisited"]:
				un.append("%d%s" % [id, "（%s）" % ", ".join(PackedStringArray(mm["unvisited_items"][id])) if (mm["unvisited_items"] as Dictionary).has(id) else ""])
			lines.append("| %s | %d | %s | %s %s | %s | %d 个 | %s | %d | %s |" % [e["label"], r["seed"], "是" if bool(r["same"]) else "否", mm["end"], mm["reason"],
				"是" if bool(mm["extracted"]) else "否", (mm["visited"] as Array).size(), "、".join(PackedStringArray(un)) if not un.is_empty() else "—",
				(r["outside"] as Array).size(), "是" if bool(r["passed"]) else "否"])
	lines.append_array(["", "## 每个 id：静态来源与沿途首处（不带预设，种子 1）", "",
		"| id | 静态来源 | 首处：节点 / 动作 / 盒子 / 第几步 |", "|---|---|---|"])
	var ids: Array = src_table.keys()
	for id in first_table:
		if not ids.has(id):
			ids.append(id)
	ids.sort()
	for id in ids:
		var srcs: Array = src_table.get(id, [])
		var st := "、".join(PackedStringArray(srcs.map(func(x: Dictionary) -> String: return "%s %s" % [x["at"], x["field"]])))
		var f: Variant = first_table.get(id, null)
		lines.append("| %s | %s | %s |" % [id, st if st != "" else "（无）",
			"没见到" if f == null else "点 %d / %s / %s / %d" % [int(f["node"]), f["action"], f["box"], int(f["step"])]])
	var text := "\n".join(PackedStringArray(lines)) + "\n"
	print(text)
	if out != "":
		var fa := FileAccess.open(out, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text)
			fa.close()
	quit(0)

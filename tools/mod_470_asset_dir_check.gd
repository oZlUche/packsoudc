## MOD-470 资产目录对照表（样本只建在系统临时目录、用完删；真实目录与导出配置只读）：
##     godot --headless --path . --script res://tools/mod_470_asset_dir_check.gd -- --table
## 退出 0 = 样本与真实目录的枚举、顺序、类型筛选都与独立一致，真实目录与导出配置没被改动，隔离目录已删，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_470/mod470_asset_dir_check.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264700)
	var want := randi()
	seed(20264700)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _f(paths: Array) -> String:
	return ", ".join(PackedStringArray(paths.map(func(p: String) -> String: return p.get_file())))


static func table() -> String:
	var lines: Array[String] = ["# MOD-470 资产目录枚举与按类型装载", "", "运行环境：编辑器式（res:// 直接读源文件）。导出后（源 .tres 不在、只剩 .remap）没有跑，下面「.remap」一节只核枚举与重数。", ""]
	var box := M.sandbox("tool")
	var made := M.build(box)
	lines.append_array(["## 隔离样本", "", "写入顺序：%s；另有子目录 sub/inner.tres、目录 folder.tres。" % ", ".join(PackedStringArray(made.keys())), "",
		"| 筛选 | 枚举 | 独立枚举 | 实际类型 | 筛后 | 独立筛后 | 一致 |", "|---|---|---|---|---|---|---|"])
	for type_name in ["BuffDef", "RecipeDef"]:
		var r := M.compare(box, type_name)
		all_ok = all_ok and r.same_names and r.same_order and r.same_typed
		lines.append("| %s | %s | %s | %s | %s | %s | %s |" % [type_name, ", ".join(PackedStringArray(r.names)), ", ".join(PackedStringArray(r.own_names)),
			", ".join(PackedStringArray(r.types)), _f(r.typed), _f(r.own_typed), "是" if r.same_names and r.same_order and r.same_typed else "否"])
	var ids := M.compare_ids(box)
	all_ok = all_ok and ids.same
	var sub := M.compare(box.path_join("sub"))
	lines.append_array(["", "作者 id：%s（独立 %s）。子目录 sub：%s。" % [str(ids.ids), str(ids.own), str(sub.names)]])
	M.drop(box)
	var empty := M.sandbox("empty")
	var e1 := M.compare(empty, "BuffDef")
	M.drop(empty)
	var e2 := M.compare(empty, "BuffDef")
	all_ok = all_ok and e1.names.is_empty() and e2.names.is_empty() and not DirAccess.dir_exists_absolute(box) and not DirAccess.dir_exists_absolute(empty)
	lines.append("空目录：%s；缺目录：%s。" % [str(e1.names), str(e2.names)])
	var rm := M.sandbox("remap")
	M.build_remap(rm)
	var r2 := M.names_only(rm)
	M.drop(rm)
	all_ok = all_ok and r2.same_names and r2.dups == ["a.tres"]
	lines.append_array(["", "## .remap（只核枚举与重数）", "", "文件：a.tres、a.tres.remap、b.res.remap、c.json.remap、d.tres.remap.remap。",
		"resource_names = %s（独立 %s），重复 %s；ids_in = %s。" % [str(r2.names), str(r2.own_names), str(r2.dups), str(r2.ids)]])
	var real := M.real()
	all_ok = all_ok and real.untouched
	lines.append_array(["", "## 真实目录（只读）", "", "| 目录 | 个数 | 枚举一致 | 装载顺序一致 | 类型 | 筛选 | 筛后一致 | 筛掉 |", "|---|---:|---|---|---|---|---|---:|"])
	for i in real.rows.size():
		var r: Dictionary = real.rows[i]
		var counts := {}
		for ty in r.types:
			counts[ty] = int(counts.get(ty, 0)) + 1
		all_ok = all_ok and r.same_names and r.same_order and bool(r.get("same_typed", true))
		lines.append("| %s | %d | %s | %s | %s | %s | %s | %s |" % [r.dir, r.names.size(), "是" if r.same_names else "否", "是" if r.same_order else "否",
			JSON.stringify(counts), str(M.REAL[i][1]) if M.REAL[i][1] != null else "（不筛）", "是" if r.get("same_typed", true) else "否", str(r.get("dropped", "—"))])
	lines.append_array(["", "| 作者目录 | id 数 | 一致 |", "|---|---:|---|"])
	for r in real.ids:
		all_ok = all_ok and r.same
		lines.append("| %s | %d | %s |" % [r.dir, r.ids.size(), "是" if r.same else "否"])
	lines.append("\n真实目录与 export_presets.cfg（md5 %s）没被改动：%s。" % [real.export_cfg, "是" if real.untouched else "否"])
	return "\n".join(lines)

## MOD-348 参考配装对照表（正式木桩表 + 最小样例；全在副本上算，不碰存档）：
##     godot --headless --path . --script res://tools/mod_348_scenario_audit.gd -- --table
## 退出 0 = 表写完了，每份的问题都包含原 problems、预算七项等于原 budget_of、批次合法数等于原 check_all，
## 且木桩表、物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_348/mod348_scenario_audit.gd")
const T := preload("res://tests/run/test_mod_348_scenario_audit.gd")
const SEED := 20263480

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 与原口径 %s" % ["不变" if same_rand else "有变",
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


static func table() -> String:
	var db := T._items()
	var all := T._all()
	var lines: Array[String] = ["## 正式木桩表（%s，%d 份）" % [ArchetypeBuilder.DEFAULT_PATH, all.size()], ""]
	lines.append("| allow_dropped | 合法 | 挡住 | 放过丢件后过 | 通过 | 原 legal / illegal | 表不变 |")
	lines.append("|---|---:|---:|---:|---:|---|---|")
	var hard := {}
	for allow in [false, true]:
		var res := Q.batch(all, db, 0, allow)
		all_ok = all_ok and bool(res["unchanged"]) and int(res["legal"]) == int(res["original"]["legal"])
		lines.append("| %s | %d | %d | %d | %d | %d / %d | %s |" % ["开" if allow else "关", res["legal"], res["blocked"], res["waived"], res["passed"],
			res["original"]["legal"], res["original"]["illegal"], "是" if res["unchanged"] else "否"])
		for k in res["rows"]:
			var row: Dictionary = res["rows"][k]
			all_ok = all_ok and (row["problems"]["missing"] as Array).is_empty() and bool(row["budget"]["same"])
			if not (row["problems"]["rows"] as Array).is_empty():
				(hard.get_or_add(k, []) as Array).append(row)
	lines.append("")
	lines.append("| 木桩 | 问题 | 关：挡 | 开：挡 | 开：放过原因 |")
	lines.append("|---|---|---|---|---|")
	for k in hard:
		var off: Dictionary = hard[k][0]
		var on: Dictionary = hard[k][1]
		var waived: Array = (on["blocking"]["rows"] as Array).filter(func(r): return String(r["waived"]) != "").map(func(r): return "%s=%s" % [r["text"], r["waived"]])
		lines.append("| %s | %s | %s | %s | %s |" % [k, "，".join(T._texts(off["problems"])), "，".join(off["blocking"]["blocking"]),
			"，".join(on["blocking"]["blocking"]) if not (on["blocking"]["blocking"] as Array).is_empty() else "—", "，".join(waived)])
	lines.append("")
	lines.append("## 最小样例")
	lines.append("")
	lines.append("| 情形 | 原 problems | 本表 | 摆放细节 | 关：挡 | 开：挡 |")
	lines.append("|---|---|---|---|---|---|")
	for c in _cases(db):
		var p := Q.problems(c[1], db, int(c[2]))
		all_ok = all_ok and (p["missing"] as Array).is_empty()
		lines.append("| %s | %s | %s | %s | %s | %s |" % [c[0], _join(p["original"]), _join(T._texts(p)), _join(T._details(p, ScenarioCheck.ILLEGAL) + T._details(p, ScenarioCheck.CORE_MISSING) + T._details(p, ScenarioCheck.OVER_BUDGET)),
			_join(Q.blocking(p, false)["blocking"]), _join(Q.blocking(p, true)["blocking"])])
	return "\n".join(lines)


static func _join(a: Array) -> String:
	return "，".join(a) if not a.is_empty() else "—"


static func _cases(db: ItemDatabase) -> Array:
	var out: Array = []
	var base := T._mini()
	var b := Q.budget(base, db)
	out.append(["合法", base, 0])
	var unk := T._mini()
	(unk["layout"] as Array).append({"id": "no_such_item", "origin": [6, 4], "rot": 0})
	(unk["layout"] as Array).append({"id": "club", "origin": [0, 0], "rot": 0})
	out.append(["未知件 + 重叠", unk, 0])
	var edge := T._mini()
	(edge["layout"] as Array).append({"id": "club", "origin": [7, 5], "rot": 0})
	out.append(["出界", edge, 0])
	var bag := T._mini()
	bag["requires_bag"] = true
	out.append(["要包没包", bag, 0])
	var uniq := T._unique_id(db)
	if uniq != "":
		out.append(["独一件重复", {"board_size": [8, 6], "requires_bag": false, "layout": [{"id": uniq, "origin": [0, 0], "rot": 0}, {"id": uniq, "origin": [4, 3], "rot": 0}]}, 0])
	var core := T._mini()
	core["core"] = ["club", "club", "light_crossbow"]
	out.append(["同名核心缺一", core, 0])
	var drop := T._mini()
	drop["picked"] = ["club", "light_crossbow", "warhammer", "longsword"]
	drop["left"] = ["warhammer"]
	out.append(["声明丢件 + 另缺一件", drop, 0])
	var cap := T._mini()
	cap["budget"] = {"cells": int(b["cells"])}
	out.append(["格子预算 = 实际", cap, 0])
	var cap2 := T._mini()
	cap2["budget"] = {"cells": int(b["cells"]) - 1}
	out.append(["格子预算 = 实际 - 1", cap2, 0])
	out.append(["负重 = 重量", T._mini(), int(b["weight"])])
	out.append(["负重 = 重量 - 1", T._mini(), int(b["weight"]) - 1])
	return out

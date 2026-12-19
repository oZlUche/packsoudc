## MOD-398 证据表：自造逐场清单 → 原段位表 / 主表，与独立重建的段号、场数、有效数、中位数与四分位逐格对照。
## godot --headless --path . --script res://tools/mod_398_bracket_counts.gd
extends SceneTree

const X := preload("res://core/run/mod_398/mod398_brackets.gd")


func _init() -> void:
	var rows: Array = []
	for s in [0, 4, 5, 9, 10, 19, 20, 33]:
		rows.append({"steps": s, "difficulty": "ascension_3", "fight_sec": 10.0 + s, "crit_rate": 0.0 if s % 2 == 0 else 0.2})
	rows.append({"steps": 12, "difficulty": "ascension_3", "bracket": 1, "fight_sec": 50.0})
	rows.append({"bracket": 2, "fight_sec": 60.0, "crit_rate": 0.4})
	var out: Array[String] = ["# MOD-398 校准分段表逐格对照", "", "## 输入（10 行：8 行真人按步数 + 1 行自带段号且与步数冲突 + 1 行木桩只带段号）", ""]
	out.append("| 步数 | 难度 | 自带段号 | 报表段号 | 猎手段位下标 | 冲突 | fight_sec | crit_rate |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	var sc := X.scales(rows)
	for i in rows.size():
		var r: Dictionary = rows[i]
		out.append("| %s | %s | %s | %d | %d | %s | %s | %s |" % [str(r.get("steps", "—")), r.get("difficulty", "—"), str(sc[i]["own"]) if sc[i]["own"] != null else "—", int(sc[i]["label"]), int(sc[i]["hunter"]), "是" if bool(sc[i]["conflict"]) else "", str(r.get("fight_sec", "—")), str(r.get("crit_rate", "缺"))])
	out.append("")
	out.append("## 原 bracket_table 输出")
	out.append("")
	out.append_array(AssumptionStats.bracket_table(rows))
	out.append("")
	var c := X.compare(rows)
	out.append("与独立重建一致：%s %s" % ["是" if bool(c["same"]) else "否", str(c["diffs"])])
	out.append("")
	out.append("## 独立重建（含原表不印的上下四分位、缺测数、零值数）")
	out.append("")
	out.append("| 系数 | 段 | 场数 | 有效 | 缺 | 零 | 中位 | 25% | 75% |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for k in ["fight_sec", "crit_rate", "neighbor_hz"]:
		for b in c["mine"]["labels"]:
			var e: Dictionary = c["mine"]["cells"][k][b]
			out.append("| %s | %d | %d | %d | %d | %d | %s | %s | %s |" % [k, b, int(c["mine"]["heads"][b]), int(e["n"]), int(e["missing"]), int(e["zero"]), X.fmt(float(e["median"])), X.fmt(float(e["q25"])), X.fmt(float(e["q75"]))])
	out.append("")
	out.append("## 原主表（不分段）")
	out.append("")
	var m := X.compare_main(rows)
	out.append_array(m["lines"])
	out.append("")
	out.append("与独立重建一致：%s %s" % ["是" if bool(m["same"]) else "否", str(m["diffs"])])
	print("\n".join(out))
	quit(0)

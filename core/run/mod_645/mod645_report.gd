## MOD-645：把 [Mod645Survey] 的结果写成表（Markdown）
class_name Mod645Report
extends RefCounted


static func _links(rows: Array) -> String:
	var parts: Array[String] = []
	for row in rows:
		var ls: Array[String] = []
		for l in row["links"]:
			var mark := "—"
			if int(l["edges"]) > 0:
				mark = "%d 条%s%s" % [int(l["edges"]), "，可去" if l["go"] else "", "，可回" if l["back"] else ""]
			ls.append("%d（%s）%s" % [int(l["col"]), l["what"], mark])
		parts.append("#%d %s %s 度 %d%s%s：%s" % [int(row["index"]), row["key"], row["place"], int(row["degree"]),
			"" if row["from_entry"] else "，出生点到不了", "" if row["to_goal"] else "，到不了终点", "；".join(ls)])
	return "<br>".join(parts)


static func _diff(d: Dictionary) -> String:
	if d.is_empty():
		return "构建失败"
	var bits: Array[String] = []
	if not (d["only_a"] as Array).is_empty():
		bits.append("仅原序 " + ", ".join(d["only_a"]))
	if not (d["only_b"] as Array).is_empty():
		bits.append("仅交换 " + ", ".join(d["only_b"]))
	if bits.is_empty():
		bits.append("边同")
	bits.append("编号变 %d 格%s" % [(d["id_moved"] as Array).size(), _keys(d["id_moved"])])
	bits.append("种子变 %d 格%s" % [(d["seed_moved"] as Array).size(), _keys(d["seed_moved"])])
	if not (d["type_moved"] as Array).is_empty():
		bits.append("内容变 " + ", ".join(d["type_moved"]))
	return "；".join(bits)


static func _keys(ks: Array) -> String:
	return "" if ks.is_empty() else "（" + ", ".join(ks) + "）"


static func _check(run: Dictionary) -> String:
	if not run["ok"]:
		return "构建失败：" + String(run["note"])
	var c: Dictionary = run["check"]
	return ("通过" if c["ok"] else "不过 " + ",".join(c["rules"])) + "，%d 点 %d 边%s" % [int(run["nodes"]), int(run["edges"]),
		"，平行 %d" % int(run["snap"]["parallel"]) if int(run["snap"]["parallel"]) > 0 else ""]


static func table(results: Array) -> String:
	var out: Array[String] = []
	out.append("| 例 | 种子 | 入口 | 顺序 | 落位与每条声明（实际边、方向） | 校验 |")
	out.append("|---|---|---|---|---|---|")
	for res in results:
		for entry in [Mod645Probe.ORIGINAL, Mod645Probe.TWO_PASS]:
			for order in ["declared", "swapped"]:
				var run: Dictionary = res["runs"][entry][order]
				out.append("| %s | %d | %s | %s | %s | %s |" % [res["case"]["name"], int(res["seed"]),
					"原入口" if entry == Mod645Probe.ORIGINAL else "两遍副本", "原序" if order == "declared" else "交换",
					_links(run["rows"]) if run["ok"] else "—", _check(run)])
	out.append("")
	out.append("| 例 | 种子 | 原入口交换前后 | 副本交换前后 | 原序：原入口对副本 | 交换：原入口对副本 | 随机流 | 原配置 |")
	out.append("|---|---|---|---|---|---|---|---|")
	for res in results:
		out.append("| %s | %d | %s | %s | %s | %s | %s | %s |" % [res["case"]["name"], int(res["seed"]),
			_diff(res["diffs"].get(Mod645Probe.ORIGINAL, {})), _diff(res["diffs"].get(Mod645Probe.TWO_PASS, {})),
			_diff(res["cross"].get("declared", {})), _diff(res["cross"].get("swapped", {})),
			"同" if res["rng_same"] else "不同", "未变" if res["untouched"] else "被改"])
	return "\n".join(out) + "\n"

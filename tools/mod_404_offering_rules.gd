## MOD-404 证据表：仓内每位神的献祭规则 × 全部物品，逐件独立计值与原 offering_value 对照；多条命中的明细；自造的取整差样例。
## godot --headless --path . --script res://tools/mod_404_offering_rules.gd
extends SceneTree

const X := preload("res://core/run/mod_404/mod404_offer.gd")
const T := preload("res://tests/run/test_mod_404_offer.gd")


func _init() -> void:
	var faiths: Array = FaithDef.load_all().values()
	var db := ItemDatabase.new()
	db.load_dir()
	var s := X.scan(faiths, db)
	var out: Array[String] = ["# MOD-404 献祭规则逐条计值", ""]
	out.append("对照 %d 对（%d 位神 × %d 件）；与原不一致 %d；逐条与合并取整有差 %d；多条命中 %d 对" % [int(s["pairs"]), faiths.size(), db.all_ids().size(), (s["differ"] as Array).size(), (s["gaps"] as Array).size(), (s["multi"] as Array).size()])
	out.append("")
	out.append("## 规则")
	out.append("")
	out.append("| 神 | 标签（任一） | 格数下限 | 体积档 | 显式属性 | 倍率 | 逐格 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	for f in faiths:
		for r in (f as FaithDef).offerings:
			var rr := r as OfferingRule
			out.append("| %s | %s | %d | %d | %s | %s | %s |" % [(f as FaithDef).id, ",".join(Array(rr.tags).map(func(x): return String(x))), rr.min_cells, rr.exact_grade, rr.has_stat, str(rr.multiplier), "是" if rr.per_cell else ""])
	out.append("")
	out.append("## 多条命中（每位神前 6 件）")
	out.append("")
	out.append("| 神 | 物品 | 条数 | 各条（命中标签：未取整 → 取整） | 合计 |")
	out.append("| --- | --- | --- | --- | --- |")
	var per := {}
	for m in s["multi"]:
		var fid := String(m["faith"])
		per[fid] = int(per.get(fid, 0)) + 1
		if int(per[fid]) > 6:
			continue
		var fd: FaithDef = FaithDef.load_all()[StringName(fid)]
		var r := X.item(fd, db.get_def(StringName(String(m["item"]))))
		var bits: Array[String] = []
		for row in r["rows"]:
			if bool(row["matched"]):
				bits.append("%s：%s → %d" % [",".join(row["hit"]) if not (row["hit"] as Array).is_empty() else "（体积 / 属性）", str(row["raw"]), int(row["rounded"])])
		out.append("| %s | %s | %d | %s | %d |" % [fid, m["item"], int(m["n"]), "；".join(bits), int(r["total"])])
	out.append("")
	out.append("各神多条命中对数：%s" % str(per))
	out.append("")
	out.append("## 自造：取整差与显式属性键类型")
	out.append("")
	var f2 := T._faith([T._rule(["weapon"], 0.5), T._rule(["crafted"], 0.5)])
	var r2 := X.item(f2, T._def("1", 0, ["weapon", "crafted"]))
	out.append("两条各 0.5（稀有 0）：逐条取整合计 %d，先合计再取整 %d，原 %d" % [int(r2["total"]), int(r2["merged"]), int(r2["host"])])
	var rs := T._rule([], 8.0, false, 0, -1, &"crit_chance")
	out.append("显式属性键写成字符串 \"crit_chance\"：原判 %s；写成 StringName &\"crit_chance\"：原判 %s" % [rs.matches(T._def("1", 1, [], {"crit_chance": 0.2})), rs.matches(T._def("1", 1, [], {&"crit_chance": 0.2}))])
	print("\n".join(out))
	quit(0)

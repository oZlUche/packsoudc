## MOD-410：胜率矩阵的反向变化提示与变体差值（[Mod410MatrixCheck]）。造好每格胜 / 场 → 真跑 BalanceMatrix.markdown →
## 从整数独立复算，逐条对提示行与表五：误报 / 漏报、浮点误差、方向写反、跨缺格、无基准、零胜分开记。不跑战斗。
extends RefCounted

const M := preload("res://core/run/calibration/mod_410/mod410_matrix_check.gd")


static func _md(r: Dictionary) -> String:
	return BalanceMatrix.markdown(r, "MOD-410", [] as Array[String])


static func _verdicts(c: Dictionary) -> Array:
	var out: Array = c["rows"].map(func(x): return "%s:%s" % [x["verdict"], x["key"]])
	out.sort()
	return out


static func run_both_dirs(t: TestCase) -> void:
	t.begin("MOD-410 · 正反两向：档高反升、段高反降各报；正常方向不报；提示里的两个百分比和复算一致")
	var r := M.build(["a"], [0, 5], [1, 2, 3], {
		"a/0": {1: [50, 100], 2: [60, 100], 3: [40, 100]},
		"a/5": {1: [30, 100], 2: [70, 100], 3: [45, 100]}})
	var c := M.check_alerts(r, _md(r))
	t.eq(_verdicts(c), ["hit:bracket|a|1|0|5", "hit:tier|a|0|1|2", "hit:tier|a|5|1|2"], "三条都该报、都报了")
	t.eq([c["misses"], c["false_alarms"], c["floats"], c["directions"]], [0, 0, 0, 0], "没有漏报、误报、浮点、方向写反")
	t.check(bool(c["shown_ok"]), "提示里的百分比和复算的四舍五入一致")
	t.eq(c["all_pairs"], 4 + 3, "相邻对：每段 2 对档 × 2 段 + 每档 1 对段 × 3 档")


static func run_five(t: TestCase) -> void:
	t.begin("MOD-410 · 恰好 5 个百分点和两侧：整数算 5.0 不该报；浮点若多出一点报了，记作浮点误差，不算方向或普通误报")
	var r := M.build(["a"], [0], [1, 2, 3, 4], {"a/0": {1: [500, 1000], 2: [551, 1000], 3: [500, 1000], 4: [549, 1000]}})
	var c := M.check_alerts(r, _md(r))
	t.eq(_verdicts(c), ["hit:tier|a|0|1|2"], "5.1 报、4.9 不报")
	var r5 := M.build(["a"], [0], [1, 2], {"a/0": {1: [50, 100], 2: [55, 100]}})
	var p: Dictionary = M.pairs(r5)["pairs"][0]
	t.check(not bool(p["exact_hit"]) and is_equal_approx(float(p["exact"]), 5.0), "50→55：整数正好 5，不超")
	var c5 := M.check_alerts(r5, _md(r5))
	if bool(p["float_hit"]):
		t.eq([c5["floats"], c5["false_alarms"], c5["misses"]], [1, 0, 0], "浮点算出 %.17f 被报：记浮点误差" % float(p["float"]))
	else:
		t.eq(c5["rows"], [], "浮点也没超：不报")
	var r7 := M.build(["a"], [0], [1, 2], {"a/0": {1: [7, 20], 2: [8, 20]}})
	t.eq(M.check_alerts(r7, _md(r7))["rows"].map(func(x): return x["verdict"]), [M.FLOAT] if bool(M.pairs(r7)["pairs"][0]["float_hit"]) else [],
		"35%→40%（另一组恰好 5）：结论跟浮点判定一致")


static func run_rounding(t: TestCase) -> void:
	t.begin("MOD-410 · 显示舍入：50.2%→55.3% 印成 50%→55%（看着只差 5）照样该报；对得上复算")
	var r := M.build(["a"], [0], [1, 2], {"a/0": {1: [502, 1000], 2: [553, 1000]}})
	var c := M.check_alerts(r, _md(r))
	t.eq(_verdicts(c), ["hit:tier|a|0|1|2"], "报了")
	t.eq([c["rows"][0]["alert"]["prev_shown"], c["rows"][0]["alert"]["cur_shown"]], [50, 55], "印出来 50 → 55")
	t.check(bool(c["shown_ok"]), "和复算的舍入一致")


static func run_gap(t: TestCase) -> void:
	t.begin("MOD-410 · 缺中间格：两头隔着反升 20 也不报（源头只比相邻），复算单列 gaps，不算漏报")
	var r := M.build(["a"], [0, 5], [1, 2, 3], {"a/0": {1: [40, 100], 3: [60, 100]}, "a/5": {1: [40, 100], 2: [40, 100], 3: [40, 100]}})
	var c := M.check_alerts(r, _md(r))
	t.eq([c["misses"], c["false_alarms"]], [0, 0], "没漏报、没误报")
	t.eq((c["gaps"] as Array).map(func(g): return "%s|%d|%d→%d" % [g["kind"], g["fixed"], g["from"], g["to"]]), ["tier|0|1→3"], "跨缺格的那一对单列")


static func run_variants(t: TestCase) -> void:
	t.begin("MOD-410 · 表五：变体减基准的百分点逐格对；无基准变体印「—」记 missing_base；零胜也算；舍入只差浮点的记 display")
	var r := M.build(["blade", "v", "w"], [0], [1, 2, 3], {
		"blade/0": {1: [50, 100], 2: [10, 100], 3: [20, 80]},
		"v/0": {1: [53, 100], 2: [0, 100], 3: [22, 80]},
		"w/0": {1: [60, 100], 2: [60, 100], 3: [60, 100]}}, {"v": "blade", "w": "ghost"})
	var c := M.check_variants(r, _md(r))
	t.check(bool(c["table"]), "表五印出来了")
	var by := {}
	for row in c["rows"]:
		by["%s/%d" % [row["a"], row["tier"]]] = row
	t.eq([by["v/1"]["shown"], by["v/1"]["verdict"]], ["+3", "ok"], "53% − 50% = +3")
	t.eq([by["v/2"]["shown"], by["v/2"]["verdict"]], ["-10", "ok"], "零胜：0% − 10% = -10")
	t.check(is_equal_approx(float(by["v/3"]["exact"]), 2.5) and ["ok", "display"].has(by["v/3"]["verdict"]), "27.5%% − 25%% 恰好 2.5：印 %s，记 %s" % [by["v/3"]["shown"], by["v/3"]["verdict"]])
	t.eq([by["w/1"]["shown"], by["w/1"]["verdict"]], ["—", "missing_base"], "基准 ghost 不存在：「—」")
	t.eq(c["wrong"], 0, "没有印错的")


static func run_zero(t: TestCase) -> void:
	t.begin("MOD-410 · 全零胜：没有提示、余血印「—」，复算也没有")
	var r := M.build(["a"], [0, 5], [1, 2], {"a/0": {1: [0, 50], 2: [0, 50]}, "a/5": {1: [0, 50], 2: [0, 50]}})
	var md := _md(r)
	var c := M.check_alerts(r, md)
	t.eq(c["rows"], [], "没有提示也不该有")
	t.check(md.contains("没有反着走超过"), "输出写了「没有」")


static func run_tamper(t: TestCase) -> void:
	t.begin("MOD-410 · 改过的输出：删一条 → 漏报；加一条不存在的坐标 → 误报；把正常方向的一对写成反升 → 方向写反")
	var r := M.build(["a"], [0], [1, 2, 3], {"a/0": {1: [50, 100], 2: [60, 100], 3: [40, 100]}})
	var md := _md(r)
	var line := "- a 段 0：档 1 → 档 2 胜率反升 50% → 60%"
	t.check(md.contains(line), "原输出有这一条")
	var md2 := md.replace(line, "- a 段 0：档 2 → 档 3 胜率反升 60% → 40%\n- a 段 9：档 1 → 档 2 胜率反升 1% → 9%")
	var c := M.check_alerts(r, md2)
	t.eq([c["hits"], c["misses"], c["false_alarms"], c["directions"]], [0, 1, 1, 1], "漏 1、误 1、方向写反 1")

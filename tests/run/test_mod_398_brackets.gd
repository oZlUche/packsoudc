## MOD-398：校准分段表从逐场清单到报表的转换（自造小清单；原 AssumptionStats 照调，逐格对照）
extends RefCounted

const X := preload("res://core/run/mod_398/mod398_brackets.gd")


static func _r(steps: int, diff: String, kv: Dictionary) -> Dictionary:
	var row := {"steps": steps, "difficulty": diff}
	row.merge(kv)
	return row


static func _cell(r: Dictionary, key: String, b: int) -> Dictionary:
	return r["mine"]["cells"][key][b]


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原表照出；未知键留；存读回")
	var rows := [_r(3, "normal", {"fight_sec": 10.0})]
	t.eq(String(X.look(rows)["why"]), "", "缺省开")
	var off := X.look(rows, {"calibration.bracket_counts_detail": false})
	t.check(off["why"] == "off" and (off["lines"] as Array).size() == 2 + AssumptionStats.BRACKET_KEYS.size(), "关：原表照出")
	t.eq(String(X.look(rows, {"calibration.bracket_counts_detail": "yes"})["why"]), "invalid", "非布尔")
	var c := Mod398Config.from({"calibration.bracket_counts_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod398Run.restore(JSON.parse_string(JSON.stringify(Mod398Run.save(c)))).why(), "off", "存读回")


static func run_edges(t: TestCase) -> void:
	t.begin("分界前后一步：4/5、9/10、19/20 步；报表段号写门槛值，猎手段位是下标")
	var rows: Array = []
	for s in [0, 4, 5, 9, 10, 19, 20, 33]:
		rows.append(_r(s, "ascension_3", {"fight_sec": float(s)}))
	var r := X.compare(rows)
	t.check(bool(r["same"]), "原表与独立重建一致：%s" % str(r["diffs"]))
	t.eq(r["mine"]["labels"], [0, 5, 10, 20], "段号 = 门槛值 0/5/10/20")
	t.eq(r["mine"]["heads"], {0: 2, 5: 2, 10: 2, 20: 2}, "每段 2 场")
	var sc := X.scales(rows)
	t.eq(sc.map(func(x): return x["hunter"]), [0, 0, 1, 1, 2, 2, 3, 3], "同样的步数在猎手那边是段 0～3")
	t.eq(sc.map(func(x): return x["label"]), [0, 0, 5, 5, 10, 10, 20, 20], "报表上是 0/5/10/20")
	t.eq(AssumptionStats.bracket_of({"steps": 9, "difficulty": "ascension_3"}, {}), 5, "原 bracket_of 9 步 → 5")


static func run_own(t: TestCase) -> void:
	t.begin("自带段号与步数冲突：自带的赢；木桩行（下标）和真人行（门槛值）混在一张表里同号合并")
	var rows := [
		_r(12, "ascension_3", {"bracket": 1, "fight_sec": 1.0}),
		_r(7, "ascension_3", {"fight_sec": 2.0}),
		{"bracket": 2, "fight_sec": 3.0},
		_r(0, "normal", {"fight_sec": 4.0}),
	]
	var r := X.compare(rows)
	t.check(bool(r["same"]), "一致：%s" % str(r["diffs"]))
	var b0 := X.bracket(rows[0])
	t.check(b0["label"] == 1 and b0["index"] == 2 and bool(b0["conflict"]), "12 步按步数是下标 2，自带 1 赢，标冲突")
	t.check(not bool(X.bracket(rows[2])["conflict"]), "没写步数的木桩行不算冲突")
	t.eq(r["mine"]["labels"], [0, 1, 2, 5], "表头同时有 1、2（木桩下标）和 5（真人门槛）")
	t.eq(AssumptionStats.bracket_of({"bracket": 1, "steps": 12, "difficulty": "ascension_3"}, {}), 1, "原 bracket_of：自带优先")


static func run_diffs(t: TestCase) -> void:
	t.begin("不同难度同段号：门槛不同的两份难度按段号合成一列；仓内难度门槛都一样")
	var given := {"d_a": [0, 5, 10, 20], "d_b": [0, 3, 8]}
	t.eq(AssumptionStats.bracket_of({"steps": 4, "difficulty": "d_b"}, given.duplicate(true)), 3, "原 bracket_of 用注入的门槛：4 步 → 3")
	t.eq(AssumptionStats.bracket_of({"steps": 4, "difficulty": "d_a"}, given.duplicate(true)), 0, "另一份：4 步 → 0")
	var rows := [_r(5, "d_a", {"fight_sec": 1.0}), _r(9, "d_b", {"fight_sec": 2.0}), _r(8, "d_b", {"fight_sec": 3.0})]
	var g := X.groups(rows, given)
	t.eq((g.keys() as Array), [5, 8], "d_a 5 步 → 5；d_b 8/9 步 → 8")
	var th := {}
	for f in ["normal", "ascension_1", "ascension_3", "ascension_12", "zz_unknown", ""]:
		th[f] = X.thresholds(f)
	t.check(th.values().all(func(x): return x == [0, 5, 10, 20]), "仓内难度、缺省与未知 id 的门槛都是 0/5/10/20：%s" % str(th))
	var mixed := [_r(6, "normal", {"fight_sec": 1.0}), _r(6, "ascension_12", {"fight_sec": 5.0})]
	var r := X.compare(mixed)
	t.check(bool(r["same"]) and r["mine"]["heads"] == {5: 2}, "normal 与 ascension_12 同段号合成一格（2 场）")


static func run_missing(t: TestCase) -> void:
	t.begin("某项缺测与测得零：缺的不计（不补零），零照算；空列占位「—」")
	var rows := [
		_r(1, "normal", {"fight_sec": 10.0, "crit_rate": 0.0}),
		_r(2, "normal", {"fight_sec": 20.0}),
		_r(3, "normal", {"fight_sec": 30.0, "crit_rate": 0.5}),
		_r(4, "normal", {"fight_sec": 40.0, "crit_rate": 0.0}),
	]
	var r := X.compare(rows)
	t.check(bool(r["same"]), "一致：%s" % str(r["diffs"]))
	var c := _cell(r, "crit_rate", 0)
	t.check(int(c["n"]) == 3 and int(c["missing"]) == 1 and int(c["zero"]) == 2, "暴击率：有效 3（两个零），缺 1")
	t.eq(X.fmt(float(c["median"])), "0.00", "中位数 0.00（补零会是 0.00 也会变四分位）")
	t.eq(X.fmt(float(c["q75"])), "0.25", "上四分位 0.25（补零会是 0.12）")
	var empty := _cell(r, "neighbor_hz", 0)
	t.check(int(empty["n"]) == 0 and r["host"]["cells"]["neighbor_hz"][0]["raw"] == "—", "从没量到：原表写「—」，不写场数")
	var fs := _cell(r, "fight_sec", 0)
	t.check(X.fmt(float(fs["median"])) == "25.00" and X.fmt(float(fs["q25"])) == "17.50" and X.fmt(float(fs["q75"])) == "32.50", "时长中位 25、四分位 17.5～32.5")
	var m := X.compare_main(rows)
	t.check(bool(m["same"]), "主表（中位数 / 四分位 / 场数）一致：%s" % str(m["diffs"]))
	t.check(String(m["lines"][2 + AssumptionStats.KEYS.find("crit_rate")]).contains("| 3 |"), "主表暴击率 3 场")


static func run_empty(t: TestCase) -> void:
	t.begin("空表：段位表只有表头没有列；主表全是「—」和 0 场")
	var lines := AssumptionStats.bracket_table([])
	t.eq(String(lines[0]), "| 系数 |", "表头只有「系数」")
	t.eq(lines.size(), 2 + AssumptionStats.BRACKET_KEYS.size(), "每个系数一行、没有格")
	var r := X.compare([])
	t.check(bool(r["same"]) and (r["mine"]["labels"] as Array).is_empty(), "独立也没有段")
	var m := X.compare_main([])
	t.check(bool(m["same"]), "主表一致")
	t.check(String(m["lines"][2]).ends_with("| — | — | 0 |"), "0 场")


static func run_order(t: TestCase) -> void:
	t.begin("交换输入次序：段号、场数、每格文字都一样")
	var rows: Array = []
	for i in 13:
		rows.append(_r(i * 2, "ascension_5", {"fight_sec": float((i * 7) % 11), "hit_rate": float(i) / 3.0, "low_hp_share": 0.0 if i % 3 == 0 else 0.1 * i}))
	var rev := rows.duplicate()
	rev.reverse()
	var a := AssumptionStats.bracket_table(rows)
	var b := AssumptionStats.bracket_table(rev)
	t.eq(a, b, "原表逐行一样")
	var x := X.compare(rows)
	var y := X.compare(rev)
	t.check(bool(x["same"]) and bool(y["same"]), "两种次序都与独立重建一致")
	t.eq(AssumptionStats.table(rows, null), AssumptionStats.table(rev, null), "主表逐行一样")


static func run_odd(t: TestCase) -> void:
	t.begin("非数值：整数值照算；有键但值是 null / 文字的，独立不计（原表的处理单列）")
	var rows := [_r(1, "normal", {"fight_sec": 3}), _r(1, "normal", {"fight_sec": 5.0})]
	var r := X.compare(rows)
	t.check(bool(r["same"]) and int(_cell(r, "fight_sec", 0)["n"]) == 2, "整数值与浮点一起算：2 场")
	var c := X.vals([_r(1, "normal", {"fight_sec": "7"})], "fight_sec")
	t.check(int(c["n"]) == 0 and int(c["not_num"]) == 1, "文字值独立不计")
	var host := AssumptionStats.values_of([_r(1, "normal", {"fight_sec": "7"})], "fight_sec")
	t.check(host.size() == 1 and host[0] == 7.0, "原 values_of 把文字 \"7\" 换成 7.0 计入")

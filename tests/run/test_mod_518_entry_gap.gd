## MOD-518：外环有空槽时出生点间距；独立重放起点、理想位置与就近挑选，对照原 _choose_entries / _place_entries，另在小环全列并对照 _validate_entry_gap
extends RefCounted

const X := preload("res://core/run/mod_518/mod518_entries.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod518Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod518Config.from({"map.entry_gap_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod518Config.from({"map.entry_gap_detail": "yes"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod518Config.from({"map.entry_gap_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod518Run.restore(JSON.parse_string(JSON.stringify(Mod518Run.save(c)))).why(), "off", "存读回")


static func run_scenes(t: TestCase) -> void:
	t.begin("各情形：入口、build_note、随机状态与独立重放一致；与全列对照")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	var z: Dictionary = by["跨零槽相邻"]
	t.eq(z["picked"], [1, 6], "跨零：0 与 7 只隔 1，唯一解 1、6")
	t.eq(int(z["solutions"]), 1, "全列只有一组")
	var full: Dictionary = by["刚好放满"]
	t.eq(int(full["want"]) * int(full["gap"]), 6, "个数 × 间距 = 槽数")
	t.eq(int(full["min_gap"]), 2, "刚好放满间距 2")
	t.eq(int(full["solutions"]), 2, "两组解")
	var frag: Dictionary = by["碎片空槽"]
	t.eq(frag["picked"], [0, 3, 6, 9], "碎片空槽也排得下")
	t.check(int(frag["min_gap"]) >= 3, "间距够")
	var hop: Dictionary = by["换起点有解"]
	t.eq((hop["tries"] as Array).size(), 3, "前两个起点排不下，第三个排下")
	t.eq(hop["tries"][0]["picked"], [], "第一个起点失败")
	t.eq(hop["picked"], [0, 3], "换起点后跨零排下")
	var more: Dictionary = by["请求多于实点"]
	t.eq(int(more["want"]), 3, "要 5 个只有 3 个点：夹到 3")
	t.eq(String(more["note"]), "", "夹掉不记 build_note")
	t.eq(more["ids"], [100, 104, 108], "3 个全选")
	var one: Dictionary = by["单入口"]
	t.eq(int(one["gap"]), 0, "只要 1 个时间距为 0")
	t.eq((one["ids"] as Array).size(), 1, "选 1 个")
	var over: Dictionary = by["确无解·个数乘间距超槽数"]
	t.check(String(over["note"]).contains("4 个出生点 × 间隔 3 > 最外环 10 个槽位"), "个数 × 间距超槽数直接记")
	t.eq(int(over["first"]), -1, "不抽起点")
	var split: Dictionary = by["确无解·碎片凑不出"]
	t.check(String(split["note"]).begins_with("出生点放不下：空白区"), "碎片凑不出记 build_note")
	t.eq(int(split["solutions"]), 0, "全列确无解")
	t.check(not bool(split["missed"]), "不算漏解")
	var miss: Dictionary = by["有解却失败"]
	t.check(bool(miss["missed"]), "有解却失败")
	t.eq(miss["example"], [1, 7], "全列的解：1、7")
	t.eq((miss["tries"] as Array).size(), 3, "三个起点都试过")
	for attempt: Dictionary in miss["tries"]:
		t.eq(attempt["picked"], [], "起点 %d 失败" % int(attempt["start"]))


static func run_validate(t: TestCase) -> void:
	t.begin("成图校验：_validate_entry_gap 与独立量距一致（含跨零）")
	for v: Dictionary in X.look()["validate"]:
		t.eq(v["bad"], [], "%d 槽 %s 要 %d" % [int(v["slots"]), v["orders"], int(v["need"])])
	var vs: Array = X.look()["validate"]
	t.check(not bool(vs[0]["host_ok"]), "0 与 7 跨零只隔 1：不过")
	t.check(bool(vs[1]["host_ok"]), "0 与 6 隔 2：过")


static func run_sweep(t: TestCase) -> void:
	t.begin("小环全列（4～8 槽、种子 1～4）：与独立重放一致；有解却失败只出在 8 槽")
	var rows: Array = X.sweep(4, 8, 4)
	for r: Dictionary in rows:
		t.eq(int(r["bad"]), 0, "%d 槽对照一致" % int(r["slots"]))
		t.eq(int(r["always"]), 0, "%d 槽没有全部种子都失败的有解槽表" % int(r["slots"]))
		if int(r["slots"]) < 8:
			t.eq(int(r["missed"]), 0, "%d 槽没有漏解" % int(r["slots"]))


static func run_real(t: TestCase) -> void:
	t.begin("正式环图：每次选出生点与独立重放一致；入口编号对上所选槽；成图校验一致")
	for r: Dictionary in X.look()["real"]:
		var tag := "%s 种子 %d" % [r["scale"], r["seed"]]
		t.eq(r["bad"], [], tag)
		t.check(bool(r["made"]), tag + " 出图")
		t.eq((r["mapping"] as Array).size(), 3, tag + " 3 个入口")
		for m: Dictionary in r["mapping"]:
			t.eq(int(m["order"]), int(m["slot"]), tag + " 入口 %d 在所选槽" % int(m["id"]))
	for sc: String in ["", "small", "medium", "large"]:
		var s := X.scan(sc, 1, 6)
		t.eq(int(s["bad"]), 0, "%s 扫 6 个种子一致" % sc)
		t.eq(int(s["missed"]), 0, "%s 没有漏解" % sc)


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")

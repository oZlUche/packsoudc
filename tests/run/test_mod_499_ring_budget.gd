## MOD-499：环图节点预算与各环余量分配；独立按槽位、上限、舍入与余量顺序复算 counts_for_total，并核正式环形生成的计划与实际铺点
extends RefCounted

const X := preload("res://core/run/mod_499/mod499_budget.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod499Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod499Config.from({"map.ring_budget_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod499Config.from({"map.ring_budget_detail": []})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod499Config.from({"map.ring_budget_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod499Run.restore(JSON.parse_string(JSON.stringify(Mod499Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：槽位、上限、分配与独立复算一致；预算 = 总数 − 核心")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.row(s)
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(int(by["自由模式 下限"]["with_core"]) - int(by["自由模式 下限"]["budget"]), 1, "范围含核心，预算减 1")
	t.eq(by["自由模式 中点"]["got"], [9, 10, 10, 7, 5, 5], "中点：取整后多 2，从最满的最外环减")
	t.eq(by["自由模式 上限"]["got"], [12, 10, 10, 7, 5, 5], "上限：少 1，补给余量最大的最外环")
	t.eq(by["作者写密一环"]["got"], [9, 10, 8, 5, 5], "写密的一环缩放后仍比外环密")
	t.eq((by["显式槽位覆盖"]["mine"]["caps"] as Array)[0], 21, "显式 24 槽位：上限 21")
	t.eq(by["余量并列"]["got"], [5, 5, 6, 6], "并列时先减外环")
	t.eq(X._sum(by["总数超过各环上限之和"]["got"]), 45, "超过上限之和：停在各环上限")
	t.eq(by["总数少于环数"]["got"], [1, 1, 1, 1, 1], "少于环数：每环至少 1")
	t.eq(by["总数为 0"]["got"], by["总数为 0"]["mine"]["base"], "预算 0：原样交回基准")
	var g: Dictionary = by["七环 基准偏到一环（步数上限先用完）"]
	t.eq(X._sum(g["got"]), 61, "步数上限 36 用完时合计 61")
	t.eq(X._sum(g["free"]["out"]), 70, "不设上限可凑到 70")
	t.check(not (g["notes"] as Array).is_empty(), "记为观察")


static func run_real(t: TestCase) -> void:
	t.begin("正式环形生成：抽到的总数在范围里，计划与独立复算一致，实际各环点数与计划对照")
	for r: Dictionary in X.reals():
		t.eq(r["bad"], [], String(r["name"]))
		t.eq(int(r["core"]), 1, "%s 核心 1 个" % r["name"])
		t.eq(int(r["nodes"]), int(r["with_core"]), "%s 总点数 = 抽到的总数" % r["name"])
		t.eq(String(r["first"]), "", "%s 各环无首差" % r["name"])


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")

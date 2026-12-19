## MOD-510：环图跨环交叉判定、四岔不算与收尾拆边；独立几何 / 环序判法与独立重放，对照原 edges_cross / bad_crossings / _fix_crossings
extends RefCounted

const X := preload("res://core/run/mod_510/mod510_cross.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod510Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod510Config.from({"map.crossing_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod510Config.from({"map.crossing_detail": "on"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod510Config.from({"map.crossing_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod510Run.restore(JSON.parse_string(JSON.stringify(Mod510Run.save(c)))).why(), "off", "存读回")


static func _by(rows: Array) -> Dictionary:
	var by := {}
	for r: Dictionary in rows:
		by[r["name"]] = r
	return by


static func run_judge(t: TestCase) -> void:
	t.begin("判定：原与独立几何一致；跨零槽、共享端点、同环、中心、环对不同；环序误报另列")
	var rows: Array = X.judge_scenes().map(func(s: Dictionary) -> Dictionary: return X.run_judge(s))
	var by := _by(rows)
	for k: String in by:
		t.eq(by[k]["bad"], [], k)
	t.check(bool(by["跨零槽交叉"]["host"]), "跨零槽交叉")
	t.check(not bool(by["跨零槽不交叉"]["host"]), "跨零槽不交叉")
	t.eq(String(by["共享端点"]["mine"]), "skip:共享端点", "共享端点")
	t.eq(String(by["同环"]["mine"]), "skip:同环", "同环")
	t.eq(String(by["中心"]["mine"]), "skip:中心", "中心")
	t.eq(String(by["环对不同"]["mine"]), "skip:环对不同", "环对不同")
	t.check(bool(by["槽数不同的交叉"]["host"]), "两环槽数不同")
	t.eq(String(by["正对面重合"]["mine"]), "tie", "正对面环序说不清")
	t.check(not bool(by["正对面重合"]["host"]), "正对面原判不交叉")
	var long: Dictionary = by["长弦环序相反但不相交"]
	t.eq(String(long["mine"]), "cross", "环序说交叉")
	t.check(not bool(long["host"]) and not bool(long["geom"]), "几何不交叉")
	t.check(not bool(long["order_agrees"]), "环序误报记下")


static func run_fix(t: TestCase) -> void:
	t.begin("四岔与修正：交叉对、逐对拆边与独立重放一致")
	var by := _by(X.fix_scenes().map(func(s: Dictionary) -> Dictionary: return X.run_fix(s)))
	for k: String in by:
		t.eq(by[k]["bad"], [], k)
		t.check(bool(by[k]["guard_kept"]), "%s 保护边都在" % k)
	t.eq(by["完整四岔"]["pairs"], [], "完整四岔不算")
	t.eq(by["四岔缺一边"]["pairs"], [["1:2", "3:4"]], "缺一边就算交叉")
	t.eq(by["拆第一条"]["removed"], ["1:2"], "先拆第一条")
	t.eq(by["第一条受保护"]["removed"], ["3:4"], "保护则拆另一条")
	t.eq(by["两条都受保护"]["residual"], [["1:2", "3:4"]], "都保护：残余")
	t.eq(by["拆第一条会断连"]["removed"], ["3:4"], "断连装回换另一条")
	t.eq(by["两条拆了都断连"]["residual"], [["1:2", "3:4"]], "都断连：残余")
	t.eq(by["单向边只顺着连"]["removed"], ["3:4"], "逆向的路不算连通")
	var two: Dictionary = by["一条边两对交叉"]
	t.eq((two["pairs"] as Array).size(), 2, "两对")
	t.eq(two["removed"], ["1:2", "5:6"], "第二对多拆一条")
	t.eq(two["residual"], [], "无残余")
	t.check(bool(two["steps"][0]["live"]), "第一对轮到时有效")
	t.check(not bool(two["steps"][1]["live"]), "第二对轮到时已失效")
	t.eq(two["stale"], [two["pairs"][1]], "失效对单列")
	t.eq(two["extra"], ["5:6"], "失效对上多拆 5:6")
	for st: Dictionary in two["steps"]:
		t.check(bool(st["ends_ok"]), "拆边两端连通")
		t.eq(st["entries_cut"], [], "入口 1 3 5 都到核心 4")


static func run_real(t: TestCase) -> void:
	t.begin("正式环图：交叉对、拆边、残余、保护边与入口连通；补边后重放一致")
	var lk := X.look()
	for r: Dictionary in lk["real"]:
		var tag := "%s 种子 %d" % [r["scale"], r["seed"]]
		t.eq(r["bad"], [], tag)
		t.eq(r["residual"], [], tag + " 无残余")
		t.eq(r["guard_lost"], [], tag + " 保护边都在")
		t.eq(r["cut"], [], tag + " 入口都到核心")
		t.eq(r["extra"], [], tag + " 无多拆")
	for r: Dictionary in lk["injected"]:
		var tag := "补边 %s 种子 %d" % [r["scale"], r["seed"]]
		t.eq(r["bad"], [], tag)
		t.eq((r["pairs"] as Array).size(), 1, tag + " 一对")
		t.eq((r["removed"] as Array).size(), 1, tag + " 拆一条")
		t.eq(r["residual"], [], tag + " 无残余")
		t.eq(r["cut"], [], tag + " 入口都到核心")
		t.eq(r["stale"], [], tag + " 无失效对")
		t.eq(r["steps"][0]["entries_cut"], [], tag + " 拆后入口都到核心")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")

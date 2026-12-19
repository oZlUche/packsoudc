## MOD-509：环图换规模写回、按环数再夹的读数与生成器实际读到的值，和独立纯数据复算对照
extends RefCounted

const X := preload("res://core/run/mod_509/mod509_switch.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod509Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod509Config.from({"map.scale_switch_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod509Config.from({"map.scale_switch_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod509Config.from({"map.scale_switch_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod509Run.restore(JSON.parse_string(JSON.stringify(Mod509Run.save(c)))).why(), "off", "存读回")


static func _by() -> Dictionary:
	var by := {}
	for s: Dictionary in X.scenes():
		by[s["name"]] = X.run_scene(s)
	return by


static func _last(r: Dictionary) -> Dictionary:
	return (r["rows"] as Array).back()


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：写回、读数、生成器读到的值与独立复算一致；原配置不变")
	var by := _by()
	for k: String in by:
		t.eq(by[k]["bad"], [], k)
	t.eq(int(_last(by["小型下界"])["state"]["rings"]), 4, "小型下界 4 环")
	t.eq(int(_last(by["小型环数超上界"])["state"]["rings"]), 5, "夹到 5")
	t.eq(int(_last(by["中型环数低于下界"])["state"]["rings"]), 6, "夹到 6")
	t.eq(int(_last(by["大型环数超上界"])["state"]["rings"]), 12, "夹到 12")
	var miss := _last(by["缺编号"])
	t.check(not bool(miss["found"]), "编号找不到")
	t.eq(miss["changed"], [], "什么都不动")
	var none := _last(by["无匹配规模"])
	t.eq(none["read"], {"scale": "", "entries": 7, "zone_range": [0, 0], "soft_cap": 0, "gap": 0}, "无规模：读原出发点，片数 / 软上限 / 间距 0")
	t.eq(_last(by["无匹配后换进小型"])["kinds"], {"entry": "本轮夹取", "zone": "本轮夹取", "soft": "本轮夹取"}, "换进小型全夹")


static func run_overlap(t: TestCase) -> void:
	t.begin("覆盖重叠：写回按编号，读数与生成器按环数取第一个覆盖的规模")
	var by := _by()
	var o := _last(by["覆盖重叠"])
	t.eq(int(o["state"]["entry"]), 5, "写回出发点 5（宽的范围内）")
	t.eq(String(o["read"]["scale"]), "small", "读数取小型")
	t.eq(int(o["read"]["entries"]), 3, "读出 3")
	t.eq(o["read_clamp"], ["entry", "soft", "zone"], "三项读时夹取")
	t.eq(o["gen"]["reads"]["entries"], 3, "生成器读到 3")
	t.eq(int(o["gen"]["entries"]), 3, "图上 3 个出发点")
	t.eq(String(_last(by["覆盖重叠换到不重叠处"])["read"]["scale"]), "wide", "7 环只有宽覆盖")


static func run_zone(t: TestCase) -> void:
	t.begin("高危区：缺 zone_spec、自动值、显式覆盖、撤离间距")
	var by := _by()
	var ns := _last(by["缺 zone_spec"])
	t.eq(ns["read"]["zone_range"], [0, 0], "无 zone_spec 片数 0")
	t.eq(int(ns["read"]["soft_cap"]), 5, "软上限读数照给")
	t.check(not ns["gen"]["reads"].has("soft_cap"), "生成器不读软上限")
	t.eq(int(ns["gen"]["zones"]), 0, "图上没有高危区")
	var au := _last(by["自动值"])
	t.eq(au["read"], {"scale": "medium", "entries": 3, "zone_range": [1, 3], "soft_cap": 6, "gap": 4}, "自动取规模值")
	t.eq(int(au["state"]["zone"]), -1, "自动不写回")
	var ex := _last(by["显式覆盖越界"])
	t.eq([int(ex["state"]["entry"]), int(ex["state"]["zone"]), int(ex["state"]["soft"]), int(ex["state"]["gap"])], [4, 3, 3, 10], "夹进中型，撤离间距不夹")
	t.eq(int(ex["read"]["gap"]), 10, "显式间距读数也不夹")
	t.eq(_last(by["显式片数在范围内"])["read"]["zone_range"], [1, 2], "显式 2：范围 1~2")


static func run_switch(t: TestCase) -> void:
	t.begin("来回切换：本轮夹取与历史截断分开")
	var by := _by()
	var ms: Array = by["中小来回"]["rows"]
	t.eq(ms[1]["kinds"], {"entry": "本轮夹取", "zone": "本轮夹取", "soft": "本轮夹取"}, "中→小 夹取")
	t.eq(ms[2]["kinds"], {"entry": "历史截断", "zone": "历史截断", "soft": "历史截断"}, "回中型 回不来")
	t.eq(ms[2]["read"]["zone_range"], [1, 1], "回中型片数只剩 1")
	var sl: Array = by["小大来回"]["rows"]
	t.eq(String(sl[1]["kinds"]["entry"]), "本轮夹取", "小→大 出发点夹到 3")
	t.eq(String(sl[2]["kinds"]["entry"]), "历史截断", "回小型仍 3")
	var bm: Array = by["大中小大"]["rows"]
	t.eq(String(bm[3]["kinds"]["zone"]), "历史截断", "回大型片数回不来")
	t.eq(int(bm[3]["state"]["soft"]), 4, "软上限留在 4")


static func run_real(t: TestCase) -> void:
	t.begin("正式开局路径：章节资产不变，图与独立推算一致")
	for r: Dictionary in X.look()["real"]:
		t.eq(r["bad"], [], "%s 种子 %d" % [r["id"], r["seed"]])
		t.check(bool(r["made"]), "%s 出图" % r["id"])


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")

## MOD-550：环图手改道路长度与布局校验；合法实图副本逐项手改，自算长度与布局规则对照 validate
extends RefCounted

const X := preload("res://core/run/mod_550/mod550_limits.gd")


static func _rows() -> Dictionary:
	var out := {}
	var cfg := X.config("")
	for r: Dictionary in X.look(Mod550Config.from({}), X.real_map("", 5301), cfg)["rows"]:
		out[r["name"]] = r
	return out


static func _f(r: Dictionary) -> Dictionary:
	return r["focus"][0]


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod550Config.from({}).why() == "", "缺省开")
	var base := X.real_map("", 5301)
	var cfg := X.config("")
	t.eq(String(X.look(Mod550Config.from({"map.road_limit_detail": false}), base, cfg).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod550Config.from({"map.road_limit_detail": 2}), base, cfg).get("why", "")), "invalid", "非布尔")
	var c := Mod550Config.from({"map.road_limit_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod550Run.restore(JSON.parse_string(JSON.stringify(Mod550Run.save(c)))).why(), "off", "存读回")


static func run_scenes(t: TestCase) -> void:
	t.begin("手改情形：宿主与自算逐条一致，校验前后边集合不变")
	var rows := _rows()
	t.eq(rows.size(), 28, "28 个情形")
	for n: String in rows:
		var r: Dictionary = rows[n]
		t.eq(r["bad"], [], n + " 一致")
		t.check(bool(r["same_set"]), n + " 边集合不变")
	t.eq(rows["原图"]["rules"], [], "原图全过")
	t.check(bool(_f(rows["首尾跨缝·恰等上限"])["ok"]), "跨缝恰等：过")
	t.eq(float(_f(rows["首尾跨缝·恰等上限"])["slot"]), 4.0, "跨缝距离 4")
	t.check(not bool(_f(rows["首尾跨缝·多一格"])["ok"]), "跨缝多一格：超")
	t.check(not bool(_f(rows["不跨缝·多一格"])["ok"]), "不跨缝多一格：超")
	t.eq(float(_f(rows["不跨缝·多一格"])["slot"]), float(_f(rows["首尾跨缝·多一格"])["slot"]), "跨缝与不跨缝同距离")
	t.check(not bool(_f(rows["核心·邻点改第 2 环"])["ok"]), "核心邻点隔两环：超")
	t.check(bool(_f(rows["核心·环差上限放到 2"])["ok"]), "环差上限 2：过")
	t.eq(float(_f(rows["跨环·恰等上限"])["slot"]), 1.5, "跨环恰 1.5")
	t.check(bool(_f(rows["跨环·恰等上限"])["ok"]), "1.5 过")
	t.eq(float(_f(rows["跨环·多一点"])["slot"]), 2.5, "跨环 2.5")
	t.check(not bool(_f(rows["跨环·多一点"])["ok"]), "2.5 超")
	t.eq(rows["内外环倒挂"]["tally"].get("ring_slots", 0), 1, "倒挂报 ring_slots")
	t.eq(rows["交换端点·原图"]["rules"], [], "换向仍全过")
	t.eq(rows["交换端点·跨缝多一格"]["host_bad"], rows["首尾跨缝·多一格"]["host_bad"], "换向超长边相同")


static func run_portal(t: TestCase) -> void:
	t.begin("传送点：不进道路集合不判长度；同对普通路判超；接回排到末尾、版本号加 2")
	var rows := _rows()
	var p: Dictionary = rows["远距离传送"]
	t.eq(p["rules"], [], "传送点不判长度")
	t.eq([int(p["roads"]), int(p["portals"])], [91, 1], "道路 91 条，传送点 1")
	t.check(bool(p["same_raw"]), "传送点本在末尾：整图不变")
	t.eq(int(p["version_delta"]), 2, "版本号 +2")
	t.eq(rows["同一对普通路"]["tally"], {"edge_length": 1}, "普通路判超")
	var q: Dictionary = rows["传送排在路前"]
	t.check(bool(q["same_set"]) and not bool(q["same_raw"]), "边集合同、边序变")


static func run_limits(t: TestCase) -> void:
	t.begin("上限与缺失布局")
	var rows := _rows()
	t.eq(rows["槽距上限 +1"]["rules"], [], "槽距上限放宽仍全过")
	t.eq(rows["环差上限 0"]["tally"].get("edge_length", 0), 55, "环差 0：跨环与连核心 55 条超")
	t.eq(rows["跨弧上限 0"]["tally"].get("edge_length", 0), 18, "跨弧 0：18 条超")
	t.eq(rows["缺上限键·跨缝多一格"]["tally"].get("edge_length", 0), 21, "缺上限键按 1 / 1 / 0")
	t.eq(rows["缺环号"]["tally"], {"edge_length": 3}, "缺环号按核心算")
	t.check(not rows["缺槽数表·跨缝多一格"]["tally"].has("edge_length"), "缺槽数表：长度全放行")
	t.check(bool(_f(rows["缺槽数表·跨缝多一格"])["ok"]), "跨缝多一格也过")


static func run_layout(t: TestCase) -> void:
	t.begin("填充率与分档")
	var rows := _rows()
	t.check(int(rows["填充率多一个"]["tally"].get("ring_fill", 0)) > int(rows["填充率恰等"]["tally"].get("ring_fill", 0)), "多一个比恰等多报")
	t.eq(rows["外环填满"]["tally"].get("ring_fill", 0), 1, "填满报 ring_fill")
	t.check(not rows["外环填满·缺 fill_cap"]["tally"].has("ring_fill"), "缺 fill_cap 不查")
	t.eq(rows["分档不符"]["tally"], {"bands": 1}, "外环分档报")
	t.eq(rows["核心分档不符"]["rules"], [], "核心分档不查")


static func run_scan(t: TestCase) -> void:
	t.begin("实图：原样与换向都全过；自算与宿主一致")
	var at := 0
	for s: Dictionary in X.scan([5301, 5303]):
		var n := "%s %d" % [s["scale"], int(s["seed"])]
		t.check(bool(s["made"]), n + " 出图")
		t.eq(s["rules"], [], n + " 全过")
		t.eq(s["bad"], [], n + " 一致")
		t.check(bool(s["swap_same"]), n + " 换向同")
		t.eq(int(s["float_off"]), 0, n + " 浮点无偏差")
		at += int(s["at_limit"].get("cross", 0))
	t.eq(at, 9, "9 条跨环边恰在 1.5")

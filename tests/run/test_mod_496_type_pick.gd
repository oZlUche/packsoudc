## MOD-496：地图类型按权重抽选的遍历顺序与排除列表；独立算参与键与累计区间，同种子与 MapRng.pick_weighted / pick_index 和真实分配路径对照
extends RefCounted

const X := preload("res://core/run/mod_496/mod496_pick.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod496Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod496Config.from({"map.type_pick_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod496Config.from({"map.type_pick_detail": "yes"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod496Config.from({"map.type_pick_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod496Run.restore(JSON.parse_string(JSON.stringify(Mod496Run.save(c)))).why(), "off", "存读回")


static func _keys(s: String) -> Array:
	return (X.intervals(X.scene(s)["weights"], X.scene(s).get("order", []), X.scene(s).get("exclude", []))["rows"] as Array).map(func(r: Array) -> String: return r[0])


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：结果、回退值、随机消耗、随机状态与下一随机值都与独立计算一致")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		t.eq(float(r["mine_next"]), float(r["got_next"]), "%s 下一随机值" % r["name"])
		by[r["name"]] = r
	t.eq(_keys("插入序 c a b"), ["c", "a", "b"], "无显式顺序：按插入序")
	t.eq(_keys("显式顺序覆盖"), ["a", "b", "c"], "显式顺序覆盖插入序")
	t.eq(by["显式顺序覆盖"]["picks"], by["插入序 a b c"]["picks"], "显式顺序与同序插入逐次一致")
	t.eq(_keys("显式顺序只列一部分"), ["c", "b"], "没列进顺序的键不参与")
	t.eq(_keys("排除首"), ["b", "c"], "排除首")
	t.eq(_keys("排除尾"), ["a", "b"], "排除尾")
	t.eq(by["排除全部"]["picks"], ["battle", "battle", "battle", "battle", "battle", "battle", "battle", "battle"], "排除全部：回退 battle")
	t.check(not (by["排除全部"]["mine"][0] as Dictionary)["drew"], "排除全部：不掷骰")
	t.eq(by["StringName 键配字符串排除"]["picks"], ["b", "b", "b", "b", "b", "b", "b", "b"], "StringName 键按字符串排除")
	t.eq(by["字符串键配 StringName 排除"]["picks"], ["a", "a", "a", "a", "a", "a", "a", "a"], "StringName 排除按字符串比")
	t.eq(_keys("StringName 显式顺序"), ["b", "a"], "StringName 顺序取字符串键的权重")
	t.check(not (by["空表"]["mine"][0] as Dictionary)["drew"] and by["空表"]["picks"][0] == "battle", "空表：回退且不掷骰")
	t.check(not (by["零总和"]["mine"][0] as Dictionary)["drew"] and by["零总和"]["picks"][0] == "battle", "零总和：回退且不掷骰")
	t.check((by["单一剩余键"]["mine"][0] as Dictionary)["drew"], "单一剩余键：结果已定仍掷一次骰")
	t.eq(by["单一剩余键"]["picks"][7], "a", "单一剩余键：总是 a")
	t.check(not by["负权重"]["picks"].has("a"), "负权重键抽不到")
	t.eq(by["回退值空"]["picks"][0], "", "回退值空：返回空")


static func run_diff(t: TestCase) -> void:
	t.begin("合法顺序变化：首个差异掷点与随机状态相同，判为顺序变化而非随机漂移")
	var lk: Dictionary = X.look()
	var d: Dictionary = lk["diff"]
	t.check(int(d["at"]) > 0, "同权不同插入序在 64 次内出现差异")
	t.eq(String(d["kind"]), "顺序变化", "小表重放：同掷点不同区间")
	t.eq(float(d["roll"]), float(d["roll_b"]), "两边掷点相同")
	t.eq(String(lk["diff_real"]["kind"]), "顺序变化", "真实格阵权重倒插入序：顺序变化")


static func run_real(t: TestCase) -> void:
	t.begin("真实路径：格阵插入序、环形排序键，结果与下一随机值一致")
	var by := {}
	for r: Dictionary in X.look()["real"]:
		t.eq(r["bad"], [], String(r["name"]))
		t.eq(float(r["mine_next"]), float(r["got_next"]), "%s 下一随机值" % r["name"])
		by[r["name"]] = r
	t.eq(by["格阵 配额改型（排除非自由类型）"]["exclude"], ["elite"], "配额改型排除 elite")
	t.check(not by["格阵 配额改型（排除非自由类型）"]["got"].has("elite"), "排除后抽不到 elite")
	t.eq(by["环形 同权重倒插入序"]["got"], by["环形 按权重抽"]["got"], "环形按排序键：插入序不影响结果")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")

## MOD-556：共用撤离点的行动预算与到达时限；两侧独立局面真走、逐步记账，与 try_extract 对照
extends RefCounted

const X := preload("res://core/run/mod_556/mod556_budget.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod556Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod556Config.from({"map.exit_budget_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod556Config.from({"map.exit_budget_detail": 2})).get("why", "")), "invalid", "非布尔")
	var c := Mod556Config.from({"map.exit_budget_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod556Run.restore(JSON.parse_string(JSON.stringify(Mod556Run.save(c)))).why(), "off", "存读回")


static func run_paths(t: TestCase) -> void:
	t.begin("路径：最少步数与最少行动点")
	var g := X.ring5_seed4()
	t.eq(X.band(g), [3], "5 环撤离带第 3 环")
	t.eq(X.exits(g), [22, 25], "两个撤离点")
	var cs := X.costly_shortcut(g)
	t.eq(cs["steps_path"]["path"], [23, 29, 22], "近路两步")
	t.eq(int(cs["steps_path"]["ap"]), 6, "近路 6 点")
	t.eq(cs["ap_path"]["path"], [23, 14, 13, 22], "省点的路三步")
	t.eq(int(cs["ap_path"]["ap"]), 3, "省点的路 3 点")
	t.eq(X.my_left(60, 30, 0), 30, "剩余")
	t.eq(X.my_left(60, 10, 10), 49, "难度多扣一成")


static func run_formal(t: TestCase) -> void:
	t.begin("正式：5 环种子 4，两侧只剩免费出口 25")
	var c := X.content()
	var r := c.pairs({"seed": 4, "graph": X.ring5_seed4()})
	t.eq(X.bad_of(r), [], "逐步与撤离判定一致")
	t.eq(r["fees"], [50, 0], "22 收费 50")
	t.eq(r["closes"], [-1, 30], "25 剩 30 关")
	for pr: Dictionary in r["pairs"]:
		t.eq(pr["both"], [25], "%s 两侧都能用 25" % str(pr["pair"]))


static func run_samples(t: TestCase) -> void:
	t.begin("预算样例：钱差一枚、恰关门、只一侧超时、无共同出口、途中拦截")
	var c := X.content()
	var g := X.ring5_seed4()
	var s := {"seed": 4, "graph": g}
	t.eq(c.pairs(s, {"funds": 49}, false)["pairs"][0]["both"], [25], "差一枚：收费口不算")
	t.eq(c.pairs(s, {"funds": 50}, false)["pairs"][0]["both"], [22, 25], "钱刚好：两个都算")
	t.eq(c.pairs(s, {"clock": 29, "funds": 50}, false)["pairs"][0]["both"], [22], "只一侧超时：25 不算")
	t.eq(c.pairs(s, {"clock": 29, "funds": 0}, false)["pairs"][0]["both"], [], "无共同出口")
	var p0: Array = X.best_path(g, X.band_head(g, g.routes[0]), 25, 1, true)["path"]
	var a := c.replay(s, 0, 25, p0, {"clock": 27}, true)
	var b := c.replay(s, 0, 25, p0, {"clock": 28}, true)
	t.check(bool(a["got"]) and int(a["arrive_left"]) == 31, "剩 31 进得去")
	t.check(bool(b["arrived"]) and not bool(b["got"]) and bool(b["closed"]), "恰剩 30：走到了但已关")
	t.eq(a["bad"] + b["bad"], [], "两次逐步一致")
	var d := c.detour(s, 0, 25)
	t.eq(String(d["raw"]["stop"].get("why", "")), "pending", "原样回放被待打拦下")
	t.check(bool(d["clean"]["got"]), "净回放能撤")

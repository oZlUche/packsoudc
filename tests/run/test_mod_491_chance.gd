## MOD-491：同一组难度与幸运修正对两种掉率的影响；独立逐步算两种掉率，同种子重放真实 roll 两次判定
extends RefCounted

const X := preload("res://core/run/mod_491/mod491_chance.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod491Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod491Config.from({"loot.drop_chance_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod491Config.from({"loot.drop_chance_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod491Config.from({"loot.drop_chance_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod491Run.restore(JSON.parse_string(JSON.stringify(Mod491Run.save(c)))).why(), "off", "存读回")


static func _pair(r: Dictionary) -> Array:
	return [snappedf(float(r["owned"]), 0.0001), snappedf(float(r["treasure"]), 0.0001)]


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：两种掉率、逐步加成与同种子两次真实判定都与独立计算一致")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(_pair(by["基线"]), [0.3, 0.05], "基线：2 档持有物 0.3，珍宝 0.05")
	t.eq(_pair(by["难度负值"]), _pair(by["基线"]), "难度负值按 0，不减掉率")
	t.eq(_pair(by["难度正"]), [0.5, 0.25], "难度 4：两种都 +0.2")
	t.eq(_pair(by["幸运负"]), [0.0, 0.0], "幸运 −30：两种都扣到 0（珍宝负数末端钳 0）")
	t.eq(_pair(by["珍宝不吃修正"]), [0.6, 0.05], "treasure_modified 关：珍宝不吃难度幸运，持有物照吃")
	var down: Dictionary = by["先减后加"]["expect"]
	t.eq([int(down["own_fixed"]), int(down["end_clamp"])], [5000, 2000], "先减后加：逐次钳得 0.5，只在末端钳是 0.2")
	var up: Dictionary = by["先加越顶再减"]["expect"]
	t.eq([int(up["own_fixed"]), int(up["end_clamp"])], [5000, 10000], "先加越顶再减：逐次钳得 0.5，只在末端钳是 1")
	t.eq(_pair(by["倍率为零"]), [0.0, 0.0], "倍率 0：两种都为 0")
	t.eq(_pair(by["倍率大于一"]), [1.0, 0.625], "倍率 2.5：持有物 1.25 钳到 1，珍宝 0.625")
	t.eq(_pair(by["稀有度越表（高）"])[0], 0.02, "稀有度 9 取表尾")
	t.eq(_pair(by["稀有度越表（低）"])[0], 0.6, "稀有度 −2 取表头")
	t.eq(_pair(by["缺上下文"]), [0.3, 0.05], "缺上下文：只剩基础值")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")

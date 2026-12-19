## MOD-461：网格试摆副本与原件的独立性；原 layout_copy 照跑，四块盘交叉改动后逐盘对照
extends RefCounted

const X := preload("res://core/run/mod_461/mod461_copy.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod461Config.from({})).has("checks"), "缺省开")
	t.eq(String(X.look(Mod461Config.from({"inventory.layout_copy_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod461Config.from({"inventory.layout_copy_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod461Config.from({"inventory.layout_copy_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod461Run.restore(JSON.parse_string(JSON.stringify(Mod461Run.save(c)))).why(), "off", "存读回")


static func run_checks(t: TestCase) -> void:
	t.begin("原盘、两个同级副本与再复制：两轮交叉改动")
	var r := X.run_all()
	for k: String in r["checks"]:
		t.check(bool(r["checks"][k]), "%s" % k)
	t.eq(r["share0"]["inst"], 0, "复制后没有共用实例")
	t.eq(r["share0"]["nest"], 0, "复制后没有共用嵌套容器")
	t.eq(r["share0"]["def_shared"], r["share0"]["def_pairs"], "定义资源全部共用")
	t.eq(r["r1"][0]["locked"], true, "副本解锁不影响原盘")
	t.eq(r["sig1"][0], {"placed": 0, "changed": 0}, "改副本时原盘不发信号")
	t.check(bool(r["ok"]), "全部成立")

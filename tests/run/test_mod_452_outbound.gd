## MOD-452：包内给出者的外送倍率；原编译照跑，按接收者读数，和按给出者 UID 整件归属与标签的独立推算对照
extends RefCounted

const X := preload("res://core/run/mod_452/mod452_outbound.gd")
const ONE := StatMath.ONE


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod452Config.from({})).has("cases"), "缺省开")
	t.eq(String(X.look(Mod452Config.from({"combat.bag_outbound_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod452Config.from({"combat.bag_outbound_detail": "yes"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod452Config.from({"combat.bag_outbound_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod452Run.restore(JSON.parse_string(JSON.stringify(Mod452Run.save(c)))).why(), "off", "存读回")


static func run_cases(t: TestCase) -> void:
	t.begin("增益格与非轮读装载：给出者入包、只有接收者入包、跨包、标签不符 / 相符、两份同定义不同 UID")
	var by := {}
	for r: Dictionary in X.cases():
		t.check(bool(r["ok"]), "%s/%s：got %s want %s intact %s" % [r["path"], r["name"], r["got"], r["want"], r["intact"]])
		by["%s/%s" % [r["path"], r["name"]]] = r
	for p: String in ["grant", "feed"]:
		var a: Dictionary = by[p + "/给出者入包"]["got"]
		t.eq(a["stats"]["damage"]["flat"], 45000, p + "：加算 3 × 1.5")
		t.eq(a["stats"]["damage"]["percent"], 3000 - 750, p + "：乘算 +20% 与 −5% 各 × 1.5 相加")
		t.eq(a["stats"]["max_hp"]["flat"], -30000, p + "：负加算 −2 × 1.5")
		t.eq(a["gains"], [X.RULE_GAIN], p + "：附加规则一份，量不乘倍率")
		t.eq(by[p + "/只有接收者入包"]["got"]["mults"], [1.0], p + "：接收者在包里不算")
		t.eq(by[p + "/跨包"]["got"]["mults"], [1.0], p + "：跨包 = 1")
		t.eq(by[p + "/标签不符"]["got"]["mults"], [1.0], p + "：不对口 = 1")
		t.eq(by[p + "/标签相符"]["got"]["mults"], [1.5], p + "：对口照乘")
		var two: Dictionary = by[p + "/两份同定义不同 UID"]["got"]
		t.eq(two["mults"], [1.5, 2.0], p + "：两份各按自己的包")
		t.eq(two["attached"], 2, p + "：规则挂两份")
		t.eq(two["stats"]["damage"]["flat"], 45000 + 60000, p + "：两份加算各自放大再相加")
		t.check(bool(by[p + "/给出者入包"]["intact"]) and bool(by[p + "/两份同定义不同 UID"]["intact"]), p + "：原件不变")
	t.eq(by["grant/给出者入包"]["got"]["first"], by["grant/给出者入包"]["want"]["damage"], "首次命中 = 推算终值")
	t.check(int(by["grant/给出者入包"]["got"]["first"]) > int(by["grant/只有接收者入包"]["got"]["first"]), "首次命中：给出者入包的比只有接收者入包的大")


static func run_receive(t: TestCase) -> void:
	t.begin("受益格反例：按点亮件数给原量，提供者在倍率包里也不放大")
	for r: Dictionary in X.run_all()["receive"]:
		t.check(bool(r["ok"]), "%s：got %s want %s" % [r["name"], r["got"], r["want"]])
		t.eq(r["got"]["stats"]["damage"]["flat"], 20000 * int(r["n"]), "%s：加算 2 × 件数" % r["name"])
		t.eq(r["got"]["stats"]["damage"]["percent"], 1000 * int(r["n"]), "%s：乘算 10%% × 件数" % r["name"])
		t.check(int(r["got"]["damage"]) != int(r["if_scaled"]), "%s：不等于一概套倍率的 %s" % [r["name"], r["if_scaled"]])

## MOD-450：低生命增伤读取的时点与归属；原效果照跑，逐包与按施加方当时生命的独立推算对照
extends RefCounted

const X := preload("res://core/run/mod_450/mod450_low.gd")
const ONE := StatMath.ONE


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod450Config.from({})).has("cases"), "缺省开")
	t.eq(String(X.look(Mod450Config.from({"combat.low_hp_packet_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod450Config.from({"combat.low_hp_packet_detail": 0})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod450Config.from({"combat.low_hp_packet_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod450Run.restore(JSON.parse_string(JSON.stringify(Mod450Run.save(c)))).why(), "off", "存读回")


static func run_cases(t: TestCase) -> void:
	t.begin("一高一低、门槛与最小单位、打自己、增量 0、实扣截断")
	var by := {}
	for r: Dictionary in X.cases():
		t.check(bool(r["ok"]), "%s：got %s want %s" % [r["name"], r["got"], r["want"]])
		by[r["name"]] = r
	t.eq(by["施加方低（20）承受方高（80）"]["got"]["percent"], 1000, "施加方低：+10%（定点 1000）")
	t.eq(by["施加方高（80）承受方低（10）"]["got"]["percent"], 0, "承受方低不算：读施加方")
	t.eq(by["反向：低的一方（1 号 20）打高的（0 号 80）"]["got"]["fired"], [1], "反向：只有出手方的规则出手")
	t.eq(by["恰在门槛 30"]["got"]["percent"], 0, "恰在门槛：严格低于才加")
	t.eq(by["门槛下一个最小单位 30 − 1"]["got"]["percent"], 1000, "门槛下一个最小单位：加")
	t.eq(by["门槛上一个最小单位 30 + 1"]["got"]["percent"], 0, "门槛上一个最小单位：不加")
	t.eq(by["打自己（25）：本方施加不认打自己的包，规则不出手"]["got"]["fired"], [], "打自己：本方施加不认")
	t.eq(by["承受方生命不够：实扣截到 5"]["got"]["taken"], 5 * ONE, "实扣截到承受方剩余生命")


static func run_timing(t: TestCase) -> void:
	t.begin("上限改变、治疗跨回门槛、连续两包与包外调用：都按出手那一刻的施加方生命")
	var res := X.run_all()
	for m: Dictionary in res["max"]:
		t.check(bool(m["ok"]), "%s：first %s second %s want %s" % [m["name"], m["first"], m["second"], m["want"]])
	t.eq(res["max"][0]["second"]["percent"], 0, "上限下调到 80：25/80 不再低于门槛")
	t.eq(res["max"][1]["second"]["before"][0], 120 * ONE, "上限上调：当前同量加")
	t.eq(res["max"][2]["second"]["percent"], 1000, "上调后仍低：照加")
	t.check(bool(res["heal"]["ok"]), "治疗跨回门槛：%s" % [res["heal"]])
	t.eq([res["heal"]["a"]["percent"], res["heal"]["b"]["percent"]], [1000, 0], "治疗前加、治疗后不加")
	t.check(bool(res["two"]["ok"]), "连续两包：%s" % [res["two"]])
	t.eq([res["two"]["a"]["percent"], res["two"]["b"]["percent"]], [0, 1000], "第一包不加，被打到 25 后第二包加")
	t.eq(res["two"]["a_percent_after"], 0, "第一包结算后不被后来的改动影响")
	t.check(bool(res["outside"]["ok"]), "包外调用：%s" % [res["outside"]])

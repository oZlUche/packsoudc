## MOD-438：同一伤害包多次改量与反转；原 resolve 照跑，与独立汇总对照
extends RefCounted

const X := preload("res://core/run/mod_438/mod438_packet.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod438Config.from({})).has("cases"), "缺省开")
	t.eq(String(X.look(Mod438Config.from({"combat.packet_modifiers_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod438Config.from({"combat.packet_modifiers_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod438Config.from({"combat.packet_modifiers_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod438Run.restore(JSON.parse_string(JSON.stringify(Mod438Run.save(c)))).why(), "off", "存读回")


static func run_cases(t: TestCase) -> void:
	t.begin("同包合计：百分比相抵、次序交换、双反转、取消与反转共存、超额扣减；原量、受伤前待结算量、反转、取消、生命实差")
	var rows := X.run_cases()
	var by := {}
	for r: Dictionary in rows:
		t.check(bool(r["ok"]), "%s：got %s want %s" % [r["name"], r["got"], r["want"]])
		by[r["name"]] = r["got"]
	var one := StatMath.ONE
	t.eq(by["正负百分比相抵 +50/−50"]["hp_delta"], -20 * one, "相抵 = 原量")
	t.eq(by["固定在前 −5，百分比 +50 在后"]["hp_delta"], by["百分比 +50 在前，固定 −5 在后"]["hp_delta"], "登记次序交换结果相同")
	t.eq(by["固定在前 −5，百分比 +50 在后"]["hp_delta"], -25 * one, "先乘后加：20×1.5−5")
	t.eq(by["双反转"]["inverted"], false, "双反转翻回")
	t.eq(by["单反转"]["hp_delta"], 20 * one, "反转 = 治疗")
	t.eq(by["取消与反转共存（反转在前）"]["hp_delta"], 0, "取消压过反转：不落血也不治疗")
	t.eq(by["取消与反转共存（反转在前）"]["inverted"], true, "反转标志仍留在包上")
	t.eq(by["超额固定 −30"]["hp_delta"], 0, "超额固定减到 0，不变治疗")
	t.eq(by["超额扣减 + 反转"]["hp_delta"], 0, "减到 0 后反转仍是 0")
	t.eq(by["超额百分比 −150 + 固定 +30"]["hp_delta"], -20 * one, "负百分比乘出负数后不先截 0：−10 + 30 = 20")
	t.eq(by["反转治疗超出上限（+200%）"]["hp_delta"], 50 * one, "治疗截在生命上限")


static func run_two(t: TestCase) -> void:
	t.begin("连续两包：下一包不继承上一包的反转 / 取消 / 合计")
	var r := X.two_packets()
	t.check(bool(r["ok"]), "两包：%s" % r)
	t.eq(r["a_after"]["cancelled"], true, "第一包自己的标志留在它自己身上")


static func run_outside(t: TestCase) -> void:
	t.begin("包外调用：没有正在结算的包时静默跳过；结算完再调不改旧包")
	var r := X.outside()
	t.check(bool(r["ok"]), "包外：%s" % r)


static func run_routes(t: TestCase) -> void:
	t.begin("途径：不写类型的受伤前规则缺省只听攻击途径；写了类型的效果途径也听")
	var r := X.routes()
	t.check(bool(r["ok"]), "途径：%s" % r)

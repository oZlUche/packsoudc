## MOD-456：共用规则定义时的战斗状态隔离；共用一个定义与每件独立副本逐实例对照，再与独立推算对照
extends RefCounted

const X := preload("res://core/run/mod_456/mod456_shared.gd")
const ONE := StatMath.ONE


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod456Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod456Config.from({"combat.shared_rule_state_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod456Config.from({"combat.shared_rule_state_detail": "on"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod456Config.from({"combat.shared_rule_state_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod456Run.restore(JSON.parse_string(JSON.stringify(Mod456Run.save(c)))).why(), "off", "存读回")


static func _inst(r: Dictionary, k: String) -> Dictionary:
	return r["shared"]["inst"][k]


static func run_rows(t: TestCase) -> void:
	t.begin("两侧同 UID、同件两次登记、不同冷却起点、限次先后耗尽、单侧资源不足")
	var res := X.run_all()
	var by := {}
	for r: Dictionary in res["rows"]:
		t.check(bool(r["same"]), "%s：共用 = 副本" % r["name"])
		t.check(bool(r["intact"]), "%s：共用定义没变" % r["name"])
		t.check(bool(r["ok"]), "%s：共用 %s 推算 %s" % [r["name"], r["shared"], r["want"]])
		by[String(r["name"]).split("（")[0]] = r
	var same: Dictionary = by["两侧同 UID"]
	t.eq((same["shared"]["inst"] as Dictionary).keys().size(), 2, "两侧同 UID：两个实例")
	t.eq([_inst(same, "0|456|0")["uses"], _inst(same, "1|456|100000")["uses"]], [2, 2], "两侧各用自己的 2 次")
	var twice: Dictionary = by["同件两次登记"]
	t.eq([_inst(twice, "0|4561|0")["fires"], _inst(twice, "0|4561|1")["fires"]], [[ONE, 2 * ONE], [ONE, 2 * ONE]], "同件两条各出手 2 次")
	var cds: Dictionary = by["不同冷却起点"]
	t.eq(_inst(cds, "0|4563|1")["fires"], [int(1.5 * ONE), 3 * ONE], "1.5 秒那件按自己的冷却起算")
	t.eq(_inst(cds, "1|4564|100000")["fires"], [int(0.7 * ONE), int(1.4 * ONE)], "0.7 秒那件按自己的冷却起算")
	var ex: Dictionary = by["限次先后耗尽"]
	t.eq(_inst(ex, "0|4565|0")["uses"], 2, "先耗尽的 2 次")
	t.eq(_inst(ex, "0|4566|1")["fires"], [int(1.5 * ONE), 3 * ONE], "先耗尽的那件不占后一件的次数")
	t.eq((_inst(ex, "0|4566|1")["skips"] as Array).size(), 0, "跳过不转给另一实例")
	t.check((_inst(ex, "0|4565|0")["skips"] as Array).size() > 0, "先耗尽的那件自己记跳过")
	var poor: Dictionary = by["单侧资源不足"]
	t.eq(_inst(poor, "1|4568|100000")["uses"], 1, "1 方耐力只够 1 次")
	t.eq(_inst(poor, "0|4567|0")["uses"], 2, "0 方不受影响")
	t.eq(poor["shared"]["res"][1]["stamina"], 3 * ONE, "1 方只付 3 点耐力")


static func run_rebuild(t: TestCase) -> void:
	t.begin("次场重建：同一份编译结果连打两场，第二场从头算")
	var rb: Dictionary = X.run_all()["rebuild"]
	t.check(bool(rb["ok"]), "两场相同且合推算：%s / %s" % [rb["first"], rb["second"]])
	t.eq(rb["second"]["inst"]["0|4569|0"]["uses"], 2, "第二场已用次数从 0 起，到 2")
	t.check(bool(rb["intact"]), "共用定义没变")

## MOD-432：品质对通用物品规则效果；同一定义零档 / 正档两件经原 compile，数值、对象边界、换序重编、实战量
extends RefCounted

const X := preload("res://core/run/mod_432/mod432_quality.gd")


static func _all(t: TestCase, res: Dictionary, prefix: String) -> void:
	for c: Dictionary in res["checks"]:
		if String(c["id"]).begins_with(prefix):
			t.check(bool(c["ok"]), "%s  got=%s want=%s" % [c["id"], c["got"], c["want"]])


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod432Config.from({})).has("checks"), "缺省开")
	t.eq(String(X.look(Mod432Config.from({"combat.quality_effects_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod432Config.from({"combat.quality_effects_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod432Config.from({"combat.quality_effects_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod432Run.restore(JSON.parse_string(JSON.stringify(Mod432Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod432Run.restore({}).why(), "", "无存档 = 缺省开")


static func run_values(t: TestCase) -> void:
	t.begin("零档原样、正档：施加层数、正负移轴各 +q、零移轴变 +q、固定伤害 +q（0 不加）、读属性不改效果、下一击 +q；伤害属性 ×(1+0.1q)")
	var res := X.run_all()
	_all(t, res, "q0.")
	_all(t, res, "q2.rows")
	_all(t, res, "q2.damage")
	_all(t, res, "q1.")


static func run_boundary(t: TestCase) -> void:
	t.begin("浅拷贝边界：零档规则 / 效果和定义同一对象；正档规则、效果自有，消耗、扳机、频率、状态定义仍共用")
	var res := X.run_all()
	_all(t, res, "q2.r")
	_all(t, res, "pair.")
	_all(t, res, "boundary.")


static func run_order(t: TestCase) -> void:
	t.begin("倒序再编译、正档两件、重编、单件：数值不叠加，原定义数值与对象不动")
	var res := X.run_all()
	_all(t, res, "rev.")
	_all(t, res, "twice.")
	_all(t, res, "again.")
	_all(t, res, "def.")


static func run_fight(t: TestCase) -> void:
	t.begin("固定种子实战：每下与开战各自的层数、移轴、固定伤害、读属性伤害与下一击；耐力价不随品质变")
	var res := X.run_all()
	_all(t, res, "fight.")

## MOD-444：比例伤害的生命基数和受击方；原效果照跑，逐包与「每包结算前的模拟生命」复算对照
extends RefCounted

const X := preload("res://core/run/mod_444/mod444_share.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod444Config.from({})).has("cases"), "缺省开")
	t.eq(String(X.look(Mod444Config.from({"combat.hp_share_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod444Config.from({"combat.hp_share_detail": "no"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod444Config.from({"combat.hp_share_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod444Run.restore(JSON.parse_string(JSON.stringify(Mod444Run.save(c)))).why(), "off", "存读回")


static func run_matrix(t: TestCase) -> void:
	t.begin("打自身 / 对手 / BOTH × 看自身 / 对手 / BOTH × 最大 / 当前 / 损失，及读属性、缺属性回退、非整、零、超界")
	var res := X.run_all()
	var by := {}
	for r: Dictionary in res["cases"]:
		t.check(bool(r["ok"]), "%s：got %s want %s" % [r["name"], r["got"], r["want"]["rows"]])
		by[r["name"]] = r
	t.eq(by["非整比例：对手最大 7%（8.4）"]["got"][0]["raw"], 8.4, "非整比例不取整，原量带小数进管线")
	t.eq(by["比例为零且无固定：不打"]["got"], [], "比例 0 且无固定：不出包")
	t.eq(by["缺属性回退 amount 4 + 对手当前 10%"]["want"]["base_from"], "amount(缺属性回退)", "缺属性回退 amount")
	var seq: Array = by["依次打两侧：看主人当前 50%（第二包看第一包后的主人）"]["got"]
	t.eq([seq[0]["raw"], seq[1]["raw"]], [75.0, 37.5], "第二包按第一包后的主人当前生命取基数")
	t.check(by["依次打两侧：看主人当前 50%（第二包看第一包后的主人）"]["end_guess"] != [75.0, 37.5], "按战后终值倒推对不上")


static func run_full(t: TestCase) -> void:
	t.begin("满血：损失 0 只剩固定；当前 = 最大")
	for r: Dictionary in X.full_hp():
		t.check(bool(r["ok"]), "%s：got %s want %s" % [r["of"], r["got"], r["want"]])


static func run_fight(t: TestCase) -> void:
	t.begin("实战三包：每包按那一包前的对手当前生命取基数")
	var f := X.fight()
	t.check(bool(f["ok"]), "实战：got %s want %s" % [f["got"], f["want"]])

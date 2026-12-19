## MOD-477：缺失属性、默认基础值与显式零；原 StatSet / StatModifier.apply_to 照跑，与自己的整数表逐步对照
extends RefCounted

const X := preload("res://core/run/mod_477/mod477_presence.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod477Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod477Config.from({"stats.presence_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod477Config.from({"stats.presence_detail": "y"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod477Config.from({"stats.presence_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod477Run.restore(JSON.parse_string(JSON.stringify(Mod477Run.save(c)))).why(), "off", "存读回")


static func _last(r: Dictionary, side: String = "a") -> Dictionary:
	return (r["steps"] as Array)[-1][side]["vals"]


static func run_rows(t: TestCase) -> void:
	t.begin("逐步：键是否存在、键序、基础 / 加算 / 乘算、两种回退、乘算因子；读不建键；副本不串改")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	var miss := _last(by["缺键读取"])
	t.eq(miss["damage"].slice(0, 5), [false, 0, -7, 10000, 0], "伤害缺键：回退 0 / -7，因子 1")
	t.eq(miss["haste"].slice(0, 4), [false, 10000, 10000, 10000], "速度缺键：单位元 1，回退不起作用")
	t.eq(miss["crit_chance"].slice(0, 3), [false, 1000, 1000], "暴击率缺键：返回默认 0.10，负回退被忽略")
	t.eq(miss["crit_damage"].slice(0, 3), [false, 15000, 15000], "暴击伤害缺键：返回默认 1.5")
	t.eq((by["缺键读取"]["steps"] as Array)[0]["a"]["keys"], [], "读完一个键都没建")
	var zero := _last(by["显式零"])
	t.eq(zero["damage"].slice(0, 3), [true, 0, 0], "伤害显式零：0（不走回退）")
	t.eq(zero["haste"].slice(0, 3), [true, 0, 0], "速度显式零：0（不回到单位元）")
	t.eq(zero["crit_chance"].slice(0, 3), [true, 0, 0], "暴击率显式零：0")
	var mult := _last(by["只有乘算"])
	t.eq(mult["damage"][1], 0, "伤害只有乘算：基础 0 → 0")
	t.eq(mult["haste"][1], 12000, "速度只有乘算：1 × 1.2")
	t.eq(mult["crit_chance"][1], 1500, "暴击率只收加算，但 apply_to 照乘：0.10 × 1.5")
	t.eq(mult["stamina_cost"][3], 7000, "耐力消耗乘算因子 0.7")
	t.eq(mult["crit_damage"][1], 0, "乘算 -150%：因子钳到 0")
	var over := _last(by["重复覆盖基础"])
	t.eq(over["damage"][1], 100000, "基础覆盖为 8，加算 2 保留：10")
	t.eq(over["haste"][1], 8000, "速度基础覆盖为 0.8")
	t.eq((by["零次应用"]["steps"] as Array)[-1]["a"]["keys"], [], "次数 0 / 负 / 数值 0：一个键都没建")
	var fixed := _last(by["固定倍率"])
	t.eq(fixed["damage"][1], 175000, "伤害 10 ×（1 + 10% × 3）+ 1.5 × 3 = 17.5")
	t.eq(fixed["crit_chance"][1], 2000, "暴击率 0.10 + 0.05 × 2")
	t.eq(fixed["crit_damage"][1], 20000, "暴击伤害 1.5 + 0.25 × 2")
	t.eq(fixed["stamina_cost"][3], 6000, "耐力消耗因子 1 − 40%")
	var re: Array = by["删后重建"]["steps"]
	t.eq(re[2]["a"]["vals"]["haste"].slice(0, 2), [false, 10000], "速度删掉后读：单位元")
	t.eq(re[3]["a"]["vals"]["haste"][1], 11000, "重建：基础回到 1.0，旧加算不留")
	t.eq(re[6]["a"]["vals"]["crit_damage"][5], [15000, 0, 0], "暴击伤害删后 ensure：回到默认 1.5")
	var cp: Array = by["副本不串改"]["steps"]
	t.eq(cp[-1]["a"]["vals"]["damage"][1], 80000, "原件：6 + 2")
	t.eq(cp[-1]["b"]["vals"]["damage"][0], false, "副本删了伤害，原件不受影响")
	t.eq(cp[-1]["a"]["vals"]["haste"][1], 12500, "原件速度仍 1.25")
	t.eq(cp[-1]["b"]["vals"]["haste"][1], 15000, "副本速度 1.5")
	t.eq(cp[-1]["a"]["keys"], ["crit_chance", "damage", "haste"], "原件键序")
	t.eq(cp[-1]["b"]["keys"], ["haste", "stamina_cost"], "副本键序")

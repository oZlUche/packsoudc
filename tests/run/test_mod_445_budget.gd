## MOD-445：包内规则的回复倍率与每场限次；原编译与实战照跑，按 UID 与独立推算对照
extends RefCounted

const X := preload("res://core/run/mod_445/mod445_budget.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod445Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod445Config.from({"combat.bag_rule_budget_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod445Config.from({"combat.bag_rule_budget_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod445Config.from({"combat.bag_rule_budget_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod445Run.restore(JSON.parse_string(JSON.stringify(Mod445Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod445Run.restore({}).why(), "", "旧档无键：缺省开")


static func run_rows(t: TestCase) -> void:
	t.begin("整件入包、跨包、标签不符、无包、换包、同定义两件、次场重编译：按 UID 编译结果与实战次数")
	var res := X.run_all()
	var by := {}
	for r: Dictionary in res["rows"]:
		t.check(bool(r["ok"]), "%s：got %s want %s live %s / %s" % [r["name"], r["got"], r["want"], r.get("live", "-"), r.get("live_want", "-")])
		by[r["name"]] = r
	var a: Dictionary = by["整件入包 · 对口（×1.5，+1 次）"]
	t.eq(a["got"]["rules"][0]["fixed"], [["hp", 8.0]], "半整数舍入：5 × 1.5 = 7.5 → 8")
	t.eq(a["got"]["rules"][2]["fixed"], [["stamina", 5.0]], "3 × 1.5 = 4.5 → 5")
	t.eq(a["got"]["rules"][1]["fixed"], [["stamina", -2.0]], "负固定量不放大")
	t.eq(a["got"]["rules"][1]["stat"], [["hp", "heal_amount", 1.0]], "按属性读取的不放大")
	t.eq(a["got"]["stats"]["heal_amount"], 6.0, "属性 heal_amount 不放大（不是 max_ / regen_）")
	t.eq(a["got"]["stats"]["max_stamina"], -2.0, "负资源基础值不放大")
	t.eq([a["got"]["stats"]["max_hp"], a["got"]["stats"]["regen_hp"]], [5.0, 8.0], "正资源基础值 3 / 5 × 1.5 → 5 / 8")
	t.eq(a["got"]["rules"][1]["other"], ["ResourceCost"], "混合消耗：耐力消耗原样留着")
	t.eq(a["got"]["rules"][1]["uses"], 2, "混合消耗：限次 1 + 1")
	t.eq(a["got"]["rules"][2]["uses"], -1, "无次数限制：不加限次")
	t.eq(a["got"]["rules"][3]["uses"], 2, "限次写 0：按 max(1, 0) + 1 = 2")
	t.eq(a["live"]["fires"], [3, 2, 6, 2], "实战出手：3 / 2 / 6 / 2")
	var q: Dictionary = by["Q 包整件（×2.5，+2 次，对口为空 = 都给）"]
	t.eq(q["got"]["rules"][0]["fixed"], [["hp", 13.0]], "5 × 2.5 = 12.5 → 13")
	t.eq(q["live"]["fires"], [4, 3, 6, 3], "Q 包实战：4 / 3 / 6 / 3")
	t.eq(by["跨两个包（都对口）"]["got"], X.base_def(), "跨包：两边都不给")
	t.eq(by["同包标签不符（food 进 potion 包）"]["got"], X.base_def(), "物品标签不对口：不给")
	t.eq(by["无包棋盘"]["live"]["fires"], [2, 1, 6, 1], "无包：限次写 0 的实战按 1 次")


static func run_copies(t: TestCase) -> void:
	t.begin("副本与原件：两件各一份副本、原定义与包不变、重编译不叠加")
	var n: Dictionary = X.run_all()["notes"]
	t.check(bool(n["two_copies_apart"]), "同定义两件：规则、效果、限次各自一份")
	t.check(bool(n["scaled_not_def"]), "放大的是副本，不是原定义里的规则")
	t.check(bool(n["neutral_shares_def"]), "中性包（×1，+0）：原样返回，不拷贝")
	t.eq(int(n["across_bag_of"]), GridInventory.EMPTY_UID, "跨包：归属包为空")
	t.check(bool(n["recompile_same"]), "同一块棋盘编两次：结果相同，不叠加")
	t.check(bool(n["def_potion"]) and bool(n["def_wide"]) and bool(n["def_food"]), "全部场景跑完：三种原定义不变")
	t.check(bool(n["bags_unchanged"]), "包的倍率与加次不变")

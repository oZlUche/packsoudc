## MOD-483：混合增益列表在局内、掉落和战斗的实际贡献；原 RunBuffs 照跑，独立四路分列对照
extends RefCounted

const X := preload("res://core/run/mod_483/mod483_channels.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod483Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod483Config.from({"buffs.channel_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod483Config.from({"buffs.channel_detail": "on"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod483Config.from({"buffs.channel_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod483Run.restore(JSON.parse_string(JSON.stringify(Mod483Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("各列表：四路分列、局内 / 掉落合计、连续施加、返回数组改动后重读")
	var res := X.look()
	t.check(res.has("rows"), "实装增益都在：%s" % [res.get("stopped", "")])
	var by := {}
	for r: Dictionary in res.get("rows", []):
		t.eq(r["bad"], [], String(r["name"]))
		t.check(not bool(r["polluted"]), "%s：改返回数组后定义未被改动" % r["name"])
		by[r["name"]] = r
	var mix: Dictionary = by["混合效果"]
	t.eq((mix["split"]["loot"] as Array).map(func(x: Dictionary) -> String: return x["what"]), ["extra_rolls", "rarity_bias"], "掉落两项，按子项顺序")
	t.eq(mix["loot_fresh"], {"rolls": ["1", "3"], "rarity_bias": ["{  }", "{ 3: 10 }"]}, "新建掉落上下文：抽取 +2、稀有度 3 偏好 +10")
	t.eq(mix["loot_twice"], {"rolls": ["2", "6"], "rarity_bias": ["{ 3: 5 }", "{ 3: 25 }"]}, "有初值的同一上下文连施两次：照样累加")
	t.check(int(mix["rules"]) > 0, "混合：有规则（guard_mainspring）")
	t.check(bool(mix["shared"]), "返回的战斗属性与定义里的是同一对象")
	var tag: Dictionary = by["仅标签"]
	t.eq([tag["run_total"], tag["loot_fresh"], tag["mods"], tag["rules"]], [{}, {}, 0, 0], "仅标签：四路都空")
	t.check(bool(tag["tags"]), "仅标签：标记查得到")
	var empty: Dictionary = by["空定义槽"]
	t.eq(empty["slots"], ["空", "tech_hauling_1", "非定义（stat_modifier）", "无名定义", "weakened"], "空槽、非定义资源、空定义都跳过不报错")
	var dup: Dictionary = by["重复定义"]
	t.eq(dup["loot_fresh"], {"rolls": ["1", "5"], "rarity_bias": ["{  }", "{ 3: 20 }"]}, "重复定义：各算一次（两次）")
	t.eq(dup["run_total"], {"carry_capacity_mult": ["0", "30"], "carry_capacity_bonus": ["0", "4"]}, "重复定义：两件 hauling 各 +15%、两件拼出的各 +2")
	t.eq(dup["loot_twice"], {"rolls": ["2", "10"], "rarity_bias": ["{ 3: 5 }", "{ 3: 45 }"]}, "重复定义在有初值的上下文连施两次：四份累加")
	var rev: Dictionary = by["反向排列"]
	t.eq(rev["run_total"], mix["run_total"], "反向排列：局内合计不变")
	t.eq(rev["loot_fresh"], mix["loot_fresh"], "反向排列：掉落合计不变")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.digest(X.look())), str(X.digest(X.look())), "两轮逐字一致（去掉对象编号）")

## MOD-490：珍宝抽档、空档回退和多标签选件；原 DropResolver.roll 照跑，同种子独立重放两层选择逐次对照
extends RefCounted

const X := preload("res://core/run/mod_490/mod490_treasure.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod490Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod490Config.from({"loot.treasure_pick_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod490Config.from({"loot.treasure_pick_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod490Config.from({"loot.treasure_pick_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod490Run.restore(JSON.parse_string(JSON.stringify(Mod490Run.save(c)))).why(), "off", "存读回")


static func _kinds(r: Dictionary) -> Array:
	return (r["mine"]["tries"] as Array).map(func(x: Dictionary) -> String: return String(x["kind"]))


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：抽中编号、treasure_missing、各档候选顺序与下一随机值都与独立重放一致")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(by["乱序配置"]["got"]["rarities"], [3, 4, 5], "乱序键按整数升序")
	t.eq(by["乱序配置"]["got"]["cands"][4], ["t4a", "t4b", "t4c"], "候选按文字升序，不按登记次序，无珍宝标签的不进")
	t.eq(by["键写法不一"]["got"]["weights"], [0.0, 1.0], "键「04」算作 4 档，但按「4」查权重得 0")
	t.eq(by["键写法不一"]["got"]["treasure"], ["t5a", "t5a", "t5a"], "于是全落在 5 档")
	t.eq(by["负偏移截零"]["got"]["treasure"], ["t5a", "t5a", "t5a"], "4 档偏移到负数截零，只剩 5 档")
	t.check(_kinds(by["整档无候选"]).has("改取"), "抽中空的 5 档后改取 4 档")
	t.eq(by["已携排除"]["got"]["cands"], {4: ["t4c"], 5: []}, "敌人已有的不进候选")
	t.eq(int(by["全空"]["got"]["missing"]), 3, "全空：每次都记 treasure_missing")
	t.eq(_kinds(by["全空"]), ["全空", "全空", "全空"], "全空 = 有档但各档都没件")
	t.eq(_kinds(by["无可选档"]), ["无可选档", "无可选档"], "无档 = 配置里一档都没有，与全空分开")
	t.check(not (by["多标签抵消"]["got"]["treasure"] as Array).has("t4b"), "多标签抵消：t4b 件权重截零，抽不到")
	t.eq((by["多标签抵消"]["mine"]["tries"] as Array)[0]["item_weights"], [1.0, 0.0, 3.0], "t4a 加减抵消为 1、t4b 截零、t4c 为 3")
	t.eq(_rar(by["档权重全零"]), [4, 4, 4], "档权重全零：不掷，取最高档")
	t.eq((by["件权重全零"]["mine"]["tries"] as Array)[0]["item_by"], "全零等概率", "件权重全零：改等概率")
	t.eq((by["多次尝试"]["got"]["treasure"] as Array).size(), 8, "八次尝试各中一件")


static func _rar(r: Dictionary) -> Array:
	return (r["mine"]["tries"] as Array).map(func(x: Dictionary) -> int: return int(x["took"]))


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
